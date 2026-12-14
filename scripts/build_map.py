#!/usr/bin/env python3
"""Build projected, simplified jurisdiction paths from Census and Colorado GIS downloads."""
import argparse
import json
import math
from pathlib import Path

from osgeo import gdal, ogr, osr

gdal.UseExceptions()
gdal.PushErrorHandler("CPLQuietErrorHandler")
ROOT = Path(__file__).resolve().parents[1]
LAYERS = {
    "county": ("county", "COUNTYFP", "Counties"),
    "place": ("place", "PLACEFP", "Municipalities"),
    "school": ("school", "GEOID", "School districts"),
    "special": ("special", "GEOID", "Special districts"),
    "house": ("house", "GEOID", "State House"),
    "senate": ("senate", "GEOID", "State Senate"),
    "judicial": ("judicial", "District", "Judicial districts"),
    "tribal": ("tribal", "GEOID", "Tribal areas"),
    "division": ("cousub", "GEOID", "County subdivisions"),
}
SOURCES = {
    "county": "https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_us_county_500k.zip",
    "place": "https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_08_place_500k.zip",
    "school": "https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_08_unsd_500k.zip",
    "special": "https://services3.arcgis.com/DgjqnJA1rgO92Soi/arcgis/rest/services/All_Active_DOLA_Districts_-_private_staging_area_view/FeatureServer/0",
    "house": "https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_08_sldl_500k.zip",
    "senate": "https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_08_sldu_500k.zip",
    "judicial": "https://services3.arcgis.com/DgjqnJA1rgO92Soi/arcgis/rest/services/MergedJudicialDistricts/FeatureServer/0",
    "tribal": "https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_us_aiannh_500k.zip",
    "division": "https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_08_cousub_500k.zip",
}


def dump(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n")


def reference(epsg):
    system = osr.SpatialReference()
    system.ImportFromEPSG(epsg)
    system.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    return system


def overlaps(a, b):
    return a[0] <= b[1] and a[1] >= b[0] and a[2] <= b[3] and a[3] >= b[2]


def rings(geometry):
    if geometry is None or geometry.IsEmpty():
        return
    kind = geometry.GetGeometryName()
    if kind == "POLYGON":
        for ring in geometry:
            yield ring.GetPoints()
    elif kind in {"MULTIPOLYGON", "GEOMETRYCOLLECTION"}:
        for child in geometry:
            yield from rings(child)


def surface_area(geometry):
    kind = geometry.GetGeometryName()
    if kind in {"POLYGON", "MULTIPOLYGON"}:
        return geometry.GetArea()
    if kind == "GEOMETRYCOLLECTION":
        return sum(surface_area(child) for child in geometry)
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source_dir", type=Path)
    opts = parser.parse_args()
    output = ROOT / "web/data/map"
    output.mkdir(parents=True, exist_ok=True)
    # Colorado-centered azimuthal projection avoids imposing the national Albers tilt.
    projection = osr.SpatialReference()
    projection.ImportFromProj4("+proj=laea +lat_0=39 +lon_0=-105.5 +datum=WGS84 +units=m +no_defs")
    transform = {epsg: osr.CoordinateTransformation(reference(epsg), projection) for epsg in (4269, 4326)}
    counties = []
    groups = []
    bounds = None
    for kind, (basename, _, label) in LAYERS.items():
        features = []
        sources = (sorted(opts.source_dir.glob("special-*.geojson")) if kind == "special" else
                   [f"/vsizip/{opts.source_dir / (basename + '.zip')}"])
        if kind == "judicial":
            sources = [opts.source_dir / "judicial.geojson"]
        for source in sources:
            dataset = ogr.Open(str(source))
            if dataset is None:
                raise ValueError(source)
            layer = dataset.GetLayer()
            if kind == "county":
                layer.SetAttributeFilter("STATEFP = '08'")
            if kind == "place":
                layer.SetAttributeFilter("LSAD <> '57'")  # Remove Census-designated places.
            if kind == "tribal":
                layer.SetAttributeFilter("GEOID IN ('3925', '4470')")
            for feature in layer:
                properties = feature.items()
                if kind == "special":
                    uid = f"special-{properties['lgid']}"
                    title = properties["lgname"]
                elif kind == "judicial":
                    uid = f"judicial-{properties['District']}"
                    title = f"{properties['District']} Judicial District"
                else:
                    geoid = properties["GEOID"]
                    uid = geoid if kind == "county" else f"{kind}-{geoid}"
                    title = properties.get("NAMELSAD") or properties["NAME"]
                    if kind in {"house", "senate"}:
                        title = f"{label} District {int(geoid[-3:])}"
                geometry = feature.GetGeometryRef()
                result = {"id": uid, "name": title, "layer": kind}
                if kind == "special":
                    site = properties["url"] or ""
                    if site.startswith(("http://", "https://")):
                        result["website"] = site
                if geometry is not None:
                    geometry = geometry.Clone()
                    geometry.Transform(transform[4326 if kind in {"special", "judicial"} else 4269])
                    if not geometry.IsValid():
                        try:
                            geometry = geometry.MakeValid()
                        except RuntimeError:
                            geometry = geometry.Buffer(0)
                features.append((result, geometry))
        if len({row["id"] for row, _ in features}) != len(features):
            raise ValueError(f"Duplicate {kind} IDs")
        if kind == "county":
            if len(features) != 64:
                raise ValueError("Colorado must have 64 counties")
            counties = [(row["id"], shape, shape.GetEnvelope()) for row, shape in features]
            extents = [envelope for _, _, envelope in counties]
            bounds = [min(b[0] for b in extents), max(b[1] for b in extents),
                      min(b[2] for b in extents), max(b[3] for b in extents)]

        left, right, bottom, top = bounds
        scale = 920 / (right - left)

        def xy(x, y):
            return round((x - left) * scale + 32, 1), round((top - y) * scale + 42, 1)

        records = []
        for row, geometry in features:
            if geometry is not None and not geometry.IsEmpty():
                small = geometry.SimplifyPreserveTopology(110 if kind == "county" else 75)
                row["path"] = "".join(
                    "M" + "L".join(f"{x:g},{y:g}" for x, y in (xy(*point[:2]) for point in ring)) + "Z"
                    for ring in rings(small)
                )
                center = geometry.PointOnSurface()
                if not center.IsEmpty():
                    row["point"] = xy(center.GetX(), center.GetY())
                if kind != "county":
                    envelope = geometry.GetEnvelope()
                    area = surface_area(geometry)
                    row["counties"] = [
                        fips for fips, county, county_env in counties
                        if overlaps(envelope, county_env) and county.Intersects(geometry)
                        and surface_area(county.Intersection(geometry)) > min(20000, area * 0.005)
                    ]
            records.append(row)
        records.sort(key=lambda record: record["name"].casefold())
        groups.append({"id": kind, "name": label, "count": len(records), "source": SOURCES[kind]})
        dump(output / f"{kind}.json", records)
        print(f"{label}: {len(records)} records")
    dump(output / "index.json", {
        "layers": groups, "width": 984, "height": math.ceil((top - bottom) * scale + 84),
        "censusVintage": "2024", "districtSnapshot": "2026-12-14",
    })


if __name__ == "__main__":
    main()

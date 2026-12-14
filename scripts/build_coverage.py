#!/usr/bin/env python3
"""Summarize imported collections and connect local code inventories to the map."""
import json
from pathlib import Path
import re

from import_crs import ROOT, write_json

DATA = ROOT / "web/data"


def read(name, fallback):
    path = DATA / f"{name}.json"
    return json.loads(path.read_text()) if path.exists() else fallback


def normalize(name):
    name = name.casefold()
    name = re.sub(r"^(city|town|village) of ", "", name)
    name = re.sub(r" (city|town)$", "", name)
    return re.sub(r"[^\w]", "", name)


def main():
    index = {}
    for layer in ("county", "place"):
        for region in read(f"map/{layer}", []):
            index[normalize(region["name"])] = region["id"]
    names = {
        "MT4975": ("Town of Mt. Crested Butte", "Mount Crested Butte"),
        "montroseco": ("City of Montrose employee regulations", "City of Montrose"),
        "DO6971": ("Douglas County land-use code", "Douglas County"),
    }
    local = []
    for group, path in (("municipal", "municipal/index"), ("amlegal", "amlegal/index"),
                        ("municipalcodes", "municipalcodes/index")):
        collections = read(path, {}).get("collections", [])
        if group == "amlegal":
            collections = [read(f"amlegal/{row['id']}", {}).get("collection", row) for row in collections]
        for collection in collections:
            name, jurisdiction = names.get(collection["id"], (collection["name"], collection["name"]))
            local.append({**collection, "group": group, "name": name,
                          "jurisdiction": index.get(normalize(jurisdiction))})
    tribal = read("southern-ute", {}).get("records", [])
    ccr = read("ccr/index", {})
    def collections(folder):
        return [json.loads(path.read_text())['collection'] for path in sorted((DATA / folder).glob('*.json'))
                if not path.stem.endswith('index')]
    community = collections("community")
    decisions = sorted(collections("decisions"), key=lambda x: x['id'], reverse=True)
    statutes = read("crs/38", [])
    hoa = [row for row in statutes if row['citation'].startswith('38-33.3-')]
    write_json(DATA / "coverage.json", {
        "community": community,
        "decisions": decisions,
        "prior": read("prior/index", []),
        "ccioa": len(hoa),
        "local": local,
        "localTotal": sum(collection["records"] for collection in local),
        "tribal": sum(bool(row.get("text")) for row in tribal),
        "districts": read("district-rules", {}).get("groups", []),
        "courtOrders": sum(bool(row.get("text")) for row in read("court-orders", {}).get("records", [])),
        "register": sum(bool(row.get("text")) for row in read("register", {}).get("records", [])),
        "ccr": ccr.get("counts", {}),
        "ccrEffectiveThrough": ccr.get("effectiveThrough"),
        "ccrAgencies": len({row["url"] for row in ccr.get("agencies", []) if "count" in row}),
    })


if __name__ == "__main__":
    main()

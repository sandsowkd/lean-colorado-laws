#!/usr/bin/env python3
"""Catalog the published state session-law index, agencies, and Boulder ordinances."""
import argparse
import json
from pathlib import Path
from urllib.parse import urlencode, urljoin

from lxml import html

ROOT = Path(__file__).resolve().parents[1]
STATE = "https://leg.colorado.gov"
SOS = "https://www.sos.state.co.us"
BOULDER = "https://bouldercounty.gov/"


def content(element):
    return " ".join(element.text_content().split())


def read(path):
    return html.parse(str(path))


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("sources", type=Path)
    args = p.parse_args()
    directory = args.sources
    chapters = {}
    for path in [directory / "session.html", *sorted(directory.glob("session-*.html"))]:
        for row in read(path).xpath('//tr[td[@data-label="Chapter #"]]'):
            column = {cell.get("data-label"): cell for cell in row.xpath("./td")}
            chapter = content(column["Chapter #"])
            if not chapter.isdecimal():
                continue
            measure = column["Measure"].find(".//a")
            name = " ".join(measure.xpath("string(./br/following-sibling::text()[1])").split())
            bill = (measure.text or "").strip()
            chapters[int(chapter)] = {
                "citation": f"Ch. {chapter} · {bill}", "heading": name or content(measure),
                "date": content(column["Effective Date"]), "url": urljoin(STATE, column["Chapter Text"].find(".//a").get("href")),
            }
    if len(chapters) != 437:
        raise ValueError(f"Expected 437 session-law chapters in this snapshot, found {len(chapters)}")
    agency_links = read(directory / "ccr-dept.html").xpath('//a[contains(@href,"NumericalCCRDocList.do")]')
    agencies = []
    for link in agency_links:
        path, query = link.get("href").split("?", 1)
        params = dict(part.split("=", 1) for part in query.split("&") if "=" in part)
        agencies.append({
            "citation": params.get("agencyName", "").split(" ", 1)[0], "heading": content(link),
            "url": urljoin(SOS, path) + "?" + urlencode(params), "department": params.get("deptName", ""),
        })
    ordinances = []
    chosen = read(directory / "boulder.html").xpath('//tr[td[1]//a[contains(@href,".pdf")]]')
    for row in chosen:
        cells = row.xpath('./td')
        if len(cells) < 2:
            continue
        links = [link for link in cells[0].xpath('.//a[contains(@href,".pdf")]')
            if "Text Version" not in content(link)]
        for link in links:
            ordinances.append({"citation": "Boulder County ordinance index", "heading": content(link),
                "description": content(cells[1]), "url": urljoin(BOULDER, link.get("href"))})
    catalogs = {"session": [chapters[key] for key in sorted(chapters)],
        "agencies": agencies, "boulder": ordinances}
    (ROOT / "web/data/catalog.json").write_text(json.dumps(catalogs, ensure_ascii=False, separators=(",", ":")) + "\n")
    print({key: len(value) for key, value in catalogs.items()})


if __name__ == "__main__":
    main()

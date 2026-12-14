#!/usr/bin/env python3
"""Import the documents linked by the Southern Ute Indian Tribe's official code."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import subprocess
from urllib.parse import urljoin

from lxml import html

from import_crs import ROOT, write_json
from import_local import county_document, download, lean_module

BASE = "https://www.southernute-nsn.gov"
CODE = BASE + "/government/tribal-code/"
CONSTITUTION = BASE + "/government/constitution/"


def label(element):
    return " ".join(element.text_content().split())


def list_code(work):
    page = html.parse(str(download(CODE, work / "code.html")))
    records = {}
    for node in page.xpath('//a[contains(translate(@href,"PDF","pdf"),".pdf")]'):
        uri = urljoin(CODE, node.get("href"))
        title = label(node)
        if not uri.startswith(BASE + "/wp-content/uploads/") or not re.match(
            r"^(Title |\d+[a-z]\s|Reservation Air Code|Blood Quantum|Enrollment Ordinance|Ordinance |Removal Procedures|Sales Tax|Severance Ordinance)", title, re.I
        ):
            continue
        status = "historical" if "expired" in title.lower() else "future" if "January 1, 2027" in title else "published"
        records[uri] = {
            "citation": "Southern Ute Tribal Code", "heading": title, "url": uri, "status": status,
        }
    if len(records) < 30:
        raise ValueError("Southern Ute code index does not contain the expected title links")
    return list(records.values())


def constitution(work):
    page = html.parse(str(download(CONSTITUTION, work / "constitution.html")))
    main = page.xpath('//*[@id="main" or self::main]')
    if not main:
        raise ValueError("No constitution content region found")
    block = main[-1]
    lines = [label(node) for node in block.xpath(".//h2 | .//h3 | .//h4 | .//p | .//li")
             if not node.xpath(".//p | .//li")]
    body = "\n".join(line for line in lines if line)
    if not re.search(r"Article I[.\s–—:-]", body, re.I) or len(body) < 4000:
        raise ValueError("Constitution article text was not found")
    return {
        "citation": "Southern Ute Constitution", "heading": "Constitution of the Southern Ute Indian Tribe",
        "url": CONSTITUTION, "text": body, "status": "published", "method": "Publisher HTML",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path)
    parser.add_argument("--jobs", type=int, default=5)
    args = parser.parse_args()
    args.work.mkdir(parents=True, exist_ok=True)
    published = list_code(args.work)

    def import_document(item):
        try:
            return county_document(item, args.work)
        except (OSError, ValueError, subprocess.SubprocessError):
            return {**item, "issue": "Document text unavailable"}

    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        results = list(pool.map(import_document, published))
    try:
        results.insert(0, constitution(args.work))
    except (OSError, ValueError, subprocess.SubprocessError):
        results.insert(0, {"citation": "Southern Ute Constitution", "heading": "Constitution of the Southern Ute Indian Tribe",
            "url": CONSTITUTION, "issue": "Document text unavailable"})
    lean_module(ROOT / "ColoradoLaw/Published/SouthernUte.lean", "SouthernUte",
                [row for row in results if row.get("text")], CODE)
    write_json(ROOT / "web/data/southern-ute.json", {"source": CODE, "records": results})
    print(f'{sum(bool(row.get("text")) for row in results)} Southern Ute documents imported from {len(results)} index entries.')


if __name__ == "__main__":
    main()

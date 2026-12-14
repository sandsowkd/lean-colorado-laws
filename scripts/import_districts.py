#!/usr/bin/env python3
"""Transcribe selected published district and public utility rule collections."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import hashlib
import subprocess
from urllib.parse import urljoin

from lxml import html

from import_ccr import clean, read_pdf
from import_crs import ROOT, write_json
from import_ecode import text_lines
from import_local import download, lean_module, ocr_pdf

RTD = "https://www.rtd-denver.com/transit-police/code-of-conduct"
POUDRE = "https://poudrelibraries.org/policy/"
WATER = "https://www.denverwater.org/about-us/how-we-operate/operating-rules"


def open_page(url, work):
    key = hashlib.sha256(url.encode()).hexdigest()[:16]
    return html.parse(str(download(url, work / f"{key}.html")))


def transcribe(record, work):
    url = record["url"]
    try:
        if url.lower().endswith(".pdf"):
            key = hashlib.sha256(url.encode()).hexdigest()[:16]
            pdf = download(url, work / f"{key}.pdf")
            text = read_pdf(pdf)
            method = "Publisher PDF"
            if len(text.split()) < 30:
                text = ocr_pdf(pdf, work)
                method = "OCR transcript"
        else:
            page = open_page(url, work)
            mains = page.xpath('//main') or page.xpath('//article')
            if not mains:
                raise ValueError("No published document main content")
            text = text_lines(mains[0])
            method = "Publisher HTML"
        if len(text.split()) < 30:
            raise ValueError("No substantial policy text")
        return {**record, "text": text, "method": method}
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        return {**record, "issue": f"Text unavailable ({type(error).__name__})"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path)
    args = parser.parse_args()
    args.work.mkdir(parents=True, exist_ok=True)
    library = open_page(POUDRE, args.work)
    utility = open_page(WATER, args.work)
    anchors = library.xpath('//main//a[contains(@href,"/policy-manual/") or contains(@href,"Behavior-Rules") or contains(@href,"Free-Speech-Zone")]')
    library_docs = {a.get("href"): clean(a) for a in anchors if clean(a)}
    groups = [
        {"id": "special-64116", "name": "Regional Transportation District", "url": RTD,
         "documents": {RTD: "Code of Conduct",
                       "https://www.rtd-denver.com/open-records/reports-and-policies/use-of-rtd-facilities-policy":
                           "Use of RTD Facilities Policy"}},
        {"id": "special-65663", "name": "Poudre River Public Library District", "url": POUDRE,
         "documents": library_docs},
        {"id": "08031", "name": "Denver Water", "url": WATER,
         "documents": {urljoin(WATER, href): "Operating Rules" for href in utility.xpath('//article//a[contains(@href,"operating-rules.pdf")]/@href')}},
    ]
    records = []
    with ThreadPoolExecutor(max_workers=4) as pool:
        for group in groups:
            items = [{"citation": group["name"], "heading": title, "url": url, "jurisdiction": group["id"]}
                     for url, title in group["documents"].items()]
            records.extend(pool.map(lambda row: transcribe(row, args.work), items))
    compiled = [row for row in records if row.get("text")]
    lean_module(ROOT / "ColoradoLaw/Published/DistrictRules.lean", "DistrictRules", compiled,
                "RTD, Poudre Libraries, and Denver Water publisher sites")
    write_json(ROOT / "web/data/district-rules.json", {
        "groups": [{key: value for key, value in group.items() if key != "documents"} for group in groups],
        "records": records,
    })
    print(f"{len(compiled)} district and utility documents imported; {len(records) - len(compiled)} pending.")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Transcribe published adopted court orders and recent Colorado Register filings."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
import hashlib
import json
from pathlib import Path
import re
import subprocess
from urllib.parse import urlencode, urljoin, urlsplit
from zipfile import BadZipFile, ZipFile

from lxml import etree, html

from import_ccr import BASE, clean, read_pdf
from import_crs import ROOT, write_json
from import_local import download, lean_module, ocr_pdf

JUDICIAL = "https://www.coloradojudicial.gov/supreme-court/adopted-proposed-rule-changes?status_rule_change=adopted"
REGISTER = BASE + "/CCR/RegisterHome.do"
WORD = {"w": "http://schemas.openxmlformats.org/wordprocessingml/2006/main"}


def court_page(index, work):
    url = f"{JUDICIAL}&page={index}"
    page = html.parse(str(download(url, work / f"court-{index}.html")))
    return page


def court_rows(page):
    rows = []
    for article in page.xpath('//article[contains(@class,"node--type-rule-change")]'):
        citation = " ".join(article.xpath("string(.//summary)").split())
        description = " ".join(article.xpath('string(.//div[contains(@class,"field--name-field-text")])').split())
        for href in article.xpath('.//div[contains(@class,"field--name-field-media")]//a/@href'):
            if not href.lower().endswith(".pdf"):
                continue
            rows.append({"citation": citation, "heading": citation, "description": description,
                         "status": "Adopted order", "url": urljoin(JUDICIAL, href)})
    return rows


def register_rows(work):
    issues = [(11, 10, 21), (11, 25, 22), (12, 10, 23)]
    for month, day, number in issues:
        query = urlencode({"publicationDay": f"{month:02}/{day:02}/2026", "Volume": 49,
                           "yearPublishNumber": number, "Month": month, "Year": 2026})
        location = BASE + "/CCR/RegisterContents.do?" + query
        table = html.parse(str(download(location, work / f"register-{number}.html")))
        for link in table.xpath('//a[contains(@href,"AdoptedRules")]'):
            href = link.get("href")
            if "/AGORequest" not in href:
                continue
            row = link.xpath("ancestor::tr[1]/td")
            emergency = "Emergency" in href
            if len(row) not in (5, 7):
                continue
            title = re.sub(r"\s*\((DOCX?|PDF)\)$", "", clean(link), flags=re.I)
            date = clean(row[5] if emergency and len(row) > 5 else row[-1])
            expires = clean(row[-1]) if emergency else None
            if date:
                try:
                    if datetime.strptime(date, "%m/%d/%Y").date().isoformat() <= "2026-11-12":
                        continue
                except ValueError:
                    pass
            yield {"citation": f"49 CR {number}", "heading": title, "url": urljoin(location, href),
                   "date": date, "status": "Adopted emergency rule" if emergency else "Adopted permanent rule",
                   "department": clean(row[0]), "agency": clean(row[1]), "expires": expires}


def transcribe(record, work, ocr=False):
    url = record["url"].replace(" ", "%20")
    suffix = Path(urlsplit(url).path).suffix.lower()
    key = hashlib.sha256(url.encode()).hexdigest()[:20]
    try:
        file = download(url, work / f"document-{key}{suffix}")
        method = "Publisher DOCX" if suffix == ".docx" else "Publisher PDF"
        if suffix == ".docx":
            with ZipFile(file) as package:
                xml = etree.fromstring(package.read("word/document.xml"))
            text = "\n".join("".join(p.xpath(".//w:t/text()", namespaces=WORD))
                             for p in xml.xpath(".//w:p", namespaces=WORD))
        elif suffix == ".pdf":
            text = read_pdf(file)
            if ocr and len(text.split()) < 15:
                text = ocr_pdf(file, work)
                method = "OCR transcript"
        else:
            raise ValueError("Unsupported publisher attachment format")
        if len(text.split()) < 15:
            raise ValueError("No substantial text layer")
        with file.open("rb") as handle:
            digest = hashlib.file_digest(handle, "sha256").hexdigest()
        return {**{key: value for key, value in record.items() if key != "issue"},
                "url": url, "text": text, "method": method, "sha256": digest}
    except (OSError, ValueError, BadZipFile, etree.XMLSyntaxError, subprocess.SubprocessError) as error:
        return {**record, "issue": f"Text unavailable ({type(error).__name__})"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path)
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--retry-pending", action="store_true")
    args = parser.parse_args()
    args.work.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        if args.retry_pending:
            def existing(name):
                return json.loads((ROOT / f"web/data/{name}.json").read_text())["records"]
            court, register = existing("court-orders"), existing("register")
        else:
            first = court_page(0, args.work)
            last = first.xpath('//a[@title="Go to last page"]/@href')
            pages = int(re.search(r"page=(\d+)", last[0])[1]) if last else 0

            def get_page(number):
                try:
                    return court_rows(court_page(number, args.work))
                except (ValueError, OSError, subprocess.SubprocessError):
                    return [{"citation": "Adopted court orders", "heading": f"Index page {number+1}",
                             "url": f"{JUDICIAL}&page={number}", "issue": "Publisher directory unavailable"}]

            court = court_rows(first)
            for extra in pool.map(get_page, range(1, pages + 1)):
                court.extend(extra)
            court = list({row["url"]: row for row in court}.values())
            register = list(register_rows(args.work))
        groups = [
            ("court-orders", "CourtOrders", JUDICIAL, court),
            ("register", "RegisterRules", REGISTER, register),
        ]
        for file, prefix, source, index in groups:
            print(f"{prefix}: {len(index)} publisher entries.", flush=True)
            records = list(pool.map(lambda row: row if row.get("text") or row.get("issue") == "Publisher directory unavailable"
                                    else transcribe(row, args.work, args.retry_pending), index))
            usable = [row for row in records if row.get("text")]
            for start in range(0, len(usable), 40):
                module = f"{prefix}{start // 40 + 1:02}"
                lean_module(ROOT / f"ColoradoLaw/Published/{module}.lean", module, usable[start:start + 40], source)
            write_json(ROOT / f"web/data/{file}.json", {"source": source, "records": records})
            print(f"{prefix}: {len(usable)} texts; {len(records) - len(usable)} pending.", flush=True)


if __name__ == "__main__":
    main()

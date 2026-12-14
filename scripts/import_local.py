#!/usr/bin/env python3
"""Transcribe Boulder County's ordinance index and the published BVSD policy collection."""
import argparse
import concurrent.futures
import hashlib
import json
import os
import re
import string
import subprocess
import tempfile
from pathlib import Path
from urllib.parse import urljoin

from lxml import html

from import_crs import ROOT, lean_string, write_json

BVSD = "https://www.bvsd.org/about/board-of-education/policies"
COUNTY = "https://bouldercounty.gov/government/ordinances/"


def download(url, path):
    if not path.exists():
        staged = path.with_suffix(".partial")
        subprocess.run(["curl", "-fLsS", "--retry", "1", "--max-time", "35", url, "-o", str(staged)], check=True)
        staged.replace(path)
    return path


def ocr_pdf(pdf, work, scale=1500):
    with tempfile.TemporaryDirectory(dir=work) as temporary:
        base = Path(temporary) / "page"
        subprocess.run(["pdftoppm", "-jpeg", "-scale-to", str(scale), str(pdf), str(base)],
                       check=True, timeout=240)
        return "\n".join(subprocess.check_output(["tesseract", str(page), "stdout"],
            text=True, stderr=subprocess.DEVNULL, timeout=60,
            env={**os.environ, "OMP_THREAD_LIMIT": "1"})
            for page in sorted(base.parent.glob("page-*.jpg")))


def county_document(item, work):
    identifier = hashlib.sha256(item["url"].encode()).hexdigest()[:12]
    pdf = download(item["url"], work / f"ordinance-{identifier}.pdf")
    body = subprocess.check_output(["pdftotext", "-layout", str(pdf), "-"], text=True)
    method = "PDF text"
    if len(body.split()) < 40:
        body = ocr_pdf(pdf, work, scale=1900)
        method = "OCR transcript"
    if len(body.split()) < 40:
        raise ValueError("Insufficient ordinance text")
    return {**item, "text": body.strip(), "method": method}


def policy_document(code, label, url, work):
    doc = html.parse(str(download(url, work / f"policy-{code}.html")))
    candidates = doc.xpath('//article//*[contains(concat(" ",normalize-space(@class)," ")," fsBody ")]')
    if not candidates:
        candidates = doc.xpath('//article[contains(@class,"fsPost")]')
    for element in candidates:
        paragraphs = [" ".join(p.text_content().split()) for p in element.xpath(".//p | .//li | .//h2 | .//h3")]
        body = "\n".join(filter(None, paragraphs))
        if len(body.split()) > 10:
            return {"citation": f"BVSD Policy {code}", "heading": label or code, "url": url, "text": body, "method": "Publisher HTML"}
    raise ValueError("Policy body could not be located")


def lean_module(path, module, records, source):
    with path.open("w") as output:
        output.write(f"-- Transcribed records from {source}\nimport ColoradoLaw.Corpus\n\n"
            f"namespace ColoradoLaw.Published.{module}\n\n")
        for first in range(0, len(records), 24):
            output.write(f"def documents{first // 24} : Array SourceRecord := #[\n")
            chunk = records[first:first + 24]
            for index, row in enumerate(chunk):
                fields = (lean_string(row[key]) for key in ("citation", "heading", "text"))
                output.write("  ⟨" + ", ".join(fields) + "⟩" + (",\n" if index + 1 < len(chunk) else "\n"))
            output.write("]\n\n")
        output.write(f"end ColoradoLaw.Published.{module}\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path)
    parser.add_argument("--jobs", type=int, default=5)
    args = parser.parse_args()
    args.work.mkdir(parents=True, exist_ok=True)
    catalog = json.loads((ROOT / "web/data/catalog.json").read_text())
    policies = {}
    for letter in string.ascii_lowercase[:12]:
        url = f"{BVSD}/policybycategory/~board/{letter}-policies"
        try:
            page = html.parse(str(download(url, args.work / f"category-{letter}.html")))
        except subprocess.SubprocessError:
            continue
        for link in page.xpath('//article//a[contains(@href,"/post/")]'):
            href = link.get("href")
            if not href or not re.search(r"/post/[^/]+$", href):
                continue
            article = link.xpath("ancestor::article[1]")[0]
            code = " ".join(link.text_content().split())
            label = " ".join(article.xpath('string(.//*[contains(@class,"fsSummary")])').split())
            if re.fullmatch(r"[A-Z0-9-]+", code):
                policies[code] = (label, urljoin(BVSD, href))
    groups = {"boulder": [], "bvsd": []}
    pending = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        jobs = {pool.submit(county_document, row, args.work): ("boulder", row["url"])
            for row in catalog["boulder"]}
        jobs.update({pool.submit(policy_document, code, label, url, args.work): ("bvsd", url)
            for code, (label, url) in policies.items()})
        for job in concurrent.futures.as_completed(jobs):
            group, url = jobs[job]
            try:
                groups[group].append(job.result())
            except (OSError, ValueError, subprocess.SubprocessError):
                pending.append({"group": group, "url": url})
    for key, records in groups.items():
        records.sort(key=lambda row: (row["citation"], row["heading"]))
        module, source = ("BoulderCounty", COUNTY) if key == "boulder" else ("BoulderValley", BVSD)
        lean_module(ROOT / f"ColoradoLaw/Published/{module}.lean", module, records, source)
    write_json(ROOT / "web/data/local-text.json", {"groups": groups, "pending": pending,
        "indexed": {"boulder": len(catalog["boulder"]), "bvsd": len(policies)}})
    print({key: len(records) for key, records in groups.items()}, f"{len(pending)} pending")


if __name__ == "__main__":
    main()

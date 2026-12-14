#!/usr/bin/env python3
"""Import the current documents in the Secretary of State's CCR directory."""
import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime
import hashlib
import json
from pathlib import Path
import re
import subprocess
from urllib.parse import parse_qs, urlencode, urljoin, urlsplit

from lxml import html

from import_crs import ROOT, write_json
from import_local import download, lean_module

BASE = "https://www.sos.state.co.us"
DIRECTORY = BASE + "/CCR/NumericalDeptList.do"
OUTPUT = ROOT / "web/data/ccr"
PUBLISHED = ROOT / "ColoradoLaw/Published"
VERSION = re.compile(r"OpenRuleWindow\(\s*'(\d+)'\s*,\s*'([^']*)'")
REPEAL = re.compile(r"\[\s*(?:entire\s+)?(?:rule\s+)?repealed\b", re.I)


def clean(element):
    return " ".join(element.text_content().split())


def fetch_page(url, cache_path):
    return html.parse(str(download(url, cache_path)))


def agency_rules(agency, work):
    agency_id = parse_qs(urlsplit(agency["url"]).query)["agencyID"][0]
    try:
        page = fetch_page(agency["url"], work / f"agency-{agency_id}.html")
        if not page.xpath('//a[contains(@href,"NumericalDeptList.do")]'):
            raise ValueError("Publisher directory navigation missing")
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        return {**agency, "pending": type(error).__name__}, []
    rows = []
    for link in page.xpath('//a[contains(@href,"DisplayRule.do") and contains(@href,"ruleId=")]'):
        url = urljoin(BASE, link.get("href").replace(" ", "%20"))
        identifier = parse_qs(urlsplit(url).query)["ruleId"][0]
        row = link.xpath("ancestor::tr[1]/td")
        if len(row) < 2:
            continue
        title = clean(row[1])
        rows.append({
            "id": identifier, "citation": clean(link), "heading": title,
            "url": BASE + "/CCR/DisplayRule.do?" + urlencode({"action": "ruleinfo", "ruleId": identifier}),
            "agency": agency["heading"], "department": agency["department"],
            "status": "repealed" if REPEAL.search(title) else "pending",
        })
    return {**agency, "count": len(rows)}, rows


def current_version(item, work):
    if item["status"] == "repealed":
        return item
    try:
        page = fetch_page(item["url"], work / f'rule-{item["id"]}.html')
        current = page.xpath(
            "//b[normalize-space()='Current version']/following::table[contains(@class,'noStripes')][1]"
        )
        if not current:
            raise ValueError("No current version table in publisher response")
        links = current[0].xpath(".//a[contains(@onclick,'OpenRuleWindow(')]")
        if not links:
            if "repeal" in clean(current[0]).lower():
                return {**item, "status": "repealed"}
            raise ValueError("No PDF link in current version table")
        version, file_name = VERSION.search(links[0].get("onclick")).groups()
        effective = clean(links[0]).split(" (PDF)")[0]
        filing = clean(links[0].xpath("ancestor::tr[1]/td[2]")[0])
        if "repeal" in filing.casefold():
            return {**item, "status": "repealed", "date": effective}
        pdf = BASE + "/CCR/GenerateRulePdf.do?" + urlencode({"ruleVersionId": version, "fileName": file_name})
        return {**item, "status": "identified", "date": effective, "version": version, "pdf": pdf}
    except (OSError, ValueError, AttributeError, subprocess.SubprocessError) as error:
        return {**item, "issue": f"Current version unavailable ({type(error).__name__})"}


def read_pdf(pdf):
    if not pdf.open("rb").read(5) == b"%PDF-":
        raise ValueError("Response is not a PDF")
    mode = "-raw" if pdf.stat().st_size > 4_000_000 else "-layout"
    return subprocess.run(["pdftotext", mode, str(pdf), "-"], text=True, capture_output=True,
                          check=True, timeout=240).stdout.replace("\f", "\n").strip()


def transcribe(item, work, output):
    if item["status"] != "identified":
        return item
    try:
        pdf = download(item["pdf"], work / f'pdf-{item["version"]}.pdf')
        body = read_pdf(pdf)
        if len(body.split()) < 25:
            raise ValueError("No substantial PDF text")
        with pdf.open("rb") as handle:
            digest = hashlib.file_digest(handle, "sha256").hexdigest()
        dest = output / "rule"
        dest.mkdir(exist_ok=True)
        write_json(dest / f'{item["id"]}.json', {"text": body})
        return {**{key: value for key, value in item.items() if key != "issue"},
                "status": "imported", "sha256": digest, "characters": len(body)}
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        return {**item, "status": "pending", "issue": f"PDF text unavailable ({type(error).__name__})"}


def write_modules(rules):
    volume = []
    chars = 0
    volumes = []

    def write():
        module = f"CCR{len(volumes) + 1:02}"
        lean_module(PUBLISHED / f"{module}.lean", module, volume, DIRECTORY)
        volumes.append(module)

    for rule in rules:
        if rule["status"] != "imported":
            continue
        body = json.loads((OUTPUT / "rule" / f'{rule["id"]}.json').read_text())["text"]
        for start in range(0, len(body), 50000):
            part = body[start:start + 50000]
            label = rule["citation"] if len(body) <= 50000 else f'{rule["citation"]} · text part {start // 50000 + 1}'
            if chars and chars + len(part) > 1_250_000:
                write()
                volume, chars = [], 0
            volume.append({"citation": label, "heading": rule["heading"], "text": part})
            chars += len(part)
    if volume:
        write()
    return volumes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path)
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--retry-pending", action="store_true")
    args = parser.parse_args()
    args.work.mkdir(parents=True, exist_ok=True)
    OUTPUT.mkdir(exist_ok=True)
    index_file = OUTPUT / "index.json"
    published_through = None
    try:
        welcome = fetch_page(BASE + "/CCR/Welcome.do", args.work / "welcome.html")
        match = re.search(r"effective on or before\s+(\d{2}/\d{2}/\d{4})", clean(welcome.getroot()))
        if match:
            published_through = datetime.strptime(match[1], "%m/%d/%Y").date().isoformat()
    except (OSError, ValueError, subprocess.SubprocessError):
        pass
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        if args.retry_pending:
            previous = json.loads(index_file.read_text())
            published_through = previous.get("effectiveThrough") or published_through
            sources = previous["agencies"]
            rules = [({**row, "status": "identified"} if row["status"] == "pending" and row.get("pdf")
                      else row) for row in previous["rules"]]
        else:
            agencies = list({row["url"]: row for row in
                json.loads((ROOT / "web/data/catalog.json").read_text())["agencies"]}.values())
            pairs = list(pool.map(lambda item: agency_rules(item, args.work), agencies))
            sources = [item for item, _ in pairs]
            rules_by_id = {row["id"]: row for _, rows in pairs for row in rows}
            print(f"CCR inventory: {len(rules_by_id)} entries from {sum('count' in item for item in sources)} directories.",
                  flush=True)
            rules = list(pool.map(lambda row: current_version(row, args.work), rules_by_id.values()))
            print("CCR version lookup:", dict(Counter(row["status"] for row in rules)), flush=True)
        rules = list(pool.map(lambda row: transcribe(row, args.work, OUTPUT), rules))
    rules.sort(key=lambda row: (row["department"], row["agency"], row["citation"], row["id"]))
    volumes = write_modules(rules)
    counts = Counter(row["status"] for row in rules)
    write_json(index_file, {
        "source": DIRECTORY, "agencies": sources, "rules": rules,
        "counts": dict(counts), "modules": volumes, "retrieved": date.today().isoformat(),
        "effectiveThrough": published_through,
    })
    print(f"CCR results: {dict(counts)} across {len(volumes)} Lean modules.")


if __name__ == "__main__":
    main()

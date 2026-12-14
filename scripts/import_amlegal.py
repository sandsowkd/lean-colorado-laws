#!/usr/bin/env python3
"""Import Colorado codes through American Legal Publishing's public reader."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import subprocess
from urllib.parse import quote, urlsplit

from lxml import etree, html

from import_crs import ROOT, write_json
from import_ecode import directory, text_lines
from import_local import download, lean_module

BASE = "https://codelibrary.amlegal.com"
OUTPUT = ROOT / "web/data/amlegal"


def api(path, work):
    key = hashlib.sha256(path.encode()).hexdigest()[:20]
    return json.loads(download(f"{BASE}/api/{path}/", work / f"{key}.json").read_text())


def version(source, work):
    client = urlsplit(source["url"]).path.split("/")[2]
    try:
        data = api(f"client-version/{client}/latest", work)
        return {**source, "client": client, "data": data}
    except (OSError, ValueError, subprocess.SubprocessError):
        return {**source, "client": client, "issue": "Publisher version unavailable"}


def document_roots(root, work):
    query, node = root
    origin = node.get("orig_doc_id") or node["doc_id"]
    roots = [] if origin.isdigit() and node.get("has_children") else [(query, origin)]
    if node.get("has_children"):
        data = api(f"section-toc/{node['id']}", work)
        for child in data.get("children", ()):
            if child.get("orig_doc_id") != origin:
                roots.extend(document_roots((query, child), work))
    return roots


def chapter(root, work):
    query, raw_doc = root
    doc = quote(raw_doc, safe="")
    try:
        info = api(f"sec-info/{query}/{doc}", work)
        return query, doc, info["orig_doc_toc_ct"] or 1, None
    except (KeyError, ValueError, OSError, subprocess.SubprocessError):
        return query, doc, 0, "Publisher chapter inventory unavailable"


def section(task, work):
    query, root, index, date = task
    url = f"{BASE}/codes/{query}/{root}"
    try:
        data = api(f"render-section/{query}/{root}/{index}", work)
        if int(data["orig_doc_idx"]) != index or not data.get("doc_id"):
            raise ValueError("Publisher returned a different section index")
        if not data["html"].strip():
            return None, None
        content = html.fromstring(data["html"])
        blocks = content.xpath('.//div[contains(concat(" ",translate(@classname,"ABCDEFGHIJKLMNOPQRSTUVWXYZ","abcdefghijklmnopqrstuvwxyz")," ")," level-section ")]')
        body = text_lines(content)
        if not blocks and len(body) < 125:
            return None, None  # Structural heading or title page.
        if not body:
            raise ValueError("No document body")
        citation = data.get("title", "")
        numeric = re.match(r"^((?:§\s*)?[\w.]+(?:-[\w.]+)*)(?=:\s|\s+[—–])", citation)
        return {
            "id": f"{query.rsplit('/', 1)[-1]}:{data['doc_id']}", "citation": numeric[1] if numeric else citation,
            "heading": citation, "url": f"{BASE}/codes/{query}/{quote(data['doc_id'], safe='')}",
            "text": body, "date": date, "method": "Publisher HTML",
        }, None
    except (KeyError, ValueError, OSError, etree.ParserError, subprocess.SubprocessError):
        return None, {"url": url, "position": index, "issue": "Publisher section unavailable"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path)
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--only", nargs="+", metavar="PUBLISHER_SLUG")
    args = parser.parse_args()
    args.work.mkdir(parents=True, exist_ok=True)
    OUTPUT.mkdir(exist_ok=True)
    sources = [item for item in directory(args.work) if urlsplit(item["url"]).hostname == "codelibrary.amlegal.com"]
    if args.only:
        sources = [row for row in sources if urlsplit(row["url"]).path.split("/")[2] in args.only]
    indexes = []
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        clients = sorted(pool.map(lambda item: version(item, args.work), sources), key=lambda row: row["name"])
        for item in clients:
            key = item["client"]
            publisher = item.get("data", {})
            currency = publisher.get("currency_info", "")
            toc = publisher.get("toc", ())
            roots = [(f"{key}/latest/{code['slug']}", node) for code in toc if not code.get("is_pdf")
                     for node in code["sections"]]
            jobs, pending = [], []
            if "issue" in item:
                pending.append({"url": item["url"], "issue": item["issue"]})
            for code in toc:
                if code.get("is_pdf"):
                    pending.append({"url": item["url"], "issue": "PDF collection listed by publisher"})
            def expand(root):
                try:
                    return document_roots(root, args.work), None
                except (KeyError, ValueError, OSError, subprocess.SubprocessError):
                    return [], {"url": item["url"], "issue": "Publisher title inventory unavailable",
                                "heading": root[1].get("title", "")}

            chapters = {}
            for group, issue in pool.map(expand, roots):
                chapters.update(dict.fromkeys(group))
                if issue:
                    pending.append(issue)
            for query, doc, count, issue in pool.map(lambda root: chapter(root, args.work), chapters):
                if issue:
                    pending.append({"url": f"{BASE}/codes/{query}/{doc}", "issue": issue})
                jobs.extend((query, doc, index, currency) for index in range(count))
            print(f"{item['name']}: {len(jobs)} document positions.", flush=True)
            found = {}
            for row, issue in pool.map(lambda task: section(task, args.work), jobs):
                if row:
                    found[row["id"]] = row
                if issue:
                    pending.append(issue)
            records = list(found.values())
            module = "AmericanLegal" + re.sub(r"\W", "", key)
            if records:
                lean_module(ROOT / f"ColoradoLaw/Published/{module}.lean", module, records, item["url"])
            entry = {"id": key, "name": item["name"], "url": item["url"], "records": len(records),
                     "pending": len(pending), "positions": len(jobs), "date": currency,
                     "module": module if records else None}
            write_json(OUTPUT / f"{key}.json", {"records": records, "pending": pending, "collection": entry})
            indexes.append(entry)
            merged = {}
            if args.only and (OUTPUT / "index.json").exists():
                merged = {row["id"]: row for row in json.loads((OUTPUT / "index.json").read_text())["collections"]}
            merged.update((row["id"], row) for row in indexes)
            write_json(OUTPUT / "index.json", {"collections": sorted(merged.values(), key=lambda row: row["name"])})
            print(f"{item['name']}: {len(records)} imported, {len(pending)} pending.", flush=True)


if __name__ == "__main__":
    main()

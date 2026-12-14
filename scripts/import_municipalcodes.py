#!/usr/bin/env python3
"""Transcribe the local publications linked by municipal.codes and town.codes."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import subprocess
from urllib.parse import urldefrag, urljoin, urlsplit

from lxml import etree, html

from import_crs import ROOT, write_json
from import_ecode import directory, text_lines
from import_local import download, lean_module

OUTPUT = ROOT / "web/data/municipalcodes"
PUBLISHER = re.compile(r"\.(?:municipal|town)\.codes$")


def source_slug(url):
    return urlsplit(url).hostname.split(".")[0]


def read_page(url, work, cached_only):
    key = hashlib.sha256(url.encode()).hexdigest()[:20]
    target = work / f"{key}.html"
    if cached_only and not target.exists():
        raise FileNotFoundError("Page was not cached")
    return html.parse(str(download(url, target)))


def local_links(page, url, root):
    if url == root:
        paths = page.xpath('//a[contains(@class,"homepage-product-header") or '
                           'contains(@class,"homepage-shortcuts-primary") or '
                           'contains(@class,"homepage-shortcuts-secondary")]/@href')
    else:
        paths = page.xpath('//main//li[contains(@class,"tocItem")]/a/@href')
    return {
        urldefrag(urljoin(url, href))[0]
        for href in paths
        if urlsplit(urljoin(url, href)).hostname == urlsplit(root).hostname
        and not urlsplit(href).query
    }


def fetch(url, root, work, cached_only):
    try:
        page = read_page(url, work, cached_only)
        links = local_links(page, url, root)
        rows = []
        for article in page.xpath('//main//article[@data-short-cite]'):
            heading = " ".join(article.xpath("string(./header)").split())
            citation = article.get("data-short-cite")
            identifier = article.get("id")
            if not citation or not identifier:
                continue
            for control in article.xpath("./header | ./footer | ./div[contains(@class,'selection')]"):
                control.drop_tree()
            body = text_lines(article)
            if body:
                rows.append({"id": f'{urlsplit(url).path.split("/")[1]}:{identifier}', "citation": citation,
                             "heading": heading or citation, "url": f"{url}#{identifier}",
                             "text": body, "method": "Publisher HTML"})
        if not links and not rows and not page.xpath("//main//article"):
            raise ValueError("No publisher code content found")
        return rows, links, None
    except (OSError, ValueError, etree.ParserError, subprocess.SubprocessError) as error:
        return [], set(), {"url": url, "issue": type(error).__name__}


def resume_collection(info, saved, work):
    """Merge only newly cached pages. The prior snapshot supplies the frontier."""
    root = info["url"]
    rows = {row["id"]:row for row in saved["records"]}
    if len(rows) != info["records"] or len(saved["pending"]) != info["pending"]:
        raise ValueError(f"Inconsistent snapshot for {root}")
    visited = set(saved.get("visited", [root]))
    visited.update(urldefrag(r["url"])[0] for r in saved["records"])
    missing = {r["url"]:r for r in saved["pending"]}
    frontier = list(missing)
    if len(missing) != len(frontier) or any(not url.startswith(root) for url in frontier):
        raise ValueError(f"Unexpected URL for {root}")
    visited.difference_update(missing)
    known = visited | set(frontier)
    for url in frontier:
        cache = work / (hashlib.sha256(url.encode()).hexdigest()[:20] + ".html")
        if not cache.exists():
            continue
        fresh, children, issue = fetch(url, root, work, True)
        if issue:
            missing[url] = issue
            continue
        # Do not silently replace older texts when two pages use the same
        # identifier. Keep the unresolved link and the prior transcription.
        if any(r["id"] in rows and (rows[r["id"]]["text"], rows[r["id"]]["citation"]) !=
               (r["text"], r["citation"]) for r in fresh):
            missing[url] = {"url":url, "issue":"Different text for an existing identifier"}
            continue
        if not fresh and not children:
            missing[url] = {"url":url, "issue":"No extractable provision or links"}
            continue
        for r in fresh:
            rows.setdefault(r["id"],r)
        visited.add(url)
        missing.pop(url)
        for child in sorted(children - known):
            if not child.startswith(root):
                continue
            known.add(child)
            missing[child] = {"url":child, "issue":"FileNotFoundError"}
            frontier.append(child)
    return {**info,"records":rows,"pending":list(missing.values()),"seen":known}


def publish(collections):
    indexes = []
    for key, item in sorted(collections.items()):
        records = list(item["records"].values())
        module = f"MunicipalCodes{key}"
        if records:
            lean_module(ROOT / f"ColoradoLaw/Published/{module}.lean", module, records, item["url"])
        visited = sorted(item["seen"] - {entry["url"] for entry in item["pending"]})
        write_json(OUTPUT / f"{key}.json", {"records": records, "pending": item["pending"], "visited": visited})
        indexes.append({"id": key, "name": item["name"], "url": item["url"], "records": len(records),
                        "pending": len(item["pending"]), "pages": len(item["seen"]),
                        "module": module if records else None})
    write_json(OUTPUT / "index.json", {"source": "https://municipal.codes/", "collections": indexes})
    print(f"{sum(item['records'] for item in indexes)} provisions across {len(indexes)} local collections.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path)
    parser.add_argument("--jobs", type=int, default=12)
    parser.add_argument("--cached-only", action="store_true")
    parser.add_argument("--merge", action="store_true", help="Merge cached downloads into the existing snapshot without a network request.")
    args = parser.parse_args()
    args.work.mkdir(parents=True, exist_ok=True)
    OUTPUT.mkdir(exist_ok=True)
    if args.merge:
        items = json.loads((OUTPUT / "index.json").read_text())["collections"]
        result = {}
        for item in items:
            key = item["id"]
            saved = json.loads((OUTPUT / f"{key}.json").read_text())
            result[key] = resume_collection(item, saved, args.work)
        publish(result)
        return
    if args.cached_only and not (args.work / "publisher.html").exists():
        parser.error("The full cache is missing. Use --merge to extend an existing snapshot from new downloads.")
    sources = [item for item in directory(args.work)
               if PUBLISHER.search(urlsplit(item["url"]).hostname)
               and item["name"].startswith(("City of ", "Town of "))]
    collections = {}
    frontier = []
    for item in sources:
        root = item["url"].rstrip("/") + "/"
        key = source_slug(root)
        collections[key] = {**item, "url": root, "records": {}, "pending": [], "seen": {root}}
        frontier.append((key, root))
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        while frontier:
            jobs, frontier = frontier, []
            results = pool.map(lambda task: fetch(task[1], collections[task[0]]["url"], args.work, args.cached_only), jobs)
            for (key, _), (rows, children, issue) in zip(jobs, results):
                collection = collections[key]
                collection["records"].update((record["id"], record) for record in rows)
                if issue:
                    collection["pending"].append(issue)
                for child in sorted(children - collection["seen"]):
                    collection["seen"].add(child)
                    frontier.append((key, child))
            print(f"Municipal Codes: {len(jobs)} pages processed, {len(frontier)} remaining links.", flush=True)
    if args.cached_only and (OUTPUT / "index.json").is_file():
        previous = json.loads((OUTPUT / "index.json").read_text())["collections"]
        for old in previous:
            if len(collections.get(old["id"], {}).get("records",{})) < old["records"]:
                parser.error("The cache would shrink an existing collection. Use --merge to retain older texts.")
    publish(collections)


if __name__ == "__main__":
    main()

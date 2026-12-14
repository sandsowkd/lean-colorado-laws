#!/usr/bin/env python3
"""Transcribe the local publications linked by municipal.codes and town.codes."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path)
    parser.add_argument("--jobs", type=int, default=12)
    parser.add_argument("--cached-only", action="store_true")
    args = parser.parse_args()
    args.work.mkdir(parents=True, exist_ok=True)
    OUTPUT.mkdir(exist_ok=True)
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
    indexes = []
    for key, item in sorted(collections.items()):
        records = list(item["records"].values())
        module = f"MunicipalCodes{key}"
        if records:
            lean_module(ROOT / f"ColoradoLaw/Published/{module}.lean", module, records, item["url"])
        write_json(OUTPUT / f"{key}.json", {"records": records, "pending": item["pending"]})
        indexes.append({"id": key, "name": item["name"], "url": item["url"], "records": len(records),
                        "pending": len(item["pending"]), "pages": len(item["seen"]),
                        "module": module if records else None})
    write_json(OUTPUT / "index.json", {"source": "https://municipal.codes/", "collections": indexes})
    print(f"{sum(item['records'] for item in indexes)} provisions across {len(indexes)} local collections.")


if __name__ == "__main__":
    main()

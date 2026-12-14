#!/usr/bin/env python3
"""Import public eCode360 Colorado collections found in the publisher's directory."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import subprocess
from urllib.parse import urldefrag, urljoin, urlsplit

from lxml import html

from import_ccr import clean
from import_crs import ROOT, write_json
from import_local import download, lean_module

DIRECTORY = "https://www.icccodesolutions.org/text-library/"
OUTPUT = ROOT / "web/data/municipal"
ID = re.compile(r"\d{5,}")


def directory(work):
    page = html.parse(str(download(DIRECTORY, work / "publisher.html")))
    sources = []
    for node in page.xpath('//*[@id="CO"]/../div//a[@class="codeLink"]'):
        href = node.get("href")
        sources.append({"name": clean(node), "url": href})
    if not sources:
        raise ValueError("Colorado collection missing from publisher directory")
    return sources


def text_lines(node):
    blocks = {"article", "div", "li", "p", "section", "table", "tr", "h1", "h2", "h3", "h4", "br"}
    skip = {"button", "input", "script", "style", "annotationdrawer"}
    parts = []

    def visit(element):
        if not isinstance(element.tag, str) or element.tag in skip or element.get("aria-hidden") == "true":
            return
        block = element.tag in blocks
        if block:
            parts.append("\n")
        elif element.tag in {"th", "td"}:
            parts.append(" ")
        if element.text:
            parts.append(element.text)
        for child in element:
            visit(child)
            if child.tail:
                parts.append(child.tail)
        if block:
            parts.append("\n")

    visit(node)
    return "\n".join(line for line in (" ".join(raw.split()) for raw in "".join(parts).splitlines()) if line)


def records(page, url):
    body = page.xpath('//*[@id="codeContent"]')
    if len(body) != 1:
        raise ValueError("Publisher response does not contain a code document")
    code = body[0]
    date = page.xpath("string(//*[@data-code-date]/@data-code-date)")
    found = []
    actual = set()
    for content in code.xpath('.//div[contains(concat(" ", normalize-space(@class), " "), " content ")]'):
        field = content.get("id", "")
        identifier = field.removesuffix("_content")
        if identifier == field or not ID.fullmatch(identifier):
            continue
        heads = page.xpath('//*[@id=$name]/descendant-or-self::*[@data-guid][1]', name=identifier)
        if not heads:
            heads = page.xpath('//*[@id=$value]', value=f"{identifier}_title")
        if not heads:
            continue
        h = heads[0]
        citation = clean(h.xpath('.//span[@class="titleNumber"]')[0]) if h.xpath('.//span[@class="titleNumber"]') else ""
        names = h.xpath('.//span[@class="titleTitle"]')
        heading = clean(names[0]) if names else h.get("data-full-title", "")
        text = text_lines(content)
        if not text:
            continue
        found.append({"id": identifier, "citation": citation or heading, "heading": heading or citation,
                      "url": f"{url}#{identifier}", "text": text, "date": date, "method": "Publisher HTML"})
        actual.add(identifier)
    candidates = {}
    for entry in code.xpath('.//nav[@id="toc"]//*[@data-guid]'):
        identifier = entry.get("data-guid")
        if identifier in actual or not ID.fullmatch(identifier):
            continue
        paths = entry.xpath('./descendant::a[@class="titleLink"]/@href')
        if not paths or not re.fullmatch(rf"/{identifier}(?:#{identifier})?", paths[0]):
            continue
        candidates[identifier] = (entry.get("data-parent-guid"), urljoin(url, urldefrag(paths[0])[0]))
    return found, [link for parent, link in candidates.values() if parent not in candidates]


def fetch(url, work, cached_only):
    identifier = urlsplit(url).path.rsplit("/", 1)[-1]
    try:
        target = work / f"{identifier}.html"
        if cached_only and not target.exists():
            raise FileNotFoundError("Page was not cached")
        page = html.parse(str(download(url, target)))
        results, children = records(page, url)
        return results, children, None
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        return [], [], {"url": url, "issue": type(error).__name__}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path)
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--cached-only", action="store_true")
    args = parser.parse_args()
    args.work.mkdir(parents=True, exist_ok=True)
    OUTPUT.mkdir(exist_ok=True)
    sources = directory(args.work)
    collections = {
        urlsplit(item["url"]).path.strip("/"): {**item, "records": {}, "pending": [], "seen": set()}
        for item in sources if urlsplit(item["url"]).hostname == "ecode360.com"
    }
    frontier = [(key, entry["url"]) for key, entry in collections.items()]
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        while frontier:
            jobs, frontier = frontier, []
            payloads = pool.map(lambda item: fetch(item[1], args.work, args.cached_only), jobs)
            for (key, url), (found, children, issue) in zip(jobs, payloads):
                entry = collections[key]
                if issue:
                    entry["pending"].append(issue)
                entry["records"].update((row["id"], row) for row in found)
                for child in children:
                    if child not in entry["seen"]:
                        entry["seen"].add(child)
                        frontier.append((key, child))
            print(f"ECode360: {len(jobs)} pages processed in this level, {len(frontier)} deeper links.", flush=True)
    indexes = []
    for key, item in sorted(collections.items()):
        found = list(item["records"].values())
        module = "Local" + key
        if found:
            lean_module(ROOT / f"ColoradoLaw/Published/{module}.lean", module, found, item["url"])
        write_json(OUTPUT / f"{key}.json", {"records": found, "pending": item["pending"]})
        indexes.append({"id": key, "name": item["name"], "url": item["url"], "records": len(found),
                        "pending": len(item["pending"]), "pages": len(item["seen"]) + 1,
                        "module": module if found else None})
    write_json(OUTPUT / "index.json", {"source": DIRECTORY, "collections": indexes, "directory": sources})
    print(f"{sum(row['records'] for row in indexes):,} provisions across {len(indexes)} local collections.")


if __name__ == "__main__":
    main()

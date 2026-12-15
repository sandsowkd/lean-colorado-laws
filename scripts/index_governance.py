"""Create a document inventory from saved Judicial Branch and RTD indexes."""
import argparse
import re
from pathlib import Path
from urllib.parse import urljoin, urlsplit

from lxml import html

from import_crs import ROOT, write_json

DIRECTIVES = "https://www.coloradojudicial.gov/chief-justice-directives"
RTD = "https://www.rtd-denver.com/about-rtd/board-of-directors/governance-materials"


def clean(value):
    return " ".join(value.split())


def directive_documents(cache):
    first = html.parse(cache / "directives")
    last_links = first.xpath('//a[@title="Go to last page"]/@href')
    last_page = int(re.fullmatch(r"\?page=(\d+)", last_links[0])[1]) if last_links else 0
    documents = {}
    aliases = {}
    for page_number in range(last_page + 1):
        page = first if page_number == 0 else html.parse(cache / f"directives-{page_number}")
        for item in page.xpath('//main//details[summary]'):
            title = clean(item.xpath("string(./summary)"))
            number = re.match(r"^(\d{2}-\d{2})\s+(.*)", title)
            if not number:
                continue
            citation = f"CJD {number[1]}"
            heading = re.sub(r"^" + re.escape(number[1]) + r"\s+", "", number[2])
            labels = [clean(p.text_content()) for p in item.xpath(
                './/*[contains(concat(" ",normalize-space(@class)," ")," field--name-field-text ")]//p'
            )]
            pdfs = [(link, urljoin(DIRECTIVES, link.get("href")))
                    for link in item.xpath(".//a[@href]")]
            pdfs = [(link, url) for link, url in pdfs if urlsplit(url).path.lower().endswith(".pdf")]
            for link, url in pdfs:
                date = labels[0] if len(labels) == 1 and len(pdfs) == 1 else ""
                documents.setdefault(url, dict(
                    url=url, citation=citation, heading=heading, date=date,
                    description=clean(link.text_content()),
                ))
                aliases.setdefault(url, set()).add(citation)
    for url, other_entries in aliases.items():
        row = documents[url]
        if len(other_entries) > 1:
            row["description"] += " · Shared publisher attachment for " + ", ".join(sorted(other_entries))
            row["date"] = ""  # The shared document may establish several dates.
    if not documents:
        raise ValueError("No directives found")
    if "CJD 26-02" not in {row["citation"] for row in documents.values()}:
        raise ValueError("The expected December 2026 directive is missing")
    return list(documents.values())


def rtd_documents(cache):
    page = html.parse(cache / "rtd-governance")
    documents = {}
    for link in page.xpath('//main//a[@href]'):
        url = urljoin(RTD, link.get("href"))
        if not (urlsplit(url).netloc == "cdn.rtd-denver.com"
                and urlsplit(url).path.lower().endswith(".pdf")):
            continue
        title = clean(link.text_content())
        if title:
            documents.setdefault(url, dict(url=url, citation=title, heading=title))
    if not documents:
        raise ValueError("No RTD governance PDFs found")
    return list(documents.values())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", type=Path)
    args = parser.parse_args()
    groups = [
        dict(id="directives", name="Colorado Chief Justice Directives", regions=["08"],
             kind="court", urls=[DIRECTIVES], documents=directive_documents(args.cache)),
        dict(id="rtdboard", name="Regional Transportation District board governance",
             regions=["special-64116"], kind="district", urls=[RTD], documents=rtd_documents(args.cache)),
    ]
    write_json(ROOT / "sources/governance.json", groups)
    for group in groups:
        print(f"{group['name']} indexed {len(group['documents'])} distinct PDFs.")


if __name__ == "__main__":
    main()

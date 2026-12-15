"""Match archived chapter PDFs to the legislature's indexed session laws."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import hashlib
import json
import re
import subprocess
from urllib.parse import parse_qs, urlsplit

from lxml import html

from import_crs import ROOT, write_json
from import_local import download, lean_module

ARCHIVE = "https://scholar.law.colorado.edu/session-laws-2001-2050/"
CHAPTER_PAGE = re.compile(re.escape(ARCHIVE) + r"\d+")
ARCHIVE_DIR = ROOT / "web/data/prior"


def selections(index_file):
    index = html.parse(index_file)
    unique = dict.fromkeys(url for url in index.xpath('//a/@href') if CHAPTER_PAGE.fullmatch(url))
    return list(unique)


def document(location, work, offline=False):
    identifier = location.rsplit("/", 1)[-1]
    page = work / f"{identifier}.html"
    if offline and not page.is_file():
        return None
    record = html.parse(download(location, page))
    year = record.xpath('//meta[@name="bepress_citation_date"]/@content')
    author = record.xpath('//meta[@name="bepress_citation_author"]/@content')
    pdf_url = record.xpath('//meta[@name="bepress_citation_pdf_url"]/@content')
    if author != ["Colorado General Assembly"] or len(year) != 1 or len(pdf_url) != 1:
        return None
    if not re.fullmatch(r"201[6-9]|202[0-5]", year[0]):
        return None
    url = urlsplit(pdf_url[0])
    query = parse_qs(url.query)
    if not (url.scheme == "https" and url.netloc == "scholar.law.colorado.edu"
            and url.path == "/cgi/viewcontent.cgi"
            and query.get("context") == ["session-laws-2001-2050"]
            and len(query.get("article", [])) == 1
            and query["article"][0].isdigit()):
        raise ValueError("Unexpected archive PDF URL")
    pdf = work / f"{identifier}.pdf"
    if offline and not pdf.is_file():
        return None
    download(pdf_url[0], pdf)
    with pdf.open("rb") as stream:
        if stream.read(5) != b"%PDF-":
            raise ValueError("No PDF returned")
        stream.seek(0)
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    extracted = subprocess.check_output(["pdftotext", "-layout", str(pdf), "-"],
                                        text=True, timeout=75, stderr=subprocess.DEVNULL)
    pages = extracted.split("\f")
    first = next((i for i, page in enumerate(pages[:3])
                  if re.search(r"(?m)^\s*CHAPTER\s+\d+\s*$", page)), None)
    if first is None:
        raise ValueError("No numbered chapter header in the first pages")
    header = re.search(r"(?m)^\s*CHAPTER\s+(\d+)\s*$", pages[first])
    bill = re.search(r"(?m)^\s*(HOUSE|SENATE) BILL\s+(\d{2}[A-Z]?-[0-9]+)\b", pages[first])
    if not bill:
        raise ValueError("No matching measure number in the chapter header")
    bill_year = "20" + bill[2][:2]
    if not re.fullmatch(r"201[6-9]|202[0-5]", bill_year):
        raise ValueError("Measure is outside the indexed sessions")
    text = "\n\n".join(page.strip() for page in pages[first:] if page.strip())
    if len(text.split()) < 60:
        raise ValueError("Insufficient chapter text")
    citation = f"Ch. {int(header[1])} · {bill[1][0]}B{bill[2]}"
    description = ""
    if year[0] != bill_year:
        description = (f"The archive lists {year[0]}. The printed chapter and bill number "
                       f"match the legislature’s {bill_year} index.")
    return bill_year, citation, dict(archive=location, pdf=pdf_url[0], sha256=digest,
                                      description=description, method="Archive PDF text", text=text)


def import_sample(work, index, offline=False):
    groups = json.loads((ARCHIVE_DIR / "index.json").read_text())
    rows_by_session = {group["id"]: json.loads((ARCHIVE_DIR / f'{group["id"]}.json').read_text())
                       for group in groups}
    lookup = {}
    for session, rows in rows_by_session.items():
        for row in rows:
            lookup.setdefault((session[:4], row["citation"]), []).append(row)
    seen = set()
    sites = selections(index)
    if not sites:
        raise ValueError("No chapter links on the saved archive index")

    def read(location):
        try:
            return location, document(location, work, offline), ""
        except (ValueError, OSError, subprocess.SubprocessError) as exc:
            return location, None, str(exc)[:250]

    with ThreadPoolExecutor(max_workers=2) as pool:
        for location, result, error in pool.map(read, sites):
            if result is None:
                if error:
                    print(location, error, flush=True)
                continue
            year, citation, fields = result
            choices = lookup.get((year, citation), [])
            if len(choices) != 1:
                print(location, "Cannot resolve", year, citation, flush=True)
                continue
            row = choices[0]
            if row["url"] in seen:
                print(location, "Duplicate archive copy", citation, flush=True)
                continue
            seen.add(row["url"])
            row.update(fields)
            print(year,citation,flush=True)
    for group in groups:
        session = group["id"]
        rows = rows_by_session[session]
        texts = [r for r in rows if r.get("text")]
        if texts:
            module = "Historical" + session
            group["textRecords"] = len(texts)
            lean_module(ROOT / f"ColoradoLaw/Published/{module}.lean", module, texts, ARCHIVE)
            write_json(ARCHIVE_DIR / f"{session}.json", rows)
    write_json(ARCHIVE_DIR / "index.json", groups)
    print(len(seen), "matched chapters", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", type=Path)
    parser.add_argument("index", type=Path)
    parser.add_argument("--offline", action="store_true")
    options = parser.parse_args()
    options.cache.mkdir(parents=True, exist_ok=True)
    import_sample(options.cache, options.index, options.offline)

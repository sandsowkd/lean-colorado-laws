#!/usr/bin/env python3
"""Convert the Colorado OLLS HTML archive to searchable text and Lean source records."""
import argparse
import hashlib
import json
import re
import zipfile
from pathlib import Path

from lxml import html

ROOT = Path(__file__).resolve().parents[1]
SOURCE_BASE = "https://olls.info/crs/"
ARCHIVE = SOURCE_BASE + "crs2026-htm.zip"
FILENAME = re.compile(r"crs2026-title-(\d+(?:\.\d+)?)\.htm")
STATUTE_NUMBER = r"\d+(?:\.\d+)?-\d+(?:\.\d+)?-\d+(?:\.\d+)*(?:[A-Za-z])?"
STATUTE = re.compile(rf"^({STATUTE_NUMBER}(?: (?:to|and) {STATUTE_NUMBER})?)\.\s+(.+)")
SECTION = re.compile(r"^(?:Section|Sec\.)\s+(\d+[A-Za-z]?(?:\.\s*\d+[A-Za-z]?)*)\.\s+(.+)", re.I)
ARTICLE = re.compile(r"^ARTICLE\s+([IVXLCDM]+(?:-[A-Z])?)$", re.I)


def write_json(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n")


def clean(element):
    return " ".join(element.text_content().split())


def lean_string(value):
    # Lean supports the JSON escapes emitted here, except for low control characters.
    value = "".join(ch if ord(ch) >= 32 or ch in "\n\t\r" else " " for ch in value)
    return json.dumps(value, ensure_ascii=False)


def extract(raw, title):
    parser = html.HTMLParser(encoding="windows-1252")
    document = html.fromstring(raw, parser=parser)
    group = clean(document.find(".//title")).split(" - Colorado Revised Statutes")[0]
    constitution = title == "00"
    records = []
    current = None
    article = None
    standalone_articles = {"I", "III", "XXII", "XXV"}
    for paragraph in document.iter("p", "h1", "h2", "h3"):
        line = clean(paragraph)
        if not line:
            continue
        style = paragraph.get("style", "")
        article_heading = ARTICLE.fullmatch(line)
        if constitution and line == "Preamble":
            current = {"citation": "Colo. Const. preamble", "heading": line, "paragraphs": []}
            records.append(current)
            continue
        if constitution and (article_heading or line == "Schedule"):
            article = article_heading[1].upper() if article_heading else "Schedule"
            current = None
            if article in standalone_articles:
                current = {"citation": f"Colo. Const. art. {article}", "heading": "", "paragraphs": []}
                records.append(current)
            continue
        if current is not None and not current["heading"]:
            current["heading"] = line
            continue
        heading = (SECTION if constitution else STATUTE).match(line)
        if heading and "page-break-after:avoid" in style and paragraph.find("b") is not None:
            number = heading[1].replace(" ", "") if constitution else heading[1]
            if constitution and not article:
                continue
            if not constitution and number.split("-")[0] != title.lstrip("0"):
                continue
            citation = number
            if constitution:
                part = "schedule" if article == "Schedule" else f"art. {article}"
                citation = f"Colo. Const. {part}, § {number}"
            current = {"citation": citation, "heading": heading[2], "paragraphs": []}
            records.append(current)
            continue
        if current is None:
            continue
        if re.fullmatch(r"(?:ARTICLE|PART|SUBPART) [\w.-]+", line) and not constitution:
            current = None
            continue
        current["paragraphs"].append(line)
    for row in records:
        row["text"] = "\n".join(row.pop("paragraphs"))
    if not records:
        raise ValueError(f"No sections extracted for title {title}")
    return group, records


def write_lean(path, title, records):
    module = "Title" + title.replace(".", "_")
    with path.open("w") as output:
        output.write(
            f"-- Generated from {ARCHIVE}\n"
            f"-- Published text and annotations. See the import methodology in README.md.\n"
            "import ColoradoLaw.Corpus\n\n"
            f"namespace ColoradoLaw.Published.{module}\n\n"
        )
        for start in range(0, len(records), 48):
            output.write(f"def sections{start // 48} : Array SourceRecord := #[\n")
            chunk = records[start:start + 48]
            for index, row in enumerate(chunk):
                fields = (lean_string(row[k]) for k in ("citation", "heading", "text"))
                output.write("  ⟨" + ", ".join(fields) + "⟩")
                output.write(",\n" if index + 1 < len(chunk) else "\n")
            output.write("]\n\n")
        output.write(f"end ColoradoLaw.Published.{module}\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    args = parser.parse_args()
    lean = ROOT / "ColoradoLaw" / "Published"
    web = ROOT / "web" / "data" / "crs"
    lean.mkdir(exist_ok=True)
    web.mkdir(parents=True, exist_ok=True)
    groups = []
    with zipfile.ZipFile(args.archive) as archive:
        files = [(match[1], name) for name in archive.namelist() if (match := FILENAME.fullmatch(name))]
        for title, name in sorted(files):
            label, records = extract(archive.read(name), title)
            module = "Title" + title.replace(".", "_")
            write_lean(lean / f"{module}.lean", title, records)
            write_json(web / f"{title}.json", records)
            groups.append({
                "id": title, "name": label, "sections": len(records),
                "source": SOURCE_BASE + name.replace(".htm", ".pdf"),
                "leanModule": f"ColoradoLaw.Published.{module}",
            })
    with args.archive.open("rb") as archive_file:
        digest = hashlib.file_digest(archive_file, "sha256").hexdigest()
    write_json(web / "index.json", {
        "edition": "2026", "source": ARCHIVE, "sha256": digest,
        "groups": groups, "sections": sum(group["sections"] for group in groups),
    })
    print(f"{len(groups)} title files, {sum(group['sections'] for group in groups):,} extracted sections")


if __name__ == "__main__":
    main()

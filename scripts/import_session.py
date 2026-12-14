#!/usr/bin/env python3
"""Download and transcribe signed 2026 session-law chapters referenced in the catalog."""
import argparse
import concurrent.futures
import json
import re
import subprocess
from pathlib import Path

from import_crs import ROOT, lean_string, write_json

SOURCE = "https://leg.colorado.gov/laws/session-laws"


def transcribe(item, directory):
    chapter = int(item["citation"].split()[1])
    file = directory / f"{chapter:03d}.pdf"
    if not file.exists() or file.open("rb").read(5) != b"%PDF-":
        partial = file.with_suffix(".part")
        subprocess.run(["curl", "--fail", "--silent", "--show-error", "--location",
            "--retry", "1", "--max-time", "35", "--output", str(partial), item["url"]], check=True)
        if partial.open("rb").read(5) != b"%PDF-":
            raise ValueError(f"Response was not a PDF for chapter {chapter}")
        partial.replace(file)
    content = subprocess.check_output(["pdftotext", "-layout", str(file), "-"], text=True)
    words = re.sub(r"\s+", " ", content).strip()
    if len(words) < 100:
        raise ValueError(f"PDF has insufficient extractable text for chapter {chapter}")
    return {**item, "text": "\n".join(line.rstrip() for line in content.splitlines()).strip()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--jobs", type=int, default=6)
    args = parser.parse_args()
    args.directory.mkdir(parents=True, exist_ok=True)
    catalog = json.loads((ROOT / "web/data/catalog.json").read_text())
    records = []
    errors = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        pending = {pool.submit(transcribe, item, args.directory): item for item in catalog["session"]}
        for future in concurrent.futures.as_completed(pending):
            try:
                records.append(future.result())
            except (OSError, ValueError, subprocess.SubprocessError):
                item = pending[future]
                errors.append({"citation": item["citation"], "url": item["url"]})
    records.sort(key=lambda record: int(record["citation"].split()[1]))
    errors.sort(key=lambda row: int(row["citation"].split()[1]))
    write_json(ROOT / "web/data/session-text.json", {"chapters": records, "pending": errors})
    write_json(ROOT / "web/data/session-index.json", {
        "edition": "2026", "source": SOURCE, "chapters": len(records), "pending": len(errors),
    })
    lean_path = ROOT / "ColoradoLaw/Published/Session2026.lean"
    with lean_path.open("w") as output:
        output.write(f"-- Generated from signed chapters at {SOURCE}\nimport ColoradoLaw.Corpus\n\n"
            "namespace ColoradoLaw.Published.Session2026\n\n")
        for first in range(0, len(records), 24):
            output.write(f"def chapters{first // 24} : Array SourceRecord := #[\n")
            chunk = records[first:first + 24]
            for index, row in enumerate(chunk):
                fields = (lean_string(row[key]) for key in ("citation", "heading", "text"))
                output.write("  ⟨" + ", ".join(fields) + "⟩" + (",\n" if index + 1 < len(chunk) else "\n"))
            output.write("]\n\n")
        output.write("end ColoradoLaw.Published.Session2026\n")
    print(f"{len(records)} chapter transcriptions, {len(errors)} pending")


if __name__ == "__main__":
    main()

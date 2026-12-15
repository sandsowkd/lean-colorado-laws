# Full archive guide

[Overview](../README.md) · [Sources and gaps](sources.md) · [What Lean verifies](verification.md)

The public `atlas` branch includes the standalone map and import tools. The following commands need the full archive with its publication texts, web datasets, boundaries and fonts. The standalone HTML file already includes its own assets.

## Run the full atlas

```sh
python -m http.server 3000 --bind 127.0.0.1 --directory web
```

Open `http://localhost:3000/`. The atlas serves its data locally. The library and map use bundled data, with links to publishers for source review.

## Reproduce the checks

Use Lean 4.19.0 as pinned in [lean-toolchain](../lean-toolchain). Run these commands from the root of the full archive, which contains the required inputs. Python scripts use Python 3.11 or later and lxml. The full run can take several minutes.

```sh
lake build
lake env lean formal/Audit.lean
lake env lean --run formal/Export.lean > web/data/findings.json
lake env lean --run formal/ExportHOA.lean > web/data/hoa-checks.json
python scripts/build_coverage.py
python scripts/screen.py
python scripts/periods.py
python scripts/references.py
python scripts/check_corpus.py --jobs 2
python scripts/verify_atlas.py
python scripts/report.py
python scripts/offline.py Review.html --review
python scripts/offline.py ../Colorado-Law-Atlas.html
```

The two generated tables can also be checked without rewriting them using `python scripts/periods.py --check` and `python scripts/references.py --check`. The references table stores the source record number, target citation, marker and character offset. The periods table stores the statutory citation, duration in days and character offset. The scripts compare the Lean results with independent Python calculations.

The separate corpus check visits every generated module. The screen regenerates the fragment table, its checksum and the matched sample, builds the Lean executable and compares every match with a Python implementation. The verifier reconciles normalized legal texts, citations and headings with the Lean records. Large CCR documents are split into consecutive chunks. The verifier also compares both user-facing exports byte for byte. With Playwright and Chromium installed, run `python tests/browser.py ../Colorado-Law-Atlas.html` for the desktop and mobile tests. The test serves only the specified HTML document on an ephemeral loopback port.

To create the linked PDF, run `python scripts/register_pdf.py ../Colorado-conflict-register.pdf`. It uses ReportLab and Liberation Sans and Serif under `/usr/share/fonts/truetype/liberation`.

## Rebuild imported data

- `python scripts/import_crs.py crs2026-htm.zip` generates the title modules and law-library JSON from the [publisher archive](https://olls.info/crs/crs2026-htm.zip). The library index records the archive SHA-256.
- `python scripts/build_catalog.py SOURCE_DIRECTORY` takes saved source pages. Use `session.html` for page 1, `session-2.html` through `session-18.html` for the other session-law index pages, `ccr-dept.html` for the regulations directory and `boulder.html` for the county ordinances page.
- `python scripts/import_session.py PDF_CACHE` uses the chapter index and caches publisher PDFs. It requires `curl` and `pdftotext`.
- `python scripts/import_local.py DOCUMENT_CACHE` uses the county index and the BVSD policy collection. It requires `curl`, `pdftotext`, `pdftoppm` and `tesseract`. Government webpages and PDF formats can change.
- `/usr/bin/python3 scripts/build_map.py BOUNDARY_DIRECTORY` uses GDAL’s Python bindings. The source URLs are in the script. Use `county.zip`, `place.zip`, `school.zip`, `house.zip`, `senate.zip`, `tribal.zip`, and `cousub.zip` for the Census files. Save the judicial query as `judicial.geojson` and page the special district query into `special-*.geojson`. GeoJSON queries use EPSG:4326. The map preserves source jurisdiction identifiers.

- `python scripts/import_ccr.py DOCUMENT_CACHE` imports current CCR PDFs. Use `--retry-pending` to retry outstanding PDFs with the saved index.
- `python scripts/import_ecode.py DOCUMENT_CACHE`, `python scripts/import_amlegal.py DOCUMENT_CACHE`, and `python scripts/import_municipalcodes.py DOCUMENT_CACHE --cached-only` import supported municipal publishers. The municipal.codes importer supports `--cached-only` to build from previously retrieved pages.
- `python scripts/import_tribal.py DOCUMENT_CACHE` and `python scripts/import_districts.py DOCUMENT_CACHE` import the Southern Ute and district sources.
- `python scripts/import_orders.py DOCUMENT_CACHE` imports the adopted court orders and recent Register filings. Use `--retry-pending` to extract remaining scanned PDFs with OCR.
- `python scripts/build_coverage.py` refreshes the map’s jurisdiction links and library counts after an import.
- `python scripts/resume_municipal.py DOCUMENT_CACHE --per-site 34` fetches a bounded batch of discovered pages with per-site pacing. Use `python scripts/import_municipalcodes.py DOCUMENT_CACHE --merge` to extend the downloaded archive, even if this is a new cache. It retains existing text, follows newly discovered links from cached pages and leaves ambiguous or unparsed pages pending. Use `--cached-only` only with the complete original cache. Run `python tests/municipal.py` for the offline regression tests. After merging, rebuild coverage, scan, exports and reports as described above. Existing comparisons must be re-reviewed if their sources change.
- `python scripts/import_community.py DOCUMENT_CACHE --inventory sources/community.json` reads the reviewed PDF and HTML links. Repeat with `sources/stvrain.json` and `sources/services.json`. Use `--offline --ocr` for scanned documents after download. Run `python scripts/fill_scans.py DOCUMENT_CACHE` and rebuild with `--offline` to incorporate mixed pages. OCR is approximate.
- `python scripts/index_governance.py SOURCE_DIRECTORY` indexes the saved RTD governance page as `rtd-governance` and the six Chief Justice Directive pages as `directives`, then `directives-1` through `directives-5`. Import `sources/governance.json` with `scripts/import_community.py`.
- `python scripts/index_prior_sessions.py DOCUMENT_CACHE` rebuilds the chapter metadata. `python scripts/import_historical_chapters.py PDF_CACHE INDEX_HTML` matches chapters from a saved public CU Law archive index against the legislative index, using the printed chapter and bill number. It flags differences in archive dates and leaves unverified items indexed without text. `python scripts/import_decisions.py DOCUMENT_CACHE --start 2000` imports the Supreme Court archive. Use `--court court-of-appeals --start 2025` for the appeals collection.

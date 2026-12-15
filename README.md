# Colorado Law Atlas

An interactive Colorado jurisdiction map, searchable law library, and Lean 4 model of selected cross-jurisdiction comparisons.

## Quick edition

Download [Review.html](Review.html) and open it in a current browser. It contains the interactive map, HOA checker, comparison register and a directory of source links. No installation is required. The full edition adds the searchable offline publications.

The public checkpoint contains the proof modules, import and verification scripts, published findings and quick edition. The full archive also contains the bulk transcriptions, publication modules, source tables, map data and fonts. The default Lean build and both comparison exports work from either edition. The corpus reconciliation and screen require the full data.

Run `python scripts/verify_checkpoint.py` to build the proof bundle and compare its results with the public map using Lean and Python. The script uses the Python standard library and works without the full archive.

## Run the full atlas

```sh
python -m http.server 3000 --bind 127.0.0.1 --directory web
```

Open `http://localhost:3000/`. The atlas serves its data locally. The library and map use bundled data, with links to publishers for source review.

## What is verified

Read the [conflict register](CONFLICTS.md) for all 109 comparisons, readings and source links. The [inventory](INVENTORY.md) lists corpus coverage and retrieval gaps.

- [Model.lean](ColoradoLaw/Model.lean) distinguishes requirements, prohibitions, protected permissions, exceptions and judicial findings about operational conflicts. [Overlap.lean](ColoradoLaw/Overlap.lean) proves an exact criterion for joint applicability within conjunctive scopes of explicit positive and negative facts.
- [Cases.lean](ColoradoLaw/Cases.lean), [Municipal.lean](ColoradoLaw/Municipal.lean) and [Holdings.lean](ColoradoLaw/Holdings.lean) model cited comparisons. The occupancy tests vary kinship while holding other criteria fixed. The sentencing proof characterizes when a local cap allows a sentence outside a state cap. The legal readings and findings of courts are inputs to those proofs.
- [Housing.lean](ColoradoLaw/Housing.lean) covers accessory unit rules for local governments and associations. It tests owner residency, parcel and jurisdiction conditions, space and parking exceptions and the statutory dates for HOA restrictions. Confirm actual zoning, historical rules and applicable home-rule decisions.
- [Completion.lean](ColoradoLaw/Completion.lean) proves that direct conflict persists under consistent extensions of the same facts within this model. The fourteen open cases let a reader test 48 hypothetical assignments without changing the recorded findings. Hypothetical answers are local to the page.
- [Education.lean](ColoradoLaw/Education.lean) checks district attendance and home education rules, including the distinct minimum ages for notice and instruction. It uses whole-day absence totals. Whether partial absences count as a full day needs a separate analysis.
- [Community.lean](ColoradoLaw/Community.lean) and [Associations.lean](ColoradoLaw/Associations.lean) model specific association and district documents. [HOA.lean](ColoradoLaw/HOA.lean) adds 57 state protection checks with 566 complete fact assignments. [Collections.lean](ColoradoLaw/Collections.lean) checks interest, allocation of partial payments, cure periods, fine totals and foreclosure conditions. Five scenarios assume particular enforcement decisions. The browser uses the Lean-generated truth tables. Missing answers remain unanswered. A failed test does not establish that a restriction is lawful.
- [Meetings.lean](ColoradoLaw/Meetings.lean) models owner-meeting notice, special-meeting requests, votes, proxy expiry and executive sessions. The Woodmoor case assumes that the association applies its one-fourth membership clause as an exclusive minimum and that all votes are equal.
- [PublicProceedings.lean](ColoradoLaw/PublicProceedings.lean) models C.R.S. § 13-1-132 and the December 15, 2026 Chief Justice Directive, and checks RTD board procedures before and after the January 2029 statutory transition. The pause comparison leaves the constitutional priority question open.
- [Records.lean](ColoradoLaw/Records.lean) models ordinary public copy charges, the free first hour of research, and selected association records rules under C.R.S. § 38-33.3-317. The Poudre example proves an aggregate overcharge for 267 or more ordinary pages at a hypothetical 40 cents each with 100 free pages. This threshold describes the example only. The two association overrun scenarios leave the governing estimate open. Confirm the operative policy, applicability, any valid revision and the original document, particularly for OCR texts.
- [DistrictArea.lean](ColoradoLaw/DistrictArea.lean) covers the RTD parcel split, map and written description priority, update conditions and capital fund postings. Both pairs found inside individual statutes have complementary scopes. No parcel survey is inferred from map geometry.
- [Review.lean](ColoradoLaw/Review.lean) checks bag fee allocations, conditional occupancy rules, opposing refund references and the recusal excerpts. Three new definitions stay unresolved without evidence of application. The Vail comparison assumes the same charge falls under both statutes.
- [Periods.lean](ColoradoLaw/Periods.lean) proves the forward count, next-open-day and last-day-of-month rules of C.R.S. § 2-4-108. The extraction recognizes selected positive day counts immediately followed by “after” or “following” in statutory text before source notes. [The exporter](formal/Periods.lean) computes a seven-weekday table for every match. The UI adds recurring holidays under § 24-11-101 and dates entered by the reader. Holiday calculations in JavaScript are outside the Lean proof. The user must determine applicability, trigger, special calendars and one-off holidays.
- [References.lean](ColoradoLaw/References.lean) distinguishes a citation from an established priority relation. It proves that a verified override removes a simultaneous pair of opposed obligations in the modeled case. An unconfirmed marker leaves both in place. [The resolver](formal/References.lean) checks exact section targets and classifies adjacent wording. A unique number match does not establish operative dates, scope, or the continued effect of any provision. Abbreviated citations and grouped repeals can be missed.
- [Published](ColoradoLaw/Published) contains typed transcriptions. The records include citations, headings and text. A successful type check establishes that the records compile. A record can include more than one legal rule, editorial material and superseded text.
- [JointDuties.lean](ColoradoLaw/JointDuties.lean) proves that a finite set of active requirements and prohibitions on shared Boolean actions has a simultaneous solution exactly when it contains no two opposed active occurrences. It constructs the least set of actions and proves that each opposed pair is a minimal witness. The model requires resolved applicability and a common interpretation of each action. The screen runs the deliberately broad case in which every extracted occurrence is active, including occurrences within the same record. It checks the proposed actions against every fragment and independently compares the witness list with Python. Multiple pairs can involve the same prohibition.
- [Fragments.lean](ColoradoLaw/Fragments.lean) proves when two matching duty fragments cannot be satisfied at once and why both must apply for that consequence. [ClauseCorpus.lean](ColoradoLaw/Published/ClauseCorpus.lean) loads the extracted fragments. [Screen.lean](formal/Screen.lean) evaluates the full keyed comparison. The Python extractor recognizes a limited grammar of explicit English duties and prohibitions. It cannot determine meanings, cross-references, exceptions, priority or operative dates. Identical words can refer to different obligations. The UI keeps wording matches separate from reviewed comparisons.

## Kernel dependency audit

[Audit.lean](formal/Audit.lean) walks the kernel dependencies of all theorem declarations in the proof library, including generated and private theorems. It fails on any axiom outside `propext`, `Classical.choice` and `Quot.sound`. This checks for proof gaps and unapproved axioms, including `sorryAx`. It cannot establish that an input interpretation matches the law.

## Reproduce the checks

Use Lean 4.19.0 as pinned in [lean-toolchain](lean-toolchain). The data and generated sources are already included. Python scripts use Python 3.11 or later and lxml. The full run can take several minutes.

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

The separate corpus check visits every generated module. The screen regenerates the fragment table and its checksum, builds the Lean executable and compares every match with a Python implementation. The verifier reconciles normalized legal texts, citations and headings with the Lean records. Large CCR documents are split into consecutive chunks. The verifier also compares both user-facing exports byte for byte. With Playwright and Chromium installed, run `python tests/browser.py ../Colorado-Law-Atlas.html` for the desktop and mobile tests. The test serves only the specified HTML document on an ephemeral loopback port.

To create the linked PDF, run `python scripts/register_pdf.py ../Colorado-conflict-register.pdf`. It uses ReportLab and Liberation Sans and Serif under `/usr/share/fonts/truetype/liberation`.

## Sources and coverage

| Collection | Coverage | Source |
| --- | --- | --- |
| Colorado Constitution and Colorado Revised Statutes | 36,185 extracted records across 47 publisher files, including numbered sections, the preamble, standalone constitutional articles and grouped repeals. Some record texts contain publisher annotations and alternate versions. | [Colorado General Assembly 2026 archive](https://content.leg.colorado.gov/agencies/office-legislative-legal-services/2026-crs-titles-download) |
| 2026 session laws | 437 chapter texts transcribed from publisher PDFs. PDF-to-text conversion can alter layout, tables and amendment markup. | [Colorado General Assembly session laws](https://leg.colorado.gov/laws/session-laws) |
| State administrative rules | All 889 current-version rule documents from 213 distinct agency directories. The publisher’s stated effective-date cutoff is November 12, 2026. The index also tracks 267 repealed entries. | [Secretary of State regulations directory](https://www.sos.state.co.us/CCR/NumericalDeptList.do) |
| Recent adopted agency rules | 80 adopted permanent and emergency filings from the November 10, November 25 and December 10 issues. The library keeps filing dates and expiration dates where published. | [Colorado Register](https://www.sos.state.co.us/CCR/RegisterHome.do) |
| Adopted court rule-change orders | All 600 indexed source documents from the Judicial Branch’s adopted-orders archive. OCR transcriptions and missing documents are flagged. | [Colorado Judicial Branch](https://www.coloradojudicial.gov/supreme-court/adopted-proposed-rule-changes?status_rule_change=adopted) |
| Chief Justice Directives and RTD governance | 90 distinct directive PDFs and 16 RTD governance PDFs, including repeals, revised instruments and future policies. The directory sometimes attaches one PDF to several directive numbers. | [Judicial Branch](https://www.coloradojudicial.gov/chief-justice-directives) · [RTD](https://www.rtd-denver.com/about-rtd/board-of-directors/governance-materials) |
| Municipal and county laws | 23,582 published records across 30 Colorado local code collections. The atlas reports availability by publisher and locality. Bulk requests to one publisher returned HTTP 429, so the bundle uses the sections fetched successfully and records the remaining discovered links. | [Publisher directory](https://www.icccodesolutions.org/text-library/#CO) |
| Southern Ute Indian Tribe | 52 linked code, constitution, and related documents, including separately labeled expired and future texts. | [Tribal code](https://www.southernute-nsn.gov/government/tribal-code/) |
| District and utility rules | Published rules from the Regional Transportation District, Poudre River Public Library District and Denver Water. | [RTD](https://www.rtd-denver.com/transit-police/code-of-conduct) · [Poudre Libraries](https://poudrelibraries.org/policy/) · [Denver Water](https://www.denverwater.org/about-us/how-we-operate/operating-rules) |
| Boulder County ordinances and Boulder Valley board policies | 19 of 20 indexed Boulder County documents and all 315 indexed Boulder Valley board policies. The remaining county document’s publisher link returned HTTP 404. Records flag OCR transcriptions. | [Boulder County ordinances](https://bouldercounty.gov/government/ordinances/) · [BVSD policies](https://www.bvsd.org/about/board-of-education/policies) |
| HOA instruments | 115 publicly linked documents across six associations, including earlier versions, policies, bylaws, declarations and covenants. These are private instruments. The state Common Interest Ownership Act collection contains 84 records within Title 38. | [Document and publisher inventory](sources/community.json) |
| Additional county and district records | 216 Poudre policies, 389 St. Vrain policies, 20 Douglas County documents, the Boulder County land-use code, 11 Denver library documents, four Highlands Ranch water documents and one Park Creek district resolution. The remaining Douglas County document link redirected to an HTML code page. | [Poudre](https://www.psdschools.org/about/district-policies) · [St. Vrain](https://www.svvsd.org/about/board-of-education/board-policies/) · [Douglas County](https://www.douglasco.gov/board-county-commissioners/transparency/ordinances/) |
| Judicial decisions and orders | 4,519 Colorado Supreme Court entries from 2000–2026 and 2,771 Court of Appeals entries from 2025–2026. These are published database entries. The 2001 Colantuno listing lacks a usable opinion body. Some cases appear more than once. Some entries are procedural orders or unpublished opinions. | [Supreme Court via Justia](https://law.justia.com/cases/colorado/supreme-court/) · [Court of Appeals via Justia](https://law.justia.com/cases/colorado/court-of-appeals/) |
| Prior sessions | 4,522 metadata entries for legislative sessions from 2016 through 2025. The full atlas includes text for 23 archived chapters matched by printed bill number and chapter against the legislative index. The publisher returned no rows for the 2017 extraordinary session. | [Colorado General Assembly](https://leg.colorado.gov/laws/session-laws) · [University of Colorado Law School](https://scholar.law.colorado.edu/session-laws-2001-2050/) |
| Map | 64 counties, 272 incorporated places, 178 unified school districts, 3,773 state GIS special-district records, 65 House districts, 35 Senate districts, 23 judicial districts, two tribal areas and 209 Census county subdivisions. | [2024 Census cartographic boundaries](https://www.census.gov/geographies/mapping-files/time-series/geo/cartographic-boundary.html) · [Colorado special districts GIS](https://services3.arcgis.com/DgjqnJA1rgO92Soi/arcgis/rest/services/All_Active_DOLA_Districts_-_private_staging_area_view/FeatureServer/0) · [Colorado judicial district GIS](https://services3.arcgis.com/DgjqnJA1rgO92Soi/arcgis/rest/services/MergedJudicialDistricts/FeatureServer/0) |

The statewide archive is an edition snapshot. Source records may contain repealed, reserved, or differently dated versions, and the text import does not determine which version governs a given fact pattern. A district or municipality may overlap several counties. Geographic overlap is measured with generalized boundaries and tiny intersections may be dropped. Census county subdivisions are statistical units. The two tribal area polygons can extend beyond Colorado and appear under their own layer. One special-district entry was supplied without a polygon and is available through search.

Statewide coverage is incomplete. The consolidated court rulebooks, earlier session laws, and many local, special-district, and tribal instruments remain outside the text corpus. Many HOA instruments are available only to owners or through county recordings. County associations in the UI are geographic references, not parcel boundaries or evidence of membership. Text may be incomplete, especially scanned tables, signatures, attachments and exhibits. The statutory snapshot includes 58 heading-only entries, including repeals and reservations. A later enactment or decision can change a result. The atlas cannot certify the absence of other conflicts. See [the coverage index](web/data/coverage.json) for per-collection counts.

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

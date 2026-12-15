# Colorado Law Atlas

Explore Colorado jurisdictions, compare state and local rules and check selected HOA restrictions against state protections.

**[Download the offline map](https://github.com/sandsowkd/lean-colorado-laws/raw/refs/heads/atlas/Review.html)** · [Comparison register](CONFLICTS.md) · [Source inventory](INVENTORY.md) · [Lean project](https://github.com/sandsowkd/lean-colorado-laws/tree/main)

Open [Review.html](Review.html) in a current browser. It includes the jurisdiction map, publisher directory, 109 comparisons and 57 HOA checks. The full archive adds offline text search.

[![Full atlas showing the Colorado county map and statewide collections](docs/map.png)](https://github.com/sandsowkd/lean-colorado-laws/raw/refs/heads/atlas/Review.html)

## How to read the results

Lean verified 13 conditional conflicts for specified readings and facts. The language scan flagged 16 opposing phrase pairs for separate review. A source record can contain several rules, a historical version, annotations or a repeal. Coverage is incomplete, especially for local codes and private instruments.

[Trace one result from the original texts to the proof](docs/verification.md) · [Review publishers and coverage gaps](docs/sources.md)

## Check this edition

Run from the project root with [Lean 4.19.0](lean-toolchain) and Python 3.11 or newer.

```sh
python scripts/verify_checkpoint.py
```

This builds the Lean library and executables, audits proof dependencies, replays the matched phrases and compares the Lean exports with the map. The optional municipal importer tests use `lxml` and run with `python tests/municipal.py`.

The [main branch](https://github.com/sandsowkd/lean-colorado-laws/tree/main) contains the government text modules and complete phrase scan. The [full archive guide](docs/full-archive.md) covers the full data build and local server.

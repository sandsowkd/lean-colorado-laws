# Colorado law in Lean 4

Explore how Colorado statutes interact with municipal codes, school district policies and HOA rules. Lean checks the consequences of explicitly modeled legal readings and facts.

**[Read the 109 comparisons](CONFLICTS.md)** · [Browse the Lean proofs](ColoradoLaw) · [View coverage](INVENTORY.md) · [Download the offline map](https://github.com/sandsowkd/lean-colorado-laws/raw/refs/heads/atlas/Review.html)

## What did Lean find?

[The register theorem](ColoradoLaw/Findings.lean) identifies **13 conditional conflicts** among the selected scenarios. These depend on which provisions control and how each rule applies. A separate automated scan found 16 opposing phrase pairs. Review found differences in scope or grammar in those pairs.

| Conditional conflicts | Cases | Lean sources |
| --- | ---: | --- |
| [Municipal rules](CONFLICTS.md#conditional-municipal-conflicts) | 6 | [Occupancy](ColoradoLaw/Municipal.lean) · [Accessory units](ColoradoLaw/Housing.lean) · [Bag fees](ColoradoLaw/Review.lean) |
| [School district policy](CONFLICTS.md#conditional-school-district-conflicts) | 1 | [Public record copy fees](ColoradoLaw/Records.lean) |
| [HOA rules](CONFLICTS.md#conditional-hoa-conflicts) | 6 | [Collections](ColoradoLaw/Collections.lean) · [Owner meetings](ColoradoLaw/Meetings.lean) |

For example, with 100 free pages and a hypothetical charge of 40 cents for each additional page, [Lean proves](ColoradoLaw/Records.lean#L52-L73) that the total first exceeds a 25-cent ceiling on all pages at **267 pages**. [Follow the example from source to proof](docs/verification.md).

## Run the checks

Install [Lean with elan](https://lean-lang.org/install/). The project pins Lean 4.19.0. Run from this directory.

```sh
lake build
lake env lean formal/Audit.lean
lake exe screen
```

The first command checks the models, including the exact list of conditional conflicts. The second checks theorem dependencies for unapproved axioms. The third scans all 132,985 extracted phrases. For a short replay, run `lake exe screen tests/fixtures/clauses.tsv`.

```sh
lake env lean --run formal/CheckCorpus.lean
lake env lean --run formal/Stats.lean
```

The first command type-checks every publication module separately and can take several minutes. The second counts physical lines, including blank lines and comments, excluding Lake artifacts.

## What is in this repository?

| Layer on `main` | Contents |
| --- | --- |
| [Models and tools](ColoradoLaw.lean) | 3,826 lines across 34 Lean files, including 57 [HOA protection checks](ColoradoLaw/HOA.lean) |
| [Generated publications](ColoradoLaw/Published) | 77,510 lines across 207 Lean files containing government texts and historical metadata |
| [Source index](sources/records.tsv) | 70,347 entries, including 7,290 judicial entries and 115 private HOA instruments whose full transcripts are in the separate archive |
| [Screening data](sources) | Extracted clauses, citations and deadlines used by the [Lean programs](formal) |

Start with the [Constitution](ColoradoLaw/Published/Title00.lean), [Title 38](ColoradoLaw/Published/Title38.lean) or [2026 session laws](ColoradoLaw/Published/Session2026.lean). GitHub may require downloading larger files to read them.

**Coverage is incomplete.** A [typed source record](ColoradoLaw/Corpus.lean) stores text. Only selected provisions have formal legal interpretations. The [inventory](INVENTORY.md) and [source guide](docs/sources.md) describe missing publications, overlapping jurisdictions and date limitations. Check the operative text and case facts before drawing legal conclusions.

The [atlas branch](https://github.com/sandsowkd/lean-colorado-laws/tree/atlas) preserves the map, browser tests, data importers and [reproduction guide](https://github.com/sandsowkd/lean-colorado-laws/blob/atlas/docs/full-archive.md).

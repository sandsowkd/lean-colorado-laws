# Colorado law in Lean 4

Can a town let six siblings share a house but turn away six unrelated roommates? Can a school district offer 100 free copies and still charge too much?

This project uses [Lean 4](https://lean-lang.org/) to compare Colorado statutes with municipal codes, school district policies, and homeowners association (HOA) rules. In **13 of 109 scenarios**, the two rules conflict under the stated assumptions.

**[Read the comparisons](CONFLICTS.md)** · [Explore the offline atlas](https://github.com/sandsowkd/lean-colorado-laws/tree/atlas#readme) · [Browse the proofs](ColoradoLaw) · [Check coverage](INVENTORY.md)

## Why page 267 matters

Suppose you request paper copies of public records from Poudre School District. Under [one reading of the district’s policy](ColoradoLaw/Records.lean#L164-L187), the first 100 pages are free and the district bills the rest at a hypothetical cost of **40¢ each**. Assume the ordinary state cap of **25¢ per page** applies to the whole request, including the free pages.

| Pages requested | District formula | Modeled cap | Difference |
| ---: | ---: | ---: | ---: |
| 266 | $66.40 | $66.50 | 10¢ under |
| **267** | **$66.80** | **$66.75** | **5¢ over** |
| 300 | $80.00 | $75.00 | $5.00 over |

The bill first exceeds the cap at **267 pages**. [Lean proves this for every possible page count](ColoradoLaw/Records.lean#L52-L66). The symbol `↔` means “if and only if.”

```lean
theorem forty_cent_boundary (pages : Nat) :
    satisfies (.standardPaper pages) (poudreCharge pages 40) = some false ↔ pages ≥ 267 := by
  simp [poudreCharge,satisfies,copyCap, show max 25 40 = 40 by decide]
  omega
```

What the district actually charged is a separate question. [Trace the policy and statute to the proof.](docs/verification.md)

## What counts as a conflict?

For a direct conflict, [both rules must apply](ColoradoLaw/Model.lean) to the same subject in the same scenario. One must prohibit what the other requires or expressly protects. If a key fact is missing, the model can [leave the question open](CONFLICTS.md#unresolved-applicability-or-implementation).

[Lean verifies exactly which 13 comparisons qualify](ColoradoLaw/Findings.lean#L26-L55). The register lists court decisions and two older HOA provisions separately.

| Rule source | Conflicts | Example |
| --- | ---: | --- |
| [Municipal codes](CONFLICTS.md#conditional-municipal-conflicts) | 6 | In [Johnstown](ColoradoLaw/Municipal.lean#L21-L29), six siblings pass the occupancy test. Six unrelated roommates exceed the limit of five even with special approval. |
| [School district policy](CONFLICTS.md#conditional-school-district-conflicts) | 1 | At 300 pages, the [Poudre formula](ColoradoLaw/Records.lean#L72-L73) exceeds the cap by $5. |
| [HOA rules](CONFLICTS.md#conditional-hoa-conflicts) | 6 | In [Woodmoor](ColoradoLaw/Meetings.lean#L29-L46), owners with 20% of the votes can call a meeting under the state rule, but fall short if the bylaws require 25%. |

A [separate scan](CONFLICTS.md#automated-wording-review) flagged 16 pairs of phrases with opposing language. Review found differences in grammar or scope in all 16 pairs.

## Run the checks

Install [Lean with elan](https://lean-lang.org/install/). The [toolchain file](lean-toolchain) selects Lean 4.19.0.

```sh
git clone https://github.com/sandsowkd/lean-colorado-laws.git
cd lean-colorado-laws
lake build ColoradoLaw ColoradoLaw.Published.ClauseCorpus
lake env lean formal/Audit.lean
```

The build checks the proofs, including the exact list of 13 cases, and prepares the parser for the wording scan. The [audit](formal/Audit.lean) rejects proofs that depend on `sorry` or any axiom outside `propext`, `Classical.choice`, and `Quot.sound`.

| To reproduce a result | Run from the repository root |
| --- | --- |
| Replay the 16 phrase pairs on a small sample | `lake env lean --run formal/Screen.lean tests/fixtures/clauses.tsv` |
| Scan all 132,985 extracted phrases | `lake env lean --run formal/Screen.lean` |
| Type-check every [publication module](ColoradoLaw/Published) separately | `lake env lean --run formal/CheckCorpus.lean` |
| Count source files and lines by category | `lake env lean --run formal/Stats.lean` |

## Sources and limits

The [December 2026 snapshot](INVENTORY.md) indexes [70,347 source records](sources/records.tsv), including historical versions, court documents, and repeals. You can browse the [Colorado Constitution](ColoradoLaw/Published/Title00.lean), [Title 38](ColoradoLaw/Published/Title38.lean), and [2026 session laws](ColoradoLaw/Published/Session2026.lean) as Lean data. Only selected provisions have formal interpretations.

Coverage is incomplete. Legal interpretations, effective dates, and facts are inputs to the proofs. Check the [source notes and gaps](docs/sources.md) before applying a result to a real situation.

## Explore the atlas

[Use the offline map](https://github.com/sandsowkd/lean-colorado-laws/tree/atlas#readme) to find a district, change the facts in an unresolved case, or try one of 57 HOA checks. The `atlas` branch also includes the import tools and [full archive guide](https://github.com/sandsowkd/lean-colorado-laws/blob/atlas/docs/full-archive.md).

[![Colorado Law Atlas showing the county map and statewide collections](https://raw.githubusercontent.com/sandsowkd/lean-colorado-laws/atlas/docs/map.png)](https://github.com/sandsowkd/lean-colorado-laws/tree/atlas#readme)

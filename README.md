# Colorado Law Atlas

Pick a Colorado county, see which towns and districts overlap it, and follow a local rule back to its source. The atlas puts **109 comparisons** and **57 HOA checks** from the [Lean project](https://github.com/sandsowkd/lean-colorado-laws#readme) in a single HTML file.

**[Get the offline atlas](Review.html)** · [Read the comparisons](CONFLICTS.md) · [Check coverage](INVENTORY.md)

Follow the atlas link above, click **Download raw file** in the GitHub toolbar, then open the saved `Review.html` in your browser. The map, comparisons, and HOA checks work offline. You only need an internet connection to follow links to publishers.

[![Colorado Law Atlas showing the county map and statewide collections](docs/map.png)](Review.html)

*The full atlas is pictured above. The download replaces the searchable law library with a directory of links to publishers.*

## Three things to try

### Follow a public records request

In **Jurisdiction map**, search for **Poudre** and select **Poudre School District R-1**. Under **Lean comparisons**, open **Poudre · actual costs for standard paper copies**. In this example, the first 100 pages are free and each additional page costs a hypothetical 40¢. [See why page 267 changes the result.](docs/verification.md)

### Fill in a missing fact

In **Conflict register**, select **Needs review** and open **Boulder Valley · consent for grade placement**. The missing fact is whether a principal’s placement decision takes effect over a parent’s objection.

Under **Test the missing facts**, choose **Yes** to see a conflict, then **No** to see why one rule falls outside the scenario. The [published comparison](CONFLICTS.md#unresolved-applicability-or-implementation) stays open. You can try this with all 14 unresolved comparisons.

### Test an HOA restriction

In **HOA rules**, select **Noncommercial yard or window sign**. Answer **Yes**, **Yes**, **No**. Now change just the last answer to **Yes** to make the message commercial. The sign no longer qualifies for this particular protection. Other protections may still apply.

## How to read the map

Dark green means a jurisdiction has a comparison. A comparison can show that rules are compatible, apply in different circumstances, or need more facts. Of the 109 scenarios, [13 show a conflict under the stated assumptions](ColoradoLaw/Findings.lean).

The map uses approximate boundaries. A county overlap alone cannot establish HOA membership or which rules govern a property. The [source guide](docs/sources.md) lists publishers, dates, and gaps in the December 2026 snapshot.

## Verify the atlas data

To check the data bundled in `Review.html`, install [Lean with elan](https://lean-lang.org/install/) and Python 3.11 or newer. This branch pins [Lean 4.19.0](lean-toolchain).

```sh
git clone --branch atlas --single-branch https://github.com/sandsowkd/lean-colorado-laws.git colorado-law-atlas
cd colorado-law-atlas
python3 scripts/verify_checkpoint.py
```

The [verification script](scripts/verify_checkpoint.py) builds the proofs, audits their dependencies, replays the 16 wording matches, and compares the Lean results with the embedded data. A successful run ends with this line.

```text
Verified 109 comparisons, 57 HOA topics, 3905 periods and 4621 mapped entries.
```

<details>
<summary>macOS troubleshooting and additional tests</summary>

If macOS reports `__DATA_CONST segment missing SG_READ_ONLY flag`, clear the local build outputs and rebuild with an explicit deployment target.

```sh
lake clean
MACOSX_DEPLOYMENT_TARGET=14.0 python3 scripts/verify_checkpoint.py
```

The [municipal importer tests](tests/municipal.py) require `lxml`. The [desktop and mobile tests](tests/browser.py) require Playwright and Chromium.

```sh
python3 tests/municipal.py
python3 tests/browser.py Review.html
```

</details>

The [main branch](https://github.com/sandsowkd/lean-colorado-laws/tree/main) contains the government text modules and the complete phrase scan. The [full archive guide](docs/full-archive.md) explains which additional files you need to rebuild the searchable library.

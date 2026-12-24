# Blackwater and Borealis · 23 December 2026

[Compare 28 matched views](index.html) · [Everglades](../Everglades/Pass/README.md) · [Whiteout](../Whiteout/Pass/README.md) · [Camera list](views.csv)

The owner asked for the [Woodlands corrective method](../Woodlands/Pass/README.md) and [Badlands treatment](../Badlands/Pass/README.md) across both regions. The starting captures already include the [furniture pass](../Furniture.md). The exterior, room and terrain records retain their separate camera sets, trial failures and limits. Open the viewer locally and drag the divider, or use Before and After. Owner approval remains open.

## What stayed fixed

| First-roll raid report | Buildings | Starts | Enabled exits | Searchables | Loose | Stacks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Everglades including Eden | 15 | 6 | 1 | 194 | 4 | 273 |
| Whiteout | 60 | 20 | 5 | 332 | 0 | 605 |

The final [survey](../../../../tools/architecture/survey.gd) output matched the earlier files byte for byte. Blackwater used 41,708 bytes and Whiteout 102,153. The Whiteout plant yards have separate entries in the [structure register](../../../Architecture/structures.csv). The [property register](../../../Architecture/coverage.csv) links all 75 buildings to the relevant comparisons. The approved General Store and its visual sources remain unchanged.

## Checks and limits

* The architecture, Everglades, Eden, Whiteout and Badlands encounter suites passed 4,866 assertions. Eight layout checks and 31 architecture Python tests passed. The source check passed with `python tools/architecture/verify.py --phase2-from 0cb14b49`. Plain verification stops at missing Phase 2 evidence starting with `before/perimeter.json`. The historical reader supplied 3,351 absent files, giving live files precedence.
* The [Blackwater measurements](../Everglades/Pass/Ground/README.md#performance-and-limits) include the delayed grass projection and its retest. The [Whiteout profiles](../Whiteout/Pass/Ground/README.md) include the loaded spruce and the later marker-shadow correction. Peak reported video memory increased by about 395 MiB in the Blackwater sample and 373 MiB in the Whiteout sample. Quality settings and view sets differ. A lower-end GPU, full populated raids and exported builds remain unverified.
* The asset catalog reported zero errors and 16 warnings. The separate distance-fade test failed on the shared baked chair. Its revamp shader lacks the shared distance-fade variant. The global material review reported ten failures across 26,328 checks, covering Redline cap, wrap and glove sewing and wear, Rook ammunition wear, and the three wildlife sample finishes. These sources are outside the regional work.
* The [earlier camp check](../Everglades/Furniture/README.md) found nine regenerated exterior meshes that differ on Linux, including at the Badlands baseline. Those baked comparisons remain open. The host lacks two native extensions. Existing navigation edge warnings, UID fallbacks, shutdown resource reports, screened cameras and incomplete continuous distance checks are recorded with each region.

# Phase 2 architectural reconstruction

**Review status — open.** This pass changed 328 of 420 eligible register entries. It retained 92 and excluded another 108 on the three frozen maps. These entries include yards, individual sectors, chart aliases and hub markers. They are not a count of independent buildings. Geometry and gameplay evidence support the changes below. Full visual acceptance is still pending.

[Open the comparison gallery](index.html) · [Read the coverage ledger](../coverage.csv) · [View the protection receipt](protection.json) · [Read test results](checks.txt)

Open the gallery locally in a browser. It contains 4,812 Godot frames including 1,775 pairs. Select a region, search by building number or camera name and use the arrow keys to compare shots. A single image denotes an additional view or an intermediate pass. The archive occupies about 1.1 GiB in the documentation directory, which has a Godot import exclusion.

## Map coverage and review decisions

| Area | Changed / registered | What the player encounters | Outstanding review |
| --- | ---: | --- | --- |
| [Badlands](badlands/README.md) | 235 / 268 | Three dwelling programs, clerestories and receiving porches, six diner kitchens and staff rooms, workshop northlights, sheltered freight doors and hangar glazing. Compare [housing](index.html#badlands/before/164_oblique.jpg), [diner](index.html#badlands/before/150_lounge.jpg), [records](index.html#badlands/before/108_aisle.jpg) and [aircraft bay](index.html#badlands/before/103_front.jpg). | Similar rows of shops and depots, thin yard and personal detail in places, sparse secondary rooms and incomplete close review of special sites. |
| [Woodlands](woodlands/README.md) | 32 / 50 | Revised working farm, shelters, cabin fittings and covered or inset shopfronts. The farmhouse gained a washroom and usable galleries. [Farmhouse](index.html#before/woodlands_approach.jpg) and [36 lots](woodlands/lots/). | Four closed or ruined lots retained. Unique valley sites, station, school, infrastructure and alias retained. Dark rooms, repeated sealed facades and thin alleys need another review. |
| [Everglades](everglades/README.md) | 12 / 15 | Eight occupied or working sites and four wrecks. A follow-up added upper berths with ladders, rails and collision and differentiated seven motel units. [Bunkhouse](everglades/current/bunkhouse_ladder.jpg) and [lodge](everglades/current/gulf_lodge_24_bath.jpg). | The three EDEN buildings retain their existing research, visitor and growing programs. Some motel plans repeat. Path grading, plain secondary offices and a streaming hitch remain open. |
| [Whiteout](whiteout/README.md) | 41 / 60 | Seven service envelopes, one linen-cart correction and 155 serviced rooms across 33 additional blocks. [Laundry](whiteout/after/F06_laundry.jpg), [ward](whiteout/facades/B2-02_room.jpg) and [checkpoint](whiteout/checkpoints/). | Nineteen retained blocks. Some large plant and service rooms remain spare. The staffed route is sensitive to the population and other actors taking stock. |
| [Bunker](bunker/README.md) | 8 / 27 | Working surfaces, storage and staff-side equipment in eight active trade bays. [Staffed views](bunker/staffed/) and [controller walk](bunker/walk/walkthrough.json). | Preserved three other active areas and sixteen reserved markers. Sightlines past pipes and player-built configurations require further checks. |

The first columns of [coverage.csv](../coverage.csv) and the [summary](../summary.csv) retain the original phase-one comparison. Use the `phase2_` columns for this migration. These record intervention, review limits, proof path, prior program, initial search and loose counts, empty storage and source labels with the underlying table. A prior program falls back to the archetype where the original runtime had no room names. See [initial](before/) and [final](current/) JSON for positions and complete seeded contents. The [scene index](../scenes.csv), [exterior register](../structures.csv) and [archetype register](../archetypes.csv) separate child assemblies and historical material from deployed rooms.

## Environmental searches

Seed 1 used each zone's own deterministic raid seed. Both surveys had the same per-zone counts, item quantities, ordering, locks and property allocations. The following totals include exterior sources. Counts describe one roll and include empty compartments.

| Region | Searches | Loose stacks | Item units | Integration evidence |
| --- | ---: | ---: | ---: | --- |
| Badlands | 1,078 | 45 | 1,230 | 1,082 stand and aim probes. 7,840 budget replays. Fridge and tabletop recovery, household reopening, cargo, evidence, saved inventory and four exits. |
| Everglades | 194 | 4 | 1,222 | All authored room placements checked. Player opened and reopened a fridge, bathroom cabinet, tool chest and till. Picked up all four loose stacks once and reloaded after departure. |
| Whiteout | 332 | 0 | 1,031 | Actual focus, hold and re-open checks on 332 sources, including 11 scripted ones. A second roll covered 330. Solo and staffed extraction results appear in [the route log](whiteout/routes.txt). |
| Woodlands | 0 | 0 | 0 | The [exploration contract](../../../tests/test_woodlands_features.gd) requires no raid inventory or exits. Furniture and surfaces stay available for inspection. |
| Bunker | 0 | 0 | 0 | Persistent services, trade and stash use the hub systems. The markers receive no raid draws. |

The physical holder and its roll identifier have different roles. Existing `quick_bag` tables can supply linen storage or personal furniture. They do not instruct the generator to install a duffel. Actual luggage remains in locations such as motel guest rooms and the courier route. Two Blackwater ruins have a single task-specific store. Nine Whiteout service sites have a single seeded compartment, including the checkpoint file cabinet and warming shelter locker. No new guaranteed items were added to them. The reconstruction retains sparse and empty searches intentionally. Opening animations on every merged mesh and all multiplayer sightlines remain unverified.

The [Blackwater test](../../../tools/architecture/searches.gd) found that a closed fridge could block the cooperative host's ray to its own inventory. The [regional override](../../../scripts/world/zone_everglades.gd) links the existing fixture body to its own interactable. Other solids continue to block the ray. The final isolated test clears AI, places the player at sampled positions, uses real focus and hold input, transfers through the normal grid, tries each loose item twice and checks the persisted totals. The network tests exercise separate two-player sessions. They do not simulate two players contesting each individual cabinet.

## Frozen areas and compatibility

Eidolon HQ, Shipping Terminal and Outbreak Perimeter received no edits. The [audit](../../../tools/architecture/protection.py) records the starting Git trees and checks all changes under the game assets, runtime, scenes, map generators and published PEDS data against explicit regional paths. The shared Everglades shell generator, property fitter, inventory code, world shaders, prop library and shared PEDS runtime remain unchanged. The [receipt](protection.json) lists every changed file in that audit. The full before and current JSON files match byte for byte for all three areas, including 60 Eidolon records, five Terminal records and 43 Perimeter records.

The 33 matched protected camera pairs have small image differences. Mean absolute RGB differences averaged 0.64, 0.17 and 0.36 levels out of 255 for Eidolon, Terminal and Perimeter. No pair was pixel-identical. The comparison uses decoded JPEG pixel differences, independently of the Git and deployment checks. The phase-specific freeze does not govern later authorized work.

## Process, ownership and rollback

The supplied [last-haul-architecture skill](../../../.agents/skills/last-haul-architecture/SKILL.md) was read in place. Its SHA-256 was `8138E4F178604B2BE2465CC20629E2A5D979253AF31BB9A4E6AF30D9D4595B0B`. [Patterns](../../../.agents/skills/last-haul-architecture/references/architecture-patterns.md) informed programs and regional choices. [Integration](../../../.agents/skills/last-haul-architecture/references/loot-and-integration.md) informed budget checks. The [quality gate](../../../.agents/skills/last-haul-architecture/references/quality-gate.md) guided repeated renders and reopening the workshop, freight, cabin, lodging, checkpoint and counter reviews. The five regional reports contain the reference comparisons, rejected views and corrective actions. [Repository instructions](../../../AGENTS.md), [world generation](../../world-generation.md) and the [master standard](../../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) now require this workflow.

The geometry is project-authored code and generated project assets using the existing material, mesh and furnishing libraries. External photos, surveys and architectural documents linked in each report were used for study. No external geometry, photographs, textures or downloadable art were incorporated. Existing asset licenses continue to apply. The skill directory was present before this work and was left unchanged.

The starting revision was `c0ebb4b4b2388bd3c977820e56e70f9f7a2fd6fc`. To roll back, restore a region's scripts, generator and generated resources as one unit from that revision, dropping only new files belonging to that change. Keep River Bend's JSON and navigation archive together. Keep the three affected PEDS resources, digests and capture receipts in sync. Do not mix a new campsite generator with old scene meshes. Existing saved profile formats, item IDs, credentials and task anchors require no conversion. Back up subsequent work before rollback.

## Reproduction and acceptance

The [console excerpts](checks.txt) show 664 scripts compiled, 26 Python unit tests across the two local suites, zero placement findings in 1,155 authored rooms and 10,363 passing checks in the seven-suite Godot rerun at a 90 FPS cap. Both two-player raid and trade runs passed. River Bend also passed 1,718 deployment checks and 453 expedition checks after the hangar revision. Its [intermediate deployment record](candidate/badlands.json) and [final record](current/badlands.json) are identical. The [profile](badlands/profile.csv) shows the median camera p95 rising from 6.41 to 7.32 ms on this RTX 4090. The tests ran with other processes active.

Keep these exceptions visible during acceptance.

- A fixed-rate combined suite reported 83 unreachable sources on frozen Eidolon. The separate fixed-rate layout test passed with both the previous and current scripts. Both normal-rate suite runs and an isolated normal-rate check passed. The intermittent failure remains unexplained.
- The material suite reported seven failures with both revisions. The Redline cap, wrap and gloves lack sewing and wear assets. Rook ammunition lacks its wear material. The asset catalogue reported 16 warnings and zero errors. Shared item art stays unchanged.
- Woodlands Low exceeded the 5 MiB texture allowance by 0.833 MiB. The previous receipt also exceeded the allowance on different hardware. Blackwater recorded a 2.4 second first-stream hitch. Godot reported navigation edge and resource cleanup warnings.
- The populated Whiteout seed 13 haul failed on both revisions. The minimum roster was short by one and another actor had already searched the destination. The seed 1 staffed run passed after intermittent stops. See [the paired route traces](whiteout/routes.txt).

Use the project's Python environment for GIS and deployment checks. The architecture verifier uses the standard library. The commands below assume the Godot 4.7.2 console executable is available as `godot`. Run each scene from the project root. The gallery uses stored evidence, so refresh changed views with the regional tools before regenerating ledgers.

```text
python tools/architecture/verify.py
python -m unittest discover -s tools/architecture
python tools/architecture/protection.py
python tools/maps/badlands/audit_interiors.py
python tools/maps/badlands/audit_interiors.py --source
python tools/maps/badlands/test_interiors.py
godot --headless --path . --script res://tests/check_compile.gd
godot --headless --path . res://tools/architecture/allocations.tscn
godot --headless --path . res://tools/architecture/placements.tscn -- perimeter terminal eidolon everglades
godot --headless --path . --fixed-fps 60 res://tools/architecture/searches.tscn
godot --headless --path . res://tools/maps/badlands/prove.tscn
godot --headless --path . res://tools/maps/badlands/expeditions.tscn
godot --path . --disable-vsync res://tools/architecture/survey.tscn -- phase2/current photos extended perimeter terminal eidolon woodlands whiteout everglades
godot --headless --path . res://tools/architecture/survey.tscn -- phase2/current badlands
```

For the River Bend cameras, run `python tools/architecture/cameras.py --phase2` and use `res://tools/maps/badlands/review.tscn` with `-- res://Documentation/Architecture/phase2/badlands/survey_after rooms`. Repeat for `opposite_after`. Keep the pre-migration scripts and data for before renders. Use `python tools/architecture/verify.py --write` to update the index and ledgers after review. The [recorded checks](checks.txt) cover deployment, controller interaction, route sampling, transfers and test limitations. The regional reports distinguish timings measured under concurrent load from frame counts and memory. The remaining visual reviews, performance exceptions and intermittent tests prevent blanket acceptance.

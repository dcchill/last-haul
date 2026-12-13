> Historical reference only. Use the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Phase 3 report: modular asset prototypes

Direction: Stylized Low-Poly Realism (version 3). Plan: [migration plan](ART_DIRECTION_MIGRATION_PLAN.md#phase-3--modular-asset-prototypes). Branch `art/enhanced-realism`.

## Result

| Plan item | Status |
|---|---|
| 1. Check the kit modules against version 3 | Done. Pipe, duct and knob tubes cut from 12–16 to 8 or 12 sides, per the curve rule; chamfers were already single-segment |
| 2. Bring over-budget props under version 3 | Done. `OVER_BUDGET` is empty |
| 3. Compare original, existing and adapted props | Done, `compare` view below |
| 4. Kit gaps, placer, door leaves | Placer and door leaves done; kit gaps assessed, none closed (see below) |
| 5. Time per module and prop | Machine time measured; authoring time is not |

## 1 and 2. Budgets and facets

| Asset | Before | After | Ceiling |
|---|---|---|---|
| Office desk (adapted) | 6,898 | 4,899 | 5,000 |
| Electrical panel (adapted) | 4,800 | 1,899 | 2,000 |
| Storage container (adapted) | 4,500 | 1,900 | 2,000 |
| Wall lamp (adapted) | 1,500 | 580 | 600 |
| Microscope (adapted) | 1,499 | 580 | 600 |
| Medical cart (original) | 2,500 | ≤ 2,000 | 2,000 |
| Ceiling grid module | 1,004 | < 1,000 | 1,000 |

The metal shelving (4,348) and workbench (2,196) are large-class and were never over. The adapted props were decimated harder from their Poly Haven sources (16,000–21,000 triangles for the lamp, microscope and panel); they read correctly at room distance in `props` and `rooms` renders but were not judged at first-person reach. The kit build check now uses the asset's own name for budget lookup (it raised `AttributeError` before).

## 3. Side by side

`review.tscn -- compare` places the game's current prop in front and the kit's version behind it, for desk, filing cabinet, shelving, workbench, medical cart, electrical panel and storage container.

- The existing props are warmer and already carry stock (boxes on shelves, tools on the bench). The kit props are cleaner and cooler, with consistent real scale, and carry no loot or stock.
- The scales match closely, so kit and existing props can share a room without size clashes.
- The existing electrical panel and storage container have no registry prop of the same key, so those two columns show a stand-in crate; the comparison is meaningful for the other five.
- Mixed rooms need a decision for stock: the placer places empty props. Whether to add stock to kit props, or leave dressing to existing small props, is open.

## 4. Placer, door leaves, gaps

**`KitDresser`** (`scripts/art/kit_dresser.gd`). Takes a room rectangle, a kind (`lab`, `office`, `hall`, `utility`), doorway points and rectangles already taken, plus a seed, and returns kit items for `KitLib.merge`. Rules: every footprint inside the room; floor props clear of doorways by 1.3 m and of each other by an aisle of 0.6 m; wall fittings away from doorways; deep props only against walls in rooms wide enough; a tiny room gets fewer props. The result is deterministic per room and seed. `test_kit_dresser` covers these over 1,270 checks. `review.tscn -- rooms:<room>:dressed` shows it on the kit rooms.

Not done: it dresses a rectangle, so L-shaped rooms need splitting; it has not been run against `tools/maps/eidolon/specs.gd` (the generator would read `{rect, kind, doors, occupied}` from each room spec and the fixtures' `mount` height; that integration belongs to Phase 4, and must change the generator, not its output scenes).

**Door leaves.** `Door.apply_kit_leaf(style)` swaps the code-built panel mesh for a kit leaf (`solid`, `glazed`, `security`, `airlock`), stretched to the door's width and height, with the hinge, swing and collision unchanged. No map calls it yet; Phase 4 does, together with `Zone.GEOMETRY_VERSION`.

**Gaps.** Props the Eidolon list needs but the kit lacks, and how Phase 4 should fill them:

| Need | Plan |
|---|---|
| Seating, reception, cafeteria, medical beds, racks | Reuse existing props, rematerialed (prop audit says "reuse as is") |
| Corporate and wayfinding signage | Needs textures that suit the art direction; decide in Phase 4 |
| Desk and bench clutter (papers, monitors, bottles) | Small clutter under 200 triangles, from the shared atlas |

I did not build modules for these without an agreed room list.

## 5. Time

Machine time to build the whole kit, measured with `build.py -- --time` (Blender 4.5.17, this machine):

| Group | Assets | Mean | Max | Total |
|---|---|---|---|---|
| Architecture modules | 98 | 0.04 s | 0.17 s | about 4 s |
| Original props | 4 | 0.1 s | 0.16 s | |

Adapted props: fetch plus adapt of six assets took about a minute, dominated by downloads.

Authoring effort is not measured. As a size proxy, `arch.py` is 661 lines for 98 modules, because variants and heights share generators, and `props.py` is 167 lines for four original props: roughly 40 lines each. Adapting a third-party prop took a one-line change in `adapt.py` (the triangle target) plus a re-run. Recording hours per asset needs the owner's time log or a process change; I have not guessed.

## Verification

- `test_kit`: 2,102 checks, 0 failures. `test_kit_dresser`: 1,270 checks, 0 failures.
- Full suite: 76,482 checks, 24 failures, none in the kit, dresser or door code. They fall in the groups that already failed before Phase 2 (scavenger spawn counts, progression and traits, prop moving parts, the Galil, the brute). One more than the 23 recorded at Phase 2: I could not tell which, since two (`test_variants_change_geometry` on the roll-up garage door, and the Collector navmesh check) are not on the earlier list by name. Neither touches code changed in Phase 3. `check_compile.gd` and the catalog check pass.

## Carried into Phase 4

- Call `KitDresser` and `Door.apply_kit_leaf` from the Eidolon generator; bump `Zone.GEOMETRY_VERSION`.
- Decide stock and signage.
- Minimum-spec machine (D5) still needed before the pilot is measured.

## Commands

```powershell
godot --path . --position -4000,-4000 res://tools/realism/review.tscn -- compare <out.png>
godot --path . --position -4000,-4000 res://tools/realism/review.tscn -- rooms:<lab|corridor|office|plant>:dressed:cutaway:noprobe <out.png>
blender -b --factory-startup -P tools/kit/blender/build.py -- --time
```

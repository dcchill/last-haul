# Bunker construction: implementation report

Status: the system is implemented and tested at the service and scene level. It has **not** been
looked at in a rendered, interactive session (all runs were headless), so the visual feel of the
ghost preview, outlines and finish skins is unverified. See "Not done" below.

## What exists

Build mode in the personal quarters (U), a catalog (Tab) with categories, packed pieces and
interior finishes, freeform placement with grid/surface snapping, nudging and rotation, and these
construction paths: raw materials, component assembly, blueprints (study to learn), equipment
restoration, and trader purchases (delivered packed). Materials are spent at ghost confirmation from
carried items, containers and the stash. Timers are timestamp based and run offline. A finished
timer makes a piece ready; finalizing is manual. Pieces can be relocated for free (supports move
with their parents), upgraded in place, dismantled, or cancelled, always refunding the recorded
consumed items. Storage furniture holds independent containers; the storage browser is a view over
all of them. Walls, floors and ceilings take finishes. Quarters 2 to 4 can be unlocked (dev unlock
or provisional scrip cost). Saves are versioned (6) and recover from damaged data.

The 12-piece proof-of-concept catalog: mattress, wooden crate, metal cabinet, work table, desk lamp,
wall shelf, poster, rug, workbench (upgrades to improved), personal computer, ceiling light, radio
set (blueprint), diagnostic station (restoration), steel locker (purchase). Existing props are
reused where one fits (mattress, crate, cabinet, workbench); seven new low-poly models were made
in `build_models.gd`.

## Decisions and deviations

* **Build key is U**, not B, which is already "dive". Tab opens the catalog only while building.
* **Finishes are skin quads**, 3 mm off the wall, because the bunker architecture is frozen and baked.
* **Expansion rooms** open by freeing the greybox `ExpansionSeal` node at runtime. Nothing in the
  scene file changed. Unlock prices (6000/9000/12000 scrip) are placeholders.
* **Purchased furniture** arrives as an entitlement (packed) and is placed already complete.
* **The stash counts as shared bunker storage**, last in consumption order.
* **New items** (seven materials, a restorable terminal, a blueprint) were added to `data/items.json`
  and loot tables, with category `material`/`blueprint` so "sell all salvage" never sells them.
  Icons were baked and models added in `item_models.gd`.
* **Crafting, computer, radio and medical capabilities are honest placeholders**; their panels say so.
* **Out of scope and untouched:** multiplayer, electricity, deterioration, structural demolition,
  the trading hall, shops (except a furniture box in the existing trader tab) and the surface exit.

## Tests

| Suite | Checks | Covers |
|---|---|---|
| `test_build.gd` | 330 | definitions, placement rules, transactions, lifecycle, persistence, offline timers, relocation, storage, recipes, upgrades, finishes, rooms |
| `test_build_world.gd` | 44 | real hub scene: pieces, collision against the actual greybox walls, seal opening, finish skins, input routing, windows, dev commands, performance |

Also run after the change and green (5357 checks, 0 failures): ui_kit, trading, bunker, bunker_hub,
loop, survival, dev_console, profile_migration, items_thermal, machines, compile, audio, learning.
`check_compile` reports 314 scripts, 0 failures.

**Full suite: not clean, and not caused by this work as far as I can tell.** A full run showed
failures in test_eden, test_water, test_everglades, test_layouts, test_props, test_dpm, test_raid,
test_map_scene, test_ai, test_thermal_scenarios, test_reliability, and the skill/trait/perk/
character suites (for example Eden containers "can be searched", river navmesh, 13 perimeter
scavengers where 10 are expected, `rifle_galil` without a profile, trait counts). They concern maps,
water, movement and character data that this work did not touch, and the working tree also holds
unrelated edits to Everglades scenes and the ProtonScatter addon. I did **not** run a baseline
without my changes, so "pre-existing" is an inference from what was touched, not a measurement. The
run was stopped after about an hour, so a handful of later suites did not report. One real
regression was found and fixed: the new items had no inventory icons (`test_ui_kit`).

## Performance (measured, headless, this machine)

Worst case built by `test_performance_with_a_full_bunker`: 113 pieces, 268 stacked items in
containers, running construction timers, 6 surface jobs.

| Operation | Time |
|---|---|
| Save (serialise, 61 KB) | 16 ms |
| Load and recover | 24 ms |
| First scene sync (creates 113 pieces) | 30 ms |
| Sync with nothing changed | 3.7 ms |
| Scheduler tick (once a second) | 0.4 ms |
| One placement validation | 5.8 ms |
| Storage browser listing | 2.4 ms |
| Catalog status for one piece | 2.1 ms |
| Opening the catalog | 62 ms |
| Scene cost | 524 nodes, 114 meshes, 119 collision bodies |

A profile found one real hotspot: looking up each container's owner scanned every piece, making a
status check 31 ms and the catalog 407 ms. It is now one pass (2 ms, 62 ms). **Not measured:** GPU
frame time, draw calls and memory on a real renderer; headless frames (about 8 ms) mean nothing for
that. The test ceilings are generous guards, not targets.

## Limitations and deferred work

* No rendered-session check of the ghost, outline, finish skins or UI layout. Do this first.
* Pieces are individual nodes, not batched. 113 pieces is fine; a much larger count would want
  `MultiMesh` or merging for non-interactive decor.
* Furniture in the user-facing UI has no thumbnails (list text only); icons exist for items.
* The catalog places one piece at a time; there is no multi-select move.
* Placeholder capabilities: crafting, computer, radio, medical.
* Expansion room prices and the trader furniture price are provisional and need a balance pass.
* The physical architecture check uses a box shape query; very odd furniture shapes are
  approximated by their footprint box.

## Suggested next goal

A rendered validation pass (screenshots of ghost valid/invalid, ready-to-finalize, relocation, a
finished finish skin), then crafting at workbenches so the "crafting" capability does something.

## Changed files

New: `scripts/build/*` (13 scripts), `data/build/*`, `tests/test_build.gd`, `tests/test_build_world.gd`,
nine item icons under `assets/ui/items/`, this folder.
Edited: `scripts/core/profile.gd` (save version 6, `bunker`), `scripts/core/game.gd` (input actions),
`scripts/core/trading.gd` (furniture purchases), `scripts/data/item_db.gd`, `scripts/art/item_models.gd`,
`scripts/ui/hub.gd` (furniture box), `scripts/ui/dev_console.gd` (`bunker`), `scripts/world/bunker_hub.gd`,
`data/items.json`, `data/loot_tables.json`, `tests/run_tests.gd`, `tests/test_profile_migration.gd`.

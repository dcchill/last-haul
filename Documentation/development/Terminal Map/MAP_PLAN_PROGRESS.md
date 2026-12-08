# Shipping Terminal: progress

> **Frozen 2026-12-07.** The checklist below is preserved history/deferred work; normal deployment excludes Terminal. See [current policy/roadmap](../../MAP_DEVELOPMENT_STATUS.md).


Plan: [MAP_PLAN.md](MAP_PLAN.md)

## Stage status

| Stage | Status |
|---|---|
| 1. Ground, water, coastline, roads | **Done** (2026-12-01), not yet playtested |
| 2. Barriers, gate, tree border | **Done** (2026-12-01), not yet playtested |
| 3. Buildings, containers, boats | **Done** (2026-12-01). See "Stages 3 to 7" |
| 4. Extracts and player spawns | **Done** (2026-12-01). The map is now in the hub |
| 5. Walk test | **Done** (2026-12-01) by checks and renders; nobody has played it |
| 6. Real models | **Done as far as the existing prop library allows** (see below) |
| 7. Loot, enemies, lighting | **Done** (first pass, untuned) |

## How to work on the map

All stage 1 positions and sizes are in `tools/maps/terminal/layout.gd`, in sketch pixels. Edit it, then rebuild and check. `<godot>` is the Godot 4.7.2 console executable.

```
<godot> --headless --path . res://tools/maps/terminal/build.tscn
<godot> --headless --path . res://tools/maps/terminal/check.tscn
```
Add `-- --quick` to the check to skip the real-time player runs (about 40 s instead of 8 minutes).

- **The build overwrites `scenes/maps/shipping_terminal/`.** Hand edits to those scenes are lost.
- The zone launches with id `terminal`: `--zone terminal` for map QA, `LH_ZONE=terminal` for the screenshot harness.
- It is in the hub's map list (`Raid.ZONE_IDS`) since stage 4.
- After a later stage changes collision, bump `Zone.GEOMETRY_VERSION` so cached navigation is rebuilt. Stage 1 didn't need it.

## Stage 1: what was built

- **Scale and origin:** 0.25 m per pixel. Play bounds are 462.5 x 400 m (sketch 0,0 to 1850,1600). The world origin is sketch pixel (925, 800).
- **Ground:** grass north of y 665 and concrete port pavement south of it, flat at height 0. Both run 150 m past the bounds as scenery.
- **Coastline:** the plan's four points, carried straight out east and west. It is a vertical quay wall.
- **Water:** surface 1.6 m below the quay, seabed at -4.5 m. It is deep enough to swim, and the infected navmesh stays out of it. A swimmer can't climb the quay. The most they can reach is 0.95 m above the surface, so keep the water well over 1 m below the quay top.
- **Ladders:** three, one on each stretch of quay inside the bounds, none east of the east fence. To get out, swim up to one, face it and press jump. They are placeholder yellow rails and rungs. Positions are `LADDERS` in `layout.gd`. I chose them, so move them freely and rerun the check.

  | Ladder | Sketch pixel | Where |
  |---|---|---|
  | 1 | (180, 1448) | South quay, west of the south boat |
  | 2 | (993.5, 1291.5) | Middle of the diagonal |
  | 3 | (1300, 1135) | East quay, west of the east fence |

  There is no on-screen prompt at a ladder, and ladders aren't on the raid map.
- **Roads:** every road in the plan, in asphalt. The highway runs on to the edge of the scenery ground at both ends. The south street, diagonal and foot of the gate street are one road with rounded corners. Overlapping pieces are clipped so surfaces don't flicker.
- **Markings:** highway with a yellow dashed centre line and white dashed lane lines; access road with a yellow dashed centre line. Port streets are unmarked, as in the sketch.
- **Raid map:** sea, roads, and "North Forest" and "Port" area names. A small triangle of port beside the diagonal has no area tint or name.
- **Temporary spawn:** on the access road facing the gate (`DEV_SPAWN`). Replace it in stage 4.

No barriers, trees, buildings, boats, boat ramps, extracts, loot, enemies or lights.

### Departures from the plan

- The highway runs from x -600 to 2450, not 797 to 1793, so it carries on into the distance (your decision).
- The access road ends at y 684, not 665, so it passes through the open Customs Gate and meets the port north street.
- The south loop is 59.5 px wide, and its centre line is derived from the plan's diagonal and the sketch.

### Files

| File | Change |
|---|---|
| `tools/maps/terminal/layout.gd` | New: the data file |
| `tools/maps/terminal/build.gd`, `build.tscn` | New: generator. Reuses helpers from `tools/maps/everglades/gen.gd` |
| `tools/maps/terminal/check.gd`, `check.tscn` | New: stage 1 checks |
| `scripts/world/zone_terminal.gd` | New: zone class |
| `scenes/maps/shipping_terminal/` | New: generated scenes and meshes |
| `scripts/world/water_ladder.gd`, `scripts/world/map/map_ladder.gd` | New: working ladders, usable on any map |
| `scripts/dpm/dpm_controller.gd` | **Shared player movement:** a swimmer at a ladder and facing it can reach its top. It changes nothing where there is no ladder |
| `scripts/raid/raid.gd` | `zone_scene_path()` also returns the terminal |

Materials are all existing ones (`grass`, `concrete`, `asphalt`, `concrete_dark`, `dirt`, `water`, `road_line`, `paint_white`). No new props, materials or moods; the map uses the default `outskirts` mood.

### Verification

| Check | Result |
|---|---|
| `check.tscn` | 69 checks, 0 failures: ground collision, footstep surfaces and water; no road overlap; no navmesh over water; walking routes to 11 places; 17,946 climb queries along the quay finding nothing climbable; the real player getting out at each ladder (head on and 0.5 m to each side) and failing to 3 m either side of it |
| Same check with the old water height | Failed as it should (17,901 climbable spots), so it does detect a climbable quay |
| Map QA, `--zone terminal` | 0 errors, 0 warnings. This says little for now: there are no spawns, rooms, props or extracts for it to check |
| `check_look.py` | 0 errors, 8 warnings, the same as before stage 1 |
| `map_scene`, `layouts`, `raid` tests | **Not passing.** 8,491 checks, 2 failures, the same as before stage 1: both expect 10 Outbreak Perimeter scavenger spawns and find 13. The log also has the same 110 `SCRIPT ERROR` lines |
| `dpm`, `water`, `everglades` tests | 683 checks, 0 failures. The log has 4 `SCRIPT ERROR` lines at `infected.gd:252` (an infected using a freed raid). I didn't run these suites before the ladder change, so there is no baseline |
| Renders | Aerial plan matches the sketch. Player-height, dusk, fog, screen-effects-off and raid map views reviewed, plus the ladders and the highway. No flicker or gaps seen in still images. At dusk a ladder is faint, even with the flashlight |

The swimming tests used a new character's starting loadout and no injuries. A heavy load makes swimmers sink, and that wasn't tested.

The tests don't load the terminal, and the z-fighting audit (`tools/maps/mesh_audit.gd`) doesn't cover its meshes.

### How it looks now

It is a bare, flat blockout. The horizon is a straight line and the scenery ground's far edge can be seen against the sky. At dusk the ground is nearly black, since there are no lights yet. Stages 2, 3 and 7 should be judged against this.


## Stage 2: what was built

Everything is in `tools/maps/terminal/layout.gd` (sketch pixels) and generated into `scenes/maps/shipping_terminal/districts/barriers.tscn`. Barriers and trees are **placeholder blocks** as the plan says; fences reuse the shared `MapFence` piece at 4 m.

- **Barrier height:** every barrier is at least `BARRIER_MIN_M` = 4.0 m, collision and drawing the same. No stepping stones were added.
- **North fence:** y 675, x from the train to the gate and from the gate to the east bound. It starts at the train, not the plan's x 100, which left a 2.5 m gap. Built in runs of 30 m or less, because a fence stops being drawn when the middle of its run is far away.
- **East fence:** x 1487.5, from the north fence to y 1154 (the plan has 1142; 1154 is where the east boat's near side will be). Past the quay it also reaches the seabed, so nobody swims under it.
- **Customs Gate:** open. Two concrete posts, 5 m tall, either side of the access road (x 1054 to 1115), with a beam over it at 4.9 to 5.9 m.
- **Crashed train:** a smooth curve through the plan's points, 3.2 m wide and 4.5 m tall, in 16 m cars joined by narrower 4 m couplers. It carries on to (70, 1478), 30 px past the quay, and reaches the seabed over the water.
- **Crashed cars:** the plan's two diagonals, carried to both highway edges and 1.2 m into the trees at each end. Each is a row of 4.4 m wreck blocks, 4.0 to 4.15 m tall. They are blocks the full 4 m, not car-sized, so you can't see down the highway past them. Stage 6 decides what they look like.
- **Tree border:** three slabs, 5 m tall, traced from the sketch's dark green (West, North of the highway, East round the bay). Collision is a 1 m mitred strip behind the inner edge, so there are no gaps at bends. The highway's two edges are closed by the same strips. Where the sketch has no trees along the highway (x 826 to 882 south, 878 to 911 north) the slab is extended to fill.
- **Invisible wall:** round the play bounds, from 1 m under the seabed to 20 m. The top is above the navigation bake, so no navmesh forms on it.
- **Raid map:** trees filled, fences, train and cars as lines. The map draws roads over barriers, so the highway is drawn only between the crashed cars and the port streets have a gap at the east fence.
- **Shared change:** `Zone.GEOMETRY_VERSION` 5 to 6 in `scripts/world/zone.gd`, so cached navigation rebuilds. `ZoneTerminal` gains `map_shapes`.

### Departures from the plan

- North fence starts at the train; east fence ends at y 1154 (above).
- The train carries on past the plan's (72, 1397) to (70, 1478), and the east fence past the quay, so neither can be got round by jumping off the quay.
- Cars and trees are solid 4 to 5 m blocks, not car- or tree-shaped.

### Files

| File | Change |
|---|---|
| `tools/maps/terminal/layout.gd` | Barrier data, traced tree edges, helper `train_curve()` and `fences()` |
| `tools/maps/terminal/build.gd` | Generates `districts/barriers.tscn` and its meshes; raid map pieces |
| `tools/maps/terminal/check.gd` | Stage 2 checks, and `-- --quick` to skip the real-time player runs |
| `scripts/world/zone_terminal.gd` | `map_shapes` |
| `scripts/world/zone.gd` | `GEOMETRY_VERSION` 6 |

### Verification

| Check | Result |
|---|---|
| `check.tscn -- --quick` | 59 checks, 0 failures: barrier solid to 4 m along every metre of every barrier (22,000 rays); 16,476 climb queries beside barriers finding nothing; invisible wall unbroken on all four sides at six heights; a flood fill of 396,000 land cells (0.5 m grid, crouching player) reaches only the forest and the port; **with the gate plugged, no port cell is reachable** |
| Mutation test | Trees at 2.6 m, cars at 1.9 m and the north fence cut short: the check failed on holes, 3,500 climbable spots, 45,000 stray cells and the gate bypass, as it should. Layout restored and rebuilt |
| `check.tscn` (full) | 113 checks, 0 failures. Includes the real player jumping into 23 corners and walls and staying on the right side, and 24 swings off the quay round the ends of the east fence and the train, none of which got back onto land on the far side |
| `check_look.py` | 0 errors, 8 warnings, same as before |
| Not run, at your request | Map QA, `map_scene` / `layouts` / `raid` suites, renders. The suites had 3 failures **before** stage 2 (two Outbreak Perimeter scavenger counts, and 30 Perimeter containers out of reach), unrelated to the terminal |

Not looked at: no renders were taken, so nobody has seen the barriers. The z-fighting audit doesn't cover the terminal.

### Things to know

- The check takes about 6 minutes in full; use `-- --quick` (35 s) while editing.
- 2,094 navmesh vertices sit on top of the train, cars and gate beam (nothing can climb up). They are counted apart from the water check.
- Test points exactly level with a corner of a polygon fool Godot's `is_point_in_polygon`; the check nudges them.

## To playtest (stage 2)

- Do the 4.5 m train and 4 m wreck blocks read as barriers, or as walls? Does losing the view along the highway matter?
- Is 4 m of fence too tall to look like a fence?

## Requirements for stage 2 (all met, see Stage 2)

Your decisions are in `MAP_PLAN.md` under "Decisions". What they mean when building:

- **Barrier height:** a standing player can climb 2.05 m, and a jump adds about 0.86 m before HELIX bonuses. Give barrier collision at least 4 m, the height the shared `fence_at()` helper uses. This includes the train and the crashed cars.
- **No stepping stones:** put nothing climbable against a barrier, or players can get over from on top of it. Check this again when containers and vehicles go in (stages 3 and 6).
- **Invisible wall:** round the play bounds, on land and water, including across the highway. It should reach down to the seabed.
- **Train:** carry it from its south end at (72, 1397) past the quay at y 1448.
- **East fence:** swimming round it leads nowhere, as there is no ladder on the far side. Don't add one there. Boats and boat ramps added later must not give a way up there either.

## To playtest

- Is swimming unpleasant enough, without being a certain death? The longest swim to a ladder is about 140 m, from the south-east corner of the bounds: over a minute at normal swimming speed.
- Are the ladders easy enough to find, especially at dusk?

## Still open from the plan

Needed for stage 3, not before:

1. Exact ramp positions along each boat?
2. Are the warehouses and the Collectors Base enterable?


## Stages 3 to 7: what was built

Written 2026-12-01. Everything is generated by `tools/maps/terminal/` from `layout.gd` (positions), `specs.gd` (floor plans) and `dressing.gd` (outdoor props, lights, loot, spawns). New districts in `scenes/maps/shipping_terminal/districts/`: `buildings`, `yard`, `boats`, `dressing`, `encounters`.

### Stage 3: buildings, containers, boats

- **Customs Warehouse A** (118 x 32 m) and **Freight Station B** (86 x 35 m): enterable. Racking halls, loading docks along the street sides, a locked-down bonded cage and offices in A; a cold room, plant room, workshop and stores in B. Floor plans are in `specs.gd`; racks and floor clutter are generated by helpers there. Built with the Everglades shell generator (`tools/maps/everglades/shells.gd`, which now takes an `out_root`, so it can write somewhere other than the Everglades).
- **Collector's compound** (62 x 42 m, centred on the plan's red block): a wall of stacked shipping containers (2 high, 3 at the corners and beside gates) with four gates (N, E, S, W), a watchtower on each corner, and three enterable sheds inside: the Collector's Lair (office, armory, stash), crew barracks, mess and workshop. **It departs from the sketch**, which shows a plain block: the art in `collectors_base.png` shows a container fortress, so I built that.
- **Container yards:** the plan's four container areas are stacks of the existing `shipping_container` prop (423 containers), in touching pairs of rows with 2.6 m aisles and cross aisles. Variants that change the container's size (`alt`, `dent`) are not used, because stacks then float or overlap. Colour comes from remapped materials.
- **Boats:** two stadium-shaped freighters, deck 1.2 m above the quay, hull solid to the seabed so nobody swims under, a deckhouse with funnel and mast at the stern, cargo stacks, and a helipad painted on the east boat. Ramps are at `RAMPS` in layout.gd: the south boat's at sketch x 515, the east boat's at x 1400 (**my choice; the plan left it open**).
- **The east boat's north edge, from x 1450 east and round the east end, is a 6 m wall.** Without it a player on the deck could jump the 4.75 m gap to the quay east of the east fence, which the plan says nobody can reach. The 6 m is taller than the 2-high cargo on that deck, so cargo is no way over it.

### Stage 4: extracts and spawns

- **Insertions:** `highway` (east of the pile-up, facing west), `south_boat` (on the south freighter's deck), `forest` (west lobe). The plan's "south boat (no helipad)" is the south boat.
- **Extracts:** Highway Roadblock (west end of the highway), West Gate (beside the train), Port Helipad (east boat). All always open; the helipad has a 20 s countdown and is very loud. The `MapExtraction`s are in `districts/encounters.tscn`.
- **Hub:** `Raid.ZONE_IDS` now lists `terminal`. New helpers `Raid.zone_title`, `zone_short_name`, `zone_brief`, `zone_exit_lines` and `zone_insertion_ids` replace the Everglades-or-Perimeter tests in `hub.gd` and `main.gd`; `MapInsertion` knows the terminal's ids. `Zone.GEOMETRY_VERSION` is 7.

### Stage 6: real models

- **Crashed cars:** the two rows are now real wrecks (buses, trucks, tankers, vans, with cars heaped on top) drawn over the invisible 4 m collision blocks. The collision is unchanged, so every barrier check still applies.
- **Tree border:** real spruce, fir and dead trees stand on the slabs, so the slabs read as forest; the forest floor has solid trees, bushes, rocks and stumps; the scenery ground round the map carries distant trees so the horizon isn't a straight line. 2,572 plants in all.
- **Train:** each freight car takes a different material in turn. No other detail yet.
- **Gate queue, docks, quay, highway traffic, jersey barriers, sandbags, guardrails, streetlights:** existing props.
- **Not done:** the north and east fences are still the generic `MapFence`; the train is still boxes; the customs gate is still two posts and a beam. None of these has a prop to replace it, and new props are separate Blender work (`references/new_props.md`).

### Stage 7: loot, enemies, lighting

- **Loot:** about 90 searchable containers in the buildings (racking, safes, lockers, desks, the Collector's high-security stash), vehicles and crates outside, crates on both decks, 23 loose-loot spots. Tables are existing ones.
- **Enemies:** 35 infected spawns across the roads, forest, port, quay, buildings and both decks, and 15 scavenger spawns: the compound, with squads of two or one at each gate, and one at the west gate. **The Collector himself is not in the game yet** (no boss kind, backpack, ID or armory key exist), so his lair has a squad (`terminal_collector`) and a high-security stash and nothing else. Scavengers kill a player standing in front of the compound within seconds; that is the intent, but it is untuned.
- **Lights:** about a third of the port's streetlights are lit (sodium pools), plus floodlights at docks, gates and the compound's towers, a helipad glow and red nav lights. Interiors use the Everglades light recipes. All colours are existing practicals.

### Files (stages 3 to 7)

| File | Change |
|---|---|
| `tools/maps/terminal/specs.gd`, `dressing.gd` | New |
| `tools/maps/terminal/layout.gd`, `build.gd`, `check.gd` | Stage 3 to 7 data and generators; new checks |
| `tools/maps/everglades/shells.gd` | `out_root`, and an optional squad id in a room's spawn |
| `scripts/world/zone_terminal.gd` | Insertions, brief, exit lines, districts |
| `scripts/raid/raid.gd`, `scripts/ui/hub.gd`, `scripts/core/main.gd`, `scripts/world/map/map_insertion.gd` | Terminal wired into the hub and raids (small edits in files that already had your uncommitted changes) |
| `scripts/world/zone.gd` | `GEOMETRY_VERSION` 7 |
| `tests/test_terminal.gd` (new), `tests/run_tests.gd`, `tests/test_layouts.gd` | A terminal suite; the terminal added to the layout audit |
| `docs/map_editing.md` | One paragraph on the terminal |

### Verification (2026-12-01)

| Check | Result |
|---|---|
| Map QA, `--zone terminal`, whole map | 0 errors, 0 warnings, no script errors (46 to 49 combat spaces) |
| `check.tscn -- --quick` | 70 checks, 0 failures: includes both boats walkable from their ramps, every start and extract reachable, nothing on the quay east of the east fence reachable from the deck |
| `check.tscn` (full, real player) | Passed (125 checks) on the geometry before the dressing. After the dressing it found real-player-independent problems that were fixed (guardrails and plants beside the tree slabs gave a step up; made guardrails non-solid and kept plants 4 m off the slabs); the full run was not repeated afterwards, only `--quick` |
| `tests/test_terminal.gd` | 636 checks, 0 failures: all 9 insertion-to-extract routes on the navmesh, helipad included |
| `terminal,everglades,layouts,map_scene,raid,ui` suites | 9,587 checks, 2 failures, the same two as before (Outbreak Perimeter expects 10 scavenger spawns, finds 13) |
| Mesh audit on the terminal's baked meshes | 923 boxes, 0 faces fighting; the folder is now in `Audit.DIRS` |
| `check_look.py` | 0 errors; the terminal adds no warnings |

### Things to know

- Run `check.tscn` in full once more before relying on the barriers: it takes 8 minutes.
- The screenshot harness's player is killed by the compound's scavengers within seconds. Use `map_qa --shots --view` to photograph it.
- Not looked at in renders: the boat decks at dusk, the warehouses' interiors in light, the west gate and the helipad close up.

## To playtest (stages 3 to 7)

- Is the compound too deadly for the loot? Is the helipad worth the walk?
- Does the 6 m wall on the east boat read as part of a ship?
- Are the container yards easy to get lost in, and do the infected find you in them?
- Dusk: do the lit streetlights and floodlights make pools you can navigate by?

## Follow-up pass (2026-12-02)

- **Train:** real rolling stock on track (`tools/maps/terminal/rolling_stock.gd`): box, tank, container and hopper cars, wreckage in the couplings, and the locomotive hanging off the quay. The blocks that make it a barrier are unchanged.
- **Vehicles:** none stand on the port's streets, and `_settle` refuses to put one there. The highway and gate queue keep their traffic.
- **Containers:** 27 walk-in containers with loot (`open_container.gd`; `OPEN_SHARE` in `build.gd`).
- **Warehouses:** 101 loose-loot spots (`LOOSE_AREA_M2` in `dressing.gd`), and a grid of lamps over the halls and docks (`light_grid`, `light_gain` in `specs.gd`).
- **Atmosphere:** `harbor` and `pines` moods, a lower sun and more sky light (`ZoneTerminal._environment`), more lit streetlights.
- **Rotation:** `tools/maps/rotation_audit.tscn` checks furniture on all three maps.
- `Zone.GEOMETRY_VERSION` is 8.
- Not playtested. The full `check.tscn` (real player) was not rerun, only `--quick`.

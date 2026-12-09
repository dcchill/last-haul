# Map 02: Blackwater Everglades

> **Active flagship, 2026-12-07.** Everglades First retains this geography and identity. The next production slice is Bait & Tackle Marina; this milestone does not regenerate scenes or rebuild terrain. See [current policy/roadmap](../../EVERGLADES_ROADMAP.md).


Plan: `new map plan.png` (its legend is the authority). Mood reference: `realistic_river.png` (its legend, spawns and extracts are examples only).

## Brief

**Story.** A Gulf-coast fishing camp that people used as an unofficial way out during the outbreak. The warehouse was a cold store turned supply depot. Boats ran aground trying to leave, and the camp was abandoned mid-loading.

**Look.** Humid, overcast and silted: olive-green fog, dull sand, a near-black sea, rusted tin roofs and faded paint. Water is murky, with lilypads, duckweed, grass rafts, sawgrass and cattails. Every tree is a palm.

**Rivers.** Main channels are deep enough to swim. Infected stay out of water more than 0.35 m deep, so they cross by the footbridges, the highway bridge and four fords. A ford is marked by painted stakes on both banks and stones breaking the surface.

**Exits.** Both ends of the highway. If you deploy at one end of the road, that end is sealed. The southeast airboat landing exists in about half of raids and is loud.

**Not built:** boat driving, wildlife, new enemies, new loot tables.

## Scale and coordinates

425 x 375 m, 0.25 m per plan pixel: `x = (px - 851.5) * 0.25`, `z = (py - 750) * 0.25`. East is +X and north is -Z.

| Feature | (x, z) m |
|---|---|
| Gulf Cold Storage (warehouse) | (-174, 16) |
| Bait & Tackle Marina Store | (-51, -122) |
| Cook Shack | (-72, -109) |
| Collapsed Pier Shack (wreck) | (-118, -151) |
| Boarded Roadside Shack (wreck) | (-187, -120) |
| Family Cabin | (16, -60) |
| Wrecked Net Shed | (38, -53) |
| Burnt Smokehouse (wreck) | (16, -21) |
| Crew Bunkhouse | (44, -20) |
| Boat Repair Shed | (67, 14) |
| Gulf Lodge Motel | (129, 54) |
| Wildlife Ranger Station | (-6, 54) |
| Watchtower | (-200, -20) |
| Beached trawler | (-45, -161) |
| Island boat | (-65, -46) |
| Southeast workboat | (162, 134) |
| Highway bridge | (-84, 47) |
| West footbridge | (-128, -87) |
| East footbridge | (43, 76) |
| Ford, island north | (-69, -77) |
| Ford, island south | (-65, -34) |
| Ford, island east | (-24, -40) |
| Ford, southeast river | (118, 132) |
| Rare loot: warehouse vault | (-193, 6) |
| Rare loot: island | (-57, -58) |
| Rare loot: east beach | (139, -19) |
| Rare loot: southeast wreck | (161, 130) |
| Insertion: southwest grove | (-194, 109) |
| Insertion: highway north | (-190, -94) |
| Insertion: highway south | (68, 168) |
| Insertion: north beach | (-21, -129) |
| Insertion: southeast grove | (162, 96) |
| Exit: north highway roadblock | (-197, -102) |
| Exit: south highway roadblock | (78, 175) |
| Exit: airboat landing | (141, 120) |

## Buildings

All twelve use a PBR look chosen per building (`"look"` in `specs.gd`, drawn by `timber.gd`): timber for the houses, motel and ruins, ribbed metal for the boat shed, painted masonry for the ranger station, concrete panel for the cold store. `"walls"` in a spec places free-standing cover (counters, half walls, fallen beams, freezer bays); add cover there, not as new rooms.

| Building | Story the layout tells | Fight it offers |
|---|---|---|
| Cold Storage | Last trucks half loaded; the night shift camped in the canteen | Uneven rack lanes with a cross aisle, freezer bays, a toppled rack; the vault is a detour |
| Gulf Lodge | A queue for the boats; people sleeping in the diner | En-suite rooms; a corridor barricade forces the way through rooms 3 and 4 |
| Ranger Station | An aid post overrun the first night | Sandbagged entry, curtains, a staff loop through armory, briefing and break room |
| Boat Repair Shed | Engines stripped to keep one boat running | Block-walled work bays, hulls as cover, an office window over the floor |
| Crew Bunkhouse | Crews who ran people out and did not all return | Locker-screened bunks; the dorms interconnect |
| Family Cabin | Packing interrupted; the sofa turned to the front door | Loop through hall, small bedroom, mud room and main bedroom |
| Cook Shack | Service stopped mid-shift | Serving counter, overturned table, loop through kitchen and pantry |
| Ruins (four) | Each shows who sheltered there last | Broken walls and fallen timber |

Rebuild without touching the bait store with `-- --only=<names>`.

## How it was built

`tools/maps/everglades` generated the scenes in `scenes/maps/everglades` from the traced plan (`layout.gd`), the floor plans (`specs.gd`) and the outdoor dressing (`dressing.gd`):

    <godot> --headless --path . res://tools/maps/everglades/build.tscn

Running it again **overwrites every scene in `scenes/maps/everglades`**. Either keep making changes in these three data files, or stop using the generator and edit the scenes in Godot.

Doors on this map are 1.55 m, not the usual 1.15 m. Its buildings stand at angles to the navmesh grid, which closes a narrower doorway.

The garden and waterside dressing props are a separate scene, `field_props.tscn`, written by `res://tools/maps/everglades/field_props.tscn`, which measures each spot on the built map. Run it again after buildings or terrain move. The map generator rewrites `everglades.tscn`, so afterwards add the `FieldProps` instance back.

QA waivers: `qa_waivers.json`.

## The wilds (western and southern extension, 2026-12-09)

Plan: `wilds plan.png` (greyscale is the first map). The map is now 625 x 625 m, `Rect2(-412.1, -187.5, 625, 625)`; `x = px * 0.25 - 412.1`, `z = py * 0.25 - 187.5` on the 2500 px plan. It is wilderness only: cypress swamp to the west, mangrove shores and two lakes to the south, palm hammocks on dry ground, a pond with an island, seven marked fords and a few abandoned camps. Both highway roadblocks stand at the new ends of the road, and `lake_camp` is a sixth insertion.

**Editing by hand.** Every plant and camp prop is its own node in `scenes/maps/everglades/wilds/`. Open one of those scenes to move, add or delete props: the ground, rivers and road appear underneath as a preview (`MapBackdrop`), which is never saved. `life.tscn` holds camps, loot, infected, the insertion and raid-map labels; `backdrop.tscn` the trees beyond the walls.

`tools/maps/everglades_wilds` built it (`plan.gd` holds every position):

    <godot> --headless --path . res://tools/maps/everglades_wilds/build.tscn

A rerun keeps existing vegetation scenes unless given `-- --force`. It always rewrites `roads.tscn`, `crossings.tscn`, `life.tscn` and the `Wild*`/`Pond*` terrain channels, so hand edits to those are lost; edit `plan.gd` instead, or stop running it. Do not rerun `tools/maps/everglades`: it would overwrite the grown terrain, markers and map scene.

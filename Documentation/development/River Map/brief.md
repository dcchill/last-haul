# Map 02: Blackwater Everglades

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

## How it was built

`tools/maps/everglades` generated the scenes in `scenes/maps/everglades` from the traced plan (`layout.gd`), the floor plans (`specs.gd`) and the outdoor dressing (`dressing.gd`):

    <godot> --headless --path . res://tools/maps/everglades/build.tscn

Running it again **overwrites every scene in `scenes/maps/everglades`**. Either keep making changes in these three data files, or stop using the generator and edit the scenes in Godot.

Doors on this map are 1.55 m, not the usual 1.15 m. Its buildings stand at angles to the navmesh grid, which closes a narrower doorway.

QA waivers: `qa_waivers.json`.

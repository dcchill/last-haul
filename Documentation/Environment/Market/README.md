# Main Street General Store

**Phase 1 approved. [Original owner references](../../Architecture/Benchmark).** [Compare four matched views with the photographs](index.html) · [Before on the left, after on the right](comparison.jpg) · [28-second walk](walk.mp4) · [Route log](walk.json)

The recovery brief replaces the earlier three-map execution order. The store was the single Phase 1 installation. The owner authorized Woodlands for Phase 2. The supplied rejected approach and interior established the problem. Both comparison columns are fresh captures of the playable raid. The optional Short stills were absent. Pond Eddy, Pripyat, Fort Dade, Bodie and the supermarket informed the design, along with the revised Station 07 doorway and office and the lower goods wear study. The viewer credits the four photographs it reproduces. None entered the game.

## Site and replacements

From baseline `74235c0b`, Raid loads `zone_woodlands` and `cove_settlements` places the 10 × 10 m east-facing property at (−2156, 221.90, 265). In [cove_building.gd](../../../scripts/world/terrain/cove_building.gd), only General Store branches to the new kit before the legacy builders run. Placement still uses the site title, rotation and surveyed floor. The shop trades as Mill Creek Grocery & Feed, established in 1912. The map keeps its original name.

| Rejected source | Installed replacement |
|---|---|
| Flat boarded `_shop`, `_window` and oversized `cove_frontage.display` | [Store shell](../../../scripts/world/terrain/cove_store.gd) and `market/storefront.glb` with brick reveals, cut loft and clerestory windows, stone sills, recessed display glazing, cornice and drained canopy. The locked receiving assembly remains. |
| Short `_street` slab and hard dirt edge | Jointed concrete on the 10–17 cm fall to the street. [Road and shoulder](../../../shaders/cove_market_ground.gdshaderinc) blend scanned asphalt and leaf gravel into the delivery turn. |
| Six sparse `valley_props.glb` racks from `fidelity/equipment.py` and generic counter | [Shop fixtures](../../../scripts/world/terrain/cove_market.gd) and `market.glb` with 12 wall bays, a double-sided island, single clerk's station, delivery cases, interrupted restock and rationed goods. |
| Dark pendant discs, oversized brick and `floor_oak` | Local fluorescent reflectors and fill, glazed openings, worn boards, limewash and correctly scaled masonry. The street lighting, exposure and regional grade stay unchanged. |
| Repeating `_regrow` tufts and angular DEM trees | [Local planting](../../../scripts/world/terrain/store_verge.gd) reserves both near and far scatter. Wind and rain affect the firs, shrubs, nettles, grass and ferns. The 39 trunk colliders leave both service lanes open. |

The [catalog](../../AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) records the CC0 acquisitions and rejected shop candidates. The background shell lacked a usable interior, the stockroom rack lacked retail hardware, one shelf kit required login and the double checkout blocked circulation. [Editable sources and credits](../../../assets/terrain/cove/CREDITS.md) cover the Blender MCP rebuild and scan conversions.

## Retest

The first walk caught a door leaf in the route. The rehung door clears the 1.35 m entry. The first render showed white reflections, a bare pole cutout and a straight pavement seam. Corrected glass, planted verge and a tapered ground blend survived reloading. The final shelf check added contact occlusion from the actual seeded stock positions. Shallow crossfall caused unstable foot rotations on the level floor. The shared foot solver now uses normalized linear interpolation only for nearly parallel normals.

All 19 controller targets were reached on the ground, including the two aisles, staff side, return through the entrance and rear lane. The silent HUD clip covers the first 15. Also reviewed the reverse, side, roof, receiving and threshold views and repeated the street and interior at dusk, night and overcast. Four starts, seven dormant supports, closed loft, blocked rear door and exploration-only rules remain. No active loot or extraction was added. Meadow retains the PEDS pilot.

## Cost and open checks

Godot 4.7.2 Forward+ Vulkan, RTX 4090, Ultra, 1920 × 1080 at 1×, 80° vertical, 10:15 clear, exposure 1.31, sun 3.24, ambient 1.03, 200 m shadows, SSAO, SSIL and SDFGI enabled. The [before](before/manifest.json) and [after](after/manifest.json) camera origins, bases and conditions match. Each row covers 100 warm frames. These isolated samples do not predict performance on other hardware.

| View | Mean frame ms, before → after | p95 ms | GPU ms | Draw calls |
|---|---:|---:|---:|---:|
| Street | 7.26 → 9.65 | 13.58 → 17.79 | 2.61 → 6.07 | 2,740 → 4,646 |
| Door | 5.63 → 9.86 | 11.49 → 16.18 | 2.99 → 5.99 | 2,610 → 4,248 |
| Interior | 3.89 → 7.63 | 7.62 → 13.36 | 2.97 → 5.88 | 2,548 → 4,057 |
| Stock | 4.01 → 8.18 | 10.96 → 13.18 | 2.67 → 6.46 | 2,739 → 4,300 |

The street rose from 1.61 to 4.98 million submitted primitives and used about 144 MiB more video memory. Check foliage cost, practical shadows and lower tiers before scaling up. Distant angular crowns, adjacent lettering and older grass remain visible beyond the property. The merchandise still repeats more regularly than the studies. Multiplayer and populated raids were untested. Linux lacks the latency/upscaling and native scav extensions here. Upscaling and population were off.

The architecture verifier used `--phase2-from 0cb14b49` for missing historical files. The catalog has 16 existing warnings. Godot compiled 698 scripts and passed 1,550 checks across player body, Woodlands, architecture and roads. Separate runs reproduced the same chair fade failure and seven Redline clothing and Rook ammunition finish failures with baseline scripts.

To repeat, run Godot from the project root with `--resolution 1920x1080 --disable-vsync --audio-driver Dummy res://tools/environment/regional.tscn -- /tmp/store-review woodlands market`. Append `inspect` for the alternate views. For the walk, add `--fixed-fps 60` before the scene path, use a fresh output folder and append `walk clip` in place of `inspect`. Encode the numbered frames at 30 fps.

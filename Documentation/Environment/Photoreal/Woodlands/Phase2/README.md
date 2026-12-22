# Woodlands · Phase 2

[Open the 24 matched gameplay pairs and survey sheets](index.html) · [Approved reference](../../../../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md#approved-visual-standard) · [Property ledger](../../../../Architecture/coverage.csv) · [Sector and route ledger](../../../../Architecture/structures.csv) · [Capture records and timings](frames.json)

22 December 2026. Woodlands only. Before is the working Phase 1 game, including the approved General Store. After uses the same Godot cameras in the revised game. The four original store images remain the owner-approved standard. These new views record a production review. The owner has not graded the rollout.

The property ledger covers 26 Settlements lots, ten other houses, six Valley sites, the school, Station 07, five crossings or closures and one map alias. Covered Market points to Small Town. The companion structures ledger includes the 60 existing kilometre sectors, 20 paved and 20 gravel road IDs, four insertion posts and the secondary paths and crossings. A sector or road row represents one view at the recorded coordinates. It cannot establish visibility from every clearing or continuous passage along an entire route.

## What changed on the ground

Use the [source and license register](../../../../../assets/terrain/cove/CREDITS.md) for authors, scales and asset links. The [converter](../../../../../tools/maps/woodlands/woodlot.py) checks the file digests from Poly Haven. Seven more material sets and eleven models entered the [acquisition catalog](../../../../AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx). Existing approved store assets stay in their original directories.

Run `python tools/maps/woodlands/woodlot.py CACHE` from the project root with the approved store verge installed. A separate rebuild from the cached downloads matched all 78 source assets under `assets/terrain/cove/woodlot` by SHA-256, including distant trees and current.png. This excludes Godot import sidecars. The build used Python 3.12, NumPy 2.5.5, SciPy 1.18.1, Pillow 13.0.0 and meshoptimizer 0.2.30a0.

| Removed from Woodlands | Replacement and use | Matched inspection |
|---|---|---|
| Repetitive `cove/sward`, `duff` and `earth` JPG sets from leafy_grass, forest_leaves_03 and forest_ground_04 | grass_ground, forest_leaves_02 and forest_ground_06 in [SOIL](../../../../../scripts/world/terrain/cove_woodlot.gd). Different scales for litter and worn soil, with rotated leaf patches. Apply to every DEM tile and the bunker fill. | [Open valley](index.html#plain), [floor under trees](index.html#stand), [rear bank](index.html#eidolon_bunker_bank_rear) |
| Shared asphalt and gravel triples under `assets/materials`, including low-detail shoulder and school surfaces | asphalt_02 on main roads and aprons, gravel_floor_03 at shoulders, gravel_road on logging routes and drives. Preserve the approved shop's scattered gravel and the existing crack mask. Signed feature channels separate the two road classes. | [Gravel](index.html#road_07), [main road](index.html#road_03), [settlement edge](index.html#turn), [school](sites-8.jpg) |
| Soil stretched over slopes and streambeds, concrete and gravel on built outcrops, earth_n on water | mossy_rock on exposed faces, gravel_stones along channels, rock_moss_set_01 on banks, ridges and the bridge. Preserve the scan UVs. Use the same triangles for rock contact. Use current.png for water ripples. | [Channel](index.html#shingle), [slope](index.html#sector_a3), [headwaters](services.jpg) |
| `cove_plants._tree`, `_valley_tree`, `_distant`, pine bark, flat boughs and painted crown cards | Two fir_tree_01 selections and tree_small_02 with age, scale and habitat variation. Five species indices share three near silhouettes. Bake three bearings of each for the matching far tree. Existing trunk tests use the same seeded transforms as the stream. | [Crown](index.html#skyline), [lookout](index.html#lookout), [Low](low.jpg) |
| Tuft, sedge, fern, shrub, sapling, snag, scattered stone, bramble and the far tuft in cove_plants and cove_bramble | The 23 [BED slots](../../../../../scripts/world/terrain/cove_woodlot.gd) bind grass_medium_02, grass_bermuda_01, curved blades, fern_02, shrub_02, nettle_plant, fallen trunk, cut stump, branch sprays and three mossy rocks. Young trees use scaled crowns. The reduced bermuda group sod2 spans the next band. | [Ground and canopy](route.jpg), [sectors A–C](land-1.jpg), [D–F](land-2.jpg) |
| Fixed dry_grass_tufts, flattened_grass_patch, weeds_through_pavement and foundation_broadleaf_weeds | Reuse rooted Woodlands meshes in yards, mill, school, market and intake. Preserve scale and shade at the base of walls. Keep open access through the verges. | [Drives](drives.jpg), [work sites](sites-9.jpg), [posts](station.jpg) |

The [DEM](../../../../../scripts/world/terrain/dem_terrain.gd) feeds the same [material](../../../../../shaders/dem_terrain.gdshader) to near and far tiles. Roads use copies with distinct ribbon settings. Diffuse maps are color data, OpenGL normals and packed AO/roughness are linear. The [foliage shader](../../../../../shaders/cove_woodlot.gdshader) handles crown and ground fade, cloud cover, wind and wetness. Tier and distance controls still determine the handoff. The historical canopy generator does not write the Woodlands stream. Preserve the legacy files for rollback, Blackwater and alpine dependencies. Bounds records for old props do not instantiate them.

Two grass trials still read as isolated tufts. The replacement uses shaped, tapered stems alongside rooted stolons. An early gravel pass revealed shiny asphalt at the fringe. Rechecked [all 40](road-1.jpg) [midpoints](road-2.jpg) after splitting paved distance from general road distance, mixing loose stone with wheel wear and changing the dry response. Shallow uphill drainage cuts affect the same elevation grid as collision. The bunker initially showed a sharp green patch against the slope. Sharing terrain projection and rooting foliage on the fill resolved the seam. The rear check uses local terrain height.

## Buildings and access

The store's [four approved images](../../../../Architecture/Benchmark/) govern approach, useful room layout, opening depth and handling detail. Regional studies include [Pond Eddy](https://commons.wikimedia.org/wiki/File:Abandoned_motel,_Pond_Eddy,_NY.jpg) for roadside frontage, [Bodie](https://commons.wikimedia.org/wiki/File:Bodie_September_2016_026.jpg) for shelf groupings and [domestic work areas](https://commons.wikimedia.org/wiki/File:Kitchen_and_Living_Room_Singlewide.jpg) for the kitchen and sitting room. See also the [previous Woodlands site studies](../README.md#study-material) and [Station 07](../../../../Woodlands/station07/README.md).

| Family | Problem and production decision | Retest |
|---|---|---|
| Main Street | Eight former generic shops now use [fitted plans](../../../../../scripts/world/terrain/cove_commerce.gd) with recessed entries, signage, glazing, masonry returns, upper floors or caps, service openings and roof equipment. Retain the approved store, chapel, closed rooms and hotel damage. | [West](sites-1.jpg), [east](sites-2.jpg), [afternoon](doors.jpg). Use party alleys in narrow gaps where a generic side camera entered the next building. |
| Diner, pharmacy and Small Town | Separate lunch counter, vinyl seating, dishes and kitchen from the pharmacy's drop-off, prescription bays and labeled packages. Replace generic valley shelving with six fitted dry-goods sections. Preserve the produce aisle. | [Rooms](rooms-1.jpg), [counters, stock and lift](counters.jpg) |
| Farm, barn and sheds | Replace the sparse parlor and repeated yard with domestic furniture, a wash ledge and study light, drive and gate openings, a coop run, baling area, field rows and tractor. Five static road vehicle bodies use old deployment bounds. | [Farm](sites-3.jpg), [rooms and machinery](farm.jpg), [service interiors](rooms-3.jpg) |
| Cabins, houses, outbuildings and ruins | Retain the porch, hearth, local siding and ruined breaks. Use worn plank floor where compatible, cupboard, work and sleeping areas by use, boundary rails, orchard and nineteen mapped paths or drives. The second interior review found repetitive tabletops. Added supported kitchenware, radio, potting or paperwork details and a light over the Potter table. | [Ridge](sites-4.jpg), [roadside](sites-5.jpg), [cottages](sites-6.jpg), [utility](sites-7.jpg), [rooms](rooms-2.jpg), [tables](tables.jpg). Foliage obscured two overhead views. [Lower checks](pitches.jpg) show the intact pitch and burned remains. |
| School, relay, intake, mill, bunker, station and crossings | Retain the school room plan, relay equipment, quarantine routing, mill infeed and station fit. Carry the shared paving, foliage, lighting and wall changes through their actual consumers. Keep all four insertion assemblies and route closures. | [School hall and rooms](school.jpg), [entrances](sites-8.jpg), [industrial sites](sites-9.jpg), [Station 07](station.jpg), [crossings](services.jpg) |

The free-model review found usable scanned seating, cabinet, bedrock and woodland assets. The [booth](https://sketchfab.com/3d-models/diner-booth-00110b996d944a658db8f24c6ccf36ec) and [shelf](https://sketchfab.com/3d-models/cc0-shelf-be65a23f029e439a85bdbd71ad728ab6) did not resolve the required aisle, installed millwork and compartment fit. The [vehicle pack](https://sketchfab.com/3d-models/39-low-poly-vehicle-free-9367540f55db4ab79fcad2f9fd4a45cd) lacked the needed close profiles. The [tractor](https://sketchfab.com/3d-models/tractor-massey-ferguson-35-050da96352c44d4b8ebaeceda76f6b0a) served as a proportion study. No files from these listings were incorporated. The [shop and seating library](../../../../../tools/maps/woodlands/main_street.py) and [vehicle library](../../../../../tools/maps/woodlands/fleet.py) were authored through Blender MCP. Stock and props remain display geometry. Woodlands still has four starts, zero raid supplies and zero extractions. The Meadow pilot retains its published material bindings.

## Gameplay, cost and limits

Godot 4.7.2, Vulkan Forward+, RTX 4090, Ultra, 1920 × 1080 at native scale, 80° vertical field of view, 200 m shadow range. The survey uses the live raid scene with fixed player-height camera stations, no population and a fixed clear 10:15 morning. The [roof diagnostics](sites-1.jpg) use elevated cameras. The [weather set](conditions.jpg) repeats the road, forest and office in late sun, night and overcast. [Six Low views](low.jpg) use 0.67 internal scale. The photo sheets only resize and label captured frames. All 501 paired stations retained in [frames.json](frames.json) matched their baseline eye, basis, field of view and recorded lighting. The gallery preserves 24 full-resolution pairs. The Low sheet is additional.

The same controller inputs reproduced the baseline's 19 grounded shop stops and all 15 [rain-route samples](insertion.jpg). The store walk entered both aisles, reached the staff side, left through the front and reached the receiving lane in 2,469 physics ticks. The northeast insertion walked 18.1 m out, turned and ended 4.1 m from the starting point at 14 seconds. It switched from Ultra to Low and then High. The rain route is a short test. No full-map traversal or drivable vehicle test was performed.

Each performance station took 100 warm samples after 65 placement frames and 32 settling frames. Summary values are medians across the 18 paired stations. Each p95 belongs to one station.

| Station | Mean ms before → after | p95 ms before → after | GPU ms before → after |
|---|---|---|---|
| All 18, median | 7.88 → 8.31 | 11.95 → 12.49 | 3.37 → 6.27 |
| General Store approach | 9.13 → 12.03 | 15.15 → 19.86 | 5.93 → 7.33 |
| Diner | 7.48 → 9.02 | 12.19 → 12.48 | 4.07 → 6.17 |
| Pharmacy | 6.63 → 8.09 | 10.22 → 11.17 | 2.77 → 4.74 |
| Farmhouse | 8.41 → 9.01 | 12.51 → 15.01 | 2.69 → 4.45 |
| Forest stand | 4.47 → 7.86 | 7.91 → 9.06 | 3.56 → 7.59 |
| Station road | 5.76 → 9.25 | 12.79 → 15.07 | 3.74 → 6.78 |
| Mill track | 6.82 → 7.68 | 10.78 → 12.16 | 3.16 → 5.54 |

Median reported video memory rose by 197 MiB, primitives from 1.72 to 3.53 million and draw calls from 2,059 to about 2,242. The store approach, office and store interior each exceeded 16.67 ms at p95. This hardware and short sample do not establish a sustained 60 fps floor.

### Reproduce

Use the Godot 4.7 executable from the project root. Give each capture run a fresh external directory. The harness writes only the survey profile in its user data directory. The [survey file](survey.json) contains the original poses. The [Woodlands extension](../../../../../tools/environment/woodlands.gd) derives more poses from the installed lot transforms, road polylines and sector grid.

```sh
python tools/architecture/verify.py --phase2-from 0cb14b49
python tools/assets/check_catalog.py
godot --headless --path . --script res://tests/check_compile.gd
LH_SUITES=woodlands_features,architecture,roads,player_body godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
LH_SUITES=everglades,whiteout,map_availability godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy res://tools/environment/regional.tscn -- /tmp/lh-woodlands/survey woodlands range preview all_views sectors roads farmhouse_front farmhouse_clapboard general_store_service
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy res://tools/environment/regional.tscn -- /tmp/lh-woodlands/timed woodlands range states select forest road office stand understory verge pasture turn bank trace plain grade general_store_approach general_store_inside cove_diner_inside pharmacy_inside farmhouse_inside hay_barn_inside
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy --fixed-fps 60 res://tools/environment/regional.tscn -- /tmp/lh-woodlands/rain woodlands walk
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy --fixed-fps 60 res://tools/environment/regional.tscn -- /tmp/lh-woodlands/store woodlands market walk
```

The architecture verifier and its 15 unit tests used 3,351 missing historical files from Git revision `0cb14b49` in temporary storage, with working files taking precedence. The [Woodlands check](../../../../../tools/architecture/woodlands.py) runs within that verifier. It audits the four reference digests, source paths, scan channels, generators, mesh names, lots, access and actual survey IDs. [Godot checks](../../../../../tests/test_woodlands_features.gd) additionally load the resources and test ground, stream, far trees, rain, PEDS installation, movement and collision. There were 701 compiled scripts, 1,947 primary assertions and 4,471 shared-map assertions with zero failures. The catalog reported zero errors and 16 existing warnings.

### Outstanding checks

1. **GPU cost on Ultra.** Profile foliage overdraw, shadow passes and near mesh reduction in [dem_terrain.gd](../../../../../scripts/world/terrain/dem_terrain.gd) and [cove_woodlot.gdshader](../../../../../shaders/cove_woodlot.gdshader) at the [store approach](sites-1.jpg), [stand and road](route.jpg). Repeat the matched timings and movement through both distance bands on midrange hardware before setting a performance sign-off. The previous [Meadow PEDS budget](../README.md) also remains open. The published pilot was left intact.
2. **Coverage between stations.** The samples include shadowed ravines, open pastures and naturally obscured views. Test continuous long routes and transitions between elevations in motion on the target hardware. Crown reuse is most visible in the open stands. Inspect wind and parallax at adjoining tree tiles before expanding this library to another biome.
3. **Platform checks.** The Linux checkout lacks native upscaling and scav extensions. These runs used native resolution for timing and no AI population. The shared tests also logged existing UID and navigation warnings. Godot reported resources still in use during some shutdowns, including the Phase 1 control walk. Verify clean repeated deployment, populated play and native extensions on the shipping platform. No multiplayer, controller endurance or other-map visual sign-off is implied.

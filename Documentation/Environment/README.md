# Last Haul regional environment review

See the [three-map field review](Photoreal/README.md) and [matched daylight viewer](Photoreal/index.html) for the current Badlands, Woodlands and Whiteout work. The older Atmosphere capture folder is absent in this checkout.

**Master goal open.** This revision changes five deployed environments. The [offline comparison viewer](index.html) contains 1,161 earlier and revised camera pairs. Open the HTML file locally, select a collection and use the arrow keys or the overlay slider. The [review record](iterations.csv) separates revised assemblies from open decisions.

| Scene | Earlier | Revised |
|---|---|---|
| River Bend channel | [![Dry drainage](Badlands/before/channel.jpg)](Badlands/before/channel.jpg) | [![Shallow water and vegetation](Badlands/after/channel.jpg)](Badlands/after/channel.jpg) |
| Creek crossing | [![Creek bank](Woodlands/before/creek_guard.jpg)](Woodlands/before/creek_guard.jpg) | [![Bridge deck](Woodlands/after/creek_guard.jpg)](Woodlands/after/creek_guard.jpg) |
| Main Street delivery side | [![Rear wall](detail_before/general_store_receiving.jpg)](detail_before/general_store_receiving.jpg) | [![Service lane](detail_after/general_store_receiving.jpg)](detail_after/general_store_receiving.jpg) |
| Kitchen 162 | [![Sink](detail_before/162_casework.jpg)](detail_before/162_casework.jpg) | [![Lit worktop](detail_after/162_casework.jpg)](detail_after/162_casework.jpg) |
| Filtration room | [![Original wall](Interiors/before/B1-04_filtration_near.jpg)](Interiors/before/B1-04_filtration_near.jpg) | [![Service skid](Interiors/after/B1-04_filtration_near.jpg)](Interiors/after/B1-04_filtration_near.jpg) |

## Scope and placement

[Coverage](../Architecture/coverage.csv) preserves the 528 prior building and hub records. Use the last three columns for this review. Older status fields refer to earlier passes. The [structure register](../Architecture/structures.csv) adds twenty entries including the footbridge, both service lanes and surveyed wash and utility stops. There are 108 excluded building records. The remaining 420 records include existing work awaiting review. A survey entry is not a sign-off.

| Area | Implementation and limits | Field records |
|---|---|---|
| Badlands | Two walkable sandstone formations, eight seasonal basins, 575 m of paths, 39 feeder poles over 1,225 m and 20,593 additional vegetation instances. Water level is set for the raid. Trails leave the road network without moving its AI polygons. | [Field review](Badlands/README.md), [before](Badlands/survey_before.jpg), [after](Badlands/survey_after.jpg), [275 sectors](Badlands/coverage.csv), [failure and repair log](Badlands/iterations.csv) |
| River Bend buildings | 235 scheduled blocks, including 102 domestic water and kitchen installations. The primary wall schedule contains 48 lap, 27 vertical board, 42 pressed sheet, 41 brick, 22 block, 36 earth render, 16 enamel and three plaster finishes. Some alterations to render, enamel and painted block are minor. | [Surface assignments](revised/badlands_materials.json), [street and room cameras](revised/badlands_cameras.json), [tank and cabinet cameras](detail_after/badlands_cameras.json) |
| Woodlands | Bridge, ford, lookout, headwater steps, localized habitat and sound. A 539 m route connects Creek Cabin to the road. Quiet forest between destinations is deliberate. Four starts, no raid inventory and no extracts. | [Field review](Woodlands/README.md), [survey](Woodlands/survey.jpg), [routes](Woodlands/routes.jpg), [60 sectors](Woodlands/sectors.csv) |
| Cove settlement | Surveyed 36 lots. Nineteen use local lapped finishes and nine use plank floors, with overlap. Nine sealed service entries connect to two FIELD OS lanes. The general store, hardware shop and diner get delivery benches. Meadow Cabin keeps its published weather receiver. | [Materials](revised/woodlands_materials.json), [approaches](revised/woodlands_cameras.json), [rear entries](detail_after/woodlands_cameras.json) |
| Whiteout, Everglades, bunker | Eight plant rooms in four buildings, seven maritime and guest desks in three buildings and six hub counters. Service roles, locks and registered searches remain intact. These are selected interiors. Other envelopes, parcels and rooms still need individual reviews. | [Workplaces](Interiors/README.md), [21 placement records](Interiors/iterations.csv), [checks](Interiors/checks.txt) |
| Outbreak Perimeter, Shipping Terminal, Eidolon HQ | Excluded from design changes. Compare the survey and scene receipts below. | [Deployment hashes](deployment.json), [33 matched views](frozen_views.csv) |

## Evidence and reference decisions

Used the project [architecture skill](../../.agents/skills/last-haul-architecture/SKILL.md) at SHA-256 `8138e4f178604b2be2465cc20629e2a5d979253af31bb9a4e6af30d9d4595b0b` with the [regional patterns](../../.agents/skills/last-haul-architecture/references/architecture-patterns.md), [loot integration](../../.agents/skills/last-haul-architecture/references/loot-and-integration.md) and [quality gate](../../.agents/skills/last-haul-architecture/references/quality-gate.md). The [new companion](STANDARD.md) extends that review to land, materials and matched captures. See the [reference matrix](reference_matrix.csv) and [material and license record](SOURCES.md).

The starting brief was `Last_Haul_Environment_Overhaul_Master_Goal/Last_Haul_Environment_Overhaul/MASTER_GOAL.md`. Study IDs follow the supplied `references/GALLERY.html` and `references/SOURCE_MANIFEST.csv`. The package templates informed the placement, iteration, reference and acceptance records. The photographs are study material. No runtime import depends on the package.

The seven-map survey used seed roll 1, clear weather and 09.7 local game hours. [Original](original/badlands_cameras.json) and [revised](revised/badlands_cameras.json) material views include selected dusk and night shots. The [diffuse study](cloud/162_clapboard.jpg) reduces sunlight and increases cloud cover. The earlier detail series precedes the fixtures and lanes, after some regional work had started. The wall, diffuse, supplemental and timing baselines replay the original runtime source with the same capture tool. Across six batches 999 material-review pairs match pose, target, FOV and time. The viewer also pairs terrain, map and workplace frames by relative name. Additional day and weather captures are in the linked field reviews.

Inspect [clear lap](revised/162_clapboard.jpg), [brick](revised/164_clapboard.jpg), [pressed ribs](revised/103_clapboard.jpg), [roof](revised/162_roof.jpg), [floor](revised/farmhouse_floor.jpg), [utility](detail_after/164_utility.jpg), [receiving](detail_after/general_store_service.jpg) and [interior](revised/farmhouse_inside.jpg). The first paint trial lost the farmhouse relief in sun. The first brick pass exposed too much mortar. A second light transform left the counter dark. [The correction log](iterations.csv) records those retests. Alternate views recover the [front at 278](profile_after/278_walk.jpg), [tank at 301](profile_after/301_tap.jpg) and [forestry shack](profile_after/forestry_shack_walk.jpg) without removing live vegetation.

## Deployment and performance

The [recorded runtime list](runtime.csv) contains 54 map-owned files, including sidecars. The strict comparison against `0cb14b49406924258f1ffa4bea42949f06176552` found no changes to shared art, protected scenes or map owners outside the list. The seven-map [survey](deployment.json) is byte-identical for six maps. Woodlands adds only `Backcountry/Creek Footbridge`, with no rooms or inventory. These comparisons cover recorded rooms, positions, sources, stock, starts and exits. Across 33 protected frames the median mean absolute RGB difference was 0.40 on a 0–255 scale, maximum 2.61. These renders include moving elements. Protected source and scene identity are the stronger checks.

During later performance work another checkout task edited two ACOG files and the editor generated additional UID sidecars. They are outside the recorded revision and were left untouched. Subsequent checks compare the recorded list and print outside changes. A release check should repeat the strict audit with the intended changes isolated.

Godot 4.7.2 stable on Windows, Vulkan Forward+, RTX 4090, High, vsync disabled. Each of seven fixed views warmed for 45 frames and sampled 120 frame intervals. The [CSV](timing.csv) retains the initial concurrent run and separate sequential runs. The native 4K run confirmed a 3840 × 2160 readback at 1.0 scale. The first dimension check used a stretch-adjusted texture size and was rejected. Final measurements use the actual image extent.

| Sequential run | Median camera p95 | Highest p95 | Highest p99 | Slowest frame |
|---|---:|---:|---:|---:|
| 720p earlier | 5.57 ms | 6.29 ms | 6.51 ms | 7.01 ms |
| 720p revised | 6.21 ms | 6.57 ms | 7.24 ms | 7.58 ms |
| 4K earlier | 8.86 ms | 11.22 ms | 12.00 ms | 19.02 ms |
| 4K revised | 9.24 ms | 11.10 ms | 13.72 ms | 15.13 ms |

At 720p the Badlands sample peak grew from 41.91M to 42.09M primitives and used 77.7 MiB more video memory. Peak calls fell from 8,561 to 8,460. Woodlands grew from 1.76M to 2.20M primitives, from 2,474 to 2,647 peak calls and used 3.7 MiB more video memory. The unstaged capture build took 36.53 to 38.72 seconds in Badlands and 7.28 to 8.03 seconds in Woodlands. Background processes, shader caches and streaming vary. See the separate [32-station Badlands measurements](Badlands/README.md) and [workplace results](Interiors/README.md). The existing Everglades vegetation build stalled for 3.75 seconds in each version. Warmed single-camera results cannot establish a stable frame budget during traversal or on lower hardware.

## Acceptance

[Checks, reproduction and rollback](CHECKS.md) include failures, the archived evidence option and the baseline comparison. The [production checklist](../AssetProduction/QUALITY_CHECKLIST.md) remains open. The outstanding work includes complete property and occupied-room review across the five eligible maps, exposed roof and plaster detail, less convincing service surfaces, additional climate and distance checks, cooperative traversal through the new terrain, AI reach beyond existing routes and a broader wildlife and event review. The new traces include static working equipment, shelters and local ambient cues. No new animal or event scheduler was introduced. The unresolved graphics and gameplay checks are listed separately. This batch does not establish full master-goal acceptance.

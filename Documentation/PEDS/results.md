# Pilot review and release limits

[Interactive comparisons](compare.html) · [Generator guide](README.md) · [Decision coverage](coverage.md) · [Regression data](captures/regression.json)

## Deployment decision

Keep **Building weathering** off by default. Three opt-in pilots use existing raid buildings. A fourth test applies the arid profile to the Terminal warehouse without publishing anything to that map. The pilots establish the workflow and example look. They have not cleared the performance gate for wider deployment.

## Method

The [capture runner](../../tools/peds/review.gd) loaded real maps with a separate review save, raid number 1, population disabled, clear daytime conditions and 10:00 lighting. Godot 4.7.2 Forward+ ran the new Meadow Cabin capture on NVIDIA GeForce RTX 4090 and Intel(R) Core(TM) i7-14700K. Other table rows retain the original Intel Iris Xe and i7-13700H review. Individual JSON files identify hardware for later recaptures. Compare tiers within one pilot only. High graphics, 1920 × 1080 at 1.0 scale, no upscaling, grain or dither, uncapped, VSync disabled. The camera has a 63° field of view. For each camera it discarded 90 frames and measured 150. Views follow the same building-local transforms in each pass. The room, shelter and weather conditions are fixed for comparison.

Each timing log contains mean, p95, p99, worst frame, count over 16.67 ms, CPU and GPU render time, draw calls, submitted primitives, video memory, texture memory and camera transforms. Frame times measure intervals between completed viewport draws. CPU and GPU times are the Godot viewport rendering counters. Memory and draw statistics are engine-wide samples at the end of each view. Memory deltas include residency and render targets. After a driver counter overflow, the Terminal run was repeated with timestamp validation. All six Terminal comparisons recorded 150 valid GPU readings each. Wall timing includes all frames. The cumulative order is original, Low, High with rollback between passes. The CPU number excludes simulation work. Other local work occurred during profiling, so these samples are screening data. Small negative deltas are noise.

### Mean frame time / GPU time in milliseconds

| Site and timing log | View | Original | Low | High |
|---|---|---:|---:|---:|
| [Meadow Cabin](captures/woodlands/timing.json) | approach | 2.37 / 1.12 | 2.28 / 1.39 | 1.85 / 1.15 |
| [Meadow Cabin](captures/woodlands/timing.json) | near | 1.70 / 1.23 | 1.83 / 1.41 | 1.83 / 1.52 |
| [Meadow Cabin](captures/woodlands/timing.json) | interior | 1.95 / 1.34 | 1.73 / 1.41 | 2.90 / 2.00 |
| [Family Cabin](captures/everglades/timing.json) | approach | 57.01 / 54.44 | 51.93 / 50.83 | 53.59 / 52.40 |
| [Family Cabin](captures/everglades/timing.json) | near | 47.12 / 45.95 | 52.40 / 51.17 | 54.13 / 53.33 |
| [B04](captures/whiteout/timing.json) | approach | 20.52 / 19.71 | 20.04 / 19.17 | 20.47 / 19.55 |
| [B04](captures/whiteout/timing.json) | near | 25.86 / 24.52 | 26.91 / 25.44 | 29.88 / 28.86 |
| [Warehouse A](captures/terminal/timing.json) | approach | 123.77 / 121.99 | 123.38 / 121.24 | 131.81 / 129.86 |
| [Warehouse A](captures/terminal/timing.json) | near | 107.02 / 105.41 | 108.54 / 106.75 | 116.93 / 115.02 |

### Incremental guardrails

| Tier | CPU ms | GPU ms | Additional draws | Video MiB | Texture MiB |
|---|---:|---:|---:|---:|---:|
| Low | 0.50 | 2.0 | 12 | 12 | 5 |
| High | 0.75 | 3.0 | 24 | 20 | 8 |

The GPU threshold uses the larger of the tabulated limit and 10% of existing GPU time. These are local engineering guardrails for one pilot per zone, separate from the [project targets](../ArtDirection/PERFORMANCE_STANDARDS.md). The strict check flagged 6 of 18 view and tier combinations. The revised Meadow Cabin exceeded an incremental limit in 4 of its six combinations. Other table rows retain their historical hardware and conditions. Consult the linked regression data for the latest incremental costs. No result certifies 60 FPS on the target GPUs. Repeat on idle target-class hardware with live population, HUD, combat, moving cameras across sectors, multiple detailed buildings and a longer raid before expanding deployment.

## Visual and gameplay checks

* Meadow Cabin now has a wash station, a window over the counter and a covered wood rack. Check the new [walk and holdout](../Environment/Photoreal/Woodlands/README.md) beside the weathering comparisons. The new publication only changes this cabin.
* Family Cabin retains the existing wooden door, screened windows, interior equipment and exterior props. The additional humidity and finish wear are subtle over the existing weathered library.
* B04 retains the room lights, lettering, warning stripes and cracked glass. Three eligible solid sections received actual corner cuts. Frost and concrete breakup show at the entrance. The existing authored crack in the glass comes from the source model.
* Warehouse A shows dry hairline fractures, muted paint and abrasion at the lower trim. Thirteen solid sections received corner variants. This is a material study on an existing warehouse with Terminal lighting and terrain. It cannot verify an airbase layout. The [test manifest](captures/terminal/manifest.json) records the selected profile.

These are gameplay-distance checks of approach and close views under the [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md), [Woodlands](../Woodlands/README.md), [Station 07](../Woodlands/station07/README.md) and [quality checklist](../AssetProduction/QUALITY_CHECKLIST.md). No outside assets were acquired. Blender templates, packed masks, profiles, scripts and library meshes come from the project and its generators. The catalogue check recorded zero errors and 16 existing review warnings. Inventory, armor and new licensing checks do not apply.

Both quality levels loaded materials with no stale-host warnings. Before and after rollback the runner compared the zone counts below plus the selected building’s collision identities, shape resources and disabled states, navigation links and door transforms. Zero counts describe the exposed counters in that harness. They do not establish absence of all interactions.

| Site | Navigation polygons | Containers | Extracts | Vehicle sites |
|---|---:|---:|---:|---:|
| Meadow Cabin | 0 | 0 | 0 | 0 |
| Family Cabin | 63152 | 194 | 1 | 0 |
| B04 | 355882 | 332 | 5 | 0 |
| Warehouse A | 9188 | 102 | 3 | 0 |

## Engineering checks

The Meadow revision regenerated [its published bundle](../../addons/peds/published/woodlands.res.json) with the previous recipe and seed. [The current fixture run](../Environment/Photoreal/Woodlands/checks/peds_verify.txt) passed 1,224 checks. The off, Low and High comparison uses the published file directly. The records below describe the original engineering review.

[Machine-readable checks](checks.json) · [Captured and published hashes](captures/equivalence.json)

| Check | Outcome |
|---|---|
| PEDS fixture and eight resources | 1,541 checks, zero failures. The three deployed resources, arid study, four-cabin batch, Station 07, B1-01 and CLI lifecycle result were loaded. Includes mesh and mask integrity, climate and usage combinations, clearance bounds, geometry changes, locked weights, impact, thermal response and sector teardown. |
| Editor | The headless editor ran the plugin against a static BoxMesh fixture. Preview, unowned node serialization, undo and redo passed. Interactive brush input was not exercised by the automated test. |
| Godot and assets | 587 project scripts compiled. All 12 shader combinations compiled on Vulkan. All 20 asset-pipeline unit tests passed. The PBR generator, Blender 5.3.1 background pass and Godot library build ran locally. |
| CLI | Discovered 33 Woodlands roots. A four-cabin layer update reused four cached analyses. Validation, rollback, redo and a second validation succeeded. Also baked Station 07 and a buried Whiteout sector. |
| Reproduction | Final compiler changes covered primitive inputs, cache identity and provenance. The [equivalence check](../../tools/peds/equivalence.gd) compared every source slot, mesh array, mask, placement, weight, seed, climate and usage in the three updated pilot resources to the captured versions. All matched. Serialization and manifest hashes differ. |
| Existing gameplay suites | 19,402 checks across 15 suites, 56 failures. Separate control processes reproduced all 56 failure messages after normalizing runtime object IDs. |
| Co-op checks | 110 of 111 assertions passed. The population-bounds assertion also failed in the control. A live multiplayer session was not tested. |

The selected suites covered Woodlands routes, Whiteout, Everglades, thermal behavior, AI, vehicle and aircraft systems, HELIX, raids, distance fading, profile migration, map scenes, fieldwork, world events and thermal infection. They ran with the normal headless harness. The paired rendering tests exercised the active binder separately. The control loaded the original versions of the six supporting game scripts and the current raid script with the PEDS insertion removed in memory. It retained concurrent unrelated work. Only failing cases were rerun in the control. Their failures comprised 36 terrain-clearance assertions, 16 static architecture checks, one spawn count, two AI behaviors and one shared mesh fade. No game logic or unrelated assertions were changed to suppress them.

The wider harness emitted navigation-edge warnings and resource/allocator diagnostics at shutdown. The Everglades comparison also reported seven texture RIDs at exit. No runtime leak attribution was established. Verify long raid and repeated scene teardown in the profiler before wider release. The PEDS fixture and publication check completed without script or shader errors.

## Decisions and tuning

* The initial Woodlands close views exceeded the local GPU allowance. A dominant-plane lookup replaces repeated triplanar reads on planar StandardMaterial shells. Low omits close relief normal and parallax work and uses two weather samples. Per-cell caps limit high-density candidates. The lab results still require a restricted rollout.
* Visual review reduced broad coating loss on clean cabin panels. Small details fade before their silhouettes become distracting. The current [distances and reasons](README.md#authoring-and-runtime-boundaries) are provisional. Growth tips exceeded the initial placement radii in the vertex test. The revised 27 cm vine and 25 cm root radii cover every generated variant.
* A glTF kit end panel initially exposed no manifold edges because its UV and normal seams split shared points. Welding the duplicate at 0.01 mm recovered 66 convex edges in the Blender check. The source stayed intact.
* A room-light swap between the baked and live Whiteout shells is permitted only for the two preserved light slots. Material slot names, counts and bounds still guard architectural bindings.
* Visual weather and impacts are disposable. No structural destruction, network messages, AI decisions, inventory mutations or save migrations are part of PEDS.

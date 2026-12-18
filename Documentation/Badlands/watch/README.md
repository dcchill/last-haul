# Ellis AFB duty watch

The command court has two West JCC sentries. Each uses the existing human actor, H7E helmet and PC-3 carrier. Both recognize whoever fired on either sentry. Their reaction lasts for the deployment. Infected start outside Ellis and patrol other districts. They can still cross the base while migrating, pursuing a target or following helicopter noise.

## In-engine review

Godot 4.7.2 on Intel Iris Xe, Vulkan Forward+, High, 1280 × 720. These daylight views show the west patrol at eye height, with the HUD hidden. The carrier mount fits the jacket without burying the rear panel. The shared actor still shows faceted sleeves and a loose support-hand grip at close range. Guest co-op visuals and night conditions remain unverified.

| View | Mean frame time over 15 frames | Draw calls on final frame |
| --- | ---: | ---: |
| [Approach, 5 m](approach.jpg) | 28.6 ms | 755 |
| [Front, 1.2 m](near.jpg) | 17.0 ms | 792 |
| [Side, 1.3 m](side.jpg) | 17.6 ms | 829 |
| [Rear, 1.2 m](reverse.jpg) | 30.1 ms | 1,382 |

These short samples include the full visible district. Other Godot jobs were running concurrently. The figures cannot isolate the cost of a sentry or predict performance across the map.

## District routes and recovery checks

The final headless deployment used seed 4, the Ellis apron insertion, all 124 furnished buildings and the 22,603-face navigation bake. The [Badlands configuration](../../../data/scav_ai/maps/badlands.tres) passed both native configuration and route checks. The [generator](../../../tools/maps/badlands/regions.py) samples the roads, roadside footpaths, flight line and high ground. Godot computes links on the active navigation mesh.

| Graph | Regions | Links | Route issues | Build time in this run |
| --- | ---: | ---: | ---: | ---: |
| Badlands | 393 | 1,154 | 0 | 1.92 s |
| Stock, rebuilt in the same raid | 712 | 1,517 | 19 | 26.48 s |

The stock graph left a spawn and an insertion isolated. Concurrent test jobs affected timings, so the values indicate one run under changing load.

The final headless `badlands_encounters,profile,field_os` run passed 308 checks at a fixed 60 Hz. The [deployment test](../../../tests/test_badlands_encounters.gd) covers patrol placement, both guards, Redline, horde destinations, four courier crates and the driver's suitcase, plus the quest provider. Separate settlement checks cover returns, death, other maps and save reloads. Rival teams can loot cargo after deployment. The three optional salvage items roll from district stores.

A separate [general scav AI run](../../../tests/test_scav_ai.gd) on Perimeter stopped early after four failed assertions covering movement to cover, retreat without ammunition and both feet in a crouch. The cause remains unverified.

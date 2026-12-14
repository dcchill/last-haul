# Woodlands settlements

Godot 4.7.2, 13 December 2026. [Return to Woodlands](../README.md) or compare the [Station 07 reference](../station07/README.md).

Main Street follows road 34 at X −2143, Z 290. The general store, diner and pharmacy open onto the sidewalk. Seven closed buildings include the chapel and partly collapsed hotel. Follow gravel road 12 to the driveway at X −358, Z −265 for the farmhouse, hay barn, equipment shed and henhouse.

Twelve outlying sites include three open cabins, a boarded cabin, three houses, two shacks, two ruined homesteads and a garage. The cabin names on the visit map are Ridge Cabin, Meadow Cabin and Hollow Cabin. The two ruins are open ground. The hayloft ladder is decorative. Furnishings and supplies grant no items.

## Matched cameras

| Before | After |
| --- | --- |
| ![Road 34](before/street.jpg) | ![Main Street](after/street.jpg) |
| ![Gravel road](before/farm.jpg) | ![Farmstead](after/farm.jpg) |
| ![Meadow](before/cabin.jpg) | ![Meadow Cabin](after/cabin.jpg) |

[Storefront](after/shop.jpg) · [Hotel](after/hotel.jpg) · [Chapel](after/chapel.jpg) · [Diner](after/diner.jpg) · [Pharmacy](after/pharmacy.jpg) · [Barn](after/barn.jpg) · [Tractor](after/tractor.jpg) · [Kitchen](after/kitchen.jpg) · [Stairs](after/stairs.jpg) · [Bedroom](after/bedroom.jpg) · [Collapsed homestead](after/ruin.jpg)

## Live raid walkthrough

Additional fixed views show the [store shelves](after/store.jpg), [barn interior](after/loft.jpg) and [cabin hearth](after/hearth.jpg).

| Player approach | Inside |
| --- | --- |
| [General store](live/general_store_approach.jpg) | [Shop floor](live/general_store_inside.jpg) |
| [Hay barn](live/hay_barn_approach.jpg) | [Stalls and loft](live/hay_barn_inside.jpg) |
| [Farmhouse](live/farmhouse_approach.jpg) | [Kitchen and staircase](live/farmhouse_inside.jpg) |
| [Meadow Cabin](live/meadow_cabin_approach.jpg) | [Hearth](live/meadow_cabin_inside.jpg) |

[Dusk](dusk/street.jpg) · [Night with flashlight and local lights off](night/store.jpg) · [Fog](fog/street.jpg) · [Low with rain lighting](rain/farm.jpg) · [Post-processing disabled](plain/street.jpg)

## Construction and provenance

[Placement list](../../../scripts/world/terrain/cove_settlements.gd) and [construction code](../../../scripts/world/terrain/cove_building.gd) generate original project geometry in metres at raid setup. No external assets were acquired. The project catalog had no matching barn or farmhouse. The buildings use shared [PBR finishes](../../../assets/materials/CREDITS.md), [Woodlands plants](../../../assets/terrain/cove/CREDITS.md), existing prop meshes and the engine font. No separate bake is required.

Local +Z points out of the front door. Each plot samples the survey grid and sets the floor above the highest sampled point. The foundation extends down into the ground. Floors, thresholds, steps and walls have simple collision. The stairs use a continuous slope under the treads. Trees and grass respect reserved areas. Timber battens, gutters, boarded openings, rusted tracks, worn paint, overgrowth and a pair of evacuation notices distinguish the sites. Shells use per-finish batches, repeated props use MultiMesh and interior detail has shorter visibility ranges. The raid keeps collision active at distance.

## Measurements

Run `res://tools/maps/woodlands/review.tscn -- <absolute_folder> 1920x1080 settlement` in Godot, adding `live` for player movement or `sample` for the short route. Variants add `dusk`, `night torch`, `fog`, `low rain` or `no_fx`. The before run used the same first nine cameras before enabling the settlement builder.

RTX 4090, Vulkan Forward+, High, native 1080p, no upscaling, post effects enabled, VSync off, seed 1, clear weather at 09:30. After 190 settling frames, each camera recorded 150 frames. Times are milliseconds. Calls and primitives are Godot frame counters.

| View | Mean | p95 | p99 | Worst | CPU / GPU | Calls | Primitives |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Street before | 1.17 | 1.35 | 1.63 | 1.84 | 0.36 / 0.80 | 280 | 297,864 |
| Street after | 2.08 | 2.23 | 2.25 | 2.37 | 1.16 / 1.02 | 2,116 | 780,275 |
| Farm before | 1.17 | 1.33 | 1.49 | 1.62 | 0.37 / 0.80 | 311 | 312,590 |
| Farm after | 1.59 | 1.74 | 1.78 | 1.85 | 0.79 / 0.87 | 1,304 | 579,682 |
| Store before | 1.14 | 1.27 | 1.47 | 1.55 | 0.34 / 0.77 | 289 | 264,044 |
| Store after | 1.42 | 1.60 | 1.77 | 1.84 | 0.64 / 0.94 | 1,079 | 534,276 |

Peak sampled graphics / texture memory rose from 422 / 305 to 502 / 354 MiB. Startup took 1.61 s before and 2.92 s after in these runs. Cache state varied. At native 4K the street, farm and store averaged 4.79, 4.49 and 4.70 ms. The worst frame took 10.53 ms. No timed daytime frame exceeded 16.67 ms.

## Checks and limits

All 367 scripts compiled and all 140 Woodlands checks passed. They include the road and water masks, Station 07, insertion markers, all 26 footprints, visits through eight front doors and the farmhouse staircase. Four live approaches ended on the interior floor. The asset catalog returned zero errors and ten existing warnings.

[Quality checklist](../../AssetProduction/QUALITY_CHECKLIST.md) scores out of two for the captured views.

| Grounded realism | Silhouette | Materials | Surface detail | Lighting | Scale | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | 2 | 1 | 1 | 2 | 2 | 2 | 1 |

Some fixtures retain the simpler geometry of the existing prop library. Boarded openings and wear textures repeat across buildings. Downtown adds substantial draw calls. Lower-end hardware, long raids, isolated studio lighting and a continuous sweep across every visibility transition remain unverified.

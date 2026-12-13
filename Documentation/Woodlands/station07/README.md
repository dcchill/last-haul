# Station 07 dispatch office

Godot 4.7.2 review, 13 December 2026. The [original Woodlands showcase](../README.md) remains intact. These new pairs use the same local terrain and road data on both sides.

| Before | Revised |
| --- | --- |
| ![Office before](before-office.jpg) | ![Dispatch office](after-office.jpg) |
| ![Desk before](before-desk.jpg) | ![Radio, desk and survey board](after-desk.jpg) |
| ![Lockers before](before-lockers.jpg) | ![Lockers, service panel and cable rail](after-lockers.jpg) |
| ![Door before](before-door.jpg) | ![Door and service window](after-door.jpg) |
| ![Verge before](before-verge.jpg) | ![Station from the road](after-verge.jpg) |
| ![Entry before](before-entered.jpg) | ![Player inside](after-entered.jpg) |

[Dusk](dusk.jpg) / [Night](night.jpg) / [Low with rain lighting](rain.jpg) / [Night with player flashlight and local lights disabled](torch.jpg) / [Post-processing off](plain.jpg)

## Construction

The desk, lamp, radio, chair and locker bank use original geometry. A contour sketch, pending transfers, keys and dropped forms suggest an interrupted shift. The sketch is decorative. The original desk and locker collision boxes, surface tags, open door, lights, breach placement and clear path through the station remain. The chair and hand props have no collision or interaction. The desk and equipment do not grant items.

[Rebuild and attribution](../../../assets/terrain/cove/CREDITS.md). The workstation, chair, locker wall and shell details contain 15,832 / 2,660 / 14,318 / 11,586 source triangles across 14 / 5 / 11 / 9 material slots respectively. A single 12,660-triangle shadow mesh omits print, stains, light faces and small hardware. The importer generates LODs. Interior detail and shadows end at 46 m, external trim at 125 m. The base building remains visible beyond that.

## Measurements

RTX 4090, Vulkan Forward+, High, native resolution, VSync off. Run `res://tools/maps/woodlands/review.tscn -- <absolute_folder> 1920x1080 station` in Godot. Each fixed camera settled for 190 frames before 150 timed frames. Use `live` instead of `station` for the player walkthrough. Lighting variants add `dusk`, `night`, `low rain`, `night torch` or `no_fx`.

| 1080p view | Mean ms | p95 ms | p99 ms | Worst ms | CPU / GPU ms | Calls | Primitives |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Office before | 2.13 | 2.45 | 2.66 | 2.73 | 0.79 / 1.77 | 1,142 | 2,448,474 |
| Office revised | 2.08 | 2.33 | 2.64 | 2.75 | 0.77 / 1.71 | 1,141 | 2,698,226 |
| Road before | 1.82 | 2.16 | 2.28 | 2.29 | 0.78 / 1.46 | 1,170 | 2,336,184 |
| Road revised | 1.85 | 2.15 | 2.32 | 2.87 | 0.83 / 1.48 | 1,175 | 2,597,558 |
| Forest before | 1.74 | 2.06 | 2.21 | 2.29 | 0.46 / 1.38 | 660 | 1,400,180 |
| Forest revised | 1.71 | 1.95 | 2.19 | 2.20 | 0.45 / 1.36 | 660 | 1,400,180 |

Office graphics / texture memory went from 448 / 333 to 464 / 344 MiB. Raid startup took 2,466 ms before and 1,577 ms after. Cache state varied, so neither that difference nor the small frame-time differences establish a speedup. The revised 4K office averaged 4.25 ms with 4.66 ms p95, 4.73 ms p99 and 5.00 ms worst. No measured frame in these views exceeded 16.67 ms.

## Checks

The live player walked through the doorway and remained on the floor. All 71 Woodlands checks passed, including mesh bindings, survey markers, entry, floor, rear wall and map status. All 364 scripts compiled. The asset catalog returned zero errors and ten warnings.

No new interactions, navigation geometry or shared graphics settings were introduced. Lower-end GPUs, extended raids, isolated studio lighting, dense fog and a continuous sweep through every LOD transition remain unverified.

[Quality checklist](../../AssetProduction/QUALITY_CHECKLIST.md) review for the captured views, scored out of two.

| Grounded realism | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | 2 | 2 | 2 | 2 | 2 | 2 | 1 |

Performance is provisional pending lower-end hardware results. The office geometry increases submitted primitives by about 10% in the interior view.

The combined raid, props, modular props, layouts, map scene and Woodlands run reported 56 failures in 61,794 checks. They concerned Perimeter scavenger counts (1), prop variants and moving parts (4), room layouts (14), map configuration (1) and terrain overlap (36). The loot reachability test also logged a null transform error in `test_layouts.gd:134`. No Woodlands check failed. These other areas were left unchanged.

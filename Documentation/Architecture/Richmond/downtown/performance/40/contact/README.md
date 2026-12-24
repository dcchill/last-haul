# Cary and East Main after the stair changes

Godot 4.7.2 Flatpak debug build, Forward+, Linux, Intel Core i7-14700K, RTX 4090, seed 1801. The test viewport was 1920 × 1080 at High, scale 1.0, except for the Low trial at 0.67. VSync and frame cap were off. Audio output used the dummy driver. A private profile isolated each run from the campaign. The reported desktop window in motion was 1920 × 1042. See the [presets](../../../../../../../scripts/core/graphics.gd) and [measurement harness](../../../../../../../tools/architecture/puas/city_perf.py).

All fifteen reports have the same registry and navigation digest. The load was 40 surveyed buildings, 163 reachable rooms, 76 compartments and 58,112 navigation polygons. These are separate runs on one installation.

## Westward return along East Main

Each trial visited nine fixed cameras, with 190 warmup and 600 measured frames per station. The view below looks back along the storefronts after the elevated survey. No active NPCs. The JSONs contain the other eight views, camera parameters, costs and frame hashes. Times are in ms except for engine launch in seconds. Heap and video are Godot estimates in MiB. CPU is rendering alone.

| Run | Launch s | Mean | P95 | P99 | Peak | CPU | GPU | Draws | Heap | Video |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| [base](base.json) | 23.29 | 13.52 | 17.72 | 22.64 | 25.79 | 7.81 | 4.93 | 26,485 | 655 | 1,473 |
| [screen](screen.json) | 21.54 | 13.61 | 19.14 | 23.96 | 27.15 | 8.01 | 4.91 | 25,648 | 660 | 1,473 |
| [stream](stream.json) | 13.10 | 17.50 | 19.15 | 22.62 | 27.30 | 9.49 | 6.45 | 36,654 | 617 | 1,426 |
| [combined](combined.json) | 11.94 | 17.96 | 22.14 | 27.45 | 37.82 | 9.87 | 6.46 | 35,948 | 616 | 1,426 |
| [plain](plain.json) | 13.29 | 17.68 | 20.59 | 25.08 | 43.82 | 9.65 | 6.42 | 36,651 | 616 | 1,355 |
| [low](low.json) | 13.23 | 10.04 | 13.09 | 18.73 | 24.28 | 5.74 | 3.59 | 18,475 | 608 | 1,320 |
| [fog](fog.json) | 13.32 | 17.37 | 18.74 | 23.87 | 27.59 | 9.43 | 6.40 | 36,656 | 616 | 1,426 |
| [night](night.json) | 13.25 | 18.33 | 19.39 | 21.65 | 22.79 | 9.78 | 6.85 | 38,269 | 628 | 1,426 |
| [near](near.json) | 12.66 | 10.47 | 13.68 | 18.97 | 26.11 | 5.98 | 3.86 | 19,646 | 610 | 1,348 |
| [near_night](near_night.json) | 13.31 | 11.05 | 13.73 | 17.64 | 25.92 | 6.35 | 4.10 | 21,257 | 611 | 1,348 |

Base holds all furniture. Screen adds opaque occluders. Stream pages the furniture. Combined uses both. Plain bypasses floor contact shading. Near fades shadows from small eligible lamps between 12 and 20 m. All runs except base and screen use furniture streaming. [Matched comparisons](../../../../runtime/Shadows.md) show the effects of repeated camera jumps on the shadow atlas. Those jumps can trigger synchronous loads. Ordinary movement has time to start loading earlier.

## Real-time walking

The first route climbs the stairs in Juniper. The second visits Juniper and Franklin, retrieves the pass and two plans, calls for extraction and remains in the circle under pursuit. Walk includes diagnostic route queries. Street omits them and near_walk also uses the short lamp shadows. All three cross the loading boundary twice and return to Deane. No fixed timestep, frame skipping or image saves. The AI column records peak active infected. Over 33 counts frames over 33.33 ms. Physics uses the engine monitor.

| Run | Seconds | m | AI | FPS | Mean ms | P95 | P99 | Peak | Over 33 | CPU | GPU | Physics | Heap | Video |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| [stairs](stairs.json) | 72.3 | 95.01 | 0 | 118.14 | 8.46 | 15.85 | 21.59 | 316.80 | 11 | 3.67 | 2.81 | 8.74 | 659 | 1531 |
| [mission](mission.json) | 154.2 | 261.27 | 1 | 48.67 | 20.55 | 53.46 | 66.02 | 365.92 | 1594 | 5.15 | 6.47 | 14.59 | 660 | 1628 |
| [walk](walk.json) | 123.5 | 219.18 | 1 | 102.98 | 9.71 | 16.21 | 22.02 | 309.36 | 16 | 4.47 | 3.18 | 10.50 | 658 | 1668 |
| [street](street.json) | 123.2 | 219.18 | 1 | 107.81 | 9.28 | 16.14 | 21.48 | 306.02 | 12 | 4.29 | 3.12 | 5.28 | 662 | 1668 |
| [near_walk](near_walk.json) | 123.2 | 219.18 | 1 | 115.36 | 8.67 | 15.38 | 22.21 | 281.11 | 13 | 3.87 | 2.76 | 6.42 | 654 | 1557 |

| Route | Checks | Frames | Above 16.67 ms | Revisits | Urgent | Peak streaming ms | Total streaming ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| stairs | 494 | 8,543 | 287 | 0 | 0 | 2.81 | 674.5 |
| mission | 621 | 7,504 | 2,572 | 1 | 0 | 2.49 | 708.2 |
| walk | 590 | 12,720 | 509 | 3 | 0 | 3.71 | 724.3 |
| street | 587 | 13,284 | 540 | 3 | 0 | 2.96 | 751.4 |
| near_walk | 587 | 14,211 | 522 | 3 | 0 | 3.61 | 769.4 |

In near_walk the worst pavement frame was 281.11 ms. The worst inside Deane was 104.08 ms. The largest measured streaming step was 3.61 ms. The 17 installs included three revisits and no urgent work. This trace cannot assign the spike to a subsystem. Capture individual slow frames during ordinary district movement. Lower-end hardware, Ultra, non-dummy audio, a release export and frame-time guarantees remain unverified.

Run with the GPU free. The commands write to scratch by default. To publish a new series pass `--write --series NAME` and preserve these reports.

```sh
python -m tools.architecture.puas.city_perf base screen stream combined plain low fog night near near_night
python -m tools.architecture.puas.city_perf stairs mission walk street near_walk
```

## Local build cost

The 21-model rebuild and import took 34.77 s. Godot baked 99 tiles, 58,112 navigation polygons, 3,492 obstacles and the support cache in 27.92 s. The exterior and fitted models have 7,076,444 triangles. The [separate population tests](../../../reviews/40/pressure.json) use headless physics. Memory and frame budgets for a release build remain unverified.

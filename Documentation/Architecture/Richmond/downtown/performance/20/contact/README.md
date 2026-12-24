# East Main after fitting and floor repairs

Godot 4.7.2 Flatpak debug build, Forward+, Linux, Intel Core i7-14700K, RTX 4090, seed 1801. The test viewport was 1920 × 1080 at High, scale 1.0, except for the Low trial at 0.67. VSync and frame cap were off. Audio output used the dummy driver. A private profile isolated each run from the campaign. The reported desktop window in motion was 1920 × 1042. See the [presets](../../../../../../../scripts/core/graphics.gd) and [measurement harness](../../../../../../../tools/architecture/puas/city_perf.py).

All fifteen reports have the same registry and navigation digest. The load was 20 surveyed buildings, 88 reachable rooms, 39 compartments and 52,232 navigation polygons. The earlier screen and combined trials precede the removal of four overprinted digits on each face of the projecting watch sign. The sign correction removed 2,688 triangles. The [earlier four camera trials](early/) used a different navigation bake and are excluded below. An interrupted extraction benchmark had no completed report. A separate full run supplied the recorded result.

## Westward return along East Main

Each trial visited nine fixed cameras, with 190 warmup and 600 measured frames per station. The view below looks back along the storefronts after the elevated survey. No active NPCs. The JSONs contain the other eight views, camera parameters, costs and frame hashes. Times are in ms except for engine launch in seconds. Heap and video are Godot estimates in MiB. CPU is rendering alone.

| Run | Launch s | Mean | P95 | P99 | Peak | CPU | GPU | Draws | Heap | Video |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| [base](base.json) | 12.77 | 11.29 | 14.10 | 17.87 | 22.78 | 6.60 | 4.19 | 24,762 | 554 | 1,196 |
| [screen](screen.json) | 12.84 | 10.04 | 11.38 | 13.17 | 16.97 | 6.00 | 4.01 | 23,921 | 552 | 1,196 |
| [stream](stream.json) | 7.75 | 16.02 | 19.61 | 24.71 | 29.83 | 9.00 | 5.90 | 37,181 | 556 | 1,196 |
| [combined](combined.json) | 8.64 | 17.82 | 23.69 | 25.36 | 26.89 | 10.14 | 6.09 | 36,471 | 547 | 1,196 |
| [plain](plain.json) | 7.64 | 15.57 | 17.82 | 22.58 | 28.16 | 8.71 | 5.91 | 37,186 | 544 | 1,165 |
| [low](low.json) | 7.63 | 8.20 | 12.48 | 17.53 | 24.70 | 4.78 | 2.90 | 16,726 | 541 | 1,090 |
| [fog](fog.json) | 7.65 | 16.06 | 20.14 | 25.01 | 34.41 | 9.01 | 5.91 | 37,181 | 546 | 1,196 |
| [night](night.json) | 7.70 | 16.56 | 18.07 | 21.11 | 30.13 | 9.15 | 6.17 | 38,803 | 546 | 1,196 |
| [near](near.json) | 7.57 | 8.59 | 12.14 | 19.95 | 24.80 | 5.00 | 3.22 | 17,902 | 539 | 1,118 |
| [near_night](near_night.json) | 7.68 | 8.71 | 10.16 | 12.41 | 18.47 | 5.07 | 3.35 | 19,523 | 538 | 1,118 |

Base holds all furniture. Screen adds opaque occluders. Stream pages the furniture. Combined uses both. Plain bypasses floor contact shading. Near fades shadows from small eligible lamps between 12 and 20 m. All runs except base and screen use furniture streaming. [Matched comparisons](../../../../runtime/Shadows.md) show the effects of repeated camera jumps on the shadow atlas. Those jumps can trigger synchronous loads. Ordinary movement has time to start loading earlier.

## Real-time walking

The first route climbs the stairs in Juniper. The second visits Juniper and Franklin, retrieves the pass and two plans, calls for extraction and remains in the circle under pursuit. Walk includes diagnostic route queries. Street omits them and near_walk also uses the short lamp shadows. All three cross the loading boundary twice and return to Deane. No fixed timestep, frame skipping or image saves. The AI column records peak active infected. Over 33 counts frames over 33.33 ms. Physics uses the engine monitor.

| Run | Seconds | m | AI | FPS | Mean ms | P95 | P99 | Peak | Over 33 | CPU | GPU | Physics | Heap | Video |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| [stairs](stairs.json) | 72.1 | 95.01 | 0 | 123.23 | 8.11 | 16.21 | 22.00 | 104.54 | 6 | 3.54 | 2.63 | 5.86 | 587 | 1295 |
| [mission](mission.json) | 154.0 | 261.27 | 1 | 95.05 | 10.52 | 17.39 | 23.90 | 186.31 | 18 | 5.02 | 3.54 | 4.76 | 594 | 1398 |
| [walk](walk.json) | 123.3 | 219.18 | 1 | 105.32 | 9.50 | 15.88 | 22.32 | 227.65 | 20 | 4.39 | 3.11 | 9.24 | 592 | 1427 |
| [street](street.json) | 123.0 | 219.18 | 1 | 102.76 | 9.73 | 16.61 | 22.83 | 113.46 | 14 | 4.50 | 3.18 | 4.57 | 589 | 1427 |
| [near_walk](near_walk.json) | 123.0 | 219.18 | 1 | 119.83 | 8.35 | 14.77 | 21.18 | 91.86 | 3 | 3.72 | 2.65 | 4.57 | 588 | 1327 |

| Route | Checks | Frames | Above 16.67 ms | Revisits | Urgent | Peak streaming ms | Total streaming ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| stairs | 288 | 8,890 | 376 | 0 | 0 | 3.24 | 764.3 |
| mission | 414 | 14,638 | 871 | 1 | 0 | 2.60 | 759.0 |
| walk | 384 | 12,983 | 506 | 3 | 0 | 2.90 | 739.7 |
| street | 381 | 12,643 | 624 | 3 | 0 | 2.92 | 841.2 |
| near_walk | 381 | 14,744 | 466 | 3 | 0 | 3.93 | 722.8 |

The rendered assignment measured 447 pursuit ticks. Closest contact was 5.52 m. The 186.31 ms worst mission frame exceeds the 2.60 ms largest recorded streaming step. Rebuilding interior layers alone cannot explain the full stall. The measurements include the normal presentation, physics and scheduling costs. There is no per-frame GPU trace attributing that spike. Keep abrupt turns, first entry, close combat, shader warmup and longer movement under review as actor density increases. Lower-end hardware, Ultra, non-dummy audio, a release export and frame-time guarantees remain unverified.

Run with the GPU free. The commands write to scratch by default. To publish a new series pass `--write --series NAME` and preserve these reports.

```sh
python -m tools.architecture.puas.city_perf base screen stream combined plain low fog night near near_night
python -m tools.architecture.puas.city_perf stairs mission walk street near_walk
```

## Local build cost

The final two-model incremental rebuild and import took 5.82 s with up to four Blender workers. Godot baked 99 tiles, 52,232 navigation polygons, 1,991 obstacles and the support cache in 23.56 s. The [door test](../../../../runtime/profiling/deane_repeat.txt) measured street query medians of 622 µs closed and 599 µs open, 48 samples per state under concurrent headless load. The supported surface and collision data remain available while furniture is absent.

| Local group | Files | MiB |
|---|---:|---:|
| GLBs | 20 | 241.91 |
| Imported scenes in the local Godot cache | 20 | 105.41 |
| Plans and assembly receipts | 40 | 1.25 |
| Street scene | 1 | 23.79 |
| Supports, plans, contact resources and navigation | 51 | 7.40 |
| PEDS | 20 | 1.06 |

These groups exclude shared stock and texture libraries. They are local build sizes. The release package will have different import and compression costs.

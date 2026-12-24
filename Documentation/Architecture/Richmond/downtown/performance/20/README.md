# Main at 18th performance trials

Godot 4.7.2 Flatpak debug build, Forward+, Linux, Intel Core i7-14700K, RTX 4090. Seed 1801, 1920 × 1080 viewport, VSync and cap disabled, dummy audio output. The native window reported 1920 × 1042 for the walk. High uses 1.0 render scale, SSAO 2 and local lamp shadows. Low uses 0.67 and SSAO off. The [presets](../../../../../../scripts/core/graphics.gd) disable SDFGI, SSIL and reflections in both. Each run uses a private profile in the standalone review scene. No global graphics defaults changed.

The measurements cover 20 buildings, 88 accessible rooms, 39 search compartments and 52,230 navigation polygons. They precede the revised furnishings, print corrections and contact layers. The [walk](walk.json) included the original path probes. The [street](street.json) and [short shadow walk](near_walk.json) removed those diagnostic queries. Newer route or performance receipts must use the current navigation hash.

## Fixed cameras

Each trial settles for 190 frames and records 600 frames per camera. Nine cameras cover Main, the intersection, a return down the row, the threshold, a shop aisle, receiving, roof, survey and block. No active NPCs. Each JSON includes the poses, frame hashes, CPU rendering and GPU times. The table shows the demanding return looking west. Frame times are milliseconds. Memory columns are Godot heap and video estimates in MiB. Launch measures engine start to the recorded session.

| Run | Launch s | Mean | P95 | P99 | Peak | CPU render | GPU | Draws | Heap | Video |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| [base](base.json) | 12.60 | 10.59 | 11.27 | 11.79 | 12.46 | 6.15 | 4.17 | 24,589 | 553 | 1,155 |
| [screen](screen.json) | 12.55 | 12.45 | 19.08 | 25.50 | 33.86 | 7.37 | 4.23 | 23,752 | 552 | 1,155 |
| [stream](stream.json) | 7.51 | 15.82 | 17.31 | 20.36 | 33.47 | 8.86 | 5.87 | 36,860 | 542 | 1,162 |
| [combined](combined.json) | 7.55 | 13.81 | 15.31 | 16.27 | 17.50 | 8.24 | 5.36 | 36,148 | 542 | 1,162 |
| [low](low.json) | 7.30 | 6.97 | 7.76 | 9.69 | 10.76 | 4.09 | 2.69 | 16,613 | 535 | 1,056 |
| [fog](fog.json) | 7.53 | 15.43 | 17.82 | 22.83 | 27.11 | 8.63 | 5.75 | 36,860 | 543 | 1,161 |
| [night](night.json) | 7.42 | 16.28 | 17.56 | 21.30 | 24.84 | 9.01 | 6.05 | 38,474 | 555 | 1,162 |
| [near](near.json) | 7.58 | 7.86 | 8.91 | 11.72 | 12.82 | 4.51 | 3.17 | 17,798 | 536 | 1,077 |
| [near_night](near_night.json) | 7.47 | 9.38 | 12.93 | 15.57 | 25.34 | 5.47 | 3.42 | 19,419 | 536 | 1,077 |

Base keeps all fittings. Screen adds opaque occluders. Stream pages the fitting meshes and lamps. Combined uses both. Low, fog, night and near all use streaming. Near shortens only the shadow range of the small eligible lamps. The [matched comparison](../../../runtime/Shadows.md) follows the shadow atlas across repeated returns. Visibility alone did not explain the cost. Keep the off-axis and loading cases separate from sustained walking. A camera jump can request many interiors in a single frame.

## Real-time player routes

No image saves, fixed timestep or skipped gameplay frames. Stairs is Juniper Lunch across both levels. Mission visits Juniper and Franklin, downloads the pass and both plans and returns to extract. The street routes cross a loading boundary twice and revisit Deane. Each line includes the largest number of simultaneously active infected and the frames exceeding 33.33 ms.

| Run | Seconds | m | Peak AI | FPS | Mean ms | P95 | P99 | Peak | Over 33 | CPU render | GPU | Physics | Heap | Video |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| [stairs](stairs.json) | 72.2 | 95.01 | 0 | 142.27 | 7.03 | 14.94 | 18.48 | 102.12 | 8 | 3.09 | 2.54 | 5.58 | 586 | 1261 |
| [mission](mission.json) | 154.0 | 261.27 | 1 | 108.06 | 9.25 | 15.28 | 19.44 | 187.59 | 7 | 4.40 | 3.31 | 4.06 | 598 | 1357 |
| [walk](walk.json) | 123.3 | 219.18 | 1 | 138.54 | 7.22 | 14.09 | 18.68 | 235.45 | 16 | 3.35 | 2.59 | 7.29 | 591 | 1398 |
| [street](street.json) | 123.0 | 219.18 | 1 | 108.00 | 9.26 | 15.12 | 20.94 | 111.80 | 8 | 4.28 | 3.09 | 3.91 | 590 | 1387 |
| [near_walk](near_walk.json) | 123.0 | 219.18 | 1 | 173.72 | 5.76 | 11.54 | 14.61 | 98.56 | 4 | 2.60 | 2.11 | 3.08 | 587 | 1287 |

In the first assignment the stalker responded but remained 19.09 m away at the signal. The rendered check now requires actual sustained targeting during the extraction event. The fixed-step physics test keeps its 12 m approach requirement. In the recorded mission the closest contact was 10.72 m and the signal recorded 601 pursuit ticks.

The two probe-free walks each completed 381 checks over 219.18 m. The near trial restored three streamed interiors without an emergency load and spent at most 2.91 ms in a measured streaming step. It still had four frames over 33 ms and one 98.56 ms frame. Recording frame costs alongside the streamed work does not isolate every cause. Repeat on the current build, in denser districts, across abrupt turns and with larger actor loads. No hardware floor, release export, Ultra lighting or frame-time guarantee has been established.

## Repeat

Use the [harness](../../../../../../tools/architecture/puas/city_perf.py) with the GPU idle. Without `--write` the reports stay under `temp/puas`. Preserve earlier trials before publishing a new revision.

```sh
python -m tools.architecture.puas.city_perf base screen stream combined low fog night near near_night
python -m tools.architecture.puas.city_perf stairs mission walk street near_walk
```

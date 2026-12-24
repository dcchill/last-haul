# Main, Cary and East Franklin after the floor and cupboard changes

Godot 4.7.2 Flatpak debug build, Forward+, Linux, Intel Core i7-14700K, RTX 4090, seed 1801. The test viewport was 1920 × 1080 at High, scale 1.0, except for the Low trial at 0.67. VSync and frame cap were off. Audio output used the dummy driver. A private profile isolated each run from the campaign. The reported desktop window in motion was 1920 × 1042. See the [presets](../../../../../../../scripts/core/graphics.gd) and [measurement harness](../../../../../../../tools/architecture/puas/city_perf.py).

All fifteen reports have the same registry and navigation digest. The load was 51 surveyed buildings, 214 reachable rooms, 100 compartments and 61,645 navigation polygons. These are separate runs on one installation.

## Westward return along East Main

Each trial visited nine fixed cameras, with 190 warmup and 600 measured frames per station. The view below looks back along the storefronts after the elevated survey. No active NPCs. The JSONs contain the other eight views, camera parameters, costs and frame hashes. Times are in ms except for engine launch in seconds. Heap and video are Godot estimates in MiB. CPU is rendering alone.

| Run | Launch s | Mean | P95 | P99 | Peak | CPU | GPU | Draws | Heap | Video |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| [base](base.json) | 31.81 | 13.28 | 14.65 | 16.93 | 21.02 | 7.63 | 4.91 | 26,486 | 717 | 1,641 |
| [screen](screen.json) | 32.11 | 13.31 | 17.33 | 21.82 | 27.96 | 7.79 | 4.78 | 25,650 | 700 | 1,641 |
| [stream](stream.json) | 17.78 | 17.40 | 18.50 | 20.56 | 25.20 | 9.39 | 6.43 | 36,653 | 666 | 1,569 |
| [combined](combined.json) | 17.87 | 18.04 | 22.54 | 26.86 | 34.97 | 9.88 | 6.48 | 35,954 | 647 | 1,569 |
| [plain](plain.json) | 17.93 | 17.24 | 18.75 | 20.29 | 22.12 | 9.33 | 6.45 | 36,661 | 647 | 1,481 |
| [low](low.json) | 18.10 | 10.96 | 16.63 | 20.88 | 26.12 | 6.34 | 3.79 | 18,475 | 643 | 1,463 |
| [fog](fog.json) | 18.01 | 17.53 | 19.05 | 22.70 | 50.80 | 9.53 | 6.40 | 36,656 | 656 | 1,569 |
| [night](night.json) | 15.55 | 19.63 | 23.10 | 28.75 | 33.68 | 10.56 | 6.96 | 38,778 | 650 | 1,569 |
| [near](near.json) | 17.93 | 10.81 | 14.27 | 21.19 | 23.55 | 6.13 | 3.85 | 19,643 | 650 | 1,491 |
| [near_night](near_night.json) | 17.86 | 11.50 | 14.08 | 18.22 | 23.91 | 6.58 | 4.21 | 21,769 | 649 | 1,491 |

Base holds all furniture. Screen adds opaque occluders. Stream pages the furniture. Combined uses both. Plain bypasses floor contact shading. Near fades shadows from small eligible lamps between 12 and 20 m. All runs except base and screen use furniture streaming. [Matched comparisons](../../../../runtime/Shadows.md) show the effects of repeated camera jumps on the shadow atlas. Those jumps can trigger synchronous loads. Ordinary movement has time to start loading earlier.

## Real-time walking

The first route climbs the stairs in Juniper. The second visits Juniper and Franklin, retrieves the pass and two plans, calls for extraction and remains in the circle under pursuit. Walk includes diagnostic route queries. Street omits them and near_walk also uses the short lamp shadows. All three cross the loading boundary twice and return to Deane. No fixed timestep, frame skipping or image saves. The AI column records peak active infected. Over 33 counts frames over 33.33 ms. Physics uses the engine monitor.

| Run | Seconds | m | AI | FPS | Mean ms | P95 | P99 | Peak | Over 33 | CPU | GPU | Physics | Heap | Video |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| [stairs](stairs.json) | 72.1 | 95.01 | 0 | 106.73 | 9.37 | 17.65 | 24.22 | 93.67 | 13 | 4.10 | 2.95 | 5.63 | 690 | 1741 |
| [mission](mission.json) | 153.9 | 261.27 | 1 | 85.40 | 11.71 | 18.10 | 24.39 | 119.79 | 24 | 5.60 | 3.90 | 4.52 | 703 | 1796 |
| [walk](walk.json) | 123.4 | 219.18 | 1 | 91.13 | 10.97 | 17.52 | 24.12 | 289.68 | 24 | 5.00 | 3.54 | 9.72 | 696 | 1818 |
| [street](street.json) | 123.0 | 219.18 | 1 | 92.87 | 10.77 | 17.64 | 23.99 | 102.33 | 18 | 5.00 | 3.52 | 4.58 | 696 | 1818 |
| [near_walk](near_walk.json) | 123.0 | 219.18 | 1 | 103.81 | 9.63 | 15.87 | 23.56 | 95.76 | 19 | 4.32 | 3.08 | 4.51 | 691 | 1707 |

| Route | Checks | Frames | Above 16.67 ms | Revisits | Urgent | Peak streaming ms | Total streaming ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| stairs | 579 | 7,699 | 574 | 0 | 0 | 3.62 | 761.2 |
| mission | 706 | 13,148 | 1,102 | 1 | 0 | 5.24 | 819.8 |
| walk | 675 | 11,249 | 879 | 3 | 0 | 5.75 | 839.5 |
| street | 672 | 11,426 | 821 | 3 | 0 | 6.55 | 892.7 |
| near_walk | 672 | 12,771 | 534 | 3 | 0 | 5.05 | 871.3 |

The [previous mission](../../../reviews/51/prior-mission.json) spent 477.01 ms in one interval early in the run. A diagnostic at startup was repeatedly searching the complete navigation map for the nearest outdoor polygon. We now match only the tiles that can intersect each query and spread the work over the settling ticks. All 360 probes matched the global search in a [side-by-side run](../../../reviews/51/nearest.txt). This check belongs to the test harness. No player graphics or movement settings changed.

The new mission averaged 85.40 FPS over 153.95 s with 600 pursuit ticks and a closest pursuit sample at 11.17 m. The slowest frame lasted 119.79 ms on the pavement. No route or streaming work was recorded in that interval. Franklin Coil averaged 90.96 FPS compared with 87.43 before the last changes and 26.54 in the [second pilot](../../40/contact/mission.json). A 46.54 ms frame inside Franklin included four path calls totalling 31.46 ms. The traces provide timings, without isolating the causes of the other spikes. Check both the worst intervals and the 99th percentile after adding the remaining blocks.

The streamed west return has 36,653 draws and takes 17.40 ms. It revisits furniture after an aerial camera jump. Eleven urgent page loads occur during the whole nine-view sequence. Shortening the small omni shadow distance lowers that view to 19,643 draws and 10.81 ms. Compare both with the [earlier shadow tests](../../../../runtime/Shadows.md). Keep the ordinary street return and the night comparisons in the decision. Lower-end hardware, Ultra, non-dummy audio, a release export and frame-time guarantees remain unverified.

Run with the GPU free. The commands write to scratch by default. To publish a new series pass `--write --series NAME` and preserve these reports.

```sh
python -m tools.architecture.puas.city_perf base screen stream combined plain low fog night near near_night
python -m tools.architecture.puas.city_perf stairs mission walk street near_walk
```

## Local build cost

Godot baked 99 regions with 61,645 navigation polygons plus the support cache in 33.37 s. The exterior and fitted models have 9,158,270 triangles. The [separate population tests](../../../reviews/51/pressure.json) use headless physics. Memory and frame budgets for a release build remain unverified.

## Two repeated slow frames

The street route averaged 92.87 FPS. With shorter lamp shadows the repeat averaged 103.81 FPS. At 56.66 seconds both reached the Deane Market counter at (247.78, 8.85, 271.84). The two slowest intervals were 102.33 and 95.76 ms at this same place. Both had zero path requests, zero closest-point lookups and zero streaming work in the interval. The walk includes opening FIELD OS and reading its map texture for a diagnostic. The next trial needs separate times for the two operations and for spawning the patrol later on the route. Each run revisited three properties with no urgent loads.

At night, 38,778 draws cost 19.63 ms at the west return. The short fade trial took 11.50 ms with 21,769 draws. These measurements alone do not resolve the appearance of small lights in the deeper streets. Keep the longer range available for matched comparisons.

The instrumented walk was slower than either street test. Its largest three intervals lasted 289.68, 258.39 and 247.92 ms. The harness issued 101, 101 and 97 paths and 250, 250 and 242 point queries in those intervals at the Deane door. Together those three frames contain 299 of the walk's 365 path requests. They exercise the changing portal state repeatedly across the graph. Preserve those checks and separate this stress case from ordinary traffic.

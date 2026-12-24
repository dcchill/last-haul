# Runtime measurements and regression record

23 December 2026. **The proposed 5% frame-time budget remains open.** [Full timings](timings.json) include every route comparison below, the initial unoptimized pass, engine timing monitors, frame spikes, activity states, body counts, loads, memory and post-raid cleanup. These short measurements under a debug editor do not certify release frame rates.

After the perception change the two Woodlands runs measured +14.3% and −0.9% at p95 against their respective baseline runs. Their median frame times stayed within 5% of baseline. The corrected fog approach, EDEN patrol and full eight-animal window all came in below baseline at p95. The accelerated Whiteout traversal rose from 5.438 to 6.595 ms. Badlands rose from 4.59 to 8.41 ms with no animals active and a 0.004 ms p95 director tick. The director alone cannot account for that gap. Treat both as unresolved measurements. The repeat runs and attribution limits below matter more than a single FPS estimate.

## Method

Linux, Intel Core i7-14700K, 32 GB, RTX 4090, Godot 4.7.2, Vulkan Forward+, 1920 × 1080 at native scale, High preset, VSync disabled, no upscaler, no PSX presentation. The native Linux debug extension was built once from the project's pinned dependency in an isolated copy and used on both sides. The source workspace has its own extension configuration. No machine-wide settings changed.

The baseline uses the pre-wildlife project snapshot taken from the working tree at 0b07587f, including the then-current local changes. The comparison adds the wildlife feature and the same [benchmark driver](../../tools/wildlife/benchmark.gd). Later unrelated lighting, human and environment edits in the shared checkout are outside that pair. Use a fresh user-data folder. The launcher ran windowed offscreen with dummy audio and fixed 60 Hz simulation. Each row uses 180 warmup ticks before the first route per map, then 360 post-draw frame intervals per route, sorted by elapsed wall time. Means in the CPU/GPU table refer to measured viewport rendering and the interval from the physics-frame signal to a late script callback. The raw physics monitor can retain a loading peak for a second. Neither CPU column measures the entire frame.

* **Woodlands** — Raid 1, seed 1647517155, approach the valley in the southeast from 49 m to 8 m. The default horde has 279 records and over 100 physical bodies. The group can flee. No additional animal is forced.
* **Whiteout** — Raid 1 with seed 4 and fog at fir hollow. Follow the same approach. The subsequent accelerated observer traversal moves out from 8 m to 223 m and returns, exercising sleep and reactivation. This is a streaming stress case.
* **Everglades** — Raid 1, seed 2116878456, approach the EDEN margin. The harness places the same physical scav in both runs. The wildlife fixture adds one territorial boar near the scav, followed by a second measurement holding the camera at 8 m with the remaining animal slots filled by ordinary animals. The second window follows the first without a reset. These probes bypass admission distance intentionally.
* **Badlands** — Raid 1, seed 145389254, short insertion approach with zero active wildlife. This checks the idle cost. See [the site views](Field.md) for dog activity.
* A gunshot stimulus occurs at frame 285. The observer follows a fixed path with player physics stopped and damage protection enabled. At teardown the harness kills any remaining animals, waits 96 ticks, calls extraction where supported and unloads the raid. The [apex test](Population.md) separately checks the actual exit countdown, settlement and saved sample.

## Final matched run

The final pair uses the same process affinity on both sides, logical processors 0–15 on this machine. Values run from baseline to wildlife in milliseconds. Changes use unrounded values. Woodlands runs twice per process. The first wildlife pair preceded the baseline and the tuned pair followed it. Whiteout, Everglades and Badlands run in a separate pair, baseline then wildlife. The Woodlands images show the second visit. The final harness hides the third-person avatar while retaining the player, equipment, world population and HUD. See the image links for each route endpoint. Thin foliage and departing animals can hide the subject at the last frame.

| Scenario | p50 | p95 | p99 | Worst | Δ p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Woodlands | 6.41 → 6.46 | 11.13 → 12.72 | 14.17 → 16.08 | 17.33 → 17.61 | +14.3% |
| Woodlands | 6.55 → 6.28 | 12.02 → 11.90 | 16.71 → 15.19 | 18.25 → 16.20 | -0.9% |
| Whiteout | 2.96 → 2.94 | 5.09 → 4.78 | 7.20 → 7.13 | 7.72 → 10.20 | -6.1% |
| Whiteout traversal | 2.96 → 3.17 | 5.44 → 6.59 | 7.47 → 7.66 | 9.11 → 8.76 | +21.3% |
| EDEN patrol | 5.23 → 4.72 | 12.69 → 11.73 | 16.83 → 17.11 | 19.31 → 17.83 | -7.5% |
| EDEN cap | 5.35 → 4.97 | 13.06 → 11.29 | 18.05 → 15.74 | 19.44 → 19.55 | -13.5% |
| Badlands | 3.03 → 3.83 | 4.59 → 8.41 | 8.03 → 11.48 | 8.57 → 13.69 | +83.2% |

| Scenario | Render CPU ms | Render GPU ms | Physics callbacks ms | Godot static MiB | Video MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Woodlands | 1.33 → 1.36 | 5.98 → 5.95 | 2.05 → 2.28 | 1320 → 1324 | 1348 → 1548 |
| Woodlands | 1.34 → 1.21 | 6.12 → 5.95 | 2.05 → 2.05 | 1320 → 1324 | 1348 → 1548 |
| Whiteout | 0.70 → 0.70 | 1.49 → 1.49 | 0.51 → 0.54 | 1093 → 1101 | 1733 → 1866 |
| Whiteout traversal | 0.76 → 0.83 | 1.31 → 1.32 | 0.51 → 0.59 | 1094 → 1102 | 1733 → 1866 |
| EDEN patrol | 1.87 → 1.71 | 2.70 → 2.73 | 1.34 → 1.42 | 905 → 913 | 2822 → 2958 |
| EDEN cap | 1.84 → 1.63 | 2.68 → 2.71 | 1.06 → 1.27 | 906 → 914 | 2822 → 2960 |
| Badlands | 0.69 → 0.95 | 2.62 → 2.62 | 0.54 → 0.78 | 2590 → 2597 | 4222 → 4288 |

The horde column counts initial Drifter identities. Physical Drifter counts come from the final horde snapshot, scav counts from the start of each window. The animal column is peak live bodies. Checks and paths are cumulative within each raid. Director times include activation, scheduling, movement and pose updates on the main thread during the sample window.

| Endpoint | Horde | Bodies | Scavs | Animals | Checks / paths | Director p95 / max ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Woodlands](Runs/live-woodlands.jpg) · [base](Runs/base-woodlands.jpg) | 279 | 191 → 191 | 0 → 0 | 4 | 165 / 27 | 0.490 / 2.414 |
| [Woodlands](Runs/live-woodlands.jpg) · [base](Runs/base-woodlands.jpg) | 279 | 190 → 190 | 0 → 0 | 4 | 165 / 27 | 0.411 / 1.812 |
| [Whiteout](Runs/live-whiteout.jpg) · [base](Runs/base-whiteout.jpg) | 153 | 0 → 0 | 1 → 1 | 1 | 44 / 1 | 0.055 / 1.510 |
| [Whiteout traversal](Runs/live-stream.jpg) · [base](Runs/base-stream.jpg) | 153 | 0 → 0 | 1 → 1 | 2 | 58 / 4 | 0.070 / 1.982 |
| [EDEN patrol](Runs/live-everglades.jpg) · [base](Runs/base-everglades.jpg) | 59 | 0 → 0 | 1 → 1 | 5 | 110 / 16 | 0.496 / 2.008 |
| [EDEN cap](Runs/live-cap.jpg) · [base](Runs/base-cap.jpg) | 59 | 0 → 0 | 1 → 1 | 8 | 356 / 64 | 0.930 / 2.461 |
| [Badlands](Runs/live-badlands.jpg) · [base](Runs/base-badlands.jpg) | 51 | 0 → 0 | 2 → 2 | 0 | 0 / 0 | 0.004 / 0.009 |

## Corrections and repeatability

The initial **after1** probe found first-use director peaks of 240.1 ms in Woodlands, 246.4 ms in Whiteout and 220.9 ms at EDEN before the measured routes. Loading the rolled species during insertion and keeping scene resources until teardown reduced those peaks to 10.1, 1.5 and 1.3 ms in **after2**. That moves asset work into raid loading. The final build also skips distant invisible poses, spaces updates by distance, keeps full-rate contact motion inside 12 m, updates immediately at action changes and skips unchanged wetness and torso writes.

### Woodlands before the perception adjustment

With the corrected camera, both runs exceeded the budget. Restricted the perception index to the area around active animals, skipped rebuilding it when no decision needed it and rejected distant non-player bodies before checking faction, sight and line of fire. The adjustment retains player light, stance and hull tests. The table at the top uses the new runs against the same baseline. Both Woodlands-only processes logged two remaining ObjectDB instances and a resource at exit in the first pair, with zero wildlife listeners or bodies left in the tree.

| Scenario | p50 | p95 | p99 | Worst | Δ p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Woodlands | 6.41 → 6.38 | 11.13 → 12.18 | 14.17 → 14.78 | 17.33 → 17.53 | +9.4% |
| Woodlands | 6.55 → 6.45 | 12.02 → 13.14 | 16.71 → 16.90 | 18.25 → 17.94 | +9.4% |

### Earlier fixture issue

The early comparison camera passed inside the third-person avatar. It occluded large parts of the scene in both builds. Corrected the harness and repeated the matched views above. Keep the earlier results below for diagnosis only. The lifecycle and script timing observations still describe those runs.

### First affinity pair, obstructed camera

| Scenario | p50 | p95 | p99 | Worst | Δ p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Woodlands | 5.92 → 6.09 | 8.58 → 12.79 | 11.55 → 18.75 | 14.23 → 19.61 | +49.0% |
| Whiteout | 2.88 → 3.19 | 3.55 → 5.34 | 4.00 → 7.09 | 4.51 → 9.00 | +50.2% |
| Whiteout traversal | 2.96 → 3.20 | 3.77 → 6.14 | 4.12 → 9.70 | 5.24 → 11.00 | +62.9% |
| EDEN patrol | 5.13 → 6.09 | 13.12 → 13.10 | 17.29 → 16.71 | 19.74 → 17.36 | -0.2% |
| EDEN cap | 4.58 → 5.33 | 9.60 → 13.05 | 14.27 → 16.99 | 17.60 → 21.17 | +35.9% |
| Badlands | 3.85 → 4.47 | 9.17 → 9.44 | 13.03 → 12.29 | 14.72 → 13.66 | +2.9% |

The following earlier pairs used unrestricted CPU scheduling. Repeating Whiteout in the same baseline process moved its p95 from 4.55 ms to 12.51 ms without any wildlife. In the paired wildlife process the corresponding values were 13.58 ms and 6.84 ms. Differences of this size and opposite sign preclude attributing the full gap to animal simulation. Other project checks ran concurrently during portions of the tests. Keep both measurements visible. Repeat sustained tests with fixed power and clock conditions and real audio before sign-off.

### Before1 and after2, warmed species

| Scenario | p50 | p95 | p99 | Worst | Δ p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Woodlands | 6.53 → 6.52 | 9.65 → 9.51 | 12.15 → 11.42 | 13.85 → 12.61 | -1.4% |
| Whiteout | 3.26 → 3.19 | 4.66 → 4.45 | 5.40 → 4.89 | 8.01 → 6.19 | -4.4% |
| EDEN patrol | 4.90 → 4.53 | 6.19 → 6.19 | 7.39 → 7.79 | 9.13 → 9.68 | -0.1% |
| EDEN cap | 5.51 → 4.84 | 24.89 → 6.31 | 28.19 → 7.38 | 36.87 → 12.40 | -74.7% |
| Badlands | 3.38 → 3.34 | 4.57 → 4.38 | 5.89 → 5.14 | 9.56 → 7.57 | -4.2% |

### Before2 and after3, repeated lifecycle

| Scenario | p50 | p95 | p99 | Worst | Δ p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Woodlands | 5.96 → 6.21 | 8.28 → 14.60 | 10.36 → 18.04 | 11.17 → 19.28 | +76.3% |
| Whiteout | 3.16 → 4.47 | 4.55 → 13.58 | 5.13 → 15.22 | 6.99 → 18.71 | +198.1% |
| Whiteout traversal | 3.45 → 3.83 | 4.96 → 12.69 | 5.79 → 14.99 | 6.64 → 18.97 | +155.7% |
| EDEN patrol | 4.48 → 6.15 | 5.75 → 15.12 | 6.28 → 19.17 | 7.67 → 20.95 | +163.1% |
| EDEN cap | 4.38 → 7.10 | 5.71 → 18.11 | 6.84 → 21.76 | 12.11 → 24.11 | +217.3% |
| Badlands | 6.45 → 7.16 | 14.24 → 15.19 | 18.21 → 17.04 | 23.14 → 17.54 | +6.6% |
| Whiteout | 5.00 → 3.45 | 12.51 → 6.84 | 15.21 → 9.12 | 16.52 → 11.65 | -45.3% |
| Whiteout traversal | 4.32 → 3.28 | 11.31 → 4.77 | 13.38 → 5.51 | 15.68 → 6.39 | -57.8% |

The Whiteout traversal dropped from one active body to zero at frame 142, rose to two at frame 164 and finished on one from frame 252. The [retirement test](../../tests/test_wildlife.gd) separately verifies identity, health and the visible-entry guard.

Every teardown in the five-raid pair returned to 17 nodes, zero wildlife bodies and zero Stimuli listeners. Static memory after the first and repeated Whiteout exits rose from 814 to 989 MB in the baseline and 817 to 992 MB with wildlife. The increase spans two other regions. Similar growth on both sides does not establish a plateau. Both graphics processes reported seven texture RIDs still allocated at shutdown. Long-session memory stability remains open.

## Regression checks

* The final shared checkout compiled **760 scripts with zero failures**. The isolated native wildlife run passed **360 checks** across population, contacts and evidence. With campaign and audio the focused native run passed **1,689 checks**. The wider fallback job passed **11,463**. The standalone DeCay scene passed all five groups in both snapshots.
* In the wider native comparison all 234 methods ran across 20 suites. The first baseline process stopped after 177 methods. A second process with the same source and native library completed the other 57. The wildlife run returned 39 failed checks out of 16,483. Twenty-two were missing credits in the isolated copy. After syncing the existing [audio ledger](../../assets/audio/CREDITS.md#wildlife-recordings), the full audio suite passed on both AI paths. Each of the other 17 matched a failure in the pre-wildlife baseline. Four concern Field OS weapon previews and Modify, two concern AI squad sharing and the brute charge, and eleven concern scav cover, ammunition, perception and search. This is not a clean run of the whole test suite.
* The isolated full run logged 96 menu slider callbacks after deletion. The pre-wildlife copy reproduced all 96 by running the three-raid loop and live foliage distance consecutively. The current shared checkout passed the same 117 assertions without callback errors. Its menu already disconnects the handler when the slider leaves the tree.
* Existing Linux diagnostics include the unavailable latency upscaler, fallback from scene UIDs to paths and navigation edge overlap warnings. The checkout additionally lacks the Linux native scav binary. The separate native comparison used the matching debug build. Asset catalog validation reported 263 entries, zero errors and 16 existing warnings.
* Plain architecture verification stops at the missing Phase 2 archive. The tool's historical option supplied 3,351 missing files from 0cb14b49 in a temporary directory. It verified 528 coverage records, 1,775 Phase 2 pairs, 4,812 frames and the 339-image index. The coverage ledger notes the nearest surveyed building for 22 outdoor habitats within wake distance. No property or loot count was changed.

## Commands

Use the same Godot executable, imported project, native extension and driver in each copy for timing. The native build uses the project's native/tools/bootstrap.py and a template_debug SCons build. The CPU selection below is specific to the test host. For the corrected runs, invoke the last command twice per copy. First use woodlands woodlands as the region arguments, then whiteout everglades badlands. The earlier five-raid probe omitted taskset and used woodlands whiteout everglades badlands whiteout.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --path . --headless --script res://tests/check_compile.gd
LH_SUITES=wildlife,wildlife_contacts,wildlife_evidence,campaign,audio LH_LEGACY_SCAVS=0 \
  godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
LH_LEGACY_SCAVS=1 LH_SUITES=wildlife,wildlife_contacts,wildlife_evidence,campaign,trading,inventory,profile,helix,profile_migration,audio \
  godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
LH_TEST_TRACE=1 LH_SUITES=raid,ai,helix,scav_ai,inventory,profile,profile_migration,vehicle,world_events,redline,loop,campaign,audio,field_os,woodlands_features,map_availability,thermal,thermal_infection,survival,trading \
  godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
godot --headless --fixed-fps 60 --path . res://tests/decay.tscn
python tools/architecture/verify.py --phase2-from 0cb14b49
python tools/assets/check_catalog.py
taskset -c 0-15 godot --path . --audio-driver Dummy --position -5000,-5000 --disable-vsync \
  --resolution 1920x1080 --fixed-fps 60 res://tools/wildlife/benchmark.tscn -- \
  "$(mktemp -d)" whiteout everglades badlands
```

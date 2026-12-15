# Performance qualification

Results are wall-clock milliseconds on an i7-13700H and Iris Xe, Windows, Godot 4.7.2 editor binary running the project, Forward+ Vulkan, Jolt, High, native scale, VSync off. Runs used the same local workspace with concurrent development and other Godot processes. In particular the integrated run overlapped automated tests. These captures show observed cost and variability. They cannot isolate the causal cost of this patch.

The project frame goal is 16.67 ms. The working manager budget is 1.67 ms mean per fixed tick, about a tenth of that frame. A pair passes only if both means meet the named budget. The p95 comparison flags a rise over 10% in the average of the two per-run percentiles. No count is a runtime cap.

## Real raid insertion at 1920 by 1080

Two raid 1 starts per map, seed(7451), 09:30, clear, High, normal gameplay camera and HUD. Wait for insertion and 120 physics ticks. Time 300 successive post-draw intervals, with one shared gunshot event at frame 30. Native scav simulation and map vehicle eligibility are enabled. Zero physical scavs at a distant insertion does not imply zero abstract records. The benchmark records physical bodies only in scavs and infected. Vehicles are counted in the raw records. No forced chase or synthetic combatants here.

| Map | Before mean | Grey mean | First assets mean | Final mean | Final p95 | p99 | 1% low FPS | Horde mean | CPU | Frame | p95 change |
|---|---|---|---|---|---|---|---|---|---|---|---|
| perimeter | 25.11 / 25.63 | 25.39 / 24.45 | 33.43 / 29.60 | 26.30 / 23.97 | 45.68 / 39.01 | 64.33 / 45.57 | 14.20 / 17.10 | 0.64 / 0.69 | pass | miss | +42.2% flag |
| everglades | 33.89 / 34.92 | 54.67 / 32.97 | 53.65 / 46.17 | 34.34 / 35.67 | 43.13 / 47.86 | 80.47 / 62.94 | 9.31 / 14.28 | 0.35 / 0.35 | pass | miss | +24.4% flag |
| woodlands | 45.59 / 43.80 | 46.67 / 84.90 | 76.70 / 45.64 | 41.81 / 41.50 | 43.16 / 42.80 | 43.84 / 43.30 | 22.73 / 22.99 | 1.41 / 1.45 | pass | miss | -5.6% |
| whiteout | 19.74 / 19.04 | 24.01 / 21.85 | 22.19 / 34.17 | 18.31 / 18.07 | 18.85 / 18.57 | 20.05 / 19.19 | 46.04 / 41.93 | 0.91 / 0.87 | pass | miss | -16.2% |
| terminal | n/a | n/a | n/a | 36.08 / 37.49 | 37.02 / 36.56 | 37.50 / 84.83 | 26.41 / 11.08 | 1.46 / 1.33 | pass | miss | n/a |
| eidolon | n/a | n/a | n/a | 39.80 / 39.98 | 97.83 / 89.67 | 154.32 / 200.02 | 5.06 / 4.18 | 0.70 / 0.70 | pass | miss | n/a |

| Map and trial | Logical | Dead | Physical proxies by tier 1 / 2 / 3 | Vehicles | Physics | Render CPU | GPU | Draw calls | Engine RAM / VRAM MiB | Manager p95 / max |
|---|---|---|---|---|---|---|---|---|---|---|
| perimeter 1 | 136 | 3 | 0 / 0 / 0 | 0 | 12.52 | 1.98 | 25.10 | 803 | 509 / 1406 | 1.59 / 4.10 |
| perimeter 2 | 136 | 2 | 0 / 0 / 0 | 0 | 8.62 | 2.31 | 22.78 | 803 | 524 / 1406 | 1.54 / 4.77 |
| everglades 1 | 59 | 0 | 0 / 0 / 0 | 4 | 9.15 | 1.28 | 33.52 | 457 | 769 / 1674 | 0.71 / 1.83 |
| everglades 2 | 59 | 0 | 0 / 0 / 0 | 4 | 11.03 | 1.46 | 34.01 | 457 | 785 / 1674 | 0.68 / 1.86 |
| woodlands 1 | 279 | 0 | 48 / 0 / 0 | 0 | 8.41 | 2.09 | 41.19 | 1436 | 611 / 1757 | 3.54 / 9.97 |
| woodlands 2 | 279 | 0 | 48 / 0 / 0 | 0 | 8.69 | 2.06 | 40.84 | 1436 | 611 / 1757 | 3.62 / 10.12 |
| whiteout 1 | 157 | 1 | 0 / 0 / 0 | 0 | 8.73 | 2.18 | 17.60 | 692 | 999 / 1827 | 1.94 / 6.67 |
| whiteout 2 | 157 | 1 | 0 / 0 / 0 | 0 | 8.35 | 2.16 | 17.37 | 692 | 1105 / 1827 | 1.82 / 5.40 |
| terminal 1 | 158 | 2 | 24 / 4 / 0 | 0 | 12.93 | 1.86 | 35.38 | 744 | 754 / 1781 | 3.30 / 7.62 |
| terminal 2 | 158 | 3 | 24 / 4 / 0 | 0 | 9.59 | 1.81 | 36.81 | 750 | 754 / 1781 | 2.99 / 8.71 |
| eidolon 1 | 85 | 1 | 9 / 0 / 0 | 0 | 26.73 | 3.52 | 30.83 | 1541 | 849 / 2839 | 1.50 / 12.18 |
| eidolon 2 | 85 | 1 | 10 / 0 / 0 | 0 | 11.82 | 3.81 | 30.33 | 1542 | 850 / 2839 | 1.49 / 22.80 |

See [before](measurements/before.jsonl), [grey](measurements/grey.jsonl) [first assets](measurements/integrated.jsonl) and [final](measurements/final.jsonl) for all samples. Baseline predates the replacement. Grey used the first proxy and logged scale warnings, so timing there includes log overhead. First assets used the new cohort and distant model before interval sweeps. Final used interval sweeps, staggered classification, submersion and vehicle fixes. A subsequent prone pose and facing adjustment is outside that timing window. Terminal and Eidolon are deployment checks without before samples. Woodlands geometry was under concurrent revision. All integrated runs initialized the requested count and passed conservation.

The viewport supplies CPU render and GPU time. Physics is the engine monitor, sampled per draw. Neither can be added to the other to infer frame time. Horde times cover manager callbacks including physics queries, excluding worker and renderer time. Its mean and max include warmup. Its p95 is over the last 2,048 ticks at most. The 1% low uses the mean of the worst three samples. Memory is engine static and reported video memory, not process working set. Object counts, pool misses and setup time are proxies for allocation pressure. Per-allocation traces, complete main-thread times, hardware-independent timings, a leak soak and export timings are unavailable.

## Deterministic logic stress

Two trials at seed 89, 60 warm and 300 measured ticks each, 60 Hz. Active members steer at 20 Hz and others at 1 Hz. All move in packed arrays with changes of direction, contact unions and separation. No renderer or scene actors. All 30 trials conserved their initial IDs. The [raw arrays](measurements/logic.jsonl) give total, active, zero-based repeat, mean, median, p95, p99, maximum, final groups and dead.

| Total | Active | Mean | p95 | CPU |
|---|---|---|---|---|
| 100 | 10 | 0.13 / 0.13 | 0.30 / 0.32 | pass |
| 100 | 50 | 0.37 / 0.34 | 0.74 / 0.57 | pass |
| 100 | 100 | 0.58 / 0.60 | 0.98 / 0.95 | pass |
| 250 | 25 | 0.34 / 0.33 | 0.73 / 0.72 | pass |
| 250 | 100 | 0.75 / 0.86 | 1.29 / 1.74 | pass |
| 250 | 250 | 2.06 / 2.07 | 3.44 / 3.62 | miss |
| 500 | 50 | 1.00 / 0.78 | 2.54 / 2.50 | pass |
| 500 | 150 | 1.68 / 1.58 | 3.08 / 2.77 | miss |
| 500 | 300 | 2.38 / 2.60 | 3.81 / 4.04 | miss |
| 500 | 500 | 4.42 / 4.58 | 6.46 / 6.53 | miss |
| 1000 | 50 | 1.28 / 1.30 | 4.81 / 4.20 | pass |
| 1000 | 150 | 2.23 / 2.13 | 5.74 / 5.73 | miss |
| 1000 | 300 | 3.16 / 3.21 | 5.38 / 5.99 | miss |
| 1000 | 500 | 4.61 / 4.51 | 7.25 / 7.06 | miss |
| 1000 | 1000 | 8.51 / 8.26 | 12.58 / 11.61 | miss |

## Rendered visibility sweep at 1280 by 720

This diagnostic uses a raised collision surface above Perimeter, two straight corridors, an elevated camera and a deterministic placement grid. Scavs and special actors are cleared only here for isolation. Each repeat has 30 warm frames and 100 timed post-draw intervals with a fixed 1/60 simulation step per draw. Frame time remains measured wall time. Visible means proxy centers in the frustum, including partial occlusion. Expect simplified proxies at this range. Setup is a forced conversion outside the sample. It shows cold pool cost. It does not represent bounded live frame conversion. The second repeat reuses bodies. See [before interval sweeps](measurements/sweep.jsonl) and [after](measurements/optimized.jsonl). Both passes matched every requested frustum count and conserved all IDs.

| Total | Requested | In frustum | Setup | Mean | p95 | p99 | Prior manager | Manager mean | CPU | Frame | Conserved |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 100 | 10 | 10 / 10 | 2.23 / 0.65 | 17.53 / 17.49 | 18.10 / 17.93 | 18.63 / 18.02 | 0.62 / 0.91 | 0.68 / 0.83 | pass | miss | yes |
| 100 | 50 | 50 / 50 | 7.14 / 1.28 | 17.54 / 17.52 | 17.79 / 17.96 | 18.26 / 18.19 | 1.06 / 1.03 | 0.99 / 1.32 | pass | miss | yes |
| 100 | 100 | 100 / 100 | 8.63 / 0.76 | 17.74 / 17.68 | 18.17 / 18.08 | 18.41 / 18.32 | 1.58 / 1.85 | 1.35 / 1.60 | pass | miss | yes |
| 250 | 25 | 25 / 25 | 2.92 / 1.06 | 17.20 / 16.93 | 17.66 / 17.35 | 17.72 / 17.47 | 1.89 / 1.75 | 2.00 / 1.29 | miss | miss | yes |
| 250 | 100 | 100 / 100 | 21.32 / 1.84 | 17.45 / 17.40 | 17.85 / 17.85 | 18.14 / 17.99 | 2.56 / 2.72 | 1.97 / 2.24 | miss | miss | yes |
| 250 | 250 | 250 / 250 | 44.83 / 5.16 | 18.83 / 18.44 | 19.57 / 18.71 | 22.97 / 19.13 | 4.37 / 4.29 | 3.31 / 2.29 | miss | miss | yes |
| 500 | 50 | 50 / 50 | 5.94 / 9.77 | 17.17 / 17.25 | 17.89 / 18.03 | 18.69 / 18.30 | 2.85 / 3.08 | 2.58 / 3.01 | miss | miss | yes |
| 500 | 150 | 150 / 150 | 11.01 / 2.04 | 18.06 / 17.89 | 19.08 / 18.48 | 20.95 / 18.67 | 4.15 / 3.79 | 3.68 / 2.51 | miss | miss | yes |
| 500 | 300 | 300 / 300 | 17.66 / 4.10 | 19.09 / 19.81 | 19.65 / 23.36 | 23.14 / 25.61 | 4.50 / 5.10 | 3.44 / 5.22 | miss | miss | yes |
| 500 | 500 | 500 / 500 | 53.83 / 2.95 | 20.92 / 20.44 | 23.20 / 20.96 | 26.23 / 21.06 | 7.19 / 6.28 | 4.45 / 3.68 | miss | miss | yes |
| 1000 | 50 | 50 / 50 | 9.03 / 5.27 | 17.28 / 17.32 | 18.36 / 18.35 | 19.97 / 25.54 | 4.37 / 4.88 | 3.72 / 3.89 | miss | miss | yes |
| 1000 | 150 | 150 / 150 | 19.01 / 4.13 | 18.20 / 18.24 | 21.39 / 21.05 | 24.95 / 37.27 | 4.86 / 5.44 | 3.37 / 3.35 | miss | miss | yes |
| 1000 | 300 | 300 / 300 | 30.57 / 4.51 | 18.91 / 19.12 | 19.08 / 20.92 | 19.77 / 23.29 | 6.25 / 6.10 | 3.64 / 4.81 | miss | miss | yes |
| 1000 | 500 | 500 / 500 | 24.96 / 4.78 | 20.73 / 20.37 | 22.69 / 20.74 | 27.42 / 21.27 | 9.79 / 6.20 | 5.08 / 4.57 | miss | miss | yes |
| 1000 | 1000 | 1000 / 1000 | 69.07 / 4.69 | 26.88 / 42.98 | 35.23 / 51.47 | 37.95 / 74.11 | 12.72 / 14.73 | 7.87 / 8.39 | miss | miss | yes |

## Interpretation

All twelve final insertions met the mean manager budget. All twelve missed 16.67 ms for the whole frame. The final p95 increased more than 10 percent on Perimeter and Everglades. Seven of the 30 optimized visible trials met the mean manager budget. None met the overall frame target. The second Eidolon startup took 191.954 seconds versus 46.927 seconds on the first. Its 300 measured frames began after startup and warmup. On closing this six-map sequence Godot warned of seven leaked texture RIDs. This warning was absent in the four-map sequences and the isolated crowds. Ownership remains unknown. See [filtered output](measurements/checks.txt).

At 1,000 visible the number of manager obstruction rays fell from 100,000 to 6,823 and 6,649 over the 100 timed draws. The director sweeps one predicted movement interval and interpolates position and hit areas each physics tick. It staggers distant classification and skips redundant spatial reindexing. Mean manager cost fell from 12.72 / 14.73 to 7.87 / 8.39 ms. Whole frame time changed from 37.00 / 38.9 to 26.9 / 43.0 ms. A faster manager did not ensure faster total frames.

The 1080p frame target was already missed by the baseline. Full raids and the dedicated field encounter show that crowd cost is workload dependent. Inspect path counts, simulated queue latency in seconds, rays, per-tier steering counts, pool growth, changes, voices, ragdolls, startup and texture bytes in the JSON lines. Counters on the manager span its lifetime except where the sweep resets them. The sweep isolates distance rendering. The field fixture covers close contact. Neither covers sustained driving through 1,000 close attackers, a mass doorway jam or prolonged offscreen combat.

Prioritize spreading grid rebuilds and connectivity probes across ticks, reducing far transform and query cost, measuring the skin and collision costs separately, and testing predictive warmup through abrupt camera changes. Reprofile on a quiet host before selecting any native kernel. There is no new binary dependency.

## Incremental grid and native steering

Two headless comparisons on the i7-13700H alternated the previous and updated populations within each tick, swapping execution order each tick. Each used the [logic fixture](../../tools/drifters/logic.gd) placement, seed 89, 1,000 IDs, 60 warm and 300 timed ticks. The comparison used the director's 12-tick group and 36-tick contact schedules for each revision, including the old rebuild after unions. The regular logic fixture retains its historical 15-tick stress cadence. The update used the debug Windows extension. Values are elapsed milliseconds per tick for population logic alone. All twelve populations conserved their IDs.

| Active at 20 Hz | Previous mean | Updated mean | Previous p95 | Updated p95 |
|---|---|---|---|---|
| 50 | 1.47 / 0.65 | 0.81 / 0.32 | 4.72 / 2.15 | 2.09 / 1.07 |
| 500 | 5.66 / 1.84 | 2.56 / 0.70 | 9.71 / 3.25 | 5.51 / 1.37 |
| 1,000 | 19.47 / 3.46 | 7.91 / 1.17 | 40.13 / 5.38 | 18.73 / 1.97 |

Other Godot processes were running and machine load varied substantially. Read each column in run order. The paired differences include scheduling changes and C++ together. This test excludes the director's world queries, animation, physics and rendering. The [field fixture](../../tools/drifters/field.gd) separately checked that a standard body advances four aligned steps per sweep at 60 Hz and a stationary body skips movement queries.

The [rendered sweep](measurements/native_grid.jsonl) used the 720p Iris Xe setup above. All 30 trials used the native grid, preserved the population and matched the requested visible count. The new sweeps counter accumulates across trials for each population size. Rays and steers reset after warmup. These tests exercise simplified bodies and abstract records. They do not measure the standard body's four-step interpolation.

| Visible of 1,000 | Manager mean | Manager p95 | GPU mean | Frame mean | Frame p95 |
|---|---|---|---|---|---|
| 50 | 2.16 / 2.33 | 3.33 / 3.30 | 19.78 / 20.56 | 20.37 / 22.45 | 25.91 / 30.93 |
| 500 | 4.91 / 4.96 | 6.61 / 7.53 | 23.58 / 22.53 | 24.71 / 25.49 | 29.84 / 29.57 |
| 1,000 | 7.65 / 8.07 | 11.59 / 11.52 | 26.78 / 26.52 | 29.53 / 29.63 | 34.01 / 34.76 |

At 1,000 visible the manager remains well above 1.67 ms. GPU time alone exceeds 16.67 ms. The historical sweep ran under different load, so these samples do not establish a whole-frame speedup.

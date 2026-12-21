# EHIS qualification

**Hold the default rollout.** Measured 20 December 2026. The [implementation](README.md) is available in real raids through the debug switch. The 100 and 200 performance targets remain open. The 500-body stress case produced severe stalls.

## Performance findings

| Workload | Before | EHIS | Assessment |
|---|---:|---:|---|
| 100 bodies, p95 frame | 9.07 ms | 8.06 ms | +5.54 ms over EHIS zero, misses +2 ms |
| 200 bodies, p95 frame | 16.57 ms | 14.35 ms | +11.84 ms over EHIS zero, misses +4 ms |
| 100 bodies, director mean | 2.40 ms | 1.54 ms | About 36% lower. AI-only 1 ms target unverified |
| 200 bodies, director mean | 4.65 ms | 3.00 ms | About 35% lower. No pending promotions at exit |
| 300 bodies, short p95 | 34.64 ms | 28.95 ms | 300 in frustum. Misses 60 Hz |
| 500 bodies, short p95 | 160.92 ms | 106.39 ms | 500 in frustum. Severe stalls |

At 100 the median mean-frame rate changed from about 175 to 189 FPS and the median 1% low from 92.8 to 100.4 FPS. At 200 those figures changed from about 76 to 90 FPS and 49.1 to 52.9 FPS. The matched zero case was about 492 FPS with EHIS. Even with the per-tick reduction, frame-time overhead is material.

The [packaged ballfield view](raid_field_100.jpg) is a diagnostic starting formation on actual Perimeter terrain. The camera is elevated. A shot initiates movement. All 100 were in the frustum at every sample and all 100 were moving through second five. Between 96 and 99 were moving at later samples. In this eight-second trace p95 was 16.30 ms, p99 17.47 ms and director mean 6.79 ms. Full movement cost 2.91 ms and pose evaluation 2.43 ms per tick. Every survivor reached the full tier. The HUD can still show the previous loading-rate sample at capture. Use the post-draw intervals in the [transcript](checks.txt).

The 500-body short sweep ended at 12,510 calls and 12.87 million primitives. It had 500 standard skinned bodies. The current far mesh already uses a shared single-surface shader. MultiMesh grouping that mesh by spatial tile and outfit would only affect the simple tier. It would require per-instance gait transport, independent hit mappings and thermal handling, and would leave the measured standard crowd unchanged. No instancing speedup is claimed. A useful next experiment is to profile per-surface and shadow pass submissions, skin upload and hit-zone broadphase independently, then compare a batched pose representation with the same uniforms, silhouette, seven hit zones and motion at equal distances. Lowering the near model quality or cutting the population would invalidate the comparison.

## Headless integration and limits

[Recorded raids](maps.json) include one insertion on each profile. Times are director microseconds per physics tick, including the optional phase trace. The history arrays hold simulated second, Godot static bytes, node count, dead, bodies, deferred conversions and pending routes. Phase order is spatial, senses and routes, detail, steering and sweeps, distant, walk, pose and remaining work. Flock preparation is included in remaining work. Headless fixed 60 Hz simulation can run faster than wall time.

| Zone | Initial | Simulated seconds | Mean ?s | Worst ?s |
|---|---:|---:|---:|---:|
| Perimeter | 160 | 180 | 549 | 7,863 |
| Everglades | 88 | 8 | 349 | 689 |
| Whiteout | 134 | 8 | 307 | 1,255 |
| Badlands | 69 | 8 | 180 | 3,296 |
| Terminal | 148 | 8 | 482 | 3,219 |
| Eidolon | 81 | 8 | 205 | 1,931 |
| Woodlands | 235 | 8 | 408 | 1,001 |

The 15-second Perimeter runs at 1,000 and 2,000 initialized records averaged 3.63 and 5.63 ms, with 822 and 1,808 abstract records at exit. Seven and 23 legitimate deaths were counted. Peak route counts reached 97 and 204 before draining to zero and one. Peak conversion backlogs of 24 and 104 cleared. The 2,000 run had a 77.12 ms maximum tick, so worst-case latency is unresolved. No remote records are counted toward visible crowd goals.

Earlier ten-second [nearest-point runs](soak-diagnostic.json) averaged 16.17 and 33.21 ms. [Indexed projection](navsoak-diagnostic.json) reduced those to 2.51 and 6.04 ms. [Whiteout before slicing](finalsoak-diagnostic.json) showed 72.84 ms on the longest tick. Moving the initial build into loading and slicing live rebuilds brought that maximum to 1.26 ms. Index construction is still real work, with 76.06 ms cumulative surface build time on the final Whiteout run.

The longer run exercised 36,001 director ticks, 32 merges, 26 splits, 19 deaths and 638 changes over ten simulated minutes. All 160 identities were accounted for and queues drained. The forced 80-sound bursts evicted 321 sounds from the bounded queue. The [Windows working set](working_set.csv) includes startup and is sampled by wall time. Static memory grew from 1.422 GB to 1.483 GB. Between simulated seconds 300 and 590 it grew by about 0.7 MB. Node counts fell from 30,473 to 30,461. There was no unbounded queue or observed identity leak in this run. The growth is not attributed to a particular owner, so memory stability is not certified.

## Packaged run and regression review

The [Windows debug export](packaged/README.md) includes the final surface index and scheduling changes. The 12-second comparison is a separate diagnostic with phase tracing on. At 100, pose work dropped from 1.46 to 0.41 ms per tick while steering increased from 0.16 to 0.23 ms. At 200, pose work fell from 2.84 to 0.86 ms. Frame overhead was still +5.38 and +12.19 ms. The three longer developer runs carry more weight. A release export and three full-length packaged trials per count remain unverified.

The native core suite passed 2,231 checks. The [specific swarm checks](../../../tools/drifters/swarm_checks.gd) passed 51 checks covering native and script sampling, observer relevance, delayed/occluded alerts, floor projection, split hysteresis, death and cache invalidation. The original logic sweep passed. The [field fixture](../../../tools/drifters/field.gd) passed 52 checks headless and 56 with captures. They include ray hits, armor, injuries across all tiers, interruptions, water, vehicle contact, search, exposure and cleanup. Both two-peer full-raid and lightweight guest runs completed and settled successfully. Neither establishes guest visual quality or dense-bandwidth behavior at maximum party size.

The focused AI, thermal infection and aircraft checks passed 40 of 41. A Brute went from chase to attack without charging. The same assertion failed in the isolated legacy-mode control. This is also recorded in the [earlier production ledger](../README.md). Special brains were left alone. These tests do not replace the full repository suite.

The [approach](approach.jpg), [close contact](contact.jpg), [ground](ground.jpg) and [distant](distant.jpg) views show the existing skinned outfits, prone response and distant silhouettes on the ballfield. The contact fixture forces positions and tiers. Rows and some overlapping bodies are visible in these staged setups. The foreground character obscures part of the closest contact. Stills cannot prove foot stability or continuity through scope and camera transitions. No model, texture, audio, map geometry, placement or loot asset was introduced.

Remaining acceptance work includes long moving combat in dense streets and on stairs, simultaneous separated co-op observers, live streaming and scope reveals, all weather and wildlife inputs, long-range animation and audio review, and an allocation profiler pass. Runtime navigation edge warnings persisted in both modes. The queue and conservation checks do not establish path quality. The ten-minute soak counted 24,119 obstructed substeps. Track repeated failures per individual before accepting congestion recovery. Physics callback samples during short traces can include setup. Use a dedicated engine profiler for exclusive costs and any release decision.

## Method and reproducibility

Godot 4.7.2 stable official ed1daf0bf, Windows x86-64, Jolt, Vulkan Forward+, GeForce RTX 4090 driver 32.0.16.1088, Core i7-14700K. High preset, native 1920 × 1080, scale 1.0, VSync and foreground/background limits off. Perimeter raid 1, seed 7451 for setup, 89 for Drifters, clear day starting at 09:30. The initial pre-change pursuit probe ran at 3840 × 2160 and sampled physics ticks. It identified poses as a hotspot and is excluded from frame comparisons.

[Benchmark scene](../../../tools/drifters/benchmark.gd) uses an actual Raid and the existing elevated test platform with a stationary camera, no other AI, fixed starting rows and alternating lateral goals. The player is invulnerable. All Drifter state, contact, rendering and hit code runs. Warmup is 150 physics ticks. Zero clears the director. Every nonzero trial requests exactly the stated population. Frustum checks sample body centers once per second. They cannot measure pixel occlusion. A movement sample uses nonzero simulated velocity above 0.1 m/s. Natural turns may bring individuals to rest. The controlled corridor isolates rendering and steering and does not qualify real contact or navigation.

The [matched runs](matched/README.md) used the editor binary in game mode. The existing system at revision 9e4e9064 ran before the AI changes. The candidate used native flocking and shared walk poses. The later surface index, classification of populations above 512, live rebuild scheduling and final validation guards were tested separately. [Short sweeps](sweep/README.md) used one six-second sample per count in each mode. These development runs shared the workstation with compilation, packaging or headless tests at times. Treat small differences and isolated spikes cautiously.

Intervals are wall time between post-draw callbacks. Percentiles use nearest rank. The 1% low is 1000 divided by the mean of the slowest rounded-up 1% of intervals in milliseconds. The report takes the median of each metric across runs, then subtracts the corresponding zero median. Director mean uses the change in accumulated microseconds divided by physics ticks after warmup. It includes movement, presentation and contact. It is not an AI-only measurement. Physics and render times are engine samples averaged over draw callbacks. GPU is the measured viewport time. Engine phase times overlap. Never sum them to reconstruct a frame. Draw calls, primitives, VRAM and nodes are end snapshots. Director p95 includes up to 2,048 recent ticks. Path worker time is cumulative elapsed time inside queries, not thread utilization.

### Commands

Run from the repository root with an imported project. Use a fresh output folder for captures. Use either the explicit before/after switches or `--compare` without mode overrides. The latter alternates the original and candidate modes in a single process. For comparison to the exact historical revision, run the same harness there.

```powershell
& $godot --headless --path . --script res://tools/drifters/logic.gd -- --require-native
& $godot --headless --path . res://tools/drifters/swarm_checks.tscn -- --require-native
& $godot --headless --fixed-fps 60 --path . res://tools/drifters/field.tscn -- --ehis
& $godot --headless --fixed-fps 60 --path . res://tools/drifters/soak.tscn -- perimeter,1000,15 perimeter,2000,15 perimeter,0,180 everglades whiteout badlands terminal eidolon woodlands --trace-phases
& $godot --headless --fixed-fps 60 --path . res://tools/drifters/soak.tscn -- perimeter,0,600 --trace-phases
py -3.10 tests/coop/run.py 2 --godot $godot --raid --ehis
& $godot --path . --position -5000,-5000 --disable-vsync res://tools/drifters/benchmark.tscn -- 0 100 200 --compare --seconds=60 --repeat=3 > .tmp/compare.log
py -3.10 tools/drifters/report.py --out .tmp/comparison .tmp/compare.log
& $godot --path . --position -5000,-5000 res://tools/drifters/benchmark.tscn -- 0 25 50 100 150 200 300 500 --ehis --seconds=6 --repeat=1
& $godot --path . --position -5000,-5000 res://tools/drifters/field.tscn -- .tmp/drifter-views --ehis
```

The [debug export helper](../../../tools/drifters/export_benchmark.py) stages a private copy under .tmp, retaining the desktop preset's renderer and native extension. It selects the benchmark as startup scene, includes its tools and uses the matching Windows debug template. Supply the path to the unpacked template and set `$bench` to the printed console executable. The shipping preset, startup scene and original resources stay unchanged. The export scanner reported existing byte-order marks on vegetation profile resources. No vegetation files were edited.

```powershell
py -3.10 tools/drifters/export_benchmark.py --godot $godot --template $template
& $bench --position -5000,-5000 --disable-vsync -- 0 100 200 --compare --seconds=12 --repeat=1 --trace-phases
& $bench --position -5000,-5000 --disable-vsync -- 100 --ehis --scene=field --capture=.tmp/raid --seconds=8 --repeat=1 --trace-phases
```


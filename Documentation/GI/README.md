# Last Haul indirect lighting review

**23 December 2026 · PARTIAL · Keep fixed quality in production.** Balanced is worth offering on Woodlands. At native 4K its estimated extra GPU cost over Off fell from 1.099 to 0.647 ms in a paired comparison with Ultra. The corresponding whole viewport medians were 13.234 and 12.711 ms. This is a small throughput improvement. Fast travel still misses the 20% stability target. Keep the existing defaults pending further route and device testing.

[Compare the lighting and watch the doorway crossing](index.html) · [Primary results](results/final.csv) · [Independent repeat](results/retest.csv) · [Raw runs and inventories](results/) · [Captures](captures/)

## Player settings and lifetime

Use **Display / Graphics → Rendering → Global illumination (SDFGI)**. Higher settings retain more distant or finer detail and spend more GPU time. Changes apply immediately, so a manual switch can rebuild the field. Low, Medium and the default High graphics presets keep GI off. Ultra still selects full-resolution GI. The GI selector is independent of the rest of the preset. Game's regular local settings file retains the old numeric choices. Former Low uses Performance, former High uses Ultra. The old Low's sampling rate is retained but its layout and temporal settings change. No save schema or network change.

| GI | Saved ID | Rays | Convergence frames | Dynamic light interval | GI buffers |
|---|---:|---:|---:|---:|---|
| Off | 0 | — | — | — | no field |
| Performance | 1 | 8 | 20 | 16 | half |
| Balanced | 3 | 16 | 20 | 8 | half |
| High | 4 | 32 | 15 | 8 | half |
| Ultra | 2 | 32 | 15 | 4 | full |

All enabled tiers retain occlusion, 75% Y spacing, sky, bounce feedback 0.4, energy 1 and the authored environment biases (1.1 on the surveyed resources). Half resolution affects the GI buffers globally. At 4K this corresponds to 1920×1080 for those buffers. Geometry submission, shadows and the rest of the frame still have their own costs.

### Effective map settings

Cells show cascade count × cell metres → engine-reported maximum metres. The relation checked against Environment was cell × 64 × 2^cascades. The field follows the camera. Layout stays fixed through doors, seat changes, flight and weather. New raid IDs inherit Woodlands pending a far-plane and visual review.

| Map and approximate extent (m) | Performance | Balanced | High | Ultra | Evidence |
|---|---|---|---|---|---|
| Woodlands 9884 × 5980 | 2 × .5 → 128 | 3 × .3 → 153.6 | 3 × .2 → 102.4 | 4 × .2 → 204.8 | [Repeated](results/final.csv), all four tiers [sampled](results/repeat.csv) |
| Badlands 4208 × 4688 | 2 × .6 → 153.6 | 3 × .4 → 204.8 | 3 × .3 → 153.6 | 4 × .2 → 204.8 | [Highway and lounge](results/badlands.csv), provisional |
| Whiteout 1200 × 1200 | 2 × .375 → 96 | 2 × .3 → 76.8 | 3 × .1875 → 96 | 3 × .1875 → 96 | [Snow valley and mess](results/whiteout.csv), provisional |
| Everglades 625 × 625 | 2 × .5 → 128 | 3 × .3 → 153.6 | 3 × .2 → 102.4 | 4 × .2 → 204.8 | [Marina and desk](results/everglades.csv), provisional |
| Shipping Terminal 462.5 × 400 | 2 × .4 → 102.4 | 3 × .3 → 153.6 | 3 × .2 → 102.4 | 4 × .2 → 204.8 | [Insertion only](results/terminal.csv), provisional |
| Perimeter 700 × 420 | 2 × .5 → 128 | 3 × .3 → 153.6 | 3 × .2 → 102.4 | 4 × .2 → 204.8 | [Insertion only](results/perimeter.csv), provisional |
| Eidolon HQ 360 × 360 | 2 × .35 → 89.6 | 3 × .25 → 128 | 3 × .2 → 102.4 | 4 × .2 → 204.8 | [Insertion only](results/eidolon.csv), provisional |
| Bunker | Off | Off | Off | Off | Separate lighting, no new bake |

High favors near detail over range. Whiteout sizes once for the shortest 96 m tunnel camera, including on the surface. Its reference is the new range-limited Ultra. Other raids allow at least 600 m. VehicleView copies the player far plane and AircraftView extends it to at least 14 km. No evidence justified adding a separately maintained bunker bake to the existing lighting and changing fixtures.

[Graphics](../../scripts/core/graphics.gd) registers a fresh ZoneOutdoor WorldEnvironment with one [session](../../scripts/core/gi_session.gd). The root viewport alone owns global renderer controls. Capability and selected tier precede the [map layout](../../scripts/core/gi_profile.gd). The engine must provide Forward+ and a rendering device. Off, headless and unsupported renderers retain the map's ordinary direct light, sky, grade and applicable probes and screen effects. SSIL cannot restore off-screen bounce. No ambient compensation was added. ZoneGrade retains its existing two weak indoor fill lights when GI is on, so the paired delta also includes that interaction.

Environment properties live on the raid resource. The renderer's resolution, rays, convergence and light-update controls are applied only on effective profile changes. Off and raid teardown restore the project's override-aware startup values. Here those are full resolution, 8 rays, 30 frames and 4 frames. The project contains no explicit GI overrides. The startup key ends in `frames_to_update_lights` and the live method is `environment_set_sdfgi_frames_to_update_light`. No global writes from an editor audit, menu, preview or bunker. The design assumes one active gameplay raid, as in the current scene flow.

DayCycle, ZoneGrade and the region atmosphere still own daylight, weather, exposure, fog, sky and indoor transitions. Volumetric GI injection was already zero. The source review found a bunker greybox WorldEnvironment, runtime environments, 42 authored reflection probes and no LightmapGI or VoxelGI scenes. The active raid counts below differ from authored counts. FIELD OS security cameras and the optical scope share the world and use a separate camera Environment with GI disabled. The feed tracks grade changes and the scope keeps its own tonemap. Thermal already had a separate override. Tablet, item, weapon, garage and editor previews do not register as primary raids. Shared sky resources are read without editing them. Compare these secondary views in game before final signoff.

### Adaptive research

The debug build exposes opt-in **Adaptive GI (experimental)** with a 60, 90 or 120 FPS target limited by the foreground cap and known VSync refresh. An 8 or 16 ray floor cannot exceed the selected ceiling. Fixed mode has no sampling loop. Release builds always use fixed profiles. In the developer console, `gi` shows the resolved map, layout, view and adaptive readings. A null median means no valid recent window. Use the audit below for contributor counts.

The [sampler](../../scripts/core/gi_pressure.gd) uses elapsed real time, at most 512 samples per second, at least five usable samples and 80% coverage. It filters missing timestamps, stalls and probable CPU pressure. Over-budget samples must exceed render CPU time and account for at least 75% of elapsed frame time. These are heuristics. Five consecutive one-second medians above 105% reduce rays one step. Fifteen below 82% recover one step. There is a 12-window cooldown. Focus loss, camera changes, overrides, pauses over 250 ms and jumps over 25 m interrupt history. Displacement is diagnostic, with no speed or altitude downgrade. Only ray count changes. No runtime cascade resize, blackout, forced Off or gameplay adjustment.

[Ultra trial](results/landing-live.json.gz) stepped 32 → 16 → 8 on frames 461 and 1322. The first climb input was too short for startup. [Extended Balanced trial](results/touchdown-live.json.gz) stepped 16 → 8 on frame 467 before takeoff. Neither establishes net benefit or visual neutrality of changing rays. Keep the experiment disabled by default. Recovery and oscillation were exercised with synthetic samples.

## Authoring and audit

Run [editor_audit.gd](../../tools/gi/editor_audit.gd) from Godot's script editor with a scene open. Read `.godot/gi-audit.json`. It only inspects instantiated nodes. The benchmark writes the equivalent raid inventories before and after the route. `geometry` lists nodes, tree visibility and allocated MultiMesh instances. These counts do not imply every instance is on screen or voxelized. Inspect `static_movers`, `overrides`, the ten largest visible static bounds, light paths and `dynamic_in_range_upper_bound`. The light tuple is path, class, bake mode (0 disabled, 1 static, 2 dynamic), visible with positive energy, indirect energy, position, range. The upper bound includes directional lights and ignores cone angle, masks, occlusion and distance fading. There is no new hard light cap.

* Keep terrain, cliffs, structural shells, floors, substantial props, trunks and canopy static where genuinely stationary. Preserve explicit authored exclusions. Leave emissive landmarks and switchable fixtures under review individually. A static bake is inappropriate for changing energy, color or transform.
* Set `gi_receiver_only = true` as node metadata on a static mesh to exclude it from contribution. Use `gi_category` to label audit output. [Creation-time policy](../../scripts/core/gi_contributors.gd) identifies actors, skeletons, doors, rigid and animated bodies, vehicles, pickups, first-person gear, projectiles and effects. Static meshes on those roots switch to dynamic mode to avoid stale static occlusion. Dynamic geometry is not a moving SDFGI blocker. Confirm indirect reception visually on custom shaders.
* Spot and omni lights on moving roots and event pulses are direct only. Set `gi_light = "direct"` or `"bounce"` **before** adding a lamp for an explicit direct or dynamic exception. Use direct for short flashes. Document the reason for any moving bounce at its definition. Participating default lamps retain the existing 8× indirect multiplier. Authored non-default indirect strengths are preserved. Daylight, direct beam energy, fade and shadow rules stay separate.
* Woodlands creates near meadow blades, flower batches, basal stems and far pasture without static GI. Edge brush stays static. PEDS detail batches were already disabled and editor shell copies now inherit their source. Leave terrain scheduling, shadow flags, collision and LOD distances alone. The source survey found 1,012 import entries with `meshes/light_baking=1`, 53 disabled scene GI settings and one dynamic setting. Runtime policy operates on instantiation so reimport does not require rewriting source files. Whiteout terrain, alpine layers and windrows already have exclusions. Their snow response remains a separate review.

The [old Woodlands insertion](results/base-inventory.json.gz) had 2,130 static terrain MultiMeshes with 117,057 instances. The [new insertion](results/final-inventory.json.gz) has 1,641 with 48,050. The other 489 batches with 69,007 instances are still drawn where visible. One flashlight moved from dynamic to direct. The samples flagged no remaining static movers on insertion. Animation tracks are an audit heuristic and arbitrary scripted transforms can escape it. There is no per-frame tree scan. The early and later runs had different machine load, so no independent millisecond saving is assigned to these counts.

| Insertion inventory | Dynamic lights / active | Direct only | Largest sampled dynamic overlap | Reflection probes | PEDS installed |
|---|---:|---:|---:|---:|---|
| [Woodlands](results/retest-inventory.json.gz) | 168 / 168 | 4 | 10 | 0 | yes |
| [Badlands](results/badlands-inventory.json.gz) | 1425 / 1387 | 4 | 5 | 0 | yes |
| [Whiteout](results/whiteout-inventory.json.gz) | 1244 / 890 | 5 | 2 | 0 | no |
| [Everglades](results/everglades-inventory.json.gz) | 161 / 161 | 4 | 4 | 9 | yes |
| [Terminal](results/terminal-inventory.json.gz) | 73 / 73 | 4 | 1 | 0 | no |
| [Perimeter](results/perimeter-inventory.json.gz) | 184 / 177 | 4 | 1 | 0 | no |
| [Eidolon](results/eidolon-inventory.json.gz) | 430 / 430 | 4 | 1 | 31 | no |

## Measurement record

Godot 4.7.2 stable Flathub ed1daf0bf, debug-capable editor binary, Forward+ Vulkan 1.4.357, RTX 4090 driver 620.85.02, Core i7-14700K, CachyOS Linux 7.3.9-1-cachyos. Development workspace based on `0b07587f8d4d0a278f7b1fa7a35b13b1431d4ab5`. Uncommitted GI changes and parallel work were present. Several map tests used a copy of that revision's scripts and data with the GI edits and shared imported assets. Retest, capped and extended flights used the working project. Earlier exports lack revision, overlap or effective-profile fields. Use the profile tables, logged scene parameters and experiment IDs for those runs. Observed warmed GPU clocks around 2730–2745 MHz and 53–64 °C during the original work. Other tasks ran on the workstation. No clock lock, exclusive GPU or verified thermal control.

The [original baseline](results/base.csv) compared pre-change on and off over three repetitions. Its 17.567 and 14.674 ms viewport medians were affected by concurrent work. Use it for rollback and baseline context only. **The performance comparison below is within one post-classification run**, using the same high-quality settings as the original Woodlands full-resolution GI. Only the GI selection changes. Old and revised contributor costs cannot be separated from contention across these runs.

### Native 3840 × 2160 Woodlands

Ultra graphics, MSAA 2×, scale 1, default bilinear mode at native resolution, VSync disabled, no cap, FOV 80°, day 10.25, clear, exposure 1.31, raid 13, seed 2979167135, neutral survey climate, wind 2.8. Real Godot renderer with the raid's test flag suppressing normal population and HUD setup. PEDS tier 2 installed explicitly where published. Player hidden on fixed routes, sky, time and grade held for stills. Moving cameras advance grade by 1/60 s per frame. Storm stills set wetness, cloud and storm factors, without a full live precipitation system. Geometry, shadows, SSR, SSIL, SSAO and fog quality were held constant within comparisons.

The [raw primary run](results/final-run.json.gz) rotates tier order over three repetitions. Every tier has 3,060 timed frames, with 80 warm-up frames per case, 100 timed frames per still and 240 per movement path. The 4.5 m Station 07 threshold crossing returns to its starting point. The 100 m ground pass and 220 m flight with 100 m peak rise are deterministic **camera paths**. They stress changes of region. Actual vehicle input and flight use separate runs.

| Primary run | Median GPU ms | Paired extra ms | Frame ms | p95 / p99 ms | Median run FPS / 1% low | Worst ms | Frames >33.3 / >50 ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| Off | 12.263 | 0 | 12.381 | 15.209 / 16.840 | 78.54 / 55.81 | 44.056 | 2 / 0 |
| Ultra | 13.234 | 1.099 | 13.435 | 17.279 / 18.777 | 71.90 / 49.71 | 31.974 | 0 / 0 |
| Balanced | 12.711 | 0.647 | 12.927 | 16.079 / 18.064 | 73.30 / 46.91 | 54.410 | 12 / 1 |

| Route | GPU ms Off / Ultra / Balanced | Extra ms Ultra / Balanced | Frame p95 Ultra / Balanced | Frame p99 Ultra / Balanced |
|---|---:|---:|---:|---:|
| Store approach | 12.261 / 13.298 / 13.098 | 1.034 / .855 | 17.990 / 14.605 | 18.259 / 14.669 |
| Sales floor | 12.473 / 13.460 / 13.466 | .999 / 1.004 | 13.965 / 14.537 | 14.225 / 15.076 |
| Forest | 14.162 / 15.301 / 14.605 | 1.224 / .443 | 18.053 / 21.881 | 18.875 / 23.544 |
| Doorway | 12.018 / 13.180 / 12.662 | 1.157 / .643 | 16.718 / 16.119 | 18.680 / 17.451 |
| Ground pass | 11.624 / 12.870 / 12.197 | 1.246 / .573 | 19.495 / 17.934 | 21.810 / 20.325 |
| Flight | 5.431 / 7.017 / 6.517 | 1.560 / 1.107 | 14.654 / 14.043 | 19.009 / 18.572 |

Medians summarize per-case, per-repetition statistics with equal weight. Worst and stall counts use all timed frames. Estimated extra cost is the difference of median viewport GPU times between an enabled run and Off for the same scene and repetition. Negative values are retained. This includes lighting interactions, GPU scheduling and noise. A 41% smaller median delta is about **0.45 ms**, with no clear gain on the sales floor. The 25% objective is met descriptively in aggregate. It is unproven for each GPU-bound workload. Balanced's median extra costs sit inside the 2.50 / 1.75 / 1.25 ms targets. Whole frames exceed 90 and 120 FPS budgets of 11.11 and 8.33 ms, and p99 exceeds the 60 FPS budget of 16.67 ms.

The forest had nine long frames in one Balanced repetition. The [fresh three-repetition run](results/retest.csv) over forest, sales floor and flight had no Balanced frames above 33.3 ms. Median extra cost went from 1.149 to .609 ms. Forest p95/p99 changed from 19.284/19.459 to 18.598/19.094 ms and flight from 17.774/21.765 to 17.027/20.924 ms. Do not interpret this as resolving the initial stalls. Primary ground and air p95/p99 reductions were only 8%/7% and 4%/2% respectively. Attribution to cascade updates alone is unavailable.

Warm-up is retained as negative frame indices. The first raid took 18.785 s in the original baseline, 10.614 s in the primary comparison and 10.242 s on retest. The first primary Ultra warm-up peaked at 3,009 ms, retest at 4,333 ms. These include first draws, resource preparation and any shader work. Cache state was uncontrolled. No change to loading fades or streaming has been made on this evidence.

### Controlled experiments and visual review

These are single repetitions. Read [the 4K sales-floor sweep](results/sweep.csv), [1080p motion sweep](results/movetest.csv), [1440p paired trials](results/repeat.csv), [4K at fixed .77 scale](results/scaled.csv) and [1080p VSync with a 60 cap](results/cap.csv) separately. The first sweep was noisy and lacked an Off pair. A slower single trial does not establish a regression. The stills are named `captures/sweep-<variant>_general_store_inside_0.webp`.

| Variant from full-resolution reference | 4K total GPU ms | Decision and visual risk |
|---|---:|---|
| reference | 16.426 | Preserve Ultra's shelf, register and beam contrast |
| half | 16.672 | Keep optional. Little visible change at the counter. Check fine edge shimmer in motion |
| r16 / r8 | 17.166 / 17.333 | 16 for Balanced, 8 for Performance. A still cannot rule out probe noise |
| c3 / cell .4 | 18.291 / 18.010 | Three cascades helped the later moving trial. Keep .3 in Woodlands for finer interior detail. Watch thin walls and lost distant coverage |
| u8 / u16 | 25.525 / 16.973 | Inconclusive under contention. Retain 4 on Ultra, limit 16 to Performance pending switching and weather tests |
| t20 / t30 | 16.947 / 17.110 | Avoid 30. Motion p99 was worse on the sampled flight. Keep 15 for high fidelity and 20 for lower rays, with slower settling recorded below |
| open | 16.933 | Keep occlusion. No clear saving to justify risk to room separation |
| vertical 100% | 17.230 | Reject. The wall and ceiling above the counter are visibly lighter |
| normal bias 1.4 | 17.081 | No convincing improvement at the shelves. Retain 1.1 |

In the 1080p motion trial, flight p99 for 15/20/30 frames was 13.615/17.773/26.079 ms. Changing only the cascade count to three or cell size to .4 gave 14.758/13.652 ms. Balanced gave 14.259 ms. No single switch reliably cured flight stalls. At 1440p the forest GPU medians for Ultra/half/Balanced were 11.044/10.892/10.640 ms. At .77 scale on 4K they were 12.755/12.614/12.521 ms. In the capped 1080p forest trial they were 9.121/9.251/8.989 ms with Balanced averaging 60.01 FPS. None of these replaces native uncapped results.

[Station 07](station.mp4) preserves the warm doorway and locker separation. Off alters the balance of light on the wall and noticeably lifts the shop exterior. The [ground pass](drive.mp4) retains shadow detail around the tree line with slightly brighter low vegetation on Balanced. At the [top of the flight](flight.mp4) haze dominates and differences are small. The forest storm view is especially dark. Night practicals remain visible, with a distinct dusk silhouette. Badlands lounge and Whiteout mess retain the sampled warm/cool contrast. The Everglades desk and marina show window and awning shadows. The three insertion views establish scene load only. No new obvious recurring large lighting flash was identified in the sampled comparisons. The clips omit two frames in three and cannot exclude single-frame defects. Owner-approved captures and General Store sources remain unchanged. See the [approved references](../Environment/Photoreal/Woodlands/Pass/README.md) and [Station 07](../Woodlands/station07/README.md).

[Jump test](results/settle-run.json.gz) measures mean absolute output-luma difference on a 60 × 34 grid relative to each cell's last-ten-frame average. Using one level out of 255 as a diagnostic tolerance, after jumping from forest to store, the first zero-based frame staying within tolerance for the remaining 80-frame observation was 16 for Ultra, 21 for Balanced and 1 for Off. The day-to-night switch in place gave 0, 6 and 7 respectively. These results include post effects and scene changes. At the forced forest teleport, the [first frame](captures/settle-balanced_forest_0_jump_00.webp) has bare ground. [Trees arrive](captures/settle-balanced_forest_0_jump_14.webp) during streaming, also with GI off. Balanced and Off still exceeded the tolerance at frame 79. This remains open. Synchronous readback invalidates real-time conversion. Normal insertion, respawn and extraction need separate review.

The [live JLTV and Kestrel run](results/drive-live.json.gz) reached 49.8 km/h with the engine and headlights on, changed between chase and driver view, stopped and exited. The [driver's cabin](captures/drive-live_0315.webp) is extremely dark in both the early and later captures. The ridge helicopter spawned in hover, reached 97.9 m AGL, switched between internal and external views and refused an airborne exit. The [meadow trial](results/touchdown-live.json.gz) started on level ground, reached [37.9 m AGL](captures/touchdown-live_1340.webp), landed, then [returned to foot](captures/touchdown-live_2399.webp). These are short real input sequences using fixed 60 Hz simulation, a clear climate and normal active day/grade systems. Do not use them as uncapped throughput measurements.

### Profiling and data format

The [1080p GPU trace](results/live-gpu.txt) and [4K GPU trace](results/landing-gpu.txt) confirm SDFGI work. In the final 1080p interval of 6.026 ms, the GI and shadow group took 1.712 ms in parallel, GI with depth prepass .992, probe average .095, SSAO .088, SSIL .126, SSR .155, fog rendering/filtering/integration .127/.036/.027 and opaque rendering .741. These overlap. Adding them would misrepresent the cost of GI. The [110-Drifter stress test](results/horde.json) conserved all agents and reported overload, 199 misses and contact frame p99 of 22.788 ms. This separate default-GI-off test cannot isolate a lighting cost. CPU, streaming and draw submission all need consideration.

Each `*-run.json.gz` holds the conditions and per-shot data. The key is variant, case and zero-based repetition. The header describes the base preset. Use per-shot `gi`, cell, cascades and effective settings when present. Inactive Environment fields can retain the previous layout while Off. Raw rows contain frame index, wall frame ms, viewport GPU ms, viewport render CPU ms, sampled process monitor ms, draws and primitives. GPU counters can lag. The process monitor is not a dedicated per-frame main-thread trace. `vram` is the engine's reported video-memory usage in bytes. Live rows contain frame, elapsed frame ms, GPU ms, camera path, position, controller report and, in later runs, AGL. Unavailable timings are null or blank. Summary percentiles use nearest rank. FPS is 1000 divided by mean frame ms. The 1% low uses the mean of the slowest ceil(N/100) frame times in the denominator. Video and settling runs are visual diagnostics only. The CLI stores local host metadata, private user data and full frames outside this documentation.

## Reproduction and rollback

From the imported project root on Linux, set `GODOT` to the 4.7 executable. Each run requires a fresh output directory. Use an isolated user directory for direct Godot tests. The Python launcher does this automatically on Linux. Use a visible desktop with Forward+ and check focus in adaptive experiments. The launcher positions its window off the desktop and focus behavior depends on the compositor.

```bash
export GODOT=/var/lib/flatpak/app/org.godotengine.Godot/current/active/files/bin/godot-bin
export XDG_DATA_HOME="$(mktemp -d)"
"$GODOT" --headless --path . -s tests/check_compile.gd
LH_SUITES=gi "$GODOT" --headless --path . res://tests/test_runner.tscn
LH_SUITES=gi "$GODOT" --path . --audio-driver Dummy res://tests/test_runner.tscn
python tools/architecture/verify.py --phase2-from 0cb14b49
python tools/gi/run.py .godot/compare
python tools/gi/run.py .godot/repeat --cases general_store_inside,forest,flight
python tools/gi/run.py .godot/detail --size 2560x1440 --profiles reference,half,r16,r8,high,performance,balanced,off --cases general_store_inside,forest --runs 1
python tools/gi/run.py .godot/sweep --profiles reference,half,r16,r8,c3,cell,u8,u16,t20,t30,open,vertical,bias --cases general_store_inside --runs 1
python tools/gi/run.py .godot/weather --size 1920x1080 --cases general_store_jamb,general_store_inside-night,general_store_approach-dusk,forest-cloud,forest-storm,meadow_cabin_inside,walk --video --runs 1
python tools/gi/run.py .godot/drift --size 1920x1080 --cases forest,general_store_inside,general_store_inside-night --settle --runs 1
python tools/gi/run.py .godot/vehicles --live --profiles balanced --runs 1 --size 1920x1080
python tools/gi/run.py .godot/landing --landing --adaptive --profiles balanced --runs 1 --gpu-profile
python tools/gi/run.py .godot/travel --video --cases drive,flight --size 1920x1080 --runs 1
python tools/gi/video.py .godot/travel flight .godot/flight.mp4
python tools/gi/summary.py .godot/compare
for zone in badlands whiteout everglades terminal perimeter eidolon
do
  python tools/gi/run.py ".godot/compare-$zone" --zone "$zone" --quick --size 1920x1080 --runs 1
done
"$GODOT" --path . --disable-vsync --resolution 1920x1080 res://tools/drifters/horde.tscn -- 110 --seconds 6
```

Use `--scaled` for .77 and `--capped` for VSync and 60 FPS. Quick runs use 45 warm and 40 still frames. For the regression group set `LH_SUITES=gi,day_cycle,map_availability,vehicle,aircraft,field_os,inventory,player_body,woodlands_features,architecture,roads,bunker_hub,dev_console,thermal,profile_migration` on the headless runner and add `--fixed-fps 60`. To repeat the baseline, use the original revision's renderer and gameplay scripts with the original measurement snapshot as reference. The current launcher expects the integrated controller. `reference` reproduces Ultra on current contributors.

**Rollback.** Turn off adaptation and select Off to release the field or Ultra for the original high-quality sampling. Before reverting code set GI to a legacy ID (0, 1 or 2). For exact old behavior, reverse only this lighting change against the revision above, including registration, camera overrides, contributor assignments, UI, tests and tool links. Preserve unrelated edits. The original active configuration was four .2 m cascades, 75% spacing, occlusion, sky, 0.4 bounce, 1 energy, 1.1 biases, 15 convergence, update every four frames, and either 8 half-resolution rays or 32 full-resolution rays. No project defaults, imported map resources or save schema need restoration. Repeat the paired run and the menu/bunker smoke test after a rollback.

## Acceptance record

[Check summaries](results/checks.json) · [Recorded host samples](results/hosts.json) · [Installed renderer API and defaults](results/api.txt) · [Automated GI suite](../../tests/test_gi.gd)

| Requirement | Status | Evidence and limits |
|---|---|---|
| 1. Baseline, ownership and paired tests | PARTIAL | Original snapshots and full runs preserved. Shared workstation load, early metadata gaps and incomplete baseline weather videos limit attribution. |
| 2. Version, controls, renderer capability and range | PASS | Installed 4.7.2 constants and distance readback, headless fallback, [Forward+](captures/panel-forward_plus.jpg) and [Compatibility](captures/panel-gl_compatibility.jpg) UI. No custom engine changes. |
| 3. Profiles and controlled sweeps | PARTIAL | Five choices, one-factor sweeps, native resolutions and .77 scale exercised. Limited repeats outside native 4K. Bias, temporal noise and switchable-light response need broader comparison. |
| 4. Asset policy and PEDS | PARTIAL | Creation-time policy, terrain LOD assignments, audit, paired inventories and source checks. Full editor interaction, reimport, custom-shader reception and isolated contributor timing remain open. |
| 5. Lights and indirect update budgets | PARTIAL | Dynamic and direct-only counts and overlap estimates recorded. Dynamic fixtures retained. Full emergency, destruction, flash, emissive and HELIX event matrix unverified. |
| 6. Map selection | PASS | All raid IDs resolve to bounded settings. Bunker stays independent. Provisional map quality is explicitly identified above. |
| 7. Fixed controller, cleanup and hysteresis | PASS | Unit and renderer tests exercise fixed/Off, minimum quality, invalid timing, CPU stalls, cooldown, preview isolation and exit paths. Global restoration uses startup values. The engine has no matching readback for every live setter. |
| 7.1–7.2. Adaptive benefit and traversal | PARTIAL | Measured steps, camera changes, JLTV drive, hover, climb, landing and return. No proven net adaptive gain. Production remains fixed. Sustained vehicle routes and real-time recovery outside Woodlands remain open. |
| 8. Integration and fallback | PARTIAL | Camera copies and unsupported UI tested. No changes to gameplay or network protocols. Remote feed, optical image, reflection continuity, live weather transitions, extraction and respawn need matched review. |
| 9.1–9.2. Hardware and metrics | PARTIAL | Single RTX 4090, engine GPU traces, CPU render counters, repeated paired routes, real input, load and image drift. No isolated main-thread trace or direct total SDFGI pass timer. |
| 9.1. RX 7900 XT and midrange confirmation | BLOCKED | Those devices were unavailable. Run the same commands separately on each host. |
| 9.3. Median incremental GPU target | PARTIAL | Aggregate 41% reduction and smaller delta on repeat. No reliable 25% guarantee in each GPU-bound scene. |
| 9.3. Traversal spikes | FAIL | Repeated native 4K ground and flight tails missed 20%. First-run forest stalls remain unexplained. |
| 9.4. Visual quality | PARTIAL | Matched stills, motion and jump frames reviewed. Forced teleport exposes delayed vegetation. Very dark cab, full weather, busy interiors, foot sprint/turn and secondary installations remain open. |
| 10. Settings and tools | PASS | Settings round trip preserved Balanced, adaptive, target 90 and floor 16. Console, capture, summary and editor inspection tooling provided. |
| 11. Regression gates | PARTIAL | Normal Forward+ launch exited 0 after 90 frames. All seven raid scenes loaded. 759 game/test scripts and three GI tool scripts compiled. Both GI runs passed 245 checks. See exceptions below. |
| 12. Report, rollback and evidence | PASS | Tables, captures, raw samples, failure record and rollback instructions included. No engine fork proposed. |

The broader group recorded **15,379 checks and five failures**. The control using original scripts, data and tests with shared assets reproduced all five in 594 checks. FIELD OS failed the loose-part wear, attachment studio, embedded commands and Modify assertions. Bunker inventory failed the full-storage part-removal explanation. Both logged invalid `weapon` access in WeaponModPanel. A separate earlier aircraft condition-band failure passed on its own on both revisions and in the later group. These systems were left unchanged outside the lighting scope.

The wider group also exposed menu slider callbacks referencing released controls during subsequent settings changes. Binding to slider lifetime corrected that path. After the fix a focused menu, bunker and live foliage repeat passed 110 checks with no script errors. A mixed 119-check repeat retained only the five known failures and the weapon panel errors. The entire broad group was not repeated after that correction. Startup continues to report unavailable Linux latency/upscaling and scavenger extensions. Some tests also logged navigation and shutdown resource warnings. Stock architecture verification lacks the historical Phase 2 perimeter file. Using `--phase2-from 0cb14b49` supplied 3,351 missing files temporarily and passed 528 coverage rows, 1,775 pairs and 339 screenshot checks. The check caught the pasture assignment order during development. Restoring the mesh binding order fixed it without weakening the check.

Version references are the Godot 4.7 [SDFGI guide](https://docs.godotengine.org/en/4.7/tutorials/3d/global_illumination/using_sdfgi.html), [Environment](https://docs.godotengine.org/en/4.7/classes/class_environment.html), [RenderingServer](https://docs.godotengine.org/en/4.7/classes/class_renderingserver.html), [ProjectSettings](https://docs.godotengine.org/en/4.7/classes/class_projectsettings.html), [GeometryInstance3D](https://docs.godotengine.org/en/4.7/classes/class_geometryinstance3d.html) and [Light3D](https://docs.godotengine.org/en/4.7/classes/class_light3d.html).

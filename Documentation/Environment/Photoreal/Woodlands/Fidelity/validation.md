# Woodlands fidelity validation

## Visual review

The native [gallery](index.html) and [register](register.csv) contain 445 current images and 197 matched comparisons. The primary baseline is the owner's redeveloped layout, before the material, plant and atmosphere implementation. For the full approach survey, archived frontage and study captures are reused only where camera, preset and weather match; these precede the road redevelopment in some unchanged locations, so surrounding context can differ. The register identifies the source for each pair. All camera matches are mechanically checked against the manifests. Current-only views, including road midpoints, additional rural properties, fog, motion and alternate approaches, remain individually labelled. Original approved screenshots remain available in the regional benchmark.

The following observations are subjective scores against the owner's 0–4 acceptance rubric, with 0 absent, 1 artificial, 2 functional but inconsistent, 3 convincing in normal gameplay and 4 highly convincing close up. They compare the representative matched views where available. A 3 does not confer architectural release status.

| Category | Historic main street | Commercial room | Residential yard | Forest and road | Industrial service |
| --- | --- | --- | --- | --- | --- | --- |
| Architectural credibility | 3 → 3 | 3 → 3 | 2 → 2 | 3 → 3 | 3 → 3 |
| Grounding and transitions | 2 → 3 | 2 → 3 | 2 → 2 | 2 → 3 | 2 → 3 |
| Material realism | 2 → 3 | 2 → 3 | 2 → 3 | 2 → 3 | 2 → 3 |
| Lighting and exposure | 2 → 3 | 2 → 3 (Ultra) | 2 → 3 | 2 → 3 | 2 → 3 |
| Atmospheric perspective | 2 → 3 | 3 → 3 | 2 → 3 | 2 → 3 | 2 → 3 |
| Vegetation | 2 → 3 | — | 2 → 3 | 2 → 3 | 2 → 3 |
| Environmental storytelling | 2 → 3 | 2 → 3 | 2 → 2 | 2 → 3 | 2 → 3 |
| Scene composition | 3 → 3 | 3 → 3 | 2 → 2 | 3 → 3 | 3 → 3 |
| Image clarity | 2 → 2 (High), 3 (Ultra) | 2 → 3 (Ultra) | 2 → 2 (High) | 2 → 3 (Ultra) | 2 → 2 (High) |
| Gameplay integration | 3 → 3 | 3 → 3 | 3 → 3 | 3 → 3 | 3 → 3 |

- Historic commercial street, masonry and pavement. [Avenue](daylight/after/avenue_clear.jpg), [Deane coating](daylight/after/deane_wall_clear.jpg), [Hicks masonry](daylight/after/hicks_wall_clear.jpg), [Cary paving](daylight/after/cary_pavement_clear.jpg). Better aggregate, joints, localized material loss and façade staining are visible in the same approach. Flat sidewalls and repetitive window geometry remain detectable.
- Connected retail interior. [Franklin sales room](daylight/after/franklin_view_sales_clear.jpg), [doorway](daylight/after/franklin_view_door_clear.jpg), [General Store interior](daylight/after/general_store_inside_clear.jpg). Contact shading and fine material wear improve with the existing Ultra light and antialiasing path. Dark corners remain visible at the intended exposure. Fixed glass retains collision and does not have breakable panels.
- Residential setting. [County homes](daylight/after/county_homes_clear.jpg), [alley](daylight/after/rear_lane_clear.jpg), [yard study](studies/after/house_327_998_clear.jpg). All 157 sealed studies were surveyed and viewed. Distinct ground placement, tree context and finish improve realism, while repeated house and shop silhouettes, standardized boarding and uniform yard layouts still fall short of the real house references. They continue to be listed as studies.
- Forest and roadside. [Forest](daylight/after/forest_clear.jpg), [understory](daylight/after/understory_clear.jpg), [paved route](regional-roads/after/road_03_clear.jpg), [gravel route](regional-roads/after/road_07_clear.jpg). Added layers and more coherent transitions are visible without filling intentional open land. Surveyed all 50 road midpoint stations. Variations in woodland density and the simpler distant canopy remain visible. Road 44 and 45 retain localized vegetation encroachment from the existing survey; Road 46 retains its existing steep setting.
- Service and industrial. [Works street](daylight/after/works_street_clear.jpg), [Davis leader](daylight/after/davis_leader_clear.jpg), [sawmill](roads/after/industrial_sawmill_approach_clear.jpg), [motor service](daylight/after/motor_service_lift_clear.jpg). The material transitions and focused deterioration improve the service character. Older utilitarian props and the simplified end faces of some log geometry remain visible at close distance.
- Weather. [Clear](weather/after/cary_pavement_clear.jpg), [overcast](weather/after/cary_pavement_overcast.jpg), [wet](weather/after/cary_pavement_wet.jpg), [twilight](weather/after/cary_pavement_twilight.jpg), [night](weather/after/cary_pavement_night.jpg), [Ultra fog](advanced-weather/after/road_03_fog.jpg). Wet ground responds to actual weather and different surfaces, and the depth cue persists. Additional Ultra adjustment-off frames expose native shading. High's existing antialiasing still leaves fine geometric edges visible. Both 15-frame player walks passed, including rain and the existing Low/High preset switches. The [Ultra walk retest](motion-ultra/after/step_02.jpg) demonstrates a corrected dark-shade case discovered during actual traversal. Full-resolution frames and the active player traversal sequence are available to the owner.

## Production quality checklist

The [project checklist](../../../../AssetProduction/QUALITY_CHECKLIST.md) was applied at the exemplar and deployment stages. Source provenance, material scale and channel imports, weather response, access and collision, source-family continuity, Godot captures, code compilation and renderer counters were checked. The scorecard uses its 0–2 scale, with 1 for documented issues and 2 for a passed visual/functional check.

| Grounded realism | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 1 | 2 | 1 | 2 | 2 | 2 | 1 (owner deferred) |

Repeated sealed silhouettes, fine geometric wear, distant woodland and final performance qualification remain open. Nothing has been assigned a new production approval. The 51 existing property identities and their release states are retained in the architecture ledger.

## Functional and source checks

| Check | Result |
| --- | --- |
| Godot compilation sweep | 830 scripts, 0 failures |
| Focused gameplay test suites before final GI-only correction | 3,919 checks, 0 failures |
| Expanded final regression suites | 11,509 checks, 4 pre-existing FIELD OS failures (reproduced at baseline); all Woodlands checks passed |
| Runtime district report | 51 properties, 209 reachable rooms, 100 planned searches, 48 doors, 9 locks, 64 navigation regions, 25,003 polygons, 46 stations |
| PEDS and doorway checks | Passed; all 51 registered entries reachable and no entry failures |
| District normal walk and redevelopment traversal | Passed |
| AI approach to county building | 13 path points, final distance 1.49 m |
| East Main regional vehicle route and reverse | 980.04 m / 983.89 m and 979.98 m / 983.89 m, zero ungrounded samples; preserved collision and route |
| District residency and return | Three visits, 48 saved door states returned, 64 navigation regions, 0 failures |
| Architecture verifier | Passed with `--phase2-from 0cb14b49`, checks active Woodlands sources, masks, register, scene coverage and archived Phase 2 evidence |
| Asset catalog | 270 records, 0 errors, 16 existing warnings; 5 licensed integrated scan families |

The expanded final headless suite (`gi,woodlands_features,day_cycle,roads,architecture,field_os,thermal,vehicle_world,raid`) reported 11,509 checks and reproduced four existing FIELD OS failures involving weapon-preview wear, attachment studio and the Modify context menu. An isolated baseline run of those same two test methods at `4ee59a71` also recorded 13 checks and the identical four failures. The affected systems are outside the Woodlands visual changes. The test runner emitted its complete result before shutdown resource diagnostics. A redundant narrower run was stopped after the expanded suite finished. An isolated thermal-first invocation hit a test-harness parent-busy warning; the expanded suite completed the thermal tests in their normal order.

The district receipt is [runtime.json](../../../../Architecture/Richmond/woodlands/runtime.json). The compile and capture runs included the pre-existing Linux latency-upscaling extension warning; that platform has no corresponding native extension binary. Godot used native render scale for the matched views. Existing utility GLB texture UID and headless history-material fallback warnings also occur at baseline. The final visual captures compiled the revised shaders successfully.

## Observed renderer cost and deferred optimization

The purpose of this pass is visual fidelity. These are observed samples of the same native High 1920 × 1080 cameras on an RTX 4090, with the original graphics preset and render scale. They describe the new cost and are not a hardware performance guarantee. CPU timings vary with concurrent development tasks and runtime residency. Group manifests retain the recorded rendering counters and sampled timing statistics.

| Station | Mean GPU ms before → after | Draw calls before → after | Primitives before → after | Video memory GiB before → after |
| --- | --- | --- | --- | --- |
| Avenue | 2.88 → 4.80 | 13,482 → 24,058 | 15.95m → 30.80m | 2.25 → 2.58 |
| Franklin sales | 2.31 → 2.27 | 3,792 → 5,221 | 5.46m → 7.48m | 2.21 → 2.54 |
| Forest | 3.84 → 4.40 | 1,033 → 1,048 | 2.30m → 2.30m | 1.37 → 1.52 |
| General Store approach | 4.73 → 5.29 | 7,171 → 7,212 | 8.53m → 8.54m | 2.16 → 2.50 |
| Regional road 03 | 3.00 → 3.40 | 906 → 919 | 2.29m → 2.28m | 1.49 → 1.65 |
| County homes | 1.93 → 2.25 | 2,816 → 2,870 | 5.54m → 5.52m | 2.24 → 2.58 |
| Works street | 1.73 → 2.04 | 3,362 → 3,379 | 5.16m → 5.16m | 2.24 → 2.58 |

Avenue recorded a mean frame time change from 10.02 to 13.98 ms, CPU sample 4.55 to 9.10 ms, 95th percentile 16.28 to 15.05 ms, 99th percentile 20.49 to 15.56 ms and worst frame 20.69 to 18.02 ms. These are sampled observations of the existing benchmark, with varying CPU and streaming conditions. The recorded benchmark load time changed from 10.156 to 11.426 seconds. The review retains the quality increases and their cost, with a separate performance goal deferred by the owner.

After approval, the highest-priority profiling candidates are the middle-distance brush stream (`dem_terrain.gd`, `cove_recovery.gd`), district draw submission and new foliage/shadow coverage, mask and scan texture residency, optional PEDS and shared weather shaders, glazing/SSR and Ultra SDFGI. Recheck on target hardware with repeatable player motion, weather transitions and streamed district visits. Preserve current detail during that assessment pending an approved tradeoff.

## Unverified and open

Full campaign playthroughs, multiplayer, other hardware and operating systems, long-duration weather simulation, weapon/fire effects, all individual interiors and all possible nighttime routes, flashlight-only interiors and full-resolution continuous temporal-aliasing analysis were not exhaustively tested. The archived visual baseline and current approach survey cover the full registered deployment. Several original angles have foreground occlusion. Two oblique player-height cameras at Basin Dry Stores, Wick Lighting, Copper Pot, Rowan Remedies, Hale Watch Repair and Bell Bindery resolved those checks; the [alternate-angle record](approach-rechecks/current-manifest.json) and the original 51 approaches remain available. Fine detail and sealed-building diversity remain open as described in the [main review](README.md). Review and owner approval of this visual direction are required before the deferred optimization and other regional work.

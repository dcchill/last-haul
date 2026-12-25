# Woodlands • Main and 18th

**Current review, 25 December 2026.** Open the [daylight and material comparison](Daylight/index.html) or read the [evidence and open checks](Daylight/README.md). The exterior and indoor decisions remain separate. Vehicle work is owner-deferred. The earlier trial below records the source and geometry changes.

**Earlier review, 24 December 2026.** [Open the comparison](index.html) or inspect the [intersection](current/deane_corner_clear.jpg), [display bay](current/deane_wall_clear.jpg), [sales floor](current/market_in_clear.jpg), [signal](current/deane_signal_clear.jpg), [pickup](details/truck_clear.jpg) and [walk](walk.mp4). The changes are playable in the existing Woodlands West End. They apply to Deane Market at 1801 East Main and its immediate crossing and service run. The benchmark has no production qualification or second-site approval.

The impression changes most at the curved bay, crossing, utility run and first aisle. The bowed fabric reads as supported canvas. The dark crossing masks sit under projecting visors. The power feed now lands on separate fittings and the car has a visible cabin behind the windshield. Aisle ends pick up light from the windows. At the same time the upper sashes still repeat, white van panels read too evenly, the back rooms look sparsely furnished, and packaged goods repeat down the aisle. The edge between planted ground and paving is particularly sharp at the far pole. These are reasons to keep the photorealism decision open.

## What was compared

The supplied Woodlands recovery pack guided the review. The [photo board](index.html#photos) identifies the photographers, rights and original pages. Its local file links expect the original Downloads folder beside Documents. No pack photographs or concept images are part of the game or redistributed here. The existing [regional comparison](../Pass/index.html), [General Store views](../../../../Architecture/Benchmark), [Station 07](../../../../Woodlands/station07/README.md) and [wear comparisons](../../../../Loot/README.md) remain unchanged.

The previous street installer built a cast signal from primitives and the site baker extruded a timber tube and simple transformer. A material pass left the same flat lamp face and arm profile. The pre-existing sedan used 47,940 triangles and 17 slots but lacked convincing transitions at the cabin and wheel arches. The strongest evidence is the [five-camera experiment](index.html#trial). Each camera has the same eye, basis, exposure, time, weather, FOV, backend and resolution across its trials.

| Trial | Intervention | Finding |
| --- | --- | --- |
| [A](control/manifest.json) | Unchanged content at c2473995 with the survey harness | Uniform blue fill, high-value pavement and square street fixtures |
| [B](B/manifest.json) | Local ambient and occlusion trial only | Better depth in the aisles. Flat signal and fleet silhouettes remained |
| [C](C/manifest.json) | Imported street kit and its finishes with original light | The deepest visible change in the signal, pole hardware, sedan roofline and wheels |
| [D](D/manifest.json) | B and C combined | Improved separation. Strong highlights still made the sedan look freshly washed. Storefront and shelf construction needed work |
| [Import](Raw/manifest.json) | Adapted unbatched street kit under A lighting | Compare with C. The unlit mask, vents, wheel arches and post profiles survive batching. Tint, chrome and sharpness differ |
| [Current](current/manifest.json) | Revised local light, contact, curb, shop and imported kit | Inspect clear day first. Wet conditions are supplementary |

The early B and D ambient readings were 0.908 outside and 0.336 inside, with sky contributions of 0.60 and 0.30. Current clear-day values are 0.966 and 0.262, with sky contributions of 0.66 and 0.40. Three diffuse throws now start inside the display openings. Only the long one casts shadows. The shorter two stop within the sales floor. The correction fades with cover, night and distance, reaching zero at 35 m from the trial centre. The calibration branches and unbatched meshes are absent from the playable kit.

## Coverage and limits

The [family register](families.csv) lists 14 inspected families. Six external replacements are integrated in this trial at 14 placements. Three in-house construction changes cover the bay, the end rack and coping. Two surface changes cover paving and glazing. Three existing families remain, including the counter and produce table which are open for more work. **Zero families are approved for wider rollout.** The register records why specific alternatives did not fit and where a comparison is missing.

- The [site bake](../../../../../tools/architecture/puas/cove_grounds.gd) substitutes three vehicles and three poles at their surveyed contacts. The through poles share geometry. The new feed has sagging spans. A 22-piece eased curb follows the surveyed grade, clear of the ramps. An initial pale run failed the approach view. Reusing the district granite brought it back to the surrounding value. Fourteen curb and foundation sites use the existing plant meshes.
- The [Woodlands installer](../../../../../scripts/world/terrain/cove_deane.gd) intercepts four of the eight district signals and replaces two frontage vehicles. It builds the awning, sill caps, ribs and glazing stops. Unloading the site and reinstalling it resets the two frontage contacts and light references. The shared Richmond installer and unreviewed intersections retain their previous content. The original fleet still supplies collision bounds. The market display layer installs the cart and basket group on demand. The pick-over logic only affects decorative goods.
- [Six source records](../../../../../tools/maps/woodlands/fidelity/deane/sources.json) identify tevy, the CC0 1.0 model pages, dated checks, sizes, download locations and SHA-256 values. The [build recipe](../../../../../tools/maps/woodlands/fidelity/deane/README.md) reproduced all 27 output files byte for byte. There are no purchased assets or downloads at play time.
- [Godot import results](import.json) show eight meshes, 26 shared mipmapped textures, no imported colliders and 550,145 potential near triangles across 86 surface submissions if all 14 copies are visible before culling, LOD or shadow passes. The basket shares the cart's 1K colour map. A 512-pixel limit still applies to its unique maps. The [budget file](../../../../../tools/maps/woodlands/fidelity/deane/budgets.json) records that exception. Generated index LODs use Godot's projected screen error. The final index totals are sums of the coarsest available surfaces, including unchanged tiny surfaces. Each surface switches according to its screen coverage.

| Member | Copies | Near triangles | Last available | Material slots | Use |
| --- | ---: | ---: | ---: | ---: | --- |
| Crossing | 4 | 2,500 | 76 | 3 | Normal and oblique approaches, 210 m cutoff |
| Terminal | 1 | 55,766 | 202 | 3 | One prominent detailed pole, 245 m |
| Through | 2 | 30,838 | 268 | 2 | Shared shaft and arm, 245 m |
| Sedan | 2 | 149,176 | 10,305 | 15 | Exceptional close cabin cost, over three times the old sedan |
| Van | 2 | 38,222 | 7,086 | 10 | Previous van 50,752 triangles and 19 slots |
| Pickup | 1 | 43,601 | 5,443 | 13 | Previous pickup 49,832 triangles and 17 slots |
| Cart | 1 | 3,106 | 228 | 2 | Wire and masked surfaces, 38 m |
| Baskets | 1 | 1,200 | 500 | 2 | Shared finish, 31 m |

The five street sources dropped from 249 adapted draw surfaces to 46 before engine-side surface merging. Their first five matched diagnostic frames show median draw calls falling from 11,211 to 9,994 and reported texture use from 1,676,432,896 to 1,552,049,152 bytes. The raw diagnostic used lossless, unmipped imports. This measures the entire conversion, including compression. Four samples per diagnostic pose cannot establish a speedup. Cart and basket arrived later. Their isolated raw-to-optimized visual comparison remains open.

## Frame cost and method

| Matched dry views | Original | Current |
| --- | ---: | ---: |
| Frame p50 | 37.42 ms | 36.91 ms |
| Frame p95 | 40.28 ms | 39.84 ms |
| Frame p99 | 42.03 ms | 41.06 ms |
| Highest individual view p99 | 46.60 ms | 45.65 ms |
| Render CPU counter | 3.96 ms | 4.09 ms |
| GPU counter | 12.14 ms | 11.35 ms |
| Draw calls | 9,046 | 9,396 |
| Primitives | 9.76 M | 10.33 M |
| Reported video memory | 2,558 MiB | 2,626 MiB |
| Texture memory | 1,464 MiB | 1,514 MiB |
| Survey startup, single run | 9.96 s | 10.31 s |

Draw calls rose 3.9%, primitives 5.8% and video memory about 68 MiB. At the store approach, three shadowed throws cost 10,099 calls. The final lighting pass reduced this to 9,439, against 9,082 originally. The small frame-time change is within plausible run variation. A faster median here cannot establish a speedup. The load figures are separate launches with warm import caches. There was no controlled cold-cache or saturated AI run.

Use the [paired measurements](cost.csv) for individual tails and engine counters. The dry comparison uses 16 poses with matching wind, time, exposure, camera and weather with 100 frames per pose, after 65 settling and 32 lighting frames. The table summarizes the median of each per-pose statistic. Wet views have four samples. The [long baseline](A/manifest.json) had an unrelated camera called crossing. Its two files are excluded from comparisons. The dry corner in the long baseline carried over 1.28 wind from the extra crossing. The current long route started with 2.8. This row stays in the CSV for transparency and is excluded from the table. The gallery pairs the short A control with a [separate dry run](matched/manifest.json) at 2.8 wind for both the intersection and the signal. The latter has no matched wet baseline. Service pole and pole run are low diagnostic angles. The two standing views and [additional inspections](details/manifest.json) are supplementary. All game JPEGs are original viewport captures.

Godot 4.7.2 Forward+, Vulkan, RTX 4090, driver 620.85.02, Core i7-14700K, Linux. Isolated X11 virtual display and separate save data. High at native 1920 × 1080, FOV 80, post effects on, no upscaler, MSAA or TAA, SSAO on, SSIL and SDFGI off. The survey disables VSync and clears the frame cap. Raid roll 13, seed 2979167135, survey draw 714023, neutral climate at 10:15, dry cover 0, exposure 1.27. Wet samples use 0.95 cover, a fixed 24-second weather clock and 0.797 wetness during a simulated storm. Player and HUD hidden with population disabled. This is the production renderer in the raid survey harness. The numbers include virtual presentation and do not predict native play under AI load. A virtual display closure interrupted one earlier run. Those partial measurements are excluded.

## Retest

| Check | Evidence and outcome |
| --- | --- |
| Geometry and access | All 1,459 baked site box transforms, dimensions and layers compared equal to the original packet. Signal collision radii and heights retained. The shared street installer remains unchanged. |
| Streaming | 51 buildings, 209 rooms, 100 searches, 48 doors and nine locks. Main Street route had 167 path points in 64 navigation regions. District return restored the 48 door states and 64 regions with zero check failures. All 157 sealed paths and 117 drives passed the surveyed grade checks. |
| Practice | Two mission visits passed with 700 and 744 checks. Barrier checks reported no failed buildings, including 774 rays on Deane. Rain and shelter passed 386 checks. |
| Traversal | The existing player controller traversed 97.21 m from the crossing, through the sales floor, office, prep and receiving, then returned via the ramp. No airborne ticks. Staff and delivery doors were opened by the harness after checking locks. The silent 1440 × 810 walk follows the hidden player at 1.64 m with waypoint turns. The recording samples every sixth tick of fixed 60 Hz simulation and plays at 10 fps. |
| Source | The static kit report passed. The first run flagged the basket's reused 1K cart colour atlas. The named shared-map exception preserves the lower limit on other basket maps. Twelve Python tests passed. The asset catalog returned zero errors and 16 pre-existing warnings. Architecture verification used the documented Phase 2 archive for 3,351 missing files. Only main_1801 changed in coverage.csv. |
| Environment | The Linux build lacks the existing latency_upscaling extension. Upscaling was disabled. Godot resolved texture UID warnings through the real resource paths after isolated import. No script or shader errors appeared during the complete route. A clean editor reimport and packaged build remain unverified. |
| Open | Upper glazing, counter and package variety, van finish, pole crop and verge contact. Confirm close raw comparisons for the secondary vehicles and basket set, all LOD transitions, shadow behaviour at dusk and on lower settings, repeated performance under population load and a dense multi-site run before qualification. |

## Reproduction

Use an idle, isolated hardware session with a disposable profile. Run from the project root. These are current captures. Preserve the baseline images and manifests when repeating the route.

```sh
out="$PWD/.godot/deane-retest"
godot --disable-vsync --audio-driver Dummy res://tools/environment/regional.tscn -- "$out" woodlands high range select district town sites city-profile regional-roads redevelopment fidelity roads deane-review showers deane_corner market_front market_in market_out market_till market_aisles market_side market_reverse market_close deane_wall deane_signal call service_pole service_eye span_eye pole_run sedan windshield gutter along
godot --fixed-fps 60 --resolution 1440x810 --audio-driver Dummy res://tools/architecture/puas/cove_check.tscn -- district-walk market-walk walk-frames district-meter deane-review
godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-sites fidelity-peds
godot --headless --fixed-fps 60 res://scenes/puas/woodlands_practice.tscn -- city-test city-mission city-reentry
godot --headless --fixed-fps 60 res://scenes/puas/woodlands_practice.tscn -- city-test city-barriers
godot --headless --fixed-fps 60 res://scenes/puas/woodlands_practice.tscn -- city-test city-rain city-conditions
python -m unittest tools.architecture.puas.test_corner_store tools.architecture.puas.cove_sites_test
```

The walk writes to the ignored `.godot/deane/walk` folder. For the matched short route replace `showers` and its list with `preview deane_corner market_in deane_signal service_pole sedan`. The short inspections use the first command with `preview button east_head post_foot truck van cart market_loading market_prep market_stock market_office` in place of `showers` and its list. Second-site transfer, full Woodlands coverage and any change to the approved visual standard await an explicit owner decision on these daylight views.

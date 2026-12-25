# Woodlands redevelopment validation

[Design and actual captures](README.md) · [Viewer](index.html) · [Parcel delta](parcel-changes.csv) · [Road delta](road-changes.csv)

## Scope, source and generated data

The fixed map rectangle and four existing insertion IDs are retained. All 51 complete transferred property IDs, 157 study IDs, 209 rooms, 100 planned searches, 48 doors, nine locks, 53 destination charts and 46 field stations survive. The active normal exploration raid has no new loot containers or extraction points. Eleven actual transferred buildings moved with their original models, access, plan identity and furnishings. The runtime census, registered frontages and chart destinations are in [runtime.json](../runtime.json) and [manifest.csv](../manifest.csv).

The regional DEM remains 2,501 × 4,051 samples at four-metre spacing. Against the immediate baseline, 5,949 height samples differ, with 0.50 m mean absolute difference among changed samples and 4.54 m maximum. The road channel changes at 7,333 feature-mask pixels. The water channel is byte-identical. The 50 surveyed regional route records and original boundaries survive. The original donor geometry, Richmond records, and map scenes have no changes. Road 17's deck is a separate collision mesh, with the water ribbon crossing below it. The district bake emitted 55 street tiles, 15,843 grade samples and 75 fixtures, 117 drives and six utility installations. Route bake emitted 64 Recast regions (25,003 faces, 20,169 points, 55 surfaces and 5,970 obstacles). The normal max step on the sealed recorded approaches is 0.1562 m. All 157 sealed paths and 117 drives were checked, with zero failures. The main street nav path reaches its destination in 167 points. Fresh deployment and two release/return cycles restored 48 doors and 64 navigation regions with zero failures. The 53 floorplan resources and actual station references were validated against the transformed property addresses. The actual 1,264 × 765 FIELD OS aerial was regenerated from the new DEM and local cuts.

The first source/engine review caught a bridge entrance gap and a standing abutment edge. The span now begins at bank grade, with restoration constrained to the inner span. The [final bridge views](final/south_out_clear.jpg), [bank](final/bridge_bank_clear.jpg) and [north approach](final/bridge_north_clear.jpg) supersede the initial [failed view](after/south_out_clear.jpg). The first aerial study also showed the inherited altitude-dependent canopy and building disappearance. The final [survey plan](final/redevelopment_plan_survey.jpg) and [oblique](final/redevelopment_oblique_survey.jpg) retest the new flight-altitude projection and structural shell tier. Both use the same unchanged ground-detail assets. The initial broad engine test called the water builder without a loaded road network, revealing a null dependency. The builder now lazily loads the road survey before examining its span. The focused stream and bridge retest passed four checks with zero failures.

## Actual play and navigation

All runs use the existing `suv_utility` and a private raid profile. The 30 km/h scenarios slow for surveyed turns. The faster 48 km/h test uses the same vehicle, the actual through crossing and a speed reduction before bends. Travel time is simulated physics time from the first driven frame. Final deceleration occurs before test endpoints. The routes use continuous physical movement. Zero ungrounded ticks and no unintended stuck conditions were observed on these completed drives.

| Route | Distance driven | Peak speed | Simulated time | Maximum lateral deviation |
| --- | ---: | ---: | ---: | ---: |
| East Main to southern county closure | 4,203 m | 30.5 km/h | 9:02 | 0.96 m |
| East Main to northern county closure | 7,001 m | 30.2 km/h | 15:23 | 2.39 m |
| Historic Main to eastern county closure | 8,816 m | 30.2 km/h | 18:29 | 0.97 m |
| East Main and Road 17, southbound faster | 980 m | 48.6 km/h | 1:46 | 1.07 m |
| East Main and Road 17, northbound faster | 980 m | 48.2 km/h | 1:43 | 1.10 m |
| Ridge Lane out / in | 198 / 198 m | 30.0 / 31.2 km/h | 30 / 26 s | 1.06 / 0.91 m |
| County Road out / in | 548 / 548 m | 30.6 / 31.0 km/h | 70 / 68 s | 0.73 / 0.73 m |
| County Close out / in | 110 / 110 m | 29.6 / 30.3 km/h | 16 / 14 s | 0.61 / 0.55 m |
| Works Road out / in | 269 / 269 m | 30.0 / 30.2 km/h | 36 / 35 s | 0.83 / 0.82 m |
| Works Yard out / in | 141 / 141 m | 30.4 / 29.4 km/h | 18 / 19 s | 0.42 / 0.41 m |
| Field Lane out / in | 205 / 205 m | 30.0 / 30.0 km/h | 26 / 26 s | 0.26 / 0.26 m |
| North, south and east limit approaches / departures | 158 m each, six drives | 30.0–30.3 km/h | 21–23 s each | < 0.1 m |

The three original boundary wall collision rays also hit the original `Boundary` body at the actual playable limits. The long drive times reflect quiet wilderness distances and the inherited ridge switchbacks. The 721 m player journey from the county collector through Works Road into the historic approach reached all 15 waypoints in 12,823 physics ticks (3:34 simulated), zero airborne ticks. The entry test exercised all 37 accessible assemblies, with zero failures and door threshold errors measured per building. The native Stalker patrol traversed the County Road/Works Road navigation, reached within 1.49 m of the final nav point, and used up to 13 actual path samples. The existing Drifter population conservation check is included in the Woodlands station suite. The medium-population walk and local pressure test are recorded below.

The deck collider was sampled at twelve-metre intervals over all six new roads. A first County Road sample fell outside the stationary test camera's loaded collision tiles. The retest moved the camera to the sample and allowed the normal ground stream to settle. Every sample then hit a collision surface. The actual short steep approaches remain low-speed local streets and were exercised in both vehicle directions.

| Local street | p90 grade | Maximum sampled grade | Samples / misses |
| --- | ---: | ---: | ---: |
| Ridge Lane | 17.6% | 21.2% near (−2488, −144) | 16 / 0 |
| County Road | 9.8% | 17.4% near (−1828, −337) | 46 / 0 |
| County Close | 8.0% | 8.0% | 9 / 0 |
| Works Road | 6.9% | 8.2% | 22 / 0 |
| Works Yard | 5.8% | 7.3% | 12 / 0 |
| Field Lane | 3.4% | 4.7% | 17 / 0 |

The Ridge Lane peak occurs on the short climb at the junction with Heights, and County Road's peak is just inside its upper regional tie-in. These steep local approaches retain the real contours and are suitable for slower residential traffic. The 6.6 m southern highway grade remains at or below 7.8%. Actual traversal and the [steep approach views](index.html) are part of V07.

## Acceptance matrix

| Gate | Evidence |
| --- | --- |
| V01 | [Full actual regional survey](final/regional_plan_survey.jpg), [measured whole-map graph](regional_comparison.jpg), [research and destination register](README.md). The existing three rendered extensions and physical limits are retained. |
| V02 | [Matched actual Town Plan](before/town_plan_clear.jpg) and [final](final/town_plan_clear.jpg). The [wider neutral plan](final/redevelopment_plan_survey.jpg) exposes new districts. |
| V03 | [Matched actual valley](before/valley_plan_clear.jpg) and [final](final/valley_plan_clear.jpg). The [valley oblique](final/redevelopment_oblique_survey.jpg) confirms the asymmetric plan and actual grade. |
| V04 | [Matched Cary baseline](before/cary_plan_clear.jpg), [Cary final](final/cary_plan_clear.jpg) and [core street](after/core_clear.jpg). |
| V05–V06 | All six directional road-edge ground views in [viewer](index.html) plus actual SUV drives and wall collision tests. |
| V07 | Bridge gap corrected and [multiple views](final/bridge_bank_clear.jpg) retested, normal and 48 km/h traversals physically complete. |
| V08 | [County homes](after/county_homes_clear.jpg), [Works Road](after/works_street_clear.jpg), [Field Lane](after/field_lane_clear.jpg), [individual property approaches](fronts/manifest.json). |
| V09 | [Adverse weather and gold/night captures](adverse/manifest.json) from five stations. |
| V10 | [Actual footprint ledger](parcel-changes.csv), [measured before/after](footprint_comparison.jpg) and [in-engine wide town plan](final/redevelopment_plan_survey.jpg). |
| V11 | [Full playable extent](regional_comparison.jpg), [field view](after/field_reverse_clear.jpg), measured long-travel times and density decision. |
| F01–F03 | Source connectivity, all three regional exits, boundary collision, new local streets, faster bidirectional through route, player route and physical entry tests. |
| F04 | Complete migration/source census, retained IDs, 11 moved intact assemblies, 37 successful entry tests and six sourced-asset installations. |
| F05 | 64 installed navigation regions, intended property approaches, actual Stalker path, 12 live Drifter bodies in the local pressure run, door links and access locks. |
| F06 | Regenerated chart resources, original marker addresses, 53 chart destinations and 46 stations. |
| F07 | Fresh private profile, retained allocation/credential/lock contracts, two streaming release/return cycles. |
| F08 | Source tests, bridge water/deck regression retest, import and actual rendered site checks. |
| F09 | Three matched graphical trials per side. Frame-time, memory and draw guardrails pass. The 0.19 ms physics median increase is recorded below. |
| F10 | Named-path Git inspection and preservation of other owner development with map-specific terrain, scene and source channels. |

## Performance

Actual graphical traversal uses the same High preset, Forward+ Vulkan renderer, RTX 4090 and i7-14700K with 32 GB RAM. The game preset selects a native 3988 × 2243 display surface during the benchmark. The screenshot survey uses a separate 1920 × 1080 capture harness. Both profile sides use raid seed 13, clear day, no background population, the same view and 457 m SUV route toward the core. The first trial uses a newly opened process. Two further launches benefit from the existing driver and asset cache. Three full driven traces per side are recorded in [profile.json](profile.json), including the actual sampled render time, draw calls, primitives, engine allocator heap, render video memory and node count. The baseline third trial finished its complete route and printed its meter before the command session expired during teardown. All final trials exited normally. Every driven trial used the same 65.23 s simulated journey, 33 km/h peak speed, approximately 1.35 m maximum deviation and zero ungrounded ticks.


| Trial | Baseline median / p95 / p99 (ms) | Redevelopment median / p95 / p99 (ms) |
| --- | --- | --- |
| 1 | 8.758 / 18.895 / 24.488 | 8.324 / 19.305 / 24.736 |
| 2 | 8.099 / 18.807 / 24.777 | 8.703 / 18.808 / 24.235 |
| 3 | 9.294 / 19.010 / 25.007 | 9.144 / 18.665 / 23.375 |

| Metric (median of trial medians unless specified) | Baseline | Redevelopment | Change |
| --- | ---: | ---: | ---: |
| Frame median | 8.758 ms | 8.703 ms | −0.6% |
| Frame p95 | 18.895 ms | 18.808 ms | −0.5% |
| Frame p99 | 24.777 ms | 24.235 ms | −2.2% |
| Render CPU | 3.667 ms | 3.794 ms | +3.5% |
| Render GPU | 5.358 ms | 5.438 ms | +1.5% |
| Draw calls | 5,879 | 5,284 | −10.1% |
| Visible primitives | 8,901,669 | 7,657,127 | −14.0% |
| Physics frame | 2.445 ms | 2.633 ms | +7.7% |
| Physics peak sampled | 4.818 ms | 4.973 ms | +3.2% |
| Engine heap | 1,649 MiB | 1,663 MiB | +0.9% |
| Engine heap peak | 1,661 MiB | 1,671 MiB | +0.6% |
| Render VRAM | 3,393 MiB | 3,437 MiB | +1.3% |
| Render VRAM peak | 3,448 MiB | 3,469 MiB | +0.6% |
| Active nodes | 40,395 | 41,288 | +2.2% |
| Cold-process raid load | 9.044 s | 9.062 s | +0.2% |
| District ready | 17.694 s | 18.041 s | +2.0% |

Frame-time medians, p95, memory and draw counts meet the requested regression guardrails. The higher 0.188 ms physics median exceeds the suggested 5% guardrail. The expanded physical street deck uses 55 tiles (previously 31) and 64 navigation regions (previously 36), with 25,003 navigable polygons compared with 20,627. The existing tile-culling and shared-material mechanisms remain in use. The measured physics peak increase stays within 5%, at 4.973 ms, and the overall frame tail and draw counts improve. The additional physical and navigation coverage is retained with this quantified tradeoff. This is a hardware-specific observation rather than an extrapolation to other graphics configurations.

The headless matched residency receipts record 3,022,337,073 → 3,104,636,285 engine heap bytes on initial district entry (+2.7%) and 3,049,715,893 → 3,127,921,757 bytes at the second return (+2.6%). Each retirement reduces the district navigation regions and local stations to zero. Both returns restore the full correct register. The actual streaming/cell work counters are preserved in the capture manifests. The normal street cameras use the existing ground LODs. At survey altitude the final plan has 1,965 calls and 1.86 million primitives in its short frame sample, compared with 487 calls and 0.84 million primitives in the baseline survey where near canopy and many structural shells were absent. The far-horizon tier does not provide fully resolved distant trees. Four-frame capture station samples are illustrative and are excluded from the traversal percentiles.

The reported RAM values come from engine-managed heap and GPU memory counters. Whole-system RSS was unavailable. Per-tile completion latency, engine server-specific navigation time and GPU/CPU task breakdown beyond the available viewport and physics counters were not separately instrumented. The local Linux build emits the pre-existing missing optional latency-upscaling-extension warning. The isolated import staging also caused texture-UID fallback warnings in the workspace cache. The actual textures resolved through their tracked paths and the close-up installations rendered. An independent fresh import project loaded both actual model materials and verified 1,024 × 1,024 albedo, normal and roughness maps with no UID warnings. Normal Godot import rebuilds the project resource registry. No original profile, protection rules or other map resources are modified. The general profile-migration suite uses disposable old-version fixtures. Personal saved player-authored notes were not opened or rewritten.


### Native population workload

The matching core walk with medium population conserved 163 seeded Drifter identities in both builds, with both players arriving at the same destination. The director reported mean/p95 processing of 236/338 µs before and 256/396 µs after (budget 1,670 µs). The population was abstract at the final station. A separate local pressure run used the standard debug horde creation and the normal habitat placement checks on a fixed north verge. The first camera-relative placement attempt admitted no bodies in either build. On the fixed-verge retest the earlier development still admitted zero, while the new district admitted all 12 additional Drifters, conserved 175 identities and reached the same player destination. The final pressure run had 12 peak and settled local bodies, a mean of 340 µs and p95 of 587 µs, no pending requests, no event drops and no deaths. Different admitted populations preclude a meaningful matched pressure-time regression comparison. The final run exercises actual local actor steering and collision in addition to the native Stalker navigation path. [Native population receipts](population.json) preserve both failed and successful trials.


### Final source and engine checks

- The regional-road and Cove site source suite passed 12 tests. The architecture coverage verifier passed with the repository-supported historical Phase 2 archive at `0cb14b49` and validated 844 coverage entries, 197 structures and 339 indexed screenshots. The default checkout has intentionally absent historical Phase 2 files. The verifier's documented `--phase2-from` option supplies them temporarily.
- The final fixed-step Godot Woodlands, road and architecture suites completed **4,015 checks with zero failures**. They include the existing station, settlement, backcountry, real chart and terrain-water checks and the new bridge collision regression. The initial nil-road-network water failure passed both its focused retest and this complete targeted rerun.
- The focused FIELD OS, map deployment/registry and storage suite completed **94 checks with zero failures**. The general old-version profile-migration suite completed **125 checks with zero failures**. The asset acquisition catalog has zero errors and 16 previously recorded unrelated review-status warnings.
- [Compact check receipt](checks.txt) records the engine results, route drives, entry threshold runs, exact grade checks, fresh model import and the source verifier. The actual relocated buildings, new roads, bridge and current aerial are deployed in the ordinary Woodlands zone.

All substantive corrective gates have actual evidence. Owner visual acceptance remains open for the existing sealed studies, and the physics-median tradeoff and long-range survey detail limitations are recorded above. The initial supplied connector-only pass left the old compact footprint essentially intact. The matched redevelopment produces independent district fingers, a newly equipped road crossing and a seven-segment paved south corridor while retaining the county extensions, historic core and geographic limits.

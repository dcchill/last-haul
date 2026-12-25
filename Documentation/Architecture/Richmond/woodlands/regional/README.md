# Woodlands regional roads

For the current district-scale redevelopment and corrected southern crossing, see the [Woodlands redevelopment review](../redevelopment/README.md). This record preserves the earlier regional connection checkpoint.

[Matched Godot viewer](index.html) · [Regional hierarchy](final-map.png) · [Detailed town plan](plan.svg) · [Annotated aerial study](aerial-study.svg) · [Source photographs and credits](references.csv)

Review checkpoint against d77055cd and the owner's *Woodlands Road Layout Goal and Reference Photos* pack. The prior 51-property deployment and exploration rules are the baseline. The source photographs stay outside the project. Their authors, licenses and hashes are in the supplied PHOTO_CREDITS.md and reference_manifest.csv.

## Aerial study and route decision

The regional orthophotos were opened in their entirety, followed by the two closer orthophotos, three obliques and the road/bridge details. The following keyed observations use image-relative directions (top is north only where confirmed by the orthophoto). Solid arrows indicate visible corridors. Dashed arrows indicate inferred directions beyond the frame.

| Source | Observed corridors and landform | Adaptation to Woodlands |
|---|---|---|
| Moorefield regional NAIP orthophoto | Upper left to upper right highway crosses the river north of development. A north–south street follows the eastern floodplain and connects into the core. Lower left industrial parcels extend across narrow roads toward open fields, and another leg heads southeast along the water. | The larger through network must exist before the town outline. Retain floodplain gaps and connect existing regional anchors without importing motorway geometry. |
| Clifton Forge regional NAIP orthophoto | Highway snakes around wooded mountain shoulders above the core, while the river valley runs southwest–east. The road on the right descends to a narrow crossing, then heads southeast. Some linear infrastructure beside the river is a rail corridor; its connections to roads are uncertain. | Keep the ridge and the valley as constraints; avoid forced westward climb, new interchange or additional river crossing. |
| Abingdon true overhead | Built parcels extend along multiple diagonal and perpendicular streets. Northern fields and lower-right open land remain outside the denser blocks. The dark linear corridor across the lower image is not classified as a roadway here. | Connect the developed East Main spine to the surrounding county network and let local streets end against open land. |
| Staunton true overhead | Compact dense core at center has several staggered north–south roads and irregular blocks; curved edge routes continue into neighborhoods around the hill and lower corridor. | Preserve existing Cary/East Main and the historic center, and remove the redundant return at Franklin. |
| Iron Gate, Shinnston, Moorefield obliques | Iron Gate has a narrow valley and long directional streets and parallel rail. Shinnston's street extends into the background with perpendicular side streets and working sites. Moorefield's single bridge has clear bank approaches, with preserved open land beside the channel. | Tie road class to travel purpose; retain the existing creek passage and separate mill bridge. |
| VA Route 231, Lynchburg Fifth Street, Moorefield bridge | Narrow two-lane rural pavement gives way to urban curbs, with underlying slope visible. Bridge deck and supports carry a defined crossing. | Existing worn asphalt and gravel family, 6.6 m regional pavement, wider urban East Main, and narrower county connector. Keep all crossing assemblies. |

[Actual macro and town survey](baseline.png) includes 40 regional road records, their IDs, the full 9,884 × 5,980 m playable rectangle, elevations, waterways and the town. Three external roads (33, 36, 29) already end just outside the bounds. But the south and east legs are disconnected from the main network, and East Main has a worn trail at its north end. Road 34 is the paved historic through alignment. Roads 8/17 are the existing twin creek approaches from 34 to road 4, and 17 meets East Main. Road 19 is the western valley spur, extending to the base of the steep western ridge.

[Three corridor alternatives](candidates.png) on the actual DEM. The columns compare northern approaches, southern relay connections and eastern county connections. The selected combination uses the existing bunker lane alignment with a rounded approach (north A), the gentle direct lowland arc (south B), and the east valley shoulder (east A). North B crosses the existing lane and hillside; north C climbs around the bunker. South A bends back toward the floodplain, C climbs a ridge shoulder. East B would require severe cuts into the ridge, while C bypasses the existing road 23 endpoint and crosses channels. Keep 34 and existing south approach, connect the ends of 20/36 and 23/29, and extend the three boundary roads behind their existing closures. Use two-way East Main as the newer cross-town spine and Cary as the collector to Historic Main Street. Close the redundant Franklin return beyond Bottom and introduce a gap at the undeveloped southern margin while retaining property access. The chosen plan uses existing crossings and preserves the interchange exclusion.

## Destination register

| Route | In-map travel purpose | Conceptual continuation | Existing travel limit |
|---|---|---|---|
| 33–14–22–16–31–24–26–27–40–41, East Main | Ridge and Station 07 to the historic and newer town | North ridge to the next county | Ridge rockslide and rectangular terrain wall |
| East Main–17–4–25–47–49–20–42–36 | Across town to the relay road and southern valley | South agricultural/woodland district | Windthrow and rectangular terrain wall |
| 34–40–27–26–39–35–23–43–29 | Cross-valley county link to eastern trading and service district | East county road | East closure and rectangular terrain wall |
| 25–32–30–37–38 | Work and service traffic to the mill, intake and market | Regional collector, connects to other roads via the valley | Existing spur and property access |
| Cary–34 and 19 | Historic frontage and western valley access | Local destinations | Existing local terminations |

All destination roles beyond the boundary are provisional. No insertion, extraction, loot, access or new canon is implied.

## Deployed correction

[Road ledger](road-ledger.csv) records all 50 regional records including the original endpoints, width, class and grade. The existing survey had three connected components. The playable graph now has one component. Road 34 retains its historic leg and original samples. Road 40 carries its original northern continuation past the new junction. Roads 6 and 20 retain their original surveyed arms through the southern valley fork, with Roads 47 and 48 carrying the split portions.

| ID | Purpose | Length | Section |
| --- | --- | ---: | --- |
| 41 | Paved northern arrival into East Main | 260 m | 6.6 m two-way tarmac, ordinary graded shoulder |
| 42 | Southern relay and county connection | 576 m | 4.8 m gravel |
| 43 | Eastern county connection along the valley shoulder | 857 m | 4.8 m gravel |
| 44–46 | North, south and east visual continuations | 483 m combined | Original road classes, rendering only beyond play |
| 49 | Directional turning connection at the dry southern valley fork | 49 m | 4.8 m gravel |

The terrain bake modifies 5,872 of the original four-metre height samples. The channel mask is byte-identical and the new roads 41–43 and 49 clear the surveyed water lines and their widths. Local cut and fill peaks at 2.77, 0.91, 7.79 and 0.25 m on those alignments. Road 43 stays on the surveyed valley shoulder with the most substantial cut confined to the hillside near its eastern junction. The existing historic and mill crossing assemblies retain their positions. The original four collision walls, four insertions and exploration rules remain in effect.

The southern Franklin return to East Main is shortened at Bottom. Grove ends before the open bank and the redundant Meadow track is retired. [Four study poses](parcel-changes.csv) change. Three homes move toward the north entrance and one rotates and shifts beside the shortened Grove. All 157 study IDs and 51 surveyed property IDs survive. All 51 migrated placements, plans, geometry references and access semantics are unchanged. The district's 31 street tiles, 94 drives, 36 navigation regions and FIELD OS aerial have been rebaked. There are 209 reachable rooms, 100 reserved storage locations, 48 doors, nine conditional locks, 53 destination floor plans and 46 stations. The normal map retains zero populated containers or extractions.

Initial Godot pictures showed identical gates at the three external boundaries. The north closure now uses the approved fractured talus scans with batched collision and a verge warning board. The south closure uses the existing windfall scan with its fitted solid. The east retains the original gate. All three have modeled road beyond the existing blockages. The three new visual ribbons skip the regional road query and the road collider. The original collision walls remain the physical enforcement.

## Godot review

The [viewer](index.html) presents 35 matched actual camera pairs (32 initial survey pairs and three localized Station 07 retests), including the requested Town, Valley and Cary plans. The [baseline](before-regional-overlay.jpg) and [corrected](after-regional-overlay.jpg) overlays project the actual road data onto the full Godot regional survey. The untouched captures and exact camera data are in [before](before/manifest.json) and [after](after/manifest.json). Survey-only aerials hide atmospheric fog so that the terrain can be read at elevation. The ordinary gameplay-light captures are retained. The regional chart has a low-resolution far-ground view at altitude, so the projected overlay and the separate measured [hierarchy map](final-map.png) provide the legible network evidence.

| View | Baseline | Corrected |
| --- | --- | --- |
| Northern urban transition (diagnostic aerial) | [Before](before/north_plan_survey.jpg) | [After](after/north_plan_survey.jpg) |
| Town plan | [Before](before/town_plan_clear.jpg) | [After](after/town_plan_clear.jpg) |
| Valley plan | [Before](before/valley_plan_clear.jpg) | [After](after/valley_plan_clear.jpg) |
| Cary | [Before](before/cary_plan_clear.jpg) | [After](after/cary_plan_clear.jpg) |
| Paved arrival | [Before](before/north_in_clear.jpg) | [After](after/north_in_clear.jpg) |
| Relay road | [Before](before/relay_join_clear.jpg) | [After](after/relay_join_clear.jpg) |
| East cut | [Before](before/east_grade_clear.jpg) | [After](after/east_grade_clear.jpg) |
| Southern turning connection | [Before](before/fork_plan_survey.jpg) | [After](after/fork_plan_survey.jpg) |
| Relay approach curve | [Before](before/relay_turn_clear.jpg) | [After](after/relay_turn_clear.jpg) |
| North closure | [Before](before/north_departure_clear.jpg) | [After](after/north_departure_clear.jpg) |
| South closure | [Before](before/south_departure_clear.jpg) | [After](after/south_departure_clear.jpg) |
| East closure | [Before](before/east_departure_clear.jpg) | [After](after/east_departure_clear.jpg) |
| Station 07 verge approach | [Before](station-before/station_utility_clear.jpg) | [After](station-after/station_utility_clear.jpg) |
| Station 07 verge reverse | [Before](station-before/station_utility_reverse_clear.jpg) | [After](station-after/station_utility_reverse_clear.jpg) |
| Station 07 checkpoint approach | [Before](station-before/road_clear.jpg) | [After](station-after/road_clear.jpg) |

Three matched stations were also inspected at [golden hour](adverse/north_in_gold.jpg), [night](adverse/north_in_night.jpg) and [overcast](adverse/north_in_overcast.jpg), including [the east grade](adverse/east_grade_overcast.jpg) and [south windthrow](adverse/south_departure_overcast.jpg). The [adverse captures](adverse/manifest.json) record these preview poses. The new rural surfaces retain the approved region's worn pavement, gravel and woodland margins. The northern entry reads as an outward corridor. The south bank return opens into the floodplain. The core's compact footprint remains recognizable. Road 34 serves as the useful secondary historic approach, joining the northern ridge corridor roughly 260 m from East Main. The west ridge and water constrain further independent side connections. The four moved sealed studies were reviewed at their entry paths in Godot ([capture manifest](studies/manifest.json)). Their detailed elevations and sustained adverse driving remain open.

## Functional checks

The original straight-centreline SUV test overshot the oblique creek junction at 30 km/h, then again with a tighter 12 km/h controller. The revised test rounds the existing shared pavement at ordinary junction speed (10 km/h). A surveyed lane-union check confirms the turning path lies inside the existing road footprint. Both directions then passed without lost ground contact. The long southern drive subsequently exposed another acute junction at the inherited valley fork. The correction retains its two original arms, adds the 49 m directional connection through dry ground, and eases the approach to Road 42. The complete 4,212.40 m retest from the northern Road 34 junction through East Main to the southern closure approach passed with 0.97 m peak deviation and zero ungrounded frames. See the [continuous drive](checks/through-final.log). A separate [8,815.85 m continuous departure](checks/east-through.log) from Historic Main Street through Road 43 to the eastern closure approach also passed, staying within 0.98 m of the route with zero ungrounded frames. The [initial northern run](checks/north-initial.log) stopped at Station 07, where an existing utility pole stood 0.46 m from the road centre. Its new position is 5.5 m from the centre. Two other poles shift onto the verge and their existing wires follow the supports. The station building, equipment and staggered controls retain their original positions. The matched verge and checkpoint retests confirm the cleared road in both directions ([baseline manifest](station-before/manifest.json), [retest manifest](station-after/manifest.json)). The [7,000.93 m continuous northern retest](checks/north-final.log) completed at the county closure approach with 2.39 m peak deviation and zero ungrounded frames.

| SUV utility route | Forward / reverse metres | Peak km/h | Maximum deviation |
| --- | ---: | ---: | ---: |
| East Main from Road 34 junction through the existing creek passage and Road 4 | 989.57 / 989.61 | 30.49 / 30.19 | 0.97 m |
| Road 42 | 571.45 / 571.46 | 29.37 / 30.01 | 0.25 m |
| Road 43 | 852.65 / 852.59 | 30.25 / 30.25 | 0.18 m |
| North boundary approach, each direction | 158.14 / 158.09 | 30.16 / 30.16 | 0.10 m |
| South boundary approach, each direction | 158.02 / 158.14 | 30.03 / 29.70 | 0.07 m |
| East boundary approach, each direction | 158.57 / 158.47 | 30.23 / 30.25 | 0.05 m |

The [regional drive](checks/drive-final.log) and [boundary drive](checks/boundaries.log) exercise 5,777 m of real SUV travel in the separate directional tests, plus the three uninterrupted journeys to district departures (20,029.18 m in total). All six departure/arrival runs remained grounded. The boundary test separately raycasts each unchanged wall across the road. The vehicle turns before the closure, respecting the existing terrain restriction. The [district report](checks/report.log) passed all 157 sealed approaches and 94 drives (largest step 19.7 cm), retained existing state over two release-and-return cycles, and found a 175-point Main Street navigation path. [Road and Woodlands feature suites](checks/godot-tests-isolated.log) passed 3,227 assertions with zero failures before the localized turning correction, including the existing school, bridges, terrain, player access and chart checks. The [final focused road suite](checks/roads-final.log) passed 138 assertions after the turning connection and Station 07 verge corrections, including the utility clearance check. [Offline tests](checks/python-tests.log) passed all 11 graph, grade, water, edge and site checks. [Architecture verification](checks/verify-final.log) passed and regenerated the coverage and structures ledgers. The initial non-isolated test hit the existing profile writer lock. The isolated retest succeeded. The [deterministic replay](checks/rebuild-check.log) matches all four generated terrain files byte-for-byte. The [preservation test](checks/preservation.json) confirms the unchanged river mask and property keys. The actual [FIELD OS aerial resource](field-os-aerial.png) was exported from Godot after its rebuild.

## Reproduction

The [regional source](../../../../../tools/maps/woodlands/regional_roads.py) applies the correction to the surveyed base, and the normal DEM authoring entry point invokes it after the base bake. Reproduce the localized correction using the immutable pre-correction survey revision d77055cd. Use the existing district and chart workflow after any road or local parcel adjustment.

    uv run --offline --python 3.13 --with numpy --with scipy --with pillow python tools/maps/woodlands/regional_roads.py --base-ref d77055cd
    uv run --offline --python 3.13 --with numpy --with scipy --with shapely --with pillow python -m tools.architecture.puas.woodlands
    # Import the two changed terrain textures in Godot before running the bakes.
    godot --headless res://tools/architecture/puas/cove_bake.tscn
    godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-bake
    godot --headless res://tools/field_os/bake_charts.tscn -- woodlands
    godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-report district-sites
    godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-regional-drive
    godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-regional-drive regional-boundaries
    godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-regional-drive regional-through
    godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-regional-drive regional-east-through
    godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-regional-drive regional-north-through
    python tools/architecture/verify.py --phase2-from 0cb14b49

Use the captured argument arrays to replay the [regional review](../../../../../tools/environment/regional.tscn). The baseline was rendered from a private local copy of the original Woodlands data/resources and road/terrain scripts, using the same camera harness. [The projection tool](../../../../../tools/maps/woodlands/road_review.py) overlays the road graph onto the matching survey capture. For road edits, maintain the pinned shared nodes, source class width, original height grid and mask, then regenerate the district strip, navigation and chart together. The historic evidence register is retained separately.

## Moving and static cost

Godot 4.7.2 Flathub, Intel Core i7-14700K, NVIDIA RTX 4090 (24 GiB), Vulkan Forward+, High, native 1920 × 1080, 80° FOV, VSync off, fixed survey seed 2979167135, clear 10.25 and no population. The final static baseline was repeated under the same isolated graphics profile as the final capture. The untouched forest station reported 1,335 draws in both builds. The earlier mismatched-profile comparison has been superseded.

The [28-station clear comparison](performance.csv) uses 100 sampled frames per station after the existing 65 and 32 frame settling periods. The table reports medians across stations.

| Static metric | Baseline | Final |
| --- | ---: | ---: |
| Mean frame time | 5.09 ms | 4.70 ms |
| p95 frame time | 6.93 ms | 6.64 ms |
| p99 frame time | 8.09 ms | 7.23 ms |
| Render CPU / GPU | 1.76 / 3.48 ms | 0.92 / 3.07 ms |
| Physics | 1.14 ms | 0.67 ms |
| Draw calls | 1,322.5 | 1,319.5 |
| Sampled heap | 1,404 MiB | 1,439 MiB |
| Sampled video memory | 1,473 MiB | 1,475 MiB |

Load to survey was 11.03 versus 10.40 seconds. The ordinary North Main approach measured 13.18 ms p95 in the final run (4.38 ms baseline). The historic core reached 20.53 ms p95 against 19.28 ms baseline, with 7,207 versus 7,214 calls. These individual timing tails warrant continued review. The 28-view measurement predates the localized Station 07 pole adjustment. The follow-up captures use the same settings. The earlier city and regional performance reviews remain open.

The moving comparison uses the same 457.43 m ordinary SUV route along Road 34, Cary, East Main and Market at a peak 33.02 km/h with live rendering. The [before](moving-before.json) and [after](moving-after.json) samples contain frame-time quantiles and a monitor sample every 60 rendered frames. It traverses the completed city layout and primary connections before the final localized fork correction far outside the city.

| Moving metric | Baseline | Revised |
| --- | ---: | ---: |
| Rendered frames | 9,113 | 10,430 |
| Median frame time | 5.86 ms | 5.19 ms |
| p95 frame time | 15.62 ms | 12.50 ms |
| p99 frame time | 22.12 ms | 20.13 ms |
| Worst frame | 50.26 ms | 63.49 ms |
| Sample median draw calls | 5,322 | 5,459 |
| Sample peak heap | 1,529 MiB | 1,560 MiB |
| Sample peak video memory | 2,239 MiB | 2,241 MiB |

The moving median and p95 decreased by 11.4% and 20.0%. Peak sampled memory rose 2.0% for heap and 0.1% for video memory. The single longest frame increased, so repeated high-speed streaming and stutter analysis remain open. These are measured comparisons on the available hardware, with one comparable moving trial per build and no blanket production FPS certification.

## Release checks still open

The [disposable practice mission](checks/practice.log) passed the first 700 checks, extracted two plans and restored gear and credentials on the second admission. The second encounter reproduced the previously documented [pursuit check 734](../sites/README.md#checks-and-limits) at 12.00 m against the strict less-than-12 m threshold. Departure completed. The [adverse-weather practice](checks/rain-practice.log) passed 386 checks. The versioned source, resource and stable-room checks remain sound; the pre-existing pursuit threshold, populated co-op play, prolonged streaming, individual adverse-weather frontage review and owner visual sign-off remain open. The corrected regional routes serve real destinations, with the remaining compact historic footprint preserved under the existing terrain and property constraints.

## Acceptance record

| Goal check | Result |
| --- | --- |
| V01–V04 Regional, town, valley and Cary form | Actual matched plans and full hierarchy overlay inspected. Owner visual approval remains open. |
| V05–V08 Approach, departure, grade and street structure | Both travel directions at changed connections and boundary approaches passed. Three continuous routes passed. Local junction, verge and boundary fixes reviewed; individual architectural studies remain open. |
| V09 Alternative lighting | Clear, golden hour, night and overcast captures inspected. Sustained adverse-weather driving remains open. |
| F01–F02 Network and vehicle | Connected graph, three continuous departures, changed connections in both directions, original wall rays, utility clearance passed. |
| F03–F05 Pedestrian access, content and navigation | 157 sealed approaches, 94 drives, all migrated poses and 175-point Main Street navigation path checked. Full pedestrian itineraries from every boundary and populated AI/co-op verification remain open. |
| F06 FIELD OS | Actual rebake and export, road/feature and chart assertions passed. |
| F07 Raid and persistence | Initial practice, re-entry state and adverse-weather practice verified. Previously recorded pursuit threshold remains open. |
| F08 Technical | Deterministic replay, focused road suite and architecture source validation passed. Existing Linux latency upscaling extension absence and worn-material warning appear in logs. |
| F09 Performance | Matched static and moving data recorded, with individual timing tails and longer streaming checks open. |
| F10 Scope | Original map bounds, river mask and migrated properties preserved. Concurrent unrelated weapon work left in the working tree. |

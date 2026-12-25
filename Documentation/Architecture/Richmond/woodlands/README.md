# Woodlands · West End

**[Current regional redevelopment](redevelopment/README.md)** extends the directional settlement into separate roadside, residential, works and field-edge districts, with the surveyed southern crossing and county connections. The [matched Godot viewer](redevelopment/index.html) and [validation](redevelopment/validation.md) track the current implementation.

The [earlier regional road correction](regional/README.md) documents the original north entrance and southern/eastern county links.

The [earlier street and property review](sites/README.md) builds on the [earlier town layout](town/README.md) with the same 51 properties. The [placement ledger](manifest.csv) and [runtime census](runtime.json) track the current build.

The [West End masonry review](brick/README.md) records the additional brick PBR finishes, placement choices and matched Godot captures.

## Earlier migration study

The following notes and views document the first 49-property layout. Its placement, road bake, counts and measurements are historical. Use the linked town review above for the current build and reproduction steps.

The [Woodlands deployment](../../../../scripts/world/zone_woodlands.gd) now carries all 49 [Eastern Downtown](../east/README.md) properties and three separate blast sites west of historic Main Street. Walk west from the north end of the trading street or approach from the south at East Main. The old center, wilderness, existing insertions and raid boundary remain in place.

**Review remains open.** Exploration keeps four insertions, no populated loot, no encounter spawns and no extractions. The [Franklin practice](../../../../scenes/puas/woodlands_practice.tscn) exercises the migrated gameplay on the same Woodlands terrain using a disposable profile. Run it from the imported project with `flatpak run org.godotengine.Godot --path . res://scenes/puas/woodlands_practice.tscn`. Leave through the radio after the assignment or use Abandon. Progress ends when practice closes.

## Placement and preservation

| Original survey | Integrated layout |
| --- | --- |
| ![Historic street and river](baseline.svg) | ![Retained center, West End and links](proposal.svg) |
| ![Woodlands before](before/overview_clear.jpg) | ![Woodlands after](after/overview_clear.jpg) |

Brown buildings mark the existing center. The blue-green outlines are transferred lots. Tan lines mark local connections and green circles mark patches of regrowth. North is up. The plan is local and omits distant landmarks. [Survey provenance](../Survey.md) covers the supplied USGS elevations and © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0.

The [placement ledger](manifest.csv) follows the existing launcher at revision `b3eca112`, [east.tscn](../../../../scenes/puas/east.tscn) and its [live list](../../../../data/puas/richmond/east.json). It records the source design, parcel, origin, yaw, new position, rotation, access, seed, component groups, plan and credential dependencies. Each row maps to one Woodlands instance under `WestEnd/Blocks/<id>`. Geometry comes from `assets/puas/downtown/<id>.glb`. The adjacent assembly file for each listed plan binds the mesh and plan by SHA-256. Floor contact, shop supports, PEDS, abandoned stock, shutters, planting, interactables and assemblies use the source installers. The [coverage register](../../coverage.csv) keeps the destination rows open.

| Census | Full | Partial | Conditional | Sealed | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| Current source and destination | 9 | 17 | 9 | 14 | 49 |
| Historical target | 30 | 70 | 40 | 60 | 200 |
| Gap to target | 21 | 53 | 31 | 46 | 151 |

The live set has 31 retained placements and 18 placements from the western designs. The earlier [51-building survey](../Downtown.md) also includes Basin Dry Stores and Moss Dairy. Neither appears in the deployed eastern register. They remain recoverable with the earlier survey. The detached study and planned briefs carry no additional migration or production credit. Of 49 distinct placement IDs, 35 have interiors, with 202 reachable rooms and 94 search points. The three [blast assemblies](../east/blasts/README.md) count separately.

The [editable placement](../../../../tools/architecture/puas/woodlands.py) turns the occupied grid 128.65° about (260, 0, 270) and places that point at (−2300, 214.5, 208) in metres. Scale stays at one. It keeps block relationships, clips the road perimeter, checks overlaps and reserves the historic frontage between X −2172 and −2115, Z 248 and 333. The General Store, Post Office, Cove Diner, Hardware, Mountain Hotel, Sheriff, Barber, Pharmacy, Valley Bank and Chapel retain their sites. No changes to the school, relay, Station 07, farmland or timber mill sources. The transferred Mill and Warehouse ruins move to (−2560, 154) and (−2192, 42) with local crater grades. Shops stays on its original block.

### Interchange boundary

[Bridge records](../../../../data/puas/richmond/streets.json) identify the assemblies by way, structure and pier count. The [street bake](../../../../tools/architecture/puas/cove_bake.gd) reads only ground tiles into the local deck. It discards elevated children before adding the donor tile set to the bake world. Runtime uses the cropped deck, the three damage assemblies and a filtered fitting list. It never installs the Richmond street scene or its navigation surface in Woodlands.

| Source assembly | Treatment |
| --- | --- |
| Highway spans 3–7, ways 175298408, 38232908, 38232910, 45088311 and 601107599, plus ramp 8 on 175298414 | Excluded with piers 41–83, deck fittings, rails, signs, ramps and collision. No span or pier enters the district. |
| Rail spans 0–2 on 1093994778, 169784634 and 38232584 | Left at source with piers 0–40. |
| Surface roads, terrain, markings and fixtures | The full parent survey has eight motorway and seven motorway link records. The closest road edge is 34.09 m outside the cut. All three vertices must survive clipping. Only fittings more than 23 m inside survive. No highway grade or route is imported. |
| Destination | No Woodlands interchange assembly identified in the surveyed area. No existing interchange, road graph or bridge was moved or edited. |

The new street file contains 14 ground tiles and 75 fittings. The grade layer has 6,166 samples on the existing four-metre grid. Seven approach and service paths use Woodlands lane wear. The first mill path climbed onto the crater rim at a measured grade of 1.11. Its new endpoint at (−2542, 184) stays on the approach. The original vacant paving was too broad at the edges. After testing the west verge, the bake opened 24 buffered planting areas for local trees and regrowth. Several exposed party walls and large paved gaps remain, particularly along Cary and at Shops.

## Visual inspection

| View | Before | Integrated |
| --- | --- | --- |
| Trading street | ![Before](before/core_clear.jpg) | ![After](after/core_clear.jpg) |
| General Store | ![Before](before/general_store_approach_clear.jpg) | ![After](after/general_store_approach_clear.jpg) |
| Sales floor | ![Before](before/general_store_inside_clear.jpg) | ![After](after/general_store_inside_clear.jpg) |
| West approach | ![Before](before/join_clear.jpg) | ![After](after/join_clear.jpg) |
| North turnout | ![Before](before/turnout_clear.jpg) | ![After](after/turnout_clear.jpg) |
| Forest | ![Before](before/forest_clear.jpg) | ![After](after/forest_clear.jpg) |

| Southern approach | Deane Market | East Main |
| --- | --- | --- |
| ![Gravel approach](after/approach_clear.jpg) | ![Deane](after/deane_clear.jpg) | ![Crossing](after/crossing_clear.jpg) |
| ![Juniper front](after/juniper_clear.jpg) | ![Lunch counter](after/counter_clear.jpg) | ![Service alley](after/service_clear.jpg) |
| ![Mill](after/mill_ruin_clear.jpg) | ![Warehouse](after/warehouse_ruin_clear.jpg) | ![Shops](after/shops_ruin_clear.jpg) |
| ![West verge](after/verge_west_clear.jpg) | ![North view](after/north_clear.jpg) | ![East row](after/east_row_clear.jpg) |

The frontage sheets follow [manifest](manifest.csv) order, left to right and top to bottom. See [1–12](fronts-1.jpg), [13–24](fronts-2.jpg), [25–36](fronts-3.jpg), [37–49](fronts-4.jpg) and [camera records](fronts.json). These are short preview captures. Trees, vehicles and shade obscure some shopfronts. The tall facades extend above the close camera. Reinspect those approaches off axis, review each interior and repeat in adverse lighting before acceptance. See the [source condition pairs](../east/condition/README.md), [Checkpoint B](../../../Environment/Photoreal/Woodlands/Pass/README.md), [General Store](../../Benchmark/) and [Station 07](../../../Woodlands/station07/README.md) for comparisons.

## Gameplay and evidence

* The [nine-building pilot](pilot.json) included 48 rooms, 21 searches, nine door records and one lock. It covered Juniper entry, exit, discovery, reader state and two interior streaming cycles. The final census checks placement against the room index, access, allocations, 35 pavement rays, 47 doors, nine linked readers, 51 destination chart resources, and 218 thermal volumes including stairs. The [barrier audit](barriers.json) covers 23,670 rays across 49 properties with no failed openings.
* The FIELD OS aerial uses the revised terrain. The live layers project the streets, footprints and discovery positions. Station files use Woodlands bounds and destination floor plans. Building, parcel, room, drawer, terminal and pass IDs remain stable. The local assignment keeps the key `puas_downtown/coil_plans` and gives directions along the rotated street. There was no campaign Richmond zone, active save destination or selectable raid to alias or remove. The developer launcher and all source data remain available.
* The district uses 23 local navigation regions and 20,254 polygons after the mill correction. Its Main Street test follows a 160-point path. Thermal door links and navigation links track locked and open panels. Full release and return check the open Franklin panel, reader, navigation link and region count. The headless weather walk checked 202 room centers, stair volumes, 35 exposed entrances, listener response and four door cues in 377 checks. The original east mission passed 681 checks.
* The disposable two-admission test recovered both plans, refused receipt replay, preserved gear and verified a fresh visit with the door and radio locked. Each run reached extraction. The first walk covered 261 m and the return covered 226 m. This exercises private practice files. It does not establish multiplayer synchronization or campaign authorization for a populated Woodlands raid.

## Frame times and residency

The [original forest and store](before/reference.json), [original district](before/district.json), [first full measurement after planting](first-pass.json) and [retest](after/manifest.json) record the camera transforms and renderer counters. Godot 4.7.2 Flathub, Vulkan Forward+, RTX 4090, High, 1920×1080 at 100%, 80° field of view, uncapped with VSync off. The quiet regional harness uses seed 2979167135, 10.25 hours, clear skies and no population. Each measured pose has 65 settling frames, 32 lighting frames and 100 measured frames. Startup to the survey took 10.88 and 10.37 seconds in the two reference runs and 10.87 seconds in the retest. The latter includes the chart and grade data. It starts well outside the city.

| Camera | Original mean / p95 ms | Retest mean / p95 ms | Original → retest draws |
| --- | ---: | ---: | ---: |
| Forest | 6.53 / 10.14 | 5.78 / 9.10 | 1,033 → 1,033 |
| Turnout | 4.35 / 7.22 | 7.68 / 14.63 | 3,465 → 4,215 |
| General Store approach | 12.27 / 20.22 | 10.04 / 23.47 | 5,498 → 8,089 |
| General Store inside | 6.61 / 14.77 | 10.49 / 21.25 | 5,308 → 7,673 |
| Historic center | 3.16 / 4.23 | 8.80 / 19.28 | 4,332 → 6,356 |
| West approach | 5.75 / 7.80 | 9.87 / 17.27 | 836 → 4,188 |
| Overhead | 2.33 / 3.88 | 6.12 / 12.18 | 649 → 2,692 |
| Deane | — | 10.89 / 15.18 | 16,248 |
| Juniper | — | 11.73 / 25.63 | 12,347 |
| Lunch counter | — | 12.38 / 22.22 | 12,946 |
| Crossing | — | 10.95 / 17.56 | 12,609 |

**Performance remains open.** Ten of 20 retest positions exceeded 16.67 ms at p95. Local distance ranges for small furnishings, lights and secondary facade groups, masonry occluders and staged frontage work reduced the first full approach measurement from 9,387 to 8,089 calls and Deane from 17,188 to 16,248. The sales floor and historic street still show a substantial cost. Single short samples include timing variation. Retest the same poses after reducing shadow submissions through the existing masonry and batching compatible static details per parcel. Keep the visible signs, stairs, exits, glass and room furnishings on approach.

The deck, damage, shells, supports, stations and navigation enter within 840 m and leave beyond 1,050 m in solo exploration. Interior cells request at 48 m from their envelope, finish urgently at 30 m and retire beyond 62 m. Collision and state stay with the parcel. The distant forest reported 27,892 nodes and 1,391 MiB of video memory. At the counter it reached 42,109 nodes and 2,142 MiB. The retest installed and retired 55 detail cells, with 11 of 35 resident at peak and 23 repeat visits. Abrupt camera jumps caused up to 131 ms of cell work in a frame. The still-view timings exclude these transitions. Practice and active co-op retain the installed district to protect live references. Co-op and sustained driving through the activation boundary still need separate testing.

There are 54 derived assets totaling about 5.5 MiB under `assets/puas/woodlands`. The revised aerial adds about 3 KiB to its existing file. Source GLBs, kit meshes, authored materials, imports, original plans and the existing damage scene stay shared. The regional survey images and measurement records occupy about 19 MiB. The source launcher remains available for regression checks. There is no duplicate Richmond entry in the normal map picker. Retirement and production sign-off remain open.

### Moving encounter and return

The [rainy mission recording](rain.json) used an i7-14700K, the same RTX 4090, High, a 1920×1080 viewport, one stalker, 94 allocated storage locations, all doors and the working HUD. The Godot debug build took 18.71 s to reach practice readiness, including 8.50 s in the district and navigation wait. Counts at admission include the whole scene, with 29,024 collision shapes, 2,997 mesh instances, 1,302 multimesh instances, 49 occluders, 47 door links and 280 omni lights.

The 261 m trip passed 681 checks and ended at the radio. Across 14,233 measured frames, the mean was 10.82 ms, p95 was 21.20 ms and p99 was 29.42 ms. There were 62 intervals above 33.33 ms. The longest was 160.59 ms in the initial street frames with no recorded shop streaming in that interval. The physics monitor averaged 5.88 ms, render CPU 5.10 ms and GPU 4.34 ms. These monitors overlap. High water was 1,800 MiB of heap and 2,723 MiB of video memory. The largest of 318 navigation queries took 6.66 ms. This run used the dummy sound driver. The sound test checks in-game signals and occlusion, with audible playback still unverified.

The [runtime census](runtime.json) records all rooms, drawer IDs, door names, placements, condition profiles and chart bounds. It found 16 searched, nine secured, eight breached, eight with growth and eight in flight. Across two headless district departures and returns, each departure left zero district regions and zero stations. Both returns restored 44 stations, 23 regions and 41,549 total nodes. The returned heaps measured 2,774 and 2,773 MiB. This short camera test establishes repeatability over two cycles. Longer soak testing is open.

See the [test receipts](checks.json) for the door, shelter, encounter, save and return checks. The architecture verifier used the repository's archived Phase 2 reference at `0cb14b49` for 3,351 unavailable files including `phase2/before/perimeter.json`. It checked 685 coverage records. The compile check loaded 824 scripts. The Linux installation lacks the latency upscaling extension. Both the donor and destination logged the temporary `worn` material lookup during boarding construction before the authored dark wood is applied.

### Regression results and open checks

* The corrected mill approach passed the full lane and grade test. Architecture, day cycle, Woodlands features and roads passed all 5,695 assertions on the fixed 60 Hz clock. The two practice admissions passed 682 and 720 checks.
* A pre-existing Flatpak test-profile lock affected save and deployment checks in the first suite run. Running the suites with a fresh application data directory kept the original lock and player data intact. Map availability, profile migration and FIELD OS reported 1,562 checks with four failures. The same four assertions failed against the pre-migration world and raid scripts. They concern loose part wear, the attachment studio and two embedded Modify popup actions. The existing suite also reported UID fallbacks and shutdown leaks. Investigate these separately.
* For release, profile the worst street and store views again, repeat the settlement approach at driving speed and check an elevated occupied floor. Walk all remaining entrances and service yards in low light and weather. Check continuity at detached crater edges, paved gaps, foliage and the transition from terrain sampling to Recast. Verify co-op and general play with the owner-approved exploration rules before any change to the developer launcher.

## Reproduce

Use the repository's GeoWorld Python dependencies, imported Godot project and Linux Flatpak from the project root. The layout, street, navigation and aerial steps are only needed for a rebake. Keep the order when changing placement.

```bash
godot() { flatpak run org.godotengine.Godot --path . --audio-driver Dummy "$@"; }
python -m tools.architecture.puas.woodlands
godot --headless res://tools/architecture/puas/cove_bake.tscn
godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-bake
godot --headless res://tools/field_os/bake_charts.tscn -- woodlands
godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-report
python tools/architecture/verify.py --phase2-from 0cb14b49
godot --headless --script res://tests/check_compile.gd
godot --headless --fixed-fps 60 res://scenes/puas/woodlands_practice.tscn -- city-test city-barriers
godot --headless --fixed-fps 60 res://scenes/puas/woodlands_practice.tscn -- city-test city-mission city-reentry
godot --headless --fixed-fps 60 res://scenes/puas/woodlands_practice.tscn -- city-test city-rain city-conditions
godot --disable-vsync --resolution 1920x1080 res://scenes/puas/woodlands_practice.tscn -- city-test city-mission city-rain city-meter city-profile
godot --resolution 1920x1080 --disable-vsync res://tools/environment/regional.tscn -- "$PWD/.godot/annex/review" woodlands high range select district city-profile verge_west forest turnout general_store_approach general_store_inside core overview join north mill_ruin warehouse_ruin shops_ruin franklin east_row approach deane juniper counter service crossing
godot --resolution 1920x1080 --disable-vsync res://tools/environment/regional.tscn -- "$PWD/.godot/annex/fronts" woodlands high range district district-fronts preview
```

For the former layout add `district-baseline` to the regional harness. For the nine-shop test use `district-pilot` with the review cameras. The full navigation bake belongs to the complete installation.

# Badlands · West JCC basin

> Historical Owens Valley build. Start with [River Bend](../redrock/README.md) for current Operations, coordinates, build steps and checks.

**Playable development build · 19 December 2026** · [District plan](plan.html) · [Route and extraction matrix](expeditions.md) · [Migration and save behavior](migration.md) · [Building ledger](buildings.csv) · [Checks and limitations](#verification)

Choose **Operations → Badlands → Mercy Commons** for the civilian route. Look for the cottage northwest of the crossroads. Read the papers in the front room, collect the driver's suitcase contents and decide whether to follow the evacuation south to Camp Haven or leave through Wash Crossing. FIELD OS keeps copies of the records. The recovery desk needs physical cargo to come home.

[![The Ellis basin with 14 districts, road and track loops, insertion triangles, stops and radio diamonds](plan.png)](plan.html)

Open the [offline map](plan.html) in a browser. The initial view shows the 500 m grid. **Fit** shows the full survey. **Airfield** zooms to the apron. The survey overlay shows elevation before grading. The dashed lines identify views to review in Godot, with no guarantee of uninterrupted fire. The green line bounds the raid and yellow marks scenery. The dark point at each insertion is its return radio. Blue pools are standing water. The darker earth ribbons are intermittent washes.

## Revision and scope

The project owner requested this Badlands milestone on 19 December 2026. Codex implemented and tested the working tree based on `892d230fea1c8036487282ecd1ea0ca43b81f2ea`. [Build fingerprints](outputs.txt) identify the tested files. The project owner retains final acceptance. No release date or owner sign-off has been recorded. The existing `Raid.ZONE_STATES` entry remains active. The priority of other maps and shared gameplay defaults is unchanged.

The budget was a roughly 16 km² raid inside 144 km² of terrain, no loss of destinations or loot, no paid assets, and representative rendering cost at or below baseline. Dependencies are the GeoWorld DEM tooling, public terrain data, the existing zone, room, AI, materials and streaming interfaces and Godot 4.7.2. Scope includes the local survey, placement, navigation, art, radio stations, Operations image, FIELD OS chart and the Badlands entries for vehicles, aircraft and raid setup. The exit instructions and recovery hook in the shared raid script are specific to Badlands. [Migration decisions](migration.md) cover old names, retained identifiers, changed coordinates and the one-time recovery of a fielded Kestrel.

The installation stays **Ellis AFB** under Harlow. Hill informed construction and silhouette. The arrangement, unit history and incidents belong to this fictional setting. General Harlow's staff is still dispatching aircraft and keeping the main road open. The civilian road served an exchange, clinic and housing before the quarantine. The last buses went toward Haven, while a second movement took restricted equipment from the range to Site 09. The gap between the passenger list and the ward roll gives the player a reason to retrace the road. Scavengers can reach the remaining stores first.

## Survey and local work

[Comparative relief, slopes, elevation, D8 catchments and contours](windows.jpg) · [Source URLs, retrieval dates, checksums, bounds and control points](survey.json) · [Unmodified metric samples](../../../tools/maps/badlands/source/owens.npz) · [Elevation profiles](profiles.png) · [Cut and fill](cuts.png)

The [GeoWorld adapter](../../../tools/maps/badlands/survey.py) inspected five civilian [USGS 3DEP](https://www.usgs.gov/3d-elevation-program) tiles through GeoWorld and compared three 12 km square windows. Values below describe these windows. The grade statistics use the central 4 km square. Flat means under 3% grade.

| Window | Elevation range | Flat | Largest connected flat | 90th percentile grade | Decision |
|---|---:|---:|---:|---:|---|
| Alabama Hills / Owens Valley | 1,095–1,879 m | 67.91% | 8.744 km² | 8.50% | Use the flats for aviation and the western margin for cover and the skyline. |
| Rainbow Basin | 669–1,284 m | 14.07% | 1.539 km² | 28.05% | Strong drainage relief, too much cut and fill for a connected airfield and vehicle loop. |
| Anza-Borrego | 129–1,035 m | 60.44% | 9.271 km² | 4.95% | Viable runway, less local grade variation on the inner roads. |

The shortlist favored the two requested landform references and a flatter alternative. Eldorado Valley, Death Valley, Bisti Badlands, Rush Valley and Skull Valley remained desk candidates. No performance or grade measurements are claimed for them. The [Alabama Hills landscape reference](https://www.blm.gov/visit/alabama-hills) and [Owens Valley study](https://pubs.usgs.gov/of/1988/0715/report.pdf#page=16) informed the exposed foothill rock and alluvial fans. The [USGS datum guide](https://www.usgs.gov/faqs/what-projection-horizontal-datum-vertical-datum-and-resolution-a-usgs-digital-elevation-model) and [seamless DEM specification](https://pubs.usgs.gov/tm/11b9/tm11B9.pdf) document the source conventions. See [credits](../../../data/terrain/CREDITS.md#earlier-owens-valley-build).

* The input is seamless one-third arc-second NAD83 with NAVD88 heights in metres. GeoWorld reprojects to UTM 11N, EPSG:32611. X is easting minus 405,000. Z is 4,053,400 minus northing. Y is elevation minus 1,095. One unit equals one metre.
* The crop extends from −6,000 to +6,000 m on each horizontal axis. The raster uses a 4 m half-cell extension on each side to put both end vertices on their intended coordinates. There are 1,501 samples across 1,500 intervals at 8 m. All three windows have zero missing samples. The 8 m grid interpolates the source at native world scale. No extra elevation detail is inferred from its spacing.
* Five raw-to-grid height deltas range from 0 to 0.0264 m. [Godot collision probes](proof.txt) check the same points to 4 cm. All 2,493 boundary samples match in position, normal and material weights. All 79,385 tested background grid samples match source to 2 mm. The first 200 m beyond the line use 16 m spacing, then 48 m out to the survey edge. The same survey supplies both meshes.
* [Local earthworks](../../../tools/maps/badlands/works.py) grade the runway and apron, smooth roads, seat foundations, radios and stops, and cut four 4.8 m benches at Blackrock while keeping a ramp. The [terrain bake](../../../tools/maps/badlands/build.py) lowers undeveloped wash beds by up to 48 cm. The central [change map](cuts.png) shows cuts in cyan, fill in orange, saturating at 5 m. Across the full grid 113,987 of 2,253,001 samples change by more than 1 cm. Extremes are −19.68 and +13.89 m.
* The higher ground is west. Short runoff events leave the upper fans, cross gravel channels and dissipate on the flatter basin floor. Treatment retains two engineered lagoons. Wash Crossing is a dry western escape. The old lake, OSM street overlay and unrelated skyline shells have been retired from play. The two pools retain water physics. Wash graphics add no swimming, seasonal flood, snow or temperature system.

## Following the terrain

| Cordon view | What continues beyond the line | Route and limit |
|---|---|---|
| [West](terrain/west_edge.jpg) | Jointed outcrops, broken slopes and a mountain wall | Follow the foot of the fan to Wash Crossing. Keep clear of steep gullies. |
| [North](terrain/north_edge.jpg) | Freight and utility country gives way to open gravel flats | North Freight is beside the county circuit. The runway approach stays clear. |
| [East](terrain/east_edge.jpg) | A broad lower plain beyond the research and relay roads | Relay Spur on foot, Isolation Approach for a vehicle. The skyline stays low on this side. |
| [South](terrain/south_edge.jpg) | Spoil, power lines, the long haul track and open desert | South Haul between the yard and quarry. The approach fans stay open to aircraft. |

All sides share the quarantine markers, boundary warnings, signal loss and recovery behavior. The natural transition is scenery. It has no extra pathfinding, ground traversal or extended aircraft operating area. The flatter north and east depend most on the cordon signs. The [north](terrain/north.jpg) and [south](terrain/south.jpg) airborne views check the approaches visually. The recovery and aircraft tests use the same polygon.

## Districts and routes

| Circuit | Role, route choice and evidence |
|---|---|
| Ellis AFB and Last Chance | The command court leads to orders, medical stores and the barracks. Pass the west gate for fuel, take the north service road or cross toward maintenance and the apron. West JCC watches command. Runway 36/18 is 1,980 × 46 m. |
| Mercy Springs, Orchard Exchange and Camp Haven | The clinic and shops connect the cottage and the ward. Stay on the evacuation road for supplies or break west along the wash for a shorter exit. The two lists can be recovered separately. |
| Freight Depot, Water Treatment and Sunfield | Cold stores, treatment catwalks and inverter rows give distinct work areas on the northern utility circuit. Pick up the relay, then use North Freight or turn south to Filter Road. |
| Proving Grounds, Summit Relay, Quarantine Processing and Eidolon Site 09 | Follow range custody through screening to the intake or use the relay spur. Electronics, medical stores, the prototype, locked stock and the Redline approach give reasons to weigh the exposed road against the perimeter. |
| The Boneyard and Blackrock Quarry | Trace the repair order through aircraft salvage and crusher records, stopping at wrecks on the southern circuit. Leave at South Haul or take recovered supplies back toward the airfield. |

The [station table](expeditions.md) includes all eight world coordinates, vehicle conditions, alternate exits, staging and distances. Four originals follow the old insertion order and four new radios provide through routes. No station consumes a quest item. The [room and loot ledger](buildings.csv) connects each location to its table, locking rules, search and courier anchors and desk. [Records](../../../scripts/world/badlands/records.gd) and [dispatch](../../../scripts/world/badlands/dispatch.gd) remain authoritative for IDs. The existing drifter population, infected, two sentries and four Redline markers use their established rules. The [raid proof](proof.txt) reached all 243 authored scavenger regions with a maximum 0.38 m adjustment to the walkable surface and checked 42 local patrol legs. The native simulation reported 396 regions, 1,205 links and no issues. The first diagnostic used Godot's default short-path query from command for the entire map. It returned 159 partial paths. The full-distance check now calls the existing raid router, which budgets the full mesh, and requires each endpoint within 1 m. Local legs still use Godot's standard search. No patrol or encounter win rate is inferred from route connectivity.

## Visual review

[Construction references and licenses](references.md) · [Asset discovery and vegetation inspection](assets.md) · [Original art direction](../../ArtDirection/LAST_HAUL_ART_BIBLE.md) · [Woodlands views](../../Woodlands/README.md) · [Station 07 details](../../Woodlands/station07/README.md)

The [gate](terrain/gate.jpg) carries the canopy on steelwork above a clear inspection lane. Check the [joint and barrier](terrain/inspect.jpg) and [JCC cabinet side](terrain/canopy.jpg) against the Station 07 [verge](../../Woodlands/station07/after-verge.jpg) and [doorway](../../Woodlands/station07/after-door.jpg). The [repair bay](terrain/arch.jpg) adds a curved roof and end structure over the existing service clearances. The [apron](terrain/apron.jpg), [runway](terrain/runway.jpg), [power feeder](terrain/feeder.jpg) and [county sign](terrain/guide.jpg) show how to find the airfield. The [fan](terrain/fan.jpg) also supplies the unedited Operations photograph.

| Work | Placement and review status |
|---|---|
| Required, built locally | Fitted gate and B018 roof, Mercy kerb work, eight arrow boards, radio assemblies, 134 poles and sagging lines. Read labels by text and shape. Use the [equipment finish comparison](../../Loot/wear/goods-pair.jpg) to review edges and contact wear. |
| Adapted | Local scrub and scree, 1,396 solid rock placements and 57 scenic ones. The largest clusters mark the western margin. Checks exclude road navigation and runway clearance. Five base shapes repeat. |
| Reused | Existing project fittings, vehicle and aircraft assets, containers, worn PBR finishes, JCC marks, recordings, and field wind. The WAV import metadata makes the existing recording loadable. No external model or new runtime audio was added. |
| Optional or deferred | Additional ground equipment, drainage cross sections, individual household and shelter props, quarry hardware and the remainder of the candidate list. The rock scan trial remains outside the game. New catalog approval is still required before adopting external models. |

Open each sheet for approach **E** and entry **B** pairs at standing height. [000–011](walk-01.jpg) · [012–023](walk-02.jpg) · [024–035](walk-03.jpg) · [036–047](walk-04.jpg) · [048–059](walk-05.jpg) · [060–071](walk-06.jpg) · [072–083](walk-07.jpg) · [084–095](walk-08.jpg) · [096–107](walk-09.jpg) · [108–119](walk-10.jpg) · [120–123](walk-11.jpg) · [20 roadside stops](stops-01.jpg).

The 124 IDs retain 74 role labels, 18 styles, 42 distinct partition lists and 112 distinct fitting lists. These are furnished ground floors. No additional stairs, upper rooms or new climb mechanics were introduced. Supply bays, duplexes, trailers, cold stores, filter halls and holding rooms still share arrangements. The sheets are a review aid. Each building still needs individual owner review for recognition, wear and combat sightlines.

| View | Legacy | Current |
|---|---|---|
| Command | [Court](before/command.jpg) | [Court](after/command.jpg) |
| Airfield | [Approach](before/single.jpg) · [Bay](before/bay.jpg) | [Approach](after/single.jpg) · [Bay](after/bay.jpg) |
| Civilian | [Mercy](before/mercy.jpg) · [Living room](before/living.jpg) | [Mercy](after/mercy.jpg) · [Living room](after/living.jpg) |
| Services | [Sunfield](before/sunfield.jpg) · [Water](before/water.jpg) · [Crusher](before/crusher.jpg) | [Sunfield](after/sunfield.jpg) · [Water](after/water.jpg) · [Crusher](after/crusher.jpg) |
| Insertion with HUD | Earlier captures are archived in the [legacy report](../IMPLEMENTATION.md) | [Command](live/ellis_apron.jpg) · [Filter](live/ellis_fan.jpg) · [Isolation](live/ellis_ridge.jpg) · [Mercy](live/ellis_basin.jpg) |

Compare the gate in [daylight](terrain/gate.jpg), [dusk](evening/gate.jpg), [fog](fog/gate.jpg), [diffuse overcast](overcast/gate.jpg), [torch light](torch/gate.jpg), [post off](plain/gate.jpg) and [Low](low/gate.jpg). The same folders include the junction, hangar arch and fan. Overcast and torch are lighting controls in the review scene. The gate remains visible against the light sky. At night the flashlight picks up the junction board before its posts. The [radio sheet](radios/sheet.jpg) shows the nearer viewing distances and different weather.

## Measured changes

[Starting survey and initial captures](baseline.json) · [Paired views, memory and geometry](checks.json) · [Build and verification output](outputs.txt)

| Measure | Legacy revision | Owens build |
|---|---:|---:|
| Playable / backdrop km² | 30.670 / 87.678 | 16.073 / 127.927 |
| Districts / stops / searchable containers | 14 / 20 / 158 | 14 / 20 / 158 |
| Districts plus stops per km² | 1.11 | 2.12 |
| Searches per km² | 5.15 | 9.83 |
| Median distance to nearest other district, straight line | 958.5 m | 717.5 m |
| Roads / tracks | 24,741 / 10,224 m | 27,969 / 9,573 m |
| Peak sampled route grade | 11.07% | 10.09% |
| Main plan cover entries, excluding new verges | 145 | 155 |
| Playable / distant terrain triangles | 959,865 / 80,651 | 503,237 / 134,977 |
| Nav faces / vegetation stream cells | 35,148 / 147 | 35,435 / 79 |
| Terrain, navigation and cell streams | 31,660,668 bytes | 24,060,484 bytes |
| Raid setup to started | 25.725 s | 25.390 s |
| Mean draw calls / pass-inclusive primitives | 1,630 / 2,556,686 | 1,677 / 2,518,905 |
| Mean frame / mean view p95 / mean view p99 | 2.401 / 2.960 / 3.298 ms | 2.422 / 3.046 / 3.861 ms |
| Highest sampled interval | 9.28 ms | 14.93 ms |
| Peak Godot static / video memory counters | 849.5 / 2,641.4 MB | 756.3 / 2,629.6 MB |

The playable area falls 47.6% and the same destination count yields 90.8% greater density. Road length grows because it includes local branches and loops. The longest tested tour via Sunfield is 6,447 m, about 31.6 minutes walking before searches or fights. The [individual paths](expeditions.txt) include some long road detours, especially between the Boneyard and western wash. These estimates are useful for tuning and do not establish raid balance.

The comparison used Windows, Godot 4.7.2 stable ed1daf0bf, Vulkan Forward+, RTX 4090, High, 1280 × 720 native, 65° camera, clear morning, VSync off. Grain, scanlines and retro effects were disabled. The baseline ran in a separate checkout with the same review instrumentation and legacy camera positions. Each of the 13 corresponding views used 12 settling frames and 120 post-draw intervals. The counters describe a warmed stationary scene, including shadow passes. The comparison averages view means and view percentiles equally. [Camera positions and render logs](captures.txt) record the exact runs.

**The draw and frame budgets remain open.** Draws rose 2.9% and average frame time rose 0.021 ms, while primitives fell 1.5%. The worst view is the Mercy living room at 6,901 draws and 9.97 million primitives, up from 6,532 and 8.59 million. Denser nearby work, shadows and vegetation are visible from the same street. Distant scrub now uses lighter stem geometry. House fittings fade at 58 m while partitions and blinds retain their range. Further optimization needs a close look at the street's shadow and material passes on slower hardware. These samples cannot establish a statistically significant frame difference or bound hitches during play.

## Verification

| Test | Result and evidence |
|---|---|
| Offline rebuild | The supplied float grid produced all seven game outputs byte for byte in a separate project, including the relief resource. The timed bake took 21.856 s, of which 3.671 s was navigation. Original bake time and separate streaming memory were unavailable. |
| Terrain and geometry | [Verifier](../../../tools/maps/badlands/verify.py) checked the grid hash, terrain bounds, face winding, normals, seams, plants, navigation, room sources, entry lanes, outdoor solid footprints, runway, cover and radio clearance. Two rock clusters encroached on the hangar approach during development. A protected apron zone fixed the overlap before the final bake. |
| Compile and map tools | 611 scripts compiled. The map checks reported 35,435 nav faces, 30 combat spaces, zero new errors, warnings or waivers. Generic QA and the look checker see only the single authored scene and cannot count generated rooms or runtime decals. The asset catalog has 16 pre-existing review warnings and zero errors. |
| [Raid proof](proof.txt) | 1,400 checks passed both in the worktree and in the [separate project](fresh-proof.txt). Includes all 124 door routes, 138 internal stock and courier positions, 20 roadside searches, terrain, streaming, boundary recovery, command walk, powered SUV, lift and vehicle extraction. All 158 search triggers were ray-tested. The four-insertion sweep loaded 75 cells, evicted 60 and ended with 15 resident. |
| [Expeditions](expeditions.md) | 441 checks passed on an isolated profile, including 182 directed district paths and 144 station paths. Four raids recovered orders, a prototype, Site 09 data and Mercy records, then reloaded the save. An actual third-person hold at the Mercy suitcase now works at 2.23 m. Its own solid resolves to the container. An intervening solid still blocks access. |
| [Station inspection](radios.txt) and [availability](availability.txt) | 99 and 199 checks passed. The latter are also included in the focused suite. Existing return IDs, vehicle constraints, cancelled holds and the legacy helicopter migration were exercised. |
| Focused tests | 754 checks passed across Badlands encounters, profile, FIELD OS, raid and availability. The combined run emits existing navigation bake and edge warnings. The standalone Badlands proof and expeditions are clean. |
| [Wider regression](regression.txt) | The requested six suites ran 8,823 checks with 67 failures. The original checkout reproduced the same 67 failure lines in layouts and map scene, plus the same nil access at `test_layouts.gd:134`. These include 14 Everglades layout findings, 36 wilderness overlaps, 16 static sand surfaces and a Perimeter spawn count. No unrelated map was edited to suppress them. |
| Fresh import | The clean copy imported and ran the raid without an external GIS cache. Godot's initial editor scan reported ten unrelated resources with first-line parse errors. The next import was clean. [File list and comparison with the base revision](regression.txt). A fully clean first project import is outstanding. |

### Review scorecard

These scores are a development assessment. The project owner holds the remaining review. A score of 1 calls for the follow-up below.

| Grounded realism | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale | Cohesion | Navigation | Combat readability | Loot progression | Performance |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1 | 1 | 1 | 2 | 2 | 1 | 2 | 1 | 1 | 1 |

* **Art review, project owner.** Walk the repeated housing, stores, holding areas and open eastern transitions. Compare service gear, wear, skyline, signage and environment against the [quality checklist](../../AssetProduction/QUALITY_CHECKLIST.md). Review the remaining roof and side studies, repeated props, on-foot fades and live decal counts before accepting each building. A commercial rights review is still open.
* **Raid review, project owner.** Complete uninterrupted short, medium and long deployments from all four starts. The tests move between navigation endpoints, call some interactions directly and advance the extraction timer. Validate threatened approaches, real combat distances, infected and scavenger pursuit through doors, slope and water changes, co-op guests, every container, remaining cargo, death and the return-to-hub screen. Test actual takeoff, landing and full fly-out. Old FIELD OS annotations preserve their original coordinates and may miss their former destinations.
* **Technical review, project owner.** Recheck warmed and cold runs on lower-spec hardware during movement, especially Mercy, the gate and Camp Haven. Capture full-raid frame distributions, memory residency and popping. Check radio audibility, exterior wind, interior acoustics, mix headroom and accessibility with real audio output in every playable condition. Resolve the independent project import and suite failures before treating the whole project as release-clean.

## Reproduction

The game loads the baked files directly. Use the [GeoWorld Python environment](../../../tools/geo/README.md) to regenerate the map. The tested environment uses Python 3.13.14 and Shapely 2.2.0. From the repository root on Windows, use Godot 4.7.2 on PATH. Keep test data separate from the player profile.

```powershell
$py = 'tools/geo/.venv/Scripts/python.exe'
$qa = (New-Item -ItemType Directory -Force "$env:TEMP/last-haul-basin-review").FullName
$env:APPDATA = $qa
# Optional source refresh. Uses the archived source hashes and downloads missing tiles.
# & $py -B tools/maps/badlands/survey.py --acquire
& $py -B tools/maps/badlands/build.py
godot --headless --path . --import
godot --headless --path . --script res://tools/maps/badlands/chart.gd
& $py -B tools/maps/badlands/atlas.py
& $py -B tools/maps/badlands/verify.py
godot --headless --path . --script res://tests/check_compile.gd
godot --headless --path . res://tools/maps/badlands/prove.tscn
godot --headless --path . res://tools/maps/badlands/expeditions.tscn
godot --headless --path . res://.claude/skills/last-haul-maps/scripts/map_qa.tscn -- --zone badlands --out "$qa/map"
& $py -B .claude/skills/last-haul-maps/scripts/check_look.py scenes/maps/badlands
& $py -B tools/assets/check_catalog.py
$env:LH_SUITES = 'badlands_encounters,profile,field_os,raid,map_availability'
godot --headless --path . res://tests/test_runner.tscn
$env:LH_SUITES = 'badlands_encounters,profile,field_os,map_scene,layouts,raid'
godot --headless --path . res://tests/test_runner.tscn
```

The [review scene](../../../tools/maps/badlands/review.tscn) runs interactively without arguments. Ctrl+1 through Ctrl+4 move to the insertions. The following batch commands require a graphics device. Use the [station commands](expeditions.md#reproduce-from-the-project-root) for the radio sheet.

```powershell
$review = 'res://tools/maps/badlands/review.tscn'
godot --path . --log-file "$qa/after.log" $review -- "$qa/after" profile command mercy site09 single sentinel bay living relay crusher water bones sunfield haven
godot --path . $review -- "$qa/terrain"
godot --path . $review -- "$qa/live" live
godot --path . $review -- "$qa/walk" walk
& $py -B tools/maps/badlands/report.py --walk "$qa/walk"
foreach ($mode in 'evening','fog','overcast','torch','plain') {
    godot --path . $review -- "$qa/$mode" $mode gate arch junction fan
}
godot --path . $review -- "$qa/low" low
& $py -B tools/maps/badlands/verify.py --render "$qa/after.log" --report "$qa/checks.json"
```

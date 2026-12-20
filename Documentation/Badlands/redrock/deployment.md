# River Bend in Operations

Use the mandatory [architecture and environmental loot standard](../../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md). The [current River Bend review](../../Architecture/README.md) supersedes earlier building and search counts below.

[Current streets](index.html#towns) · [Expansion checks](towns.md) · [First deployment](index.html#deployment) · [Landscape and sources](README.md) · [District plan](districts.md) · [Room inspections](index.html#house) · [Roadside stops](index.html#laybys)

[![Sunset over the divided crest on Canyon Highway](deployment/curve_sunset.jpg)](index.html#deployment)

Choose **Operations → Badlands**. The [scene](../../../scenes/maps/badlands/badlands.tscn) loads the [River Bend raid](../../../scripts/world/badlands/river_raid.gd). The historic Nevada and Owens files are retained for comparison and older tooling. The deployed map reads [the new survey](../../../data/terrain/river_bend.json), five compressed geometry chunks, one navigation file and the River Bend relief chart. No GeoWorld cache or external downloads are required to play.

## Where to start

| Insertion | A first trip |
|---|---|
| [Ellis Command Court](towns/ellis_apron.jpg) | Go west through the gate, then north to the court. Read Harlow’s orders at HQ. Follow the service road towards the control tower and Repair 18. |
| [Filter Road](towns/ellis_fan.jpg) | Find Lift 2 at Water Treatment. Head east to Freight 04 for the bridge or go north from the depot to the North Freight radio. |
| [Isolation Approach](towns/ellis_ridge.jpg) | Take the east bank to Site 09 and inspect the custody record. The climb branches off towards Summit Relay. |
| [Mercy Commons](towns/ellis_basin.jpg) | Head north to the crossroads. The driver lived in the western house, 417. Read the desk behind the sofa, take the suitcase papers beside the bed and look for the matching ward list at Camp Haven. The house with the slatted porch is the canvas repair shop at 322. |

Each arrival has its own return station. Wash Crossing, North Freight, Relay Spur and South Haul are the other exits. The four local returns and South Haul take cars. The irregular 15.973 km² quarantine polygon supplies the FIELD OS signal limit and warnings for ground and air. The 12 km landscape continues beyond it. Crossing the line restores the last valid position without a physical perimeter wall.

## What changed on the ground

The [old approach](before/feeder.jpg) relied on distant relief. The [new highway](deployment/highway_day.jpg) follows a shelf between the cliff and the water. The [view from the top](deployment/rim_sunset.jpg) shows the relation between both banks. In the [first lookout test](before/earlier_rim.jpg) the camera looked straight into stone. Road clearance changed the cap positions. The final camera stands on the upper surface at X 220, Z −629. The construction viewer and deployment use that same measured point.

* **Ellis** has a working apron, [flight services](deployment/circuit_day.jpg), maintenance, the motor pool, quarters, logistics and Harlow’s command court. The [first night approach](before/earlier_circuit.jpg) lost the pools of light before the aircraft reached the runway. The [revised circuit](deployment/circuit_night.jpg) keeps the flight line lit at distance. The lens shader also accounts for lights smaller than one pixel. The surrounding reserve remains open for aircraft.
* **Mercy** now has a [commercial street and residential loops](towns.md). Its first two homes have separate plans, a shared gravel drive, a fenced kitchen garden and a workshop where customers can avoid the private rooms. Compare the [isolated first cottage](setting/mercy_day.jpg) to the [pair in the raid](deployment/settlement_day.jpg). The turn has a [county direction board](deployment/guide_day.jpg). Nine boards use the bearings of the local roads. The lighting falls away from the occupied base towards the abandoned homes.
* **Roadside encounters** now have measured spaces for the original 20 search points. Compare the [first aid stop](before/stop_R01.jpg) with the [ambulance bay](laybys/R01_day.jpg), and the [first radio](before/stop_R04.jpg) with [the van and workbench](laybys/R04_day.jpg). The [layby plan](../../../tools/maps/badlands/laybys.py) checks 95 shapes including the gear and the search objects. Each group has its own offsets. The haul wreck uses the angled 8.1 m truck footprint. It was initially routed around as a hand-held box.
* **Weather** uses the raid clock. Daylight shifts to warm low-angle light, pink clouds and cool shadow. The fog condition adds a western cloud front. Four local wind trails over the loose ground thicken in that weather. Compare [Blackrock before adjusting density](before/earlier_crusher.jpg), [inside the dust](deployment/crusher_storm.jpg) and [from the access road](deployment/yard_storm.jpg). HELIX growth is confined to the damaged laboratory. The [weathering pass](weather.txt) binds the exterior bases of nine buildings separately from glass, interiors and doorways.
* **Loot and evidence** use the existing [dispatch ledger](../../../scripts/world/badlands/dispatch.gd) and [district tables](../../../scripts/world/badlands/records.gd). The deployed map has 1,078 searches. Furniture shares each district or occupation roll. Dispatch cargo keeps its own inventory. See the [property ledger](../../Architecture/coverage.csv). The eight desks carry 16 papers and eight recordings. FIELD OS copies survive independently of a courier’s physical return. The room plan identifies each interactive fitting and its approach position. Check the three variable-stock salvage objectives at the inverter, crusher and stripping bay.
* **Saved games** keep the four insertion keys, evidence IDs and recovery history. Six ground-vehicle sites and the Kestrel pad use surveyed heights. On first applicable deployment the [migration](../../../scripts/world/badlands/manifest.gd) moves outstanding Badlands helicopter recoveries to the western side of the pad. Its flag is independent of the earlier Owens migration. The aircraft keeps its ownership, expiry and cargo. Other zones are untouched.

## What the tests cover

These counts and costs describe the earlier build. See [towns and roads](towns.md) for the current geometry, performance, navigation tests and isolated trips.

| Check | Result |
|---|---|
| [Natural terrain](land_checks.txt) and [constructed map](combined.txt) | 5,706 trial road probes, 58,692 network probes and 1,975 runway probes. All five scan types acquired collision. The river uses 40,864 surface triangles. Both bridges were dry at all 757 sampled deck positions. |
| [Measured circulation](combined.txt) | 29,575 interior capsule placements, 2,807 additional tower and cab checks and 18,235 exterior approach samples. No blocked samples or missing floor. These are sampled routes with clear doors. |
| [Live starts](player.txt) and [room and stop inspection](laybys.txt) | All four player arrivals stood on the surface. The camera walk samples each main building and every roadside group. |
| [Navigation and interaction](probe.txt) | All 32 insertion-to-radio pairs, eight reading positions and 51 search targets reached their snapped goals. Desk sightlines and standing volumes were clear. A coffee table blocked Mercy’s first reader position. The desk moved behind the sofa. |
| [Movement and patrols](prove.txt) | 367 checks with no failures. 26,245 navigation triangles, 168 configured regions and 42 patrol legs. Checks include all loot triggers, Drifters, swimming beside Freight Bridge, the command entrance, driving, powered helicopter lift, FIELD OS lockout, out-of-bounds recovery and vehicle extraction. |
| [Four expeditions](expeditions.txt) | 441 checks with no failures on one isolated save. Search, physical returns, radio hold, extraction and reload on all four routes. Includes the third-person suitcase interaction, district distances and the four outer exits. Long trips use navigation paths with player repositioning at the interaction points. Travel times are estimates. |
| [Focused suites](live_suite.txt) | 1,892 checks with no assertion failures across Badlands encounters, deployment, FIELD OS, evidence, fieldwork, compilation, time, water and profile migration. Includes legacy fieldwork coverage. |
| [Vehicles and aircraft](motion.txt), [world vehicles](vworld.txt) and [world aircraft](aworld.txt) | 348, 5,222 and 78 checks respectively with no assertion failures. Tests ran separately after a combined run failed to produce its final count. |

## First deployment cost and open checks

The [32 daylight profiles](raid_day.txt) preceded the final roadside dressing. The [room and stop captures](laybys.txt) include the revised props and shorter timing samples. The daylight profiles used Godot 4.7.2 Forward+, 1280 × 720, High, VSync off, post effects off and a GeForce RTX 4090. They include the deployed world and the high-detail finish pass. The stationary camera disables population and HUD. The median across 120-frame means was 2.63 ms. Individual means ranged from 2.03 to 4.67 ms. The highest per-view 95th percentile was 4.87 ms. The renderer reported 411 to 2,649 draw calls, 12.7 to 40.3 million submitted primitives including shadow passes, and up to 1.75 GB video memory. Mercy was the most expensive view. The [player run](player.txt) took about 15.2 seconds to start. [Sunset](raid_sunset.txt), [night](raid_night.txt) and [dust front](raid_storm.txt) use shorter capture runs. These timings cannot predict laptop frame rates or sustained combat performance.

The five compressed world chunks total about 172 MB. Profile startup, cull the ground in smaller shadow tiles and inspect distant ledge detail before reducing any nearby geometry. Vegetation thins visibly from altitude. Creek edges and sheltered sandstone cavities still show less fine variation than the photos. The playable core retains large open areas around the runway. Check long-range silhouette transitions from a moving aircraft.

Godot reported navigation voxel rounding in the water suite, edge synchronization warnings during the world vehicle suite, and 29 leaked objects with five resources still in use at exit in the focused run. A narrower run of the Badlands map availability and fieldwork tests passed 507 checks and reported 23 leaked objects at exit. The pre-deployment run also reported 23 leaks. The independent River Bend movement and route checks do not establish the cause of the suite warnings. Manual coverage remains open for co-op with widely separated players, door-to-door pursuit and tower AI, long loaded drives and braking over crests, a complete piloted fly-out, hardware below the review GPU, a packaged export and sustained loot economy. The steep optional mesa patrol in the planning drawing is outside the AI road graph.

## Rebuild and verify

Use the [GeoWorld setup](../../../tools/geo/README.md) and a checkout with imported Godot assets. Run from the project root with the installed Godot console binary in place of `godot`. The [source manifest](polyhaven.json) and [acquisition notes](README.md#stone-and-sediment) identify all nine adapted inputs. The first command validates the pinned elevation grid and installed files. Adding `--stage` followed by an outside directory lets it verify or retrieve all 46 publisher files.

```powershell
py -B tools/maps/badlands/stone_sources.py
$geo = '.\tools\geo\.venv\Scripts\python.exe'
& $geo -B tools/maps/badlands/visit.py --godot godot --rebuild --check
& $geo -B tools/maps/badlands/deployment.py --regions
& $geo -B tools/maps/badlands/road_check.py
godot --headless --path . --fixed-fps 60 res://tools/maps/badlands/drive_check.tscn
godot --headless --path . --script res://tools/maps/badlands/chart.gd -- river_bend
godot --headless --path . res://tools/maps/badlands/weather.tscn -- --publish
godot --headless --path . res://tools/maps/badlands/weather.tscn -- --verify
godot --headless --path . res://tools/maps/badlands/river_probe.tscn
godot --headless --path . res://tools/maps/badlands/prove.tscn
godot --headless --path . res://tools/maps/badlands/expeditions.tscn
godot --path . res://tools/maps/badlands/review.tscn -- user://river plain peds profile mainstreet basecamp dunecrest switchback bankend
```

The deployment command writes the terrain, navigation and scavenger region resources. Its `--reuse` switch reuses the five chunks only when the underlying network geometry has stayed identical. If the parking pads move, synchronize the six coordinates in `data/vehicles.json` and the found Kestrel in `data/aircraft.json` with the printed survey. The historical Owens build and region commands have different coordinates. For interactive review run the [construction viewer](README.md#reproduce-the-review) or open `tools/maps/badlands/review.tscn` in Godot and press F6 to start a raid with an isolated profile.

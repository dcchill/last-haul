# Woodlands · Main Street and the valley roads

The new streets follow the supplied square town plan. Historic Main Street occupies the two red rows on the east side. Follow Road 34 south past the General Store, turn west behind the Mountain Hotel and head north on East Main to reach Juniper Lunch and Deane Market. Cary connects both shopping streets to the hillside lanes.

[Open the surveyed plan](plan.svg) · [Godot overhead](overhead.jpg) · [Full regional chart](region.jpg) · [Before and after from the same cameras](changes.jpg)

![Local roads, protected downtown, surveyed lots, entrances and greyboxes](plan.svg)

## Layout and inventory

The [first migration](../README.md) rotated one contiguous donor street deck. The [old plan](../proposal.svg) shows the straight edges, internal service pavement and few direct connections to Road 34. The new layout fits 27 local streets and 11 unpaved links around the building footprints and their entrances. It keeps the Deane shop row together and fans the others out along seven frontages. The matching overheads in [the comparison](changes.jpg) show both layouts at the same scale. The region view locates the settlement on the western side of the playable survey, around the existing trading street.

The layout uses about 0.48 m per pixel east to west and 0.49 m north to south. The creek, road bends and crossings follow Woodlands survey coordinates. The change in small residential development is measured by detached sites in the illustration. Of **167 traced house sites, 111 remain**, a 33.5% reduction. The north retains 23 of 32, the west 28 of 40, the southwest 37 of 53 and the east 23 of 42. The east makes more room for the existing buildings and creek.

| Inventory | Count | Treatment |
| --- | ---: | --- |
| Historic core | 10 | General Store, Post Office, Cove Diner, Hardware, Mountain Hotel, Sheriff, Barber, Pharmacy, Valley Bank and Chapel stay on their original sites along Road 34. |
| [Eastern register](../../east/coverage.csv) | 49 | Reuse 31 retained placements and the 18 already relocated western designs under their live IDs. |
| [Original register](../../../../../data/puas/richmond/stage.json) without an eastern lot | 2 | Basin Dry Stores and Moss Dairy take the Cary frontage nearest historic Main. Both use their original assemblies. The occupied commercial greybox was omitted. |
| [Woodlands register](../manifest.csv) | 51 | Nine full, 19 partial, nine conditional and 14 sealed. All 51 original design IDs occur once. The earlier 200-building target leaves 149 planned designs outside this build. |
| Blast sites | 3 | Mill, Warehouse and Shops move separately with their rubble and crater grades. |
| Greyboxes | 157 | 111 gabled homes and 46 flat commercial volumes occupy the remaining study sites. All are solid and unregistered, with no interior, unlock, search, discovery or production credit. |

The [ledger](../manifest.csv) records the live plan and model, canonical source ID, earlier Woodlands pose where applicable, destination pose, site polygon, frontage, approach, aprons, access and component groups. Blank prior poses identify the two recovered designs. The [source check](../../../../../tools/architecture/puas/check.py) compares the assembly hashes and reconciles both registers against [Godot's census](../runtime.json). The source meshes, material libraries, room plans, original surveys, condition installers and historic buildings remain shared. All lot transforms use unit scale.

| Street group | Work |
| --- | --- |
| Road 34 and the southern approach | Preserve regional grades, bridges, water and the historic frontage. Connect Market, Cary, the Hotel return and the creek lanes at their edges. |
| East Main | Keep the nine contiguous shop lots in their original order. Face 17 further buildings toward the shopping street. Crossings connect the two sides at Market and Cary. |
| Market, Cary and Hotel | Nine, nine and two buildings respectively. Short service routes reach the yards without running the old grid behind every storefront. |
| Franklin, Exchange and Shop lane | Three residential frontages, the printing works and a workshop. The west bends and creek lanes step down to detached lots and woodland. |
| Richmond road network | Remove the cropped donor deck from this deployment. Reuse eight signals, 15 covers and 52 inlets on the new streets. |
| [Interchange exclusion](../../../../../data/puas/richmond/streets.json) | Highway spans 3–8, including ramp 8, and piers 41–83 remain at source. The six way IDs are checked during the survey. Rail spans 0–2 also stay behind. Woodlands uses local ground and the three named damage roots. No highway decks, ramps, barriers or interchange terrain were installed. |

The [street bake](../../../../../tools/architecture/puas/cove_streets.py) partitions one surface across 32 tiles. Pavement, crossings, walks and yards share edges and collision. It uses 10,390 four-metre terrain samples plus 323 at the damage sites. Local street cut and fill range from −3.12 to +1.34 m. Tree reservations follow individual road strips and footprints. The original wilderness, insertions, outposts, other maps and regional road sources remain in place. See [survey provenance](../../Survey.md) for the supplied USGS elevations and OpenStreetMap attribution.

## Godot inspection

![Deane Market and the East Main crossing](deane.jpg)

- [Matched views](changes.jpg) pair the previous layout on the left with the current one on the right. Rows show the town, historic street, General Store approach and sales floor, north turnout and distant forest.
- [Street route](route.jpg) follows historic Main, the Cary junction, Hotel, East Main, the shops, Deane, Market and the west bend. The last pair shows the ridge and the creek approach.
- [Juniper and service access](juniper.jpg) shows the entrance, sales room, upper floor, rear, delivery yard and the printing works. [Cary](cary.jpg) pairs the recovered dairy ramp and market stairs with their sales floors. [Three blast sites](blast.jpg) shows Mill, Warehouse and Shops.
- [Frontages 1–10](fronts-1.jpg), [11–20](fronts-2.jpg), [21–30](fronts-3.jpg), [31–40](fronts-4.jpg), [41–50](fronts-5.jpg) and [51](fronts-6.jpg) follow ledger order, left to right. The first survey used each wall centre. [Additional entrance views](thresholds.jpg) clear vehicles and trees at 1795, Wick and Copper Pot, show the offset doors at Davis, Freshet and Finch and revisit both sides of 1809.
- [Changing light](light.jpg) compares evening, night and overcast at historic Main, Deane, Juniper outside and inside, the crossing, dispatch and the ridge. These samples retain the regional lighting. The [nine-building pilot](pilot.jpg) shows the same street before the other buildings arrived.
- References include the owner's layout, the local Shockoe Slip street and market references, [Checkpoint B](../../../../Environment/Photoreal/Woodlands/Pass/README.md), [the four General Store views](../../../Benchmark/) and [Station 07](../../../../Woodlands/station07/README.md). The [earlier room reviews](../../east/condition/README.md) cover inherited detail. Greyboxes remain deliberately unfinished.

## Play and validation

The [test record](checks.json) includes the nine-building pilot, continuous walk, threshold tests, barrier coverage and two practice admissions. The pilot tested 48 rooms, 21 searches and one lock before the complete installation. The full district has 209 reachable rooms, 100 storage locations, 225 thermal volumes, 48 door links, nine readers and 53 north-up floor plans.

- A support probe found a 275 mm drop just beyond the rear dispatch apron at 1809. Extending the level landing before blending to the hillside reduced that reading to 71 mm. All 41 apron probes now measure within 86 mm at 320 mm beyond the toe. Two verge tests also caught gaps in the tree reservation at the Cary and School bend joins. The reservations now reach the regional centreline.
- A route from historic Main reached all 37 accessible pavement starts within 307 mm. In separate player-controller tests the player walked in and back out at each of the 37 entrances. These probes operate readers directly. The Deane exercise tests actual mission progression. The barrier audit cast 24,840 rays at 1,380 openings with zero failures.
- The continuous walk covered 1,154.89 m over 20,558 physics ticks without leaving the ground. It started north of town, followed Road 34 through the protected core, turned behind the hotel, crossed East Main and followed Market and the west bend back to open ground. No repositioning occurs between waypoints.
- Exploration retains four insertions, empty loot and encounter populations and no extraction. [Disposable practice](../../../../../scenes/puas/woodlands_practice.tscn) uses the same terrain with storage, a stalker, the Coil assignment and radio extraction. The two admissions passed 700 and 744 checks, including a profile reload and both extractions. The separate rain and shelter test passed 386 checks.
- Over two district departures the 35 navigation regions and 46 stations dropped to zero. Both returns restored all 48 door states, 46 stations and the 35 regions with 16,164 polygons. No campaign migration or removal of the Richmond developer launcher was performed. The normal map picker already excludes standalone Richmond.
- Architecture, day cycle, roads and Woodlands features passed 5,677 assertions. Map availability, profile migration and FIELD OS ran 1,562 checks. The four previously recorded failures concern loose part wear, the attachment studio and two embedded Modify popup actions. Tests used fresh application data after a profile lock affected the first run. The Linux build lacks the latency upscaling extension and logs the existing temporary `worn` material warning. Some test exits reported resources still in use.

## Performance

Godot 4.7.2 Flathub, Vulkan Forward+, RTX 4090, High at native 1920×1080, 80° field of view and VSync off. The [previous](before.json) and [new](after.json) runs use the same clear, unpopulated Woodlands conditions, seed 2979167135 and hour 10.25. Each pose settles for 65 frames plus 32 lighting frames and measures 100 frames. The first six rows use fixed cameras. The remainder follow the corresponding moved building or street.

| View | Previous mean / p95 ms | Current mean / p95 ms | Current p99 ms | Draw calls |
| --- | ---: | ---: | ---: | ---: |
| Forest | 5.81 / 7.88 | 6.86 / 9.30 | 11.05 | 1,033 → 1,335 |
| Turnout | 8.69 / 16.03 | 5.39 / 7.84 | 9.14 | 4,215 → 3,746 |
| Historic Main | 7.86 / 15.67 | 7.24 / 8.62 | 10.54 | 6,356 → 6,523 |
| General Store exterior | 10.86 / 21.24 | 7.78 / 15.56 | 20.08 | 8,089 → 7,182 |
| General Store interior | 8.59 / 14.97 | 6.98 / 8.42 | 11.94 | 7,673 → 6,304 |
| Overhead | 12.15 / 17.74 | 5.60 / 7.74 | 8.24 | 2,692 → 2,860 |
| Deane | 11.86 / 17.42 | 11.90 / 14.04 | 15.63 | 16,247 → 14,993 |
| Juniper exterior | 10.32 / 17.80 | 8.78 / 10.62 | 12.11 | 12,347 → 11,836 |
| Juniper interior | 11.00 / 22.31 | 10.72 / 14.16 | 21.52 | 12,950 → 14,698 |
| Crossing | 10.43 / 14.96 | 10.56 / 12.23 | 13.34 | 12,609 → 13,379 |
| Service yard | 14.56 / 25.97 | 11.10 / 12.64 | 13.21 | 16,398 → 14,794 |

All 28 settled views came in under 16.67 ms at p95. The rear frontage reached 17,355 calls and 21.68 million submitted primitives. The forest was slower and startup increased from 10.84 to 12.97 s. A headless entrance check overlapped startup. These short runs give indicative timings. The district was unloaded at the forest camera. In town up to 14 of 37 interior cells were resident. Abrupt camera changes recorded up to 137.91 ms of cell work in one frame, outside the settled samples.

### Moving mission

The [rain test](rain.json) uses the i7-14700K, RTX 4090, Godot debug build, dummy audio driver, one stalker, working HUD and 100 storage locations. The [previous run](../rain.json) averaged 10.82 ms with p95 of 21.20 ms, p99 of 29.42 ms and 62 intervals above 33.33 ms. The first current run averaged 9.77 ms over 15,774 frames. It reached 14.10 ms at p95 and 17.43 ms at p99. Four intervals exceeded 33.33 ms. The longest was 119.76 ms near admission, with no cell installation or path work recorded in that interval. Peak heap and video memory were 1,547 and 2,366 MiB. The slowest of 253 paths took 4.32 ms.

The first timed test failed the departure assertion. During the signal the stalker closed to 0.70 m. The stationary controller ended 1.54 m from the centre of the 1.48 m radio circle. The [extraction logic](../../../../../scripts/world/extraction_point.gd) cancelled the call and made the radio available again. The fixed-rate [two-visit test](../../../../../scripts/world/puas/city_reentry.gd) uses movement input to hold the circle. The live timing test keeps the player stationary. Enemy, countdown and radius settings are unchanged.

The repeat used the same command and a fresh disposable profile. It passed 699 checks over 261.26 m and extracted with both plans. The stalker tracked the player for 509 signal ticks. Across 15,700 frames the mean was 9.81 ms, p95 was 14.08 ms and p99 was 17.01 ms. Three frames exceeded 33.33 ms and the longest took 102.56 ms. Readiness took 19.66 s, including 6.85 s waiting for the district and navigation. Both outcomes are included in the rain log.

### Release checks still open

The greyboxes are for layout review only. The street and entry tests do not cover every room, door swing, roof, verge or rear delivery route in every lighting condition. Some abrupt cambers remain at sloping yards and gutters. Reinspect these and exposed party walls before adding finished buildings. The settled samples omit the highest streaming costs. Sustained driving through the activation boundary, lower-end hardware, multiplayer, longer sessions, audible playback and general campaign persistence remain unverified. Keep the donor available for regression tests.

## Reproduction

From the imported project, use Python with NumPy, SciPy and Shapely 2.1 or later and the Godot 4.7.2 executable. Godot compiled 825 scripts. The architecture verifier checked 844 coverage records and 339 indexed screenshots. The local checkout lacks 3,351 Phase 2 files, including `phase2/before/perimeter.json`. The verifier temporarily read those from `0cb14b49`. A second generation reproduced identical checksums for the placement register, street packet, manifest and plan. The first command also supports `--plan` for a layout review without rebuilding resources. The navigation bake follows the street bake. Run the [practice commands](../README.md#reproduce) against disposable application data.

```bash
python -m tools.architecture.puas.woodlands
godot --headless res://tools/architecture/puas/cove_bake.tscn
godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-bake district-pilot
godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-bake
godot --headless res://tools/field_os/bake_charts.tscn -- woodlands
godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-report
godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-entries
godot --headless --fixed-fps 60 res://tools/architecture/puas/cove_check.tscn -- district-walk
godot --resolution 1920x1080 --disable-vsync res://tools/environment/regional.tscn -- /tmp/cove-originals woodlands high range district town district-fronts preview
python tools/architecture/verify.py --phase2-from 0cb14b49
```

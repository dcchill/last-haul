# Badlands interior survey

Open the [offline comparison viewer](index.html) in a browser. Select a room and move the slider. The [room ledger](rooms.csv) lists each area and the main furniture whose centre lies inside its plan boundary.

## What changed

Operations loads River Bend. The deployment contains **235 street buildings** with 609 areas and **12 individual sites** with 85 areas. These include both open dispatch areas, which the game excludes from the 692 thermal rooms. The upper flight cab has its own plan and eight fittings.

The [street drawings](../../../../tools/maps/badlands/towns.py) use [room-specific furniture groups](../../../../tools/maps/badlands/fitout.py) across 49 uses. Main street placements grew from 3,343 to 5,934. The 427 individually authored ground fittings retain their layout. Eleven sites gained adjusted window spans or sills and corrected wall pieces where tall fittings reached the glass. The open aircraft shade retains its tow path. Building anchors, heights, headings, stock identifiers, containers and interaction points match the input deployment.

* Homes group the bed, bedside light and personal storage against a return. The sitting group turns toward a shared table. The kitchenette keeps food storage, preparation and cooking within reach. A tiled wash and laundry room gets plumbing, a mirror, towel bar, bath mat, paper roll and a drawn-back privacy curtain.
* Duty rooms separate operators and visitors. A roster belongs to the shift, paperwork to the desk and a kit bag or footlocker to a bunk. Records banks, radio equipment, lab hoods, ward screens and examination lamps distinguish the departments. A gym serves as temporary shelter.
* Shops separate tills from deliveries. Washer rows face a folding area, café tables share a service counter, and working bays leave room for towing and handling. Equipment follows the job, from a press and trolley to rescue oxygen and a gurney.
* The [Godot detailing pass](../../../../scripts/world/badlands/street_interiors.gd) combines local PBR kit parts with built-in fixtures. It varies cloth, light, seating, packed luggage, meals, tools and deployed equipment deterministically. A cross hall or vehicle lane stays open by design. Similar shells and institutional layouts remain visible across the survey. A change of belongings alone can distinguish two otherwise standardized plans.

## Inspection

Initial captures showed a notice board over glass, high kitchen cabinets at a low window and café trim crossing a pane. The revision moves the mounts onto solid wall and terminates trim at the openings. A second pass replaced large bunk crates with latched trunks and added wet-room privacy and task lights. Checking the whole doorway revealed a tight refrigerator approach and five sofa placements, leading to a final adjustment of the arch and seats.

| Room | Before | After | Closer view |
|---|---|---|---|
| Ranch washroom | [Entry](before-bath_162.jpg) | [Entry](after-bath_162.jpg) | [Vanity](vanity_162.jpg) |
| Kitchen | [Entry](before-kitchen_162.jpg) | [Entry](after-kitchen_162.jpg) | [Appliances](galley_162.jpg) |
| Bedroom | [Entry](before-sleep_162.jpg) | [Entry](after-sleep_162.jpg) | [Bedside](bedside_162.jpg) |
| Living space | [Ranch](before-lounge_162.jpg) | [Ranch](after-lounge_162.jpg) | [Narrow bungalow](inside_177.jpg) |
| Dormitory | [Aisle](before-suite_117.jpg) | [Aisle](after-suite_117.jpg) | [Kit placement](angle_117.jpg) |
| Records | [Entry](before-suite_108.jpg) | [Entry](after-suite_108.jpg) | [Operator side](angle_108.jpg) |
| Café | [Entry](before-inside_150.jpg) | [Entry](after-inside_150.jpg) | [Counter](after-counter_150.jpg) |

The seven contact sheets show all 694 ground areas at 1.62 m on surveyed routes. Read the suffix as the zero-based area index within that building. The approach can hide side walls or equipment, particularly the machinery at hangar_01. Use the additional workshop angle below. The sheets provide a visual sweep. Detailed multi-angle review sampled representative rooms.

[Sheet 1](survey-1.jpg) · [Sheet 2](survey-2.jpg) · [Sheet 3](survey-3.jpg) · [Sheet 4](survey-4.jpg) · [Sheet 5](survey-5.jpg) · [Sheet 6](survey-6.jpg) · [Sheet 7](survey-7.jpg)

Individual sites include [command](command_watch.jpg), [quarters](quarters_watch.jpg), [flight cab](flight_cab.jpg), [repair shop](hangar_shop.jpg), [custody](custody_identity.jpg), [exchange](exchange_aisle.jpg), [Haven](haven_ward.jpg), [water treatment](intake_controls.jpg), [motor pool](motor_lift.jpg), [dispatch shade](shade_tow.jpg), [Mercy cottage](cottage_driver.jpg) and [Weaver house](weaver_living.jpg).

Lighting samples with weathering active and post effects off include [dusk](evening-suite_117.jpg), [flashlight only](torch-work_134.jpg) and [fog](fog-command_watch.jpg). These extra angles preceded the final bungalow doorway adjustment. The matched comparisons and area sheets include that adjustment.

## Reference study

The [Station 07 office](../../../Woodlands/station07/after-office.jpg), [desk](../../../Woodlands/station07/after-desk.jpg), [locker wall](../../../Woodlands/station07/after-lockers.jpg) and [lower wear sample](../../../Loot/wear/goods-pair.jpg) guide contact wear, hardware and density. The following photographs informed original layouts. No external models or images were added to the game.

* [Lackland training bays](https://www.jbsa.mil/News/News/Article/2129135/bmt-safety-mitigation-efforts-protect-trainers-pipeline/) informed the aisle and kit placement. The [Guard office](https://dod.hawaii.gov/retireenews/2022/05/01/check-six-1980s-richard-shimomura/) and [archival office photograph](https://www.loc.gov/pictures/item/2005694708/) informed the relationship between workstations, paperwork and filing banks.
* [Arizona living room](https://www.realtor.com/realestateandhomes-detail/15943-W-Young-St_Surprise_AZ_85374_M13637-98880) and [military housing](https://photos.zillowstatic.com/fp/8fa1e07f12ec4e4802c3528b5d560e57-cc_ft_960.jpg) informed seating, dining and lamp groupings.
* The [Army washroom](https://api.army.mil/e2/c/images/2025/02/04/8b67e08b/original.jpg) informed washable surfaces and fixture spacing. [920th Rescue Wing maintenance](https://www.920rqw.afrc.af.mil/Photos/igphoto/2003791597/) informed the relationship between tools, access and the open work area.

## Checks and limits

The [audit](../../../../tools/maps/badlands/audit_interiors.py) passed both generated and deployed plans with zero findings. It covers 6,361 primary placements including 210 porch pieces, 860 floor openings, 1,918 windows, 619 scheduled mounts and 345 explicitly supported loose items. [Nine tests](../../../../tools/maps/badlands/test_interiors.py) exercise the clean plan and failures.

The audit compares transformed registry footprints with walls, columns, parked aircraft, adjacent objects, routes and window heights. It checks wall backing, tabletop contact, doorway width and 36 cm on either side of the wall. Street checks add connected standing space, selected fixture fronts, operator seats, room-specific requirements, search reach and exact duplicate arrangements. The cab has a separate containment and route check. The suspended Haven curtain and exterior porch seats and bicycles have explicit exceptions.

Bounds approximate the meshes. Hand-built bedding, tools, curtains, lighting and other decorative subparts need visual checks. Duplicate detection compares complete placement lists and can miss visually similar plans. Runtime probes provide the interaction checks for the individually drawn sites.

| Check | Result |
|---|---|
| [Navigation and interaction](routes.txt) | 561 routes passed, 16,244 player-width samples, largest step 12.64 cm. Includes 286 containers, eight evidence desks and 22 loot tables. |
| [Movement](movement.txt) | 639 checks passed. Rebuilt navigation has 61,760 polygons. Tested 42 patrol legs, loot triggers, swimming, driving and lift. |
| [Expeditions](trips.txt) | 441 checks passed across four routes using a test save. Includes search, recovery, extraction, reload and third-person suitcase access. Long trips reposition between interactions. |
| [Weathering](weather.txt) | Rebuilt the local PEDS bundle. All nine targets and 54 details passed both runtime tiers and rollback. |
| Scripts and assets | 638 scripts compiled. Asset catalog reported 16 warnings and zero errors. |
| Material review | 9 failures in 26,315 checks, also recorded in the [earlier street review](../towns.md). Redline cap, wrap and gloves lack sewing maps and wear materials. Rook ammunition, HR70 rocket and airframe kit lack wear materials. These inventory assets were unchanged. |

Continuous populated combat, full third-person sweeps, audio transitions, every quest branch, neutral studio lighting and lower-end GPUs remain unverified.

## Performance

[Baseline log](before.txt) and [final log](after.txt) cover the same 22 camera positions. Godot 4.7.2 ran at 1280 × 720, High, Forward+ Vulkan on an RTX 4090 with no population or HUD. Each camera settled for 12 frames before sampling 120. The table reports medians across views except where marked.

| Measure | Before | After |
|---|---:|---:|
| Draw calls | 3,865 | 4,066 |
| Peak draw calls | 7,841 | 8,507 |
| Rendered primitives | 20.59 M | 20.96 M |
| Mean frame time per view | 3.91 ms | 3.48 ms |
| Per-view p95 / p99 | 5.64 / 6.16 ms | 3.83 / 3.94 ms |
| Worst single frame | 60.81 ms | 16.53 ms |
| Peak reported video memory | 2.105 GB | 2.425 GB |
| Peak static memory | 1.986 GB | 2.343 GB |
| Raid setup | 153.32 s | 27.02 s |

The initial worktree lacked a referenced gunsmith script. The baseline used an isolated copy with two unrelated bunker hooks omitted. Other local work overlapped that run and its first two views had large stalls. The final run used the live project with no competing review jobs. Draw calls and memory rose. The timing and load differences cannot establish a speedup. CPU and GPU time were not isolated.

[Quality checklist](../../../AssetProduction/QUALITY_CHECKLIST.md) · Codex review, 20 December 2026. Scores apply to the sampled interiors. Repeated shells, untested conditions and higher resource usage remain open review items.

| Grounded realism | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale | Cohesion | Performance |
|---|---|---|---|---|---|---|---|
| 1 | 2 | 2 | 2 | 1 | 2 | 2 | 1 |

## Reproduction

Use the [GeoWorld environment](../../../../tools/geo/README.md) and an imported checkout. From the repository root, the following commands check the existing bake and produce the approach survey, a matched sample and a flashlight view.

```powershell
$geo = '.\tools\geo\.venv\Scripts\python.exe'
& $geo -B tools/maps/badlands/audit_interiors.py --source
& $geo -B tools/maps/badlands/audit_interiors.py --ledger .tmp/rooms.csv --cameras .tmp/bl_survey
& $geo -B tools/maps/badlands/test_interiors.py
godot --headless --path . --script res://tests/check_compile.gd
godot --headless --path . res://tools/maps/badlands/weather.tscn -- --verify
godot --headless --path . res://tools/maps/badlands/river_probe.tscn
godot --headless --path . res://tools/maps/badlands/prove.tscn
godot --headless --path . res://tools/maps/badlands/expeditions.tscn
godot --path . res://tools/maps/badlands/review.tscn -- "$pwd/.tmp/bl_survey" rooms plain peds
godot --path . res://tools/maps/badlands/review.tscn -- "$pwd/.tmp/interior" profile suite_117 sleep_162 bath_162 kitchen_162 inside_150 work_134
godot --path . res://tools/maps/badlands/review.tscn -- "$pwd/.tmp/torch" interiors plain peds torch work_134 command_watch
```

For plan changes, regenerate with `& $geo -B tools/maps/badlands/deployment.py --reuse` against the existing terrain, refresh the local weather bundle as in [deployment](../deployment.md#rebuild-and-verify) and repeat the checks. Add `interiors` for individually authored viewpoints. Choose `evening`, `fog` or `torch` in separate runs.

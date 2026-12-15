# Whiteout | The last shift

[Whiteout](README.md) · [Station 07 desk reference](../Woodlands/station07/after-desk.jpg) · [Production checklist](../AssetProduction/QUALITY_CHECKLIST.md)

![B03 instruments, open field book and calibration marks under the bench light](validation/shift/weather.jpg)

The summit crew left a wind reading unfinished. At G04 the two slips show different departure times. The sealed shipper in C02 carries a transfer hold, while B3 still has a cartridge in the drive. These details belong to the room scenery. They grant no items, heat, credentials or investigation progress.

## Where to look

Each row contains five different props. Paired boots, a tray of parts and similar sets each count once. Lighting, bench trim and labels are excluded. The links open fixed Godot views from 2.35 m and 0.78 m in front of the furniture origin, at a standing eye height of 1.62 m.

| Room | Props | Captures |
| --- | --- | --- |
| B03 Calibration | Cup anemometer, barometer, snow core cylinder, wind field book, sling thermometer | [Approach](validation/shift/weather_approach.jpg) · [Before](validation/shift/weather_before.jpg) · [Close](validation/shift/weather.jpg) · [Dusk](validation/shift/weather_dusk.jpg) |
| B01 Cable shop | Feed horn, line meter, coax drum, patch panel, ceramic insulator | [Approach](validation/shift/relay_approach.jpg) · [Before](validation/shift/relay_before.jpg) · [Close](validation/shift/relay.jpg) · [Dusk](validation/shift/relay_dusk.jpg) |
| C01 Test bench | Fan module, test cradle, heat sink, memory tray, socket loupe | [Approach](validation/shift/compute_approach.jpg) · [Before](validation/shift/compute_before.jpg) · [Close](validation/shift/compute.jpg) · [Dusk](validation/shift/compute_dusk.jpg) |
| C03 Mechanical tests | Coupon tree, tension frame, kiln pot, caliper, fractured tile | [Approach](validation/shift/materials_approach.jpg) · [Before](validation/shift/materials_before.jpg) · [Close](validation/shift/materials.jpg) · [Dusk](validation/shift/materials_dusk.jpg) |
| D03 Spare seals | Glycol can, pressure standard, packing reel, seal board, valve handwheel | [Approach](validation/shift/return_approach.jpg) · [Before](validation/shift/return_before.jpg) · [Close](validation/shift/return.jpg) · [Dusk](validation/shift/return_dusk.jpg) |
| E02 Tool store | Deicer bottle, boot scraper, grit pail, ice scraper, track cleat | [Approach](validation/shift/ice_approach.jpg) · [Before](validation/shift/ice_before.jpg) · [Close](validation/shift/ice.jpg) · [Dusk](validation/shift/ice_dusk.jpg) |
| G02 Service bay | Pump oiler, battery booster, pleated filter, socket bar, work lamp | [Approach](validation/shift/garage_approach.jpg) · [Before](validation/shift/garage_before.jpg) · [Close](validation/shift/garage.jpg) · [Dusk](validation/shift/garage_dusk.jpg) |
| G04 Brake service | Rope clamp, sheave, grease pot, brake shoe, feeler gauge | [Approach](validation/shift/haul_approach.jpg) · [Before](validation/shift/haul_before.jpg) · [Close](validation/shift/haul.jpg) · [Dusk](validation/shift/haul_dusk.jpg) |
| H01 Maintenance | Silt column, flow rotor, screen basket, depth reel, water log with tally counter | [Approach](validation/shift/intake_approach.jpg) · [Before](validation/shift/intake_before.jpg) · [Close](validation/shift/intake.jpg) · [Dusk](validation/shift/intake_dusk.jpg) |
| B3-05 Media | Tape reel stack, tape drive, card index, data cartridge, label press | [Approach](validation/shift/archive_approach.jpg) · [Before](validation/shift/archive_before.jpg) · [Close](validation/shift/archive.jpg) · [Dusk](validation/shift/archive_dusk.jpg) |
| G04 Waiting | Cabin bag, ticket wallet, film camera, map tube, platform stub | [Approach](validation/shift/departure_approach.jpg) · [Before](validation/shift/departure_before.jpg) · [Close](validation/shift/departure.jpg) · [Dusk](validation/shift/departure_dusk.jpg) |
| F07 Heated refuge | Blanket roll, mess tin, camp flask, enamel cup, ration sleeve | [Approach](validation/shift/refuge_approach.jpg) · [Before](validation/shift/refuge_before.jpg) · [Close](validation/shift/refuge.jpg) · [Dusk](validation/shift/refuge_dusk.jpg) |
| C02 Dirty change | HELIX cold shipper, visor, return pouch, rinse bottle, seal dispenser | [Approach](validation/shift/transfer_approach.jpg) · [Before](validation/shift/transfer_before.jpg) · [Close](validation/shift/transfer.jpg) · [Dusk](validation/shift/transfer_dusk.jpg) |
| F04 Triage | Oxygen satchel, sling roll, triage pad, mask tin, tape rolls | [Approach](validation/shift/triage_approach.jpg) · [Before](validation/shift/triage_before.jpg) · [Close](validation/shift/triage.jpg) · [Dusk](validation/shift/triage_dusk.jpg) |
| B1-01 Shift lockers | Snow boots, hard hat, goggles, ear defenders, locker token | [Approach](validation/shift/shift_approach.jpg) · [Before](validation/shift/shift_before.jpg) · [Close](validation/shift/shift.jpg) · [Dusk](validation/shift/shift_dusk.jpg) |

## Construction and gameplay

The [models and placement register](../../scripts/world/whiteout/shift_props.gd) use original project geometry and the existing [material library](../../scripts/art/mats.gd). No external models, textures or new licence obligations. The models use millimetres internally and convert to metres at placement. The [room finishes](../../scripts/world/whiteout/finishes.gd) resolve the existing workbench or seat in the named room. Furniture, navigation, loot rolls, interaction volumes and random number streams are unchanged.

Each station shares a mesh with surfaces grouped by material. The objects use the supporting furniture's collision and join the existing contact shadow batch. Detail disappears at 22 m, printed text at 4.5 m. Powered benches have a short-range light clamped to the tool board, with a cable down the left return. The light fades between 12 and 17 m and follows the building's initial power state.

The weather instruments have separate bezels, pointers and scale marks. The shipper has a gasket, catches, skids and chipped edges. Exposed steel breaks through blue paint at handled controls and cartridge slots. Fine grain comes from the project's triplanar materials. Paper and safety orange use local material overrides to avoid the depth offset used for road markings. The offset hid dial markings in the first review.

## Validation on 14 December 2026

- Godot 4.7.2 compiled 429 scripts with zero failures. The [Whiteout suite](../../tests/test_whiteout.gd) passed all 2,226 checks. It builds each article independently and checks distinct geometry, support height, edge clearance and separation from neighboring props, the vice and toolbox.
- The [review scene](../../tools/maps/whiteout/review.gd) resolved 75 props across 15 rooms in 14 buildings. It verifies that the station mesh is present and visible as the camera enters each close view. The access review passed 5,797 capsule checks across 1,006 openings, 124 stair flights and 857 room centres. The surface survey passed 1,004 ground and 1,204 scenery probes.
- The review moved the luggage from a bench obscured by the ticketing desk to the waiting room. The first pass also exposed overlapping bounds, hidden dial markings and dim worktops. The current arrangement, material overrides and task lights address those findings. Short labels require close inspection, especially on the passenger slips.
- The asset catalog check returned zero errors and 11 existing warnings. No third-party acquisitions or shared registry changes.

### Reproduction

Run from the project root with Godot 4.7.2 on the path. The review scene moves its window offscreen. For the original view use the same review runner and omit the shift installation call in a temporary baseline copy of the project.

```powershell
godot --headless --path . --script res://tests/check_compile.gd
$env:LH_SUITES = 'whiteout'
godot --headless --path . res://tests/test_runner.tscn
godot --headless --path . tools/maps/whiteout/review.tscn -- "$env:TEMP/whiteout-access" props access
godot --path . --windowed --resolution 1280x720 tools/maps/whiteout/review.tscn -- "$env:TEMP/whiteout-day" props
godot --path . --windowed --resolution 960x540 tools/maps/whiteout/review.tscn -- "$env:TEMP/whiteout-dusk" props quick dusk
```

### Performance

Vulkan Forward+, RTX 4090, High, native 1280 × 720, VSync off, uncapped, clear 10:00, raid roll 13, fixed 65° camera. Each close view warmed for 90 frames before 150 post-draw intervals. CPU and GPU refer to viewport render times. Draw calls and primitives include rendering passes. Memory is engine-reported video and texture usage in MiB. All pairs run from before to after.

| Room | Mean ms | p95 ms | p99 ms | Max ms | CPU ms | GPU ms | Calls | Primitives | Video MiB | Textures MiB |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| B03 | 2.20 → 2.88 | 4.04 → 4.72 | 4.54 → 4.94 | 4.61 → 5.05 | 1.13 → 1.29 | 1.07 → 1.29 | 1023 → 1076 | 1419976 → 1448604 | 1148 → 1154 | 812 → 813 |
| D03 | 2.33 → 2.73 | 4.59 → 4.46 | 4.71 → 4.79 | 4.77 → 4.81 | 1.14 → 1.22 | 1.22 → 1.38 | 950 → 992 | 2013422 → 2029238 | 1161 → 1168 | 813 → 813 |
| E02 | 2.03 → 2.53 | 4.31 → 4.44 | 4.59 → 4.86 | 4.63 → 4.89 | 0.95 → 1.03 | 1.11 → 1.31 | 837 → 905 | 1512258 → 1534388 | 1163 → 1171 | 813 → 813 |
| G04 waiting | 1.79 → 2.30 | 4.72 → 4.59 | 4.91 → 4.72 | 5.08 → 4.73 | 0.76 → 0.79 | 1.12 → 1.25 | 430 → 468 | 1149031 → 1158607 | 1168 → 1176 | 815 → 815 |
| B3-05 | 1.74 → 2.19 | 4.69 → 4.69 | 4.76 → 4.86 | 4.79 → 4.96 | 0.55 → 0.61 | 1.06 → 1.30 | 266 → 279 | 1494372 → 1498624 | 1182 → 1191 | 815 → 815 |

Zone setup took 9,559 ms before and 9,042 ms after. Mean frame intervals increased by 0.40–0.68 ms across these samples. No measured interval exceeded 16.67 ms. These are short runs on one machine. Setup and frame times vary between launches. They exclude most streaming costs and do not establish a load-time improvement or a 4K result.

### Remaining checks

The wider run of Whiteout, props, modular props, layouts, map scene and raid reported 68 failures across 61,984 checks. Two Perimeter checks expect 10 scavengers while the checked-in [neighborhood](../../scenes/maps/outbreak_perimeter/districts/neighborhood.tscn) defines 13. The others cover 14 Everglades layout assertions, 16 ground material checks and 36 relief overlaps. The [loot reach test](../../tests/test_layouts.gd) also encountered a null mesh at line 134. Those suites exercise other maps. Their scenes, spawn data and tests are unchanged.

Day and dusk views were captured in the review scene. Full populated raids, moving HUD views, flashlight-only lighting, all outage profiles, post-processing off, higher resolutions and lower-end hardware remain unverified. No collision or navigation changes required a cache rebuild.

| Grounded realism | Silhouette | Materials | Surface detail | Lighting | Scale | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | 2 | 2 | 1 | 1 | 2 | 2 | 1 |

The partial scores reflect small print, untested lighting states and the limited performance sample.

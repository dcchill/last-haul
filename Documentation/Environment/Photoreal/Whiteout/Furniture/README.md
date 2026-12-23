# Borealis lounges, offices and family rooms

[Before and after](rooms.jpg) · [Pilot corrections](retest.jpg) · [Night and storm](conditions.jpg) · [Low preset and flashlight](light.jpg) · [Ordinary routes](routes.jpg) · [Every placement](placements.csv)

Whiteout now uses four armchairs, four sofas and three low tables at 112 existing positions in 37 rooms across 11 blocks. The [eight River Bend imports](../../../../../assets/terrain/bend/CREDITS.md#parlor-furniture) fill 75 positions. A club chair, rolled-arm sofa and walnut table fill the other 37. The [furniture schedule](../../../../../scripts/world/whiteout/seating.gd) uses room purpose and the existing room seed. No selection consumes a loot roll.

At the [HR director's office](A01_0_hr_director_sofa_0.jpg), a visitor sits beside the buttoned leather sofa. The [games room](F05_0_games_armchair_0.jpg) has a creased swivel chair facing the screen. The [family daybed](F02_1_living_3_sofa_0.jpg) carries a folded floral quilt and pillow. Six open books, seven briefs and four dockets sit on the 426 mm tops. Four tables stay clear. The [painted table](F02_0_living_1_coffee_table_0.jpg) shows the page placement and edge wear. These are fixed furnishings and have no pickup prompts.

## References and trial

Compared the [four General Store views](../../../../Architecture/Benchmark/), [farmhouse](../../Woodlands/Pass/after/farmhouse_inside.jpg), [Station 07 desk](../../../../Woodlands/station07/after-desk.jpg), [wear comparison](../../../../Loot/wear/near-pair.jpg) and [River Bend rooms](../../Badlands/Furniture/rooms.jpg). The [reference register](../../references.csv) includes the Mount Washington chained building for exposure and the manufactured-home interior for the space between table, seats and circulation. Inside the [Borealis rooms](../../../../../data/terrain/whiteout_plans.json), quilts and painted wood stay in sheltered quarters, while office and lower-deck seating follows repeated purchasing patterns.

The trial covered 26 placements in eight rooms across A01, F01, F02, F05 and B2-06. The underground reading room initially looked like a bedroom. Its rocker and daybed gave way to swivel and club chairs with a buttoned sofa. The F02 living room shared the same walnut table as the offices. Its two living areas on separate decks now have rubbed turquoise tables. The [retest](retest.jpg) repeated all 35 trial cameras before wider installation. The display now reads the exact deck height to keep feet on the floor without rounding the original reservation.

| Model | Count | Two settings | Detail checked |
| --- | ---: | --- | --- |
| Swivel chair | 23 | [A01](pairs/02.jpg), [B2-06](pairs/25.jpg) | Star base, seat creases and bent shell |
| Club chair | 14 | [A01](pairs/01.jpg), [B2-06](pairs/25.jpg) | Dark cushion, wood frame and clearance |
| Oval chair | 9 | [A01](pairs/01.jpg), [F05](pairs/21.jpg) | Carved rail and cloth inset |
| Rocker | 7 | [A01](pairs/02.jpg), [F05](pairs/20.jpg) | Runner contact and spindle spacing |
| Rolled arms | 15 | [A01](pairs/01.jpg), [B2-02](pairs/24.jpg) | Seams, arm wear and trim |
| Carved settee | 11 | [A01](pairs/03.jpg), [F05](pairs/21.jpg) | Central foot, shoulder fading and fabric edge |
| Buttoned sofa | 9 | [A01](pairs/02.jpg), [B2-06](pairs/25.jpg) | Seat recess and light in the button wells |
| Daybed | 3 | [F01](pairs/14.jpg), [F02](pairs/18.jpg) | Compressed bedding and exposed wooden frame |
| Inlaid table | 11 | [A01](pairs/01.jpg), [B1-03](pairs/24.jpg) | Long edge, end joints and form support |
| Walnut table | 8 | [A01](pairs/02.jpg), [B2-06](pairs/25.jpg) | Upper surface, drawer and book support |
| Painted table | 2 | [F02 ground](pairs/16.jpg), [F02 upper](pairs/20.jpg) | Rubbed molding, feet and open book |

## Matched review

The [survey](../../../../../tools/maps/whiteout/parlor_survey.gd) checks the standing capsule at entries and close views. The 112 close cameras, 37 room approaches and original lounge station matched the baseline at `6cc729e2` exactly. Each [sheet](pairs/) shows six pairs in [camera order](cameras.json). Each entry stores world eye and target in metres. The [placement register](placements.csv) gives the unique camera, approach, zero-based deck and original block-local position and yaw in radians. Old mesh offsets remain in these coordinates. The [display batches](../../../../../scripts/world/whiteout/fitout.gd) retain the floor plan, collision boxes and search anchors. They stream by property and use the [shared source meshes and their imported LODs](../../../../../scripts/world/regional/parlor.gd).

Headless checks confirmed floor contact and fit inside the original horizontal collision boxes for all 112 installations, including 53 chairs, 38 sofas and 21 tables. The checks also tested all 17 paper supports. The live run passed 5,867 capsule checks, 857 room centres, 319 layout search targets, 330 search interactions and three room round trips. Two further headless raids with `roll=3` and `roll=47` passed all 112 placements with 316 and 320 active search targets respectively. The live run logged navigation edge-merge warnings and a Jolt job count warning.

The 22 original route shots and four additional sets of 35 pilot poses covered night, forced storm with post-processing off, Low and a live flashlight at night. Snow particles can cross interior cameras during the forced storm. This review leaves that weather issue open.

Godot 4.7.2, Forward+, High, 1280 × 720, RTX 4090. Each day sample followed 90 settling frames and measured 150 frames. Each cell gives baseline then revised. Times are milliseconds. Scene load went from 5,844 to 6,091 ms in these two runs.

| Entry | Mean | p95 | p99 | CPU | GPU | Draw calls | Primitives | Video MiB |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A01 Staff break | 1.57 → 1.55 | 2.09 → 2.08 | 2.54 → 2.39 | 0.80 → 0.86 | 1.25 → 1.06 | 1027 → 1033 | 2800283 → 2780989 | 1320 → 1396 |
| F02 Living 1 | 1.37 → 1.18 | 2.04 → 1.49 | 2.42 → 1.66 | 0.80 → 0.66 | 0.74 → 0.78 | 690 → 696 | 1698215 → 1709190 | 1337 → 1422 |
| F05 Reading | 1.73 → 1.33 | 3.02 → 1.70 | 3.19 → 2.48 | 1.08 → 0.82 | 0.58 → 0.59 | 982 → 994 | 1203627 → 1208920 | 1341 → 1426 |
| B2-06 Reading room | 0.88 → 0.91 | 1.21 → 1.26 | 1.43 → 1.53 | 0.47 → 0.48 | 0.42 → 0.43 | 445 → 459 | 774687 → 776189 | 1365 → 1450 |

These short empty-raid samples leave populated performance, exports, other GPUs and owner review open. Linux lacked the optional latency/upscaling and native scav extensions. Some quick captures reported resources still in use on exit.

## Replay

Run from the repository root with Godot on the path.

```sh
godot --path . --fixed-fps 60 --disable-vsync --audio-driver Dummy --resolution 1280x720 res://tools/maps/whiteout/review.tscn -- "$PWD/.godot/white-parlor/after" rooms parlors
godot --headless --path . --fixed-fps 60 res://tools/maps/whiteout/review.tscn -- "$PWD/.godot/white-parlor/check" live parlors layouts access search_all room_walk
```

Use separate output folders for the extra passes. Append `pilot quick night`, `pilot quick plain storm`, `pilot quick low` or `pilot quick live night flashlight` to the first command. Replace `rooms parlors` with `quick` for the original route. To repeat the baseline use a separate checkout of the old production scripts with the new review tool and append `baseline`.

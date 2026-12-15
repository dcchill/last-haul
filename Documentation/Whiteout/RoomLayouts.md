# Whiteout | Room layouts and fixtures

[Whiteout](README.md) · [Floor register](Floors.html) · [Station 07 office](../Woodlands/station07/after-office.jpg) · [Desk](../Woodlands/station07/after-desk.jpg) · [Lockers](../Woodlands/station07/after-lockers.jpg) · [Quality checklist](../AssetProduction/QUALITY_CHECKLIST.md)

![Twin 03 with a shared nightstand, a clear aisle and the lockers along the side wall](validation/layouts/bunks.jpg)

## Walking the rooms

The audit covered all 857 rooms on 80 decks. The [floor plans](../../data/terrain/whiteout_plans.json), doors and stairs are unchanged. The [furniture placement rules](../../scripts/world/whiteout/fitout.gd) protect door swings, landings and a standing position at each search or terminal. For rear cabinets the generator tries several turns off the main aisle and rejects furniture that would close the last route. The same reservations apply to inactive search locations so raid rolls can share a navigation mesh.

The [department register](../../scripts/world/whiteout/program.gd) distinguishes rooms that share a name. For example, Intake takes patients at F04, visitors at C01 and water at H02. Room finishes follow the new use. The original search pools, credential rules and terminal selection still apply. A few rooms retain unusual searchable items, including a tool chest in Legal intake and a medical case in Heat recovery.

| Location | What changed | Godot views |
| --- | --- | --- |
| F01 Twin 01 and 11 | Each was missing a bed. The pair now sits to one side of the riser door. Lockers moved off the window and the noticeboard faces the beds. | [Before](validation/layouts/twins_before.jpg) · [After](validation/layouts/twins.jpg) · [Dusk](validation/layouts/twins_dusk.jpg) |
| F01 Twin 03 | A lamp, wind-up clock, paperback and G04 departure slip share the nightstand. The lamp follows building power. | [Room](validation/layouts/bunks.jpg) · [Bedside](validation/layouts/bedside.jpg) · [Post off](validation/layouts/bunks_plain.jpg) |
| F02 Living 3 | The sofa faces the television, with open access to the bag under the window. | [Day](validation/layouts/lounge.jpg) · [Dusk](validation/layouts/lounge_dusk.jpg) |
| F01 and F02 Mail | A wall rack sorts internal post into 24 labelled pockets. The shallow rack keeps the riser door and filing cabinets accessible. | [F01 doorway](validation/layouts/mail.jpg) · [Letters](validation/layouts/letters.jpg) |
| F01 WC | Five WCs and two baths lacked a toilet across the site. Each now has a screened bowl. Baths also have a shower. | [Before](validation/layouts/wc_before.jpg) · [After](validation/layouts/wc.jpg) · [Inside](validation/layouts/stall.jpg) |
| F01 Showers | Separate open bays face the towel rail. The curtain gathers to one end of the rail. | [Before](validation/layouts/showers_before.jpg) · [After](validation/layouts/showers.jpg) · [Controls](validation/layouts/mixer.jpg) |
| F03 Wash up | Two toilets came out. A double sink and draining rack sit beside the kitchen door. Boards dry on the opposite wall. The original hand basin remains at the back. | [Before](validation/layouts/washup_before.jpg) · [After](validation/layouts/washup.jpg) · [Bowls](validation/layouts/basin.jpg) · [Drying rail](validation/layouts/boards.jpg) |
| F03 Serving | Two counters with covered pans form a pass with space for staff behind it. The line runs parallel to the main aisle. | [Before](validation/layouts/serving_before.jpg) · [After](validation/layouts/serving.jpg) · [Tray rail](validation/layouts/trays.jpg) · [Dusk](validation/layouts/serving_dusk.jpg) |
| F03 Dining west | Six tables under the pendant lights leave a direct route between the two banks. Each table includes its own chairs. | [Before](validation/layouts/mess_before.jpg) · [After](validation/layouts/mess.jpg) |
| F04 Intake and Ward 1 | A check-in desk, wheelchair and medical storage replace the intake pumps. Bed ends face the ward aisle. | [Intake before](validation/layouts/intake_before.jpg) · [After](validation/layouts/intake.jpg) · [Ward before](validation/layouts/ward_before.jpg) · [After](validation/layouts/ward.jpg) |
| F05 Gym | Two pairs of racks and benches leave the middle clear. Locker doors open towards the exercise space. | [Before](validation/layouts/gym_before.jpg) · [After](validation/layouts/gym.jpg) · [Weights](validation/layouts/weights.jpg) |
| F06 Clean issue | Tagged linen stacks ride on wheeled carts beside the storage shelves. | [Doorway](validation/layouts/linen.jpg) · [Cart](validation/layouts/folds.jpg) |
| A01 Legal intake | Filing, workstations and copier replace water plant equipment. Chairs face the keyboards. | [Before](validation/layouts/legal_before.jpg) · [After](validation/layouts/legal.jpg) |
| B01 Briefing and C01 Review | A crosswise table fits beyond the door swing in Briefing. Review keeps its presentation end clear. | [Briefing](validation/layouts/briefing.jpg) · [Review before](validation/layouts/review_before.jpg) · [After](validation/layouts/review.jpg) |
| B1-04 Heat recovery | Pipework, compressors and pressure vessels replace ward beds. | [Before](validation/layouts/recovery_before.jpg) · [After](validation/layouts/recovery.jpg) |

## Construction and reuse

The [seven new meshes](../../scripts/world/whiteout/room_fixtures.gd) use project geometry and materials, with no external files or licence changes. The catalogue search found the existing dish rack, hand basins, toilets and furniture. The new fittings cover different sizes and uses, including a domestic shower in place of a decontamination unit. Steel tap handles, rubber grips and tray rails pick up highlights. Wear collects around the splashbacks, partition feet and lower enamel panels.

| Fixture | Width × height × depth in metres | Instances | Triangles per mesh | Surfaces | Collision boxes |
| --- | --- | ---: | ---: | ---: | ---: |
| Shower bay | 1.23 × 2.23 × 0.98 | 32 | 4,048 | 11 | 3 |
| WC screen and paper holder | 1.10 × 1.88 × 0.99 | 67 | 1,520 | 7 | 3 |
| Double sink | 2.20 × 1.44 × 0.73 | 1 | 2,792 | 6 | 1 |
| Serving counter | 2.08 × 1.51 × 0.84 | 2 | 2,712 | 7 | 1 |
| Linen cart | 1.09 × 1.10 × 0.56 | 16 | 2,648 | 6 | 1 |
| Weight rack | 2.04 × 0.98 × 0.75 | 2 | 4,076 | 5 | 1 |
| Gym bench | 1.29 × 0.47 × 0.59 | 2 | 708 | 6 | 1 |

Whiteout caches each mesh once and batches instances by building. The seven fixtures draw to 36 m and bedside details to 18 m. The [mail racks, drying rail and towels](../../scripts/world/whiteout/outfit.gd) share the building finish mesh. Small accessories have no interaction prompts or collision. The three wall boxes on each bay leave the front open. The WC uses the existing bowl and its own collision. Shared prop definitions and other maps are unchanged.

## Verification

- Godot 4.7.2 compiled 430 scripts. All 2,276 Whiteout checks passed. The catalogue returned 0 errors and 11 existing warnings.
- The [layout review](../../tools/maps/whiteout/layouts.gd) checked room contents and standing clearance at all 26 camera positions. The generator fitted 8,272 articles, down from 8,672. All 75 [last-shift props](ShiftProps.md) still resolved to their supports.
- In live, unpopulated raids, rolls 13 through 16 passed the navigation, floor, standing capsule and interaction-ray checks for 319, 323, 325 and 324 active searches respectively. Each ray had to hit the intended container first within the player's reach.
- Roll 13 passed 5,797 capsule checks covering 1,006 openings, 124 flights and 857 room centres. It also passed 886 local routes, 106 shaft segments, 15 tile checks and 4 actor routes. The [player controller](../../tools/maps/whiteout/traverse.gd) walked 46.95 m over three corridor-to-room round trips through Twin 03, Serving and Ward 2.
- Whiteout navigation revision 26 rebuilt 100 nonempty tiles with 356,071 polygons. Godot still reported navigation edge merge warnings and Jolt hit its job limit during setup. Route checks cover the sampled destinations, and only the three round trips used the player controller.
- Populated roll 17 passed the same checks for 326 active searches with 19 humans and 70 infected registered. The roster check does not measure movement through a crowded room.
- The combined Whiteout, props, modular props, layouts, map scene and raid run returned 68 failures in 62,034 checks. These match the previous [test journal](ShiftProps.md#remaining-checks). Two Perimeter assertions expect 10 scavengers and find 13. The rest cover 14 Everglades layout checks, 16 ground materials and 36 terrain overlaps. The [general loot test](../../tests/test_layouts.gd) also encountered a null object at line 134. The Whiteout interaction checks above run separately.

## Performance

Godot Vulkan Forward+ on an RTX 4090, High at native 1280 × 720, uncapped with VSync off, clear 10:00 on roll 13. Fixed views use 65° FOV and a 1.62 m eye height. Each sample warms for 90 frames then measures 150 consecutive post-draw intervals. CPU and GPU times are viewport rendering times. Calls and primitives include render passes. Memory comes from the engine counters. Each pair runs from the previous layout with the shift props to the revised one.

| Room | Mean ms | p95 ms | p99 ms | Max ms | CPU ms | GPU ms | Calls | Million primitives | Video MiB | Texture MiB |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Twin 01 | 1.48 → 1.53 | 1.67 → 1.98 | 1.74 → 2.13 | 1.78 → 2.18 | 1.00 → 0.96 | 0.71 → 1.03 | 1126 → 1138 | 2.453 → 2.325 | 1154 → 1171 | 813 → 826 |
| F01 WC | 1.42 → 1.65 | 1.51 → 1.68 | 1.69 → 1.93 | 1.73 → 18.02 | 0.96 → 1.11 | 0.75 → 0.77 | 1203 → 1236 | 2.517 → 2.264 | 1154 → 1171 | 813 → 826 |
| Showers | 1.36 → 1.44 | 1.48 → 1.55 | 1.84 → 1.69 | 1.87 → 1.98 | 0.92 → 0.95 | 0.70 → 0.73 | 1109 → 1134 | 2.418 → 2.313 | 1154 → 1171 | 813 → 826 |
| Wash up | 1.41 → 1.50 | 1.59 → 1.68 | 1.89 → 1.82 | 1.89 → 1.85 | 0.95 → 1.00 | 0.61 → 0.65 | 1123 → 1136 | 1.714 → 1.703 | 1154 → 1172 | 813 → 826 |
| Serving | 1.15 → 1.22 | 1.25 → 1.33 | 1.65 → 1.73 | 1.74 → 1.77 | 0.73 → 0.78 | 0.66 → 0.69 | 908 → 917 | 2.133 → 2.161 | 1154 → 1172 | 813 → 826 |
| Ward 1 | 2.45 → 1.89 | 2.08 → 2.15 | 2.41 → 2.65 | 98.70 → 2.87 | 1.88 → 1.25 | 0.82 → 0.86 | 1798 → 1799 | 2.696 → 2.661 | 1158 → 1177 | 813 → 826 |
| Gym | 1.47 → 1.30 | 1.57 → 1.45 | 1.59 → 1.50 | 1.70 → 1.58 | 1.04 → 0.86 | 0.69 → 0.72 | 938 → 932 | 2.294 → 2.245 | 1161 → 1179 | 815 → 828 |
| Legal intake | 1.90 → 1.78 | 2.06 → 1.99 | 2.19 → 2.13 | 2.20 → 2.17 | 1.29 → 1.14 | 1.57 → 1.54 | 1467 → 1418 | 5.452 → 5.187 | 1170 → 1190 | 815 → 828 |

The median change in mean frame interval across 13 matching positions was **+0.06 ms**. Setup took 7,031 ms before and 7,229 ms after. The highest video memory readings were 1,179 and 1,199 MiB. The baseline Ward 1 sample included a 98.70 ms hitch. In the revised 720p run the WC had a single 18.02 ms frame above the 16.67 ms budget. The different camera sequence and run-to-run variation limit conclusions about loading and intermittent stalls.

Two runs at native 3840 × 2160 covered all 26 views, with 3,900 warmed intervals per run. The first had two frames over the [16.67 ms target](../ArtDirection/PERFORMANCE_STANDARDS.md#targets), 18.55 ms in Twin 01 and 34.85 ms in the WC. The repeat peaked at 5.45 ms and neither stall recurred. Their cause remains unknown.

| 4K run | Range of view means | Highest p95 | Highest p99 | Peak video memory |
| --- | --- | --- | --- | --- |
| First | 1.81–3.45 ms | 3.73 ms | 3.89 ms | 1,621 MiB |
| Repeat | 1.71–3.43 ms | 4.37 ms | 4.88 ms | 1,621 MiB |

These are static samples on the development PC. Moving HUD views, a complete populated raid, lower-end hardware, flashlight-only lighting and all outage combinations remain unverified.

## Reproduction

Use the [Whiteout review scene](../../tools/maps/whiteout/review.gd) from the project root. Repeat the first command with `roll=14`, `roll=15` or `roll=16` for the other search selections. The final two commands take quicker lighting comparisons at 960 × 540.

```powershell
$scene = "tools/maps/whiteout/review.tscn"
$dest = "$env:TEMP/whiteout-rooms"
godot --headless --path . $scene -- "$dest/audit" live layouts access props routes shafts room_walk roll=13
godot --headless --path . $scene -- "$dest/crew" live populated layouts access roll=17
godot --path . --windowed --resolution 1280x720 --disable-vsync $scene -- "$dest/day" layouts
godot --path . --windowed --resolution 3840x2160 --disable-vsync $scene -- "$dest/uhd" layouts
godot --path . --windowed --resolution 960x540 $scene -- "$dest/dusk" layouts quick dusk
godot --path . --windowed --resolution 960x540 $scene -- "$dest/plain" layouts quick plain
```

## Review record

Whiteout rooms, 14 December 2026, Codex. [Checklist](../AssetProduction/QUALITY_CHECKLIST.md) sections A through D passed for these assets and sampled interactions. Sections E and F have the lighting, hardware and test limitations above. Small labels read best at arm's length.

| Grounded realism | Silhouette | Materials | Surface detail | Lighting | Scale | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | 2 | 2 | 1 | 1 | 2 | 2 | 1 |

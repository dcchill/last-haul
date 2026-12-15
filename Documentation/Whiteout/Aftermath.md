# Whiteout after the evacuation

**Borealis Complex · 15 December 2026 · Codex**

The last shift left the plant running. Scavengers went through the lockers, pulled whole drawers and took the easiest supplies to reach. The 32 enclosed surface buildings share this history. The open plants and underground sectors retain their previous dressing.

## From the street to the worktop

These Godot views match the positions and targets used before the changes. The street cameras stand 1.68 m above the terrain, the approach cameras 1.65 m and the room cameras 1.62 m above the floor.

| View | Before | After |
| --- | --- | --- |
| A01 gallery | ![Earlier A01 gallery](validation/aftermath/before-A01_street.jpg) | ![Revised A01 gallery](validation/aftermath/A01_street.jpg) |
| Executive entrance | ![Earlier Executive entrance](validation/aftermath/before-A01_entry.jpg) | ![Revised Executive entrance](validation/aftermath/A01_entry.jpg) |
| HELIX research | ![Earlier HELIX research](validation/aftermath/before-C02_entry.jpg) | ![Revised HELIX research](validation/aftermath/C02_entry.jpg) |
| D01 pipework | ![Earlier D01 pipework](validation/aftermath/before-D01_street.jpg) | ![Revised D01 pipework](validation/aftermath/D01_street.jpg) |
| Thermal exchange | ![Earlier Thermal exchange](validation/aftermath/before-D01_entry.jpg) | ![Revised Thermal exchange](validation/aftermath/D01_entry.jpg) |
| Main warehouse | ![Earlier Main warehouse](validation/aftermath/before-G01_entry.jpg) | ![Revised Main warehouse](validation/aftermath/G01_entry.jpg) |
| Employee dormitory | ![Earlier Employee dormitory](validation/aftermath/before-F01_street.jpg) | ![Revised Employee dormitory](validation/aftermath/F01_street.jpg) |
| Twin 03 | ![Earlier Twin 03](validation/aftermath/before-twin03.jpg) | ![Revised Twin 03](validation/aftermath/twin03.jpg) |
| Personnel office | ![Earlier Personnel office](validation/aftermath/before-personnel.jpg) | ![Revised Personnel office](validation/aftermath/personnel.jpg) |
| Research lab | ![Earlier Research lab](validation/aftermath/before-lab.jpg) | ![Revised Research lab](validation/aftermath/lab.jpg) |
| Pharmacy | ![Earlier Pharmacy](validation/aftermath/before-pharmacy.jpg) | ![Revised Pharmacy](validation/aftermath/pharmacy.jpg) |

* At A01 the [handset hangs by its cord](validation/aftermath/A01_sill.jpg). The drawer beside the open carton matches the office pedestals. Inside, [locker 19](validation/aftermath/open_bay.jpg) has lost its numbered front. Its rail, shelf, hinge tabs and an envelope remain.
* C02 has a split quarantine seal and a broken cooler. In the lab, the [empty custody case](validation/aftermath/docket.jpg) sits by its docket and tape. The two missing drawers expose the steel runners.
* D01 has a [stripped cabinet](validation/aftermath/D01_panel.jpg) below the pipe bridge. Bare mounting rails and cut wire ends explain the discarded parts in the snow. Similar cabinets at G02 and C03 have lost their covers.
* In the F01 dorms, [one mattress is stripped](validation/aftermath/bedding.jpg) while bedding is bunched on the next. A suitcase, clock and a lit lamp suggest how recently the occupants left.

## Construction and checks

The [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md) and [revised Station 07 views](../Woodlands/station07/README.md) guided the scale, weathering and close details. Four visual passes addressed repeating debris, the relationship between debris and storage, drawer depth and the street silhouette. The wall finishes use the existing grain and concrete maps. Rust follows the form ties and runoff gathers below sills. A few balcony rails carry torn cloth. Essential plant lights and signs remain on.

The dressing reuses the Whiteout print atlas, textiles, painted metal, paper, decals and existing salvage meshes. No new loot types, environmental presets or shared assets were introduced. Placement uses the building, fitting or room coordinates, independently of the raid random stream. The loose objects have no collision or search prompt. Furnishings keep their original collision and search volumes, including the remaining closed compartments. Glass fractures follow the breakable pane. Quarantine tape is fixed to the jambs.

The [dusk approach](validation/aftermath/dusk.jpg) and [fog with post effects off](validation/aftermath/fog.jpg) retain a clear path to the doors. In the [night flashlight test](validation/aftermath/flashlight.jpg), the runner copied the player's lamp and disabled zone lights. Ambient light and emissive surfaces remained. Fine fractures and small labels read best at arm's length.

* All 443 scripts compiled and 2,558 Whiteout checks passed, including the size, grounding and caching checks for the new variants.
* Before and after, map QA reported zero errors, warnings or waivers across 60 buildings, 857 rooms and 69 combat spaces. Both had 355,784 navigation polygons. The generic checker counts zero standalone pieces and doors for this generated map, so the separate Whiteout checks below cover the actual openings.
* Live roll 13 passed 5,797 capsule checks, 1,006 openings, 124 flights, 106 shaft segments, all 857 room centres, 319 search targets, 886 local paths, 15 navigation snaps, four actor routes, 75 story props and three player round trips totalling 46.95 m. The usual Jolt job limit and navigation edge merge warnings appeared in both runs. The dusk test broke a cracked A01 pane and confirmed that collision and visible fractures cleared together.
* The Whiteout scene checker passed 61 scenes. The global checker still flags the bunker greybox environment and 4,691 saved decals against its 2,600 limit. It also lists 6,469 warnings. No saved map scenes changed. The asset catalogue reported zero errors and 11 warnings.
* The four-suite run covering Whiteout, raid, layouts and map scenes went from 69 failures in 10,941 checks to 68 in 11,085. Every remaining failure matched the baseline. These involve sand materials, Perimeter spawn counts and Everglades layouts and terrain. Both runs also logged a null reference at `tests/test_layouts.gd:134`. The Eidolon reach failure appeared only in the baseline. No changes were made to those systems.

## Performance

The [Whiteout review runner](../../tools/maps/whiteout/review.gd) rendered fixed views in Godot 4.7.2 with Vulkan Forward+ on Intel Iris Xe. High, native resolution, uncapped, VSync off, post effects on, grain off. Roll 13, clear, 10:00. Each sample followed 90 warm-up frames and covered 150 post-draw intervals. These are still cameras without the raid HUD.

Before → after, in milliseconds. CPU and GPU are mean viewport render times. Calls and millions of primitives are the final frame counters.

| View | Mean | p95 | p99 | Worst | CPU | GPU | Calls | M prim |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A01 street | 37.30→43.83 | 38.86→59.30 | 39.21→83.85 | 39.37→89.65 | 3.54→4.14 | 36.85→41.82 | 1407→1485 | 4.055→3.947 |
| C02 street | 27.76→30.81 | 33.75→40.78 | 36.49→56.61 | 36.67→61.14 | 3.08→3.06 | 27.15→28.05 | 1240→1309 | 3.313→3.292 |
| D01 street | 23.08→24.62 | 23.49→26.15 | 23.65→27.46 | 23.86→27.93 | 3.16→2.89 | 22.68→24.01 | 1245→1253 | 2.354→2.353 |
| F01 street | 23.96→25.18 | 24.40→26.74 | 24.55→28.01 | 24.71→28.22 | 3.56→3.49 | 23.56→24.62 | 1435→1534 | 2.749→2.743 |
| G01 street | 19.83→22.28 | 20.21→26.63 | 20.44→30.66 | 21.03→31.24 | 2.75→2.63 | 19.42→21.58 | 1086→1095 | 2.273→2.270 |
| B3 aisle | 15.74→16.73 | 16.05→17.43 | 16.17→18.53 | 16.19→18.91 | 1.51→1.23 | 15.35→16.02 | 303→303 | 1.021→1.021 |
| A01 entry | 41.59→44.12 | 42.77→50.02 | 43.04→93.54 | 43.26→146.93 | 3.62→3.73 | 41.13→43.53 | 1619→1702 | 4.608→4.502 |
| F01 entry | 22.60→22.46 | 23.09→22.92 | 23.20→23.28 | 23.24→23.29 | 3.50→3.63 | 22.10→21.98 | 1410→1505 | 2.744→2.738 |
| pharmacy | 20.39→17.97 | 27.32→18.40 | 45.28→18.56 | 57.25→18.73 | 2.09→2.25 | 19.43→17.42 | 635→640 | 2.498→2.501 |
| personnel | 33.89→30.13 | 34.84→30.63 | 35.90→30.96 | 37.08→31.09 | 2.51→3.21 | 33.31→29.55 | 917→956 | 3.540→3.446 |
| lockers | 41.25→48.93 | 41.94→59.84 | 42.15→66.01 | 42.41→70.48 | 3.33→3.93 | 40.56→47.27 | 1368→1444 | 4.501→4.387 |
| twin03 | 20.56→24.33 | 21.02→33.54 | 21.16→56.19 | 21.49→58.60 | 3.22→3.39 | 20.09→22.69 | 1227→1267 | 2.232→2.201 |

The five street views and underground comparison use 1440 × 810. Load time went from 15.98 to 14.98 s. Peak video and texture memory in the ten-camera run went from 1,352 to 1,380 MiB and 984 to 1,007 MiB. The six door and room views use 1280 × 720. Load went from 14.49 to 13.30 s. Peak sampled video and texture memory went from 1,340 to 1,360 MiB and 979 to 996 MiB.

Surface detail added up to 99 draw calls in these samples. Most views drew fewer primitives with the shelves picked over. All six revised 720p means exceeded the [16.67 ms target](../ArtDirection/PERFORMANCE_STANDARDS.md#targets), as did their baselines. Concurrent work affected timing. The unchanged B3 aisle took 0.99 ms longer with identical draw counts and primitives. During a separate run under memory pressure A01 street averaged 86.49 ms. The readings do not isolate the cost of the art changes.

## Reproduction

From the project root, point `$godot` at the local console executable.

```powershell
$godot = ".\Godot_v4.7.2-stable_win64_console.exe"
$review = "res://tools/maps/whiteout/review.tscn"
$out = "$env:TEMP/whiteout-aftermath"
& $godot --path . --resolution 1440x810 --disable-vsync $review -- "$out/street" architecture sample
& $godot --path . --resolution 1280x720 --disable-vsync $review -- "$out/day" architecture aftermath
& $godot --path . --resolution 960x540 --disable-vsync $review -- "$out/dusk" architecture aftermath quick dusk shatter
& $godot --path . --resolution 960x540 --disable-vsync $review -- "$out/fog" architecture aftermath quick fog plain
& $godot --path . --resolution 960x540 --disable-vsync $review -- "$out/beam" architecture aftermath live night flashlight quick
& $godot --headless --path . $review -- "$out/walk" live layouts access props routes shafts room_walk roll=13
& $godot --headless --path . res://.claude/skills/last-haul-maps/scripts/map_qa.tscn -- --zone whiteout --out "$out/qa"
& $godot --headless --path . --script res://tests/check_compile.gd
$env:LH_SUITES = "whiteout"
& $godot --headless --path . res://tests/test_runner.tscn
py .claude/skills/last-haul-maps/scripts/check_look.py scenes/maps/whiteout
```

## Review record

| Area | Date | Reviewer | [Checklist](../AssetProduction/QUALITY_CHECKLIST.md) | Captures | Draw calls | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| Borealis surface buildings | 15 December 2026 | Codex | A–D sampled, E–F partial | 11 pairs plus details | 1,619 → 1,702 at A01 entrance | Full populated traversal, every room and power profile, target GPUs and higher resolutions remain unverified. |

| Grounded realism | Silhouette | Materials | Surface detail | Lighting | Scale | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | 2 | 2 | 1 | 1 | 2 | 2 | 1 |

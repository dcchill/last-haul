# Field equipment

[Before](before-issue.jpg) / [All 29 items](issue.jpg) / [Reverse](reverse.jpg) / [Stitching](stitching.jpg) / [Helmets](helmets.jpg) / [Inventory cells](cells.png)

The 17 December 2026 pass covers the five helmets, five body armor pieces, ten rigs and nine backpacks outside the [JCC set](../jcc/README.md). It includes the Whiteout Overseer and the Collector's pack. The [generator](../../../tools/loot/field_gear.py) uses the JCC millimetre patterns, suspension and hardware. Item definitions, protection, storage, loot, thermal controls and pickup trigger dimensions stay unchanged.

## Construction and matching Godot views

Compare the [JCC stitching](../jcc/stitching.jpg), [helmet details](../jcc/helmets.jpg), [standalone rig](../jcc/recon_front.jpg), [pack](../jcc/patrol_back.jpg) and [crouching assault kit](../jcc/assault_crouch.jpg). The [Station 07 desk](../../Woodlands/station07/after-desk.jpg) supplies the construction reference. Use the lower [wear comparison](../wear/clothes-pair.jpg) for pack fabrics.

* The leather vest has a bound placket and riveted closure tabs. The soft vest uses wide tension bands. The recovery carrier retains sand webbing and the heavy shell overlaps three graphite plates above its belt. The slashes use the [field print sheet](../../../assets/loot/field_stamps.png).
* A layered rig trades its shoulder harness for short attachment tabs. The carrier clears its front panel. [Cut patterns](../../../tools/loot/jcc_sewing.py) keep lockstitch inside the rolled edges on both versions. Pockets vary with the load, from elastic shell loops and narrow tool sleeves to flapped magazine pouches.
* Packs use compression webbing, reinforced boots, zipper pulls and separate lumbar pads. The bedroll compresses under the lashings. Handles and metal edges catch wear, while dirt collects below the bindings. The sling has its own diagonal strap when worn alone. Layered packs share the existing shoulder harness.
* The steel pot has a rolled lip and sweatband. The aramid shell has an ear skirt, rails and a recessed mount. Open helmets fit a separate chin cup when worn. The five HAHA sensor wells follow the folding bridge above smoked glass. Redline keeps its amber lens and twin strokes. The Overseer's insulated skirt closes around a stamped B03 seal.

| Loadout | Worn views | More views |
|---|---|---|
| Ballistic, plate and hiking pack | [Front](patrol_front.jpg) / [Back](patrol_back.jpg) | [Before](before-patrol_front.jpg) / [Head](patrol_head.jpg) |
| Steel, chest rig and sling | [Front](recon_front.jpg) / [Back](recon_back.jpg) | [Before](before-recon_front.jpg) / [Head](recon_head.jpg) |
| Leather, road rig and salvager pack | [Front](road_front.jpg) / [Back](road_back.jpg) | [Before](before-road_front.jpg) / [Vest alone](vest_front.jpg) |
| HAHA, soft armor, militia rig and frame pack | [Front](militia_front.jpg) / [Back](militia_back.jpg) | [Head](militia_head.jpg) / [Soft armor alone](soft_front.jpg) / [Frame alone](haul_back.jpg) |
| Trader | [Front](trade_front.jpg) / [Back](trade_back.jpg) | [Sling alone](sling_front.jpg) / [Crouched](sling_crouch.jpg) |
| Hunter and survivalist pack | [Front](forest_front.jpg) / [Back](forest_back.jpg) | [Survivalist rig](light_front.jpg) |
| Overseer, salvager rig and Collector pack | [Front](salvage_front.jpg) / [Back](salvage_back.jpg) | [Head](salvage_head.jpg) |
| Redline assault | [Front](assault_front.jpg) / [Back](assault_back.jpg) | [Before](before-assault_front.jpg) / [Head](assault_head.jpg) / [Crouch](assault_crouch.jpg) / [Step](assault_step.jpg) |
| Redline recovery and recon | [Recovery](recovery_front.jpg) / [Recon](scout_front.jpg) | [Militia pack](scout_back.jpg) |
| JCC carrier with hunter rig | [Standing](mixed_front.jpg) / [Crouch](mixed_crouch.jpg) | [Step](mixed_step.jpg) |
| Redline carrier with JCC support rig | [Standing](support_front.jpg) / [Crouch](support_crouch.jpg) | [Back](support_back.jpg) |

The [Redline NPCs](npc_near.jpg) retain their skinned shirts beneath removable equipment. Compare [before](npc_before.jpg), [aiming](npc_aim.jpg), [crouched](npc_crouch.jpg), [looted](npc_looted.jpg) and [militia scavs](npc_scavs.jpg). The [FIELD OS](field.jpg) uses the same meshes in [inspection](display.jpg). Bunker pickups show [approach](approach.jpg), [before](before-near.jpg), [near](near.jpg), [flashlight](flashlight.jpg) and [floor detail](floor.jpg).

## Checks and cost

Godot 4.7.2, Vulkan Forward+, RTX 4090. The bunker harness requested 1600 by 900 offscreen. Godot reported an 11520 by 6480 viewport at scale 1 in both runs. The saved gameplay images are reduced to 1920 pixels wide. Each fixed view used 40 warmup and 100 measured frames. Times are milliseconds. See [before](before-timings.json) and [after](timings.json).

| View | Draws | Primitives | CPU render | GPU render | Mean | p95 | p99 | Worst | Video MiB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Patrol before | 77 | 449633 | .418 | 3.403 | 3.499 | 3.600 | 3.648 | 3.794 | 2349 |
| Patrol revised | 63 | 538393 | .363 | 3.442 | 3.527 | 3.624 | 3.643 | 3.645 | 2351 |
| Assault before | 78 | 333634 | .396 | 3.303 | 3.394 | 3.511 | 3.567 | 3.575 | 2561 |
| Assault revised | 58 | 599066 | .375 | 3.481 | 3.570 | 3.690 | 3.859 | 3.864 | 2450 |

The three-NPC near view rose from 88 draws and 363849 primitives to 98 and 594248. Memory includes assets already loaded by that point. The bunker emitted shader instance buffer allocation errors and seven leaked texture handles on exit in both runs. These timings are provisional. Crowded raids, cold load, lower-end hardware, outdoor dusk and fog, flashlight-only lighting, post-processing disabled and exhaustive animation and clothing combinations remain unverified. A rigid harness keeps its shape when dropped. The 40 px cells show the limits of identification on the Collector's two-cell footprint.

* The audit found one surface and zero floor offset for each inspection mesh. The 29 items total 584328 full-detail triangles, ranging from 9078 to 42442. [Packing](../../../tools/loot/pack.gd) requests native LODs. The 48 meshes include 15 alternate panels, three chin harnesses and one sling strap. The build produced 39 sewing maps and 58 icon images.
* The focused field, JCC, scav looting, helmet and Redline tests passed 1071 checks. All 572 scripts compiled. Both form tests passed. The asset catalog reported zero errors and 16 warnings. See [credits](../../../assets/loot/CREDITS.md).
* The full material check reported 9 failures in 26167 checks. The graphical verifier reported 11 in 6154. They concern the Redline cap, wrap and gloves, Rook ammunition, HR70 rocket and airframe kit. None concern the 29 items. The historical gallery and its global fingerprint manifest remain snapshots. The shared runtime source changes invalidate those old hashes.
* [Checklist](../../AssetProduction/QUALITY_CHECKLIST.md) scores are 2 for realism, silhouette, materials, surface detail, scale and cohesion, 1 for lighting coverage and performance. Release review remains open.

## Rebuild

Run the [loot audit](../README.md#editable-sources-and-rebuild) first. Use the same Godot executable and graphical arguments as the [JCC build](../jcc/README.md#rebuild-just-this-set). Keep the original comparison files.

```powershell
$rows = (Get-Content -Raw .tmp/loot_audit/inventory.json | ConvertFrom-Json).PSObject.Properties
$ids = $rows | Where-Object { $_.Value.category -in @('armor','rig','backpack','helmet') -and $_.Name -notmatch 'jcc_' } | ForEach-Object { $_.Name }
py -B tools/loot/studio.py @ids
py -B tools/loot/weather.py @ids
& $godot --headless --path . --script res://tools/loot/pack.gd
& $godot --headless --path . --import
& $godot @display res://tools/icons/bake_item_icons.tscn -- ($ids -join ',')
& $godot --headless --path . --import
& $godot @display res://tools/loot/jcc_sheet.tscn -- field
& $godot @display res://tools/loot/jcc_review.tscn -- field
& $godot @display res://tools/loot/jcc_review.tscn -- field assault motion
& $godot @display res://tools/loot/jcc_review.tscn -- field mixed motion
& $godot @display res://tests/screenshot.tscn -- redline res://.tmp/redline
```

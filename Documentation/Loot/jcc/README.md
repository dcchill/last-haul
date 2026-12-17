# JCC standard issue

[Full set](issue.jpg) · [Reverse views](reverse.jpg) · [Rig stitching](stitching.jpg) · [Helmet details](helmets.jpg) · [FIELD OS](field.jpg) · [Device screen](display.jpg)

This set is the [gold standard for new and revised armor](../../ArtDirection/LAST_HAUL_ART_BIBLE.md#armor-quality-standard) across factions. Use the inspection sheets for construction and finish. Use the worn views below to judge fit, scale and clearance. Keep the design specific to the wearer.

These 26 items use original meshes built from the supplied concept sheet. The [Federal Shield](../../Lore/JCC_Federal_Shield_Flat.png) supplies both the embroidered badge and subdued stencil. The H-7 family follows the high ear cut, swept nape and short brow in the FAST SF photographs from [Gibson & Barnes](https://gibson-barnes.com/products/ops-core-fast-tactical-helmet-sf-super-high-cut-black) and [Atomic Defense](https://www.atomicdefense.com/products/ops-core-fast-sf-high-cut-maritime-helmet-system). The H-9 visor and mandible are JCC additions.

## Try a loadout

In the developer console, run `items jcc` to search. Use `give` with an ID below, then equip the items from inventory or the settlement stash. These commands supply the patrol loadout.

```text
give helmet_jcc_h7e
give armor_jcc_pc3
give bag_jcc_bp2
```

| Outfit | Equipment | Godot views |
|---|---|---|
| Recon | H-7, CR-1, BP-1 | [Front](recon_front.jpg) · [Back](recon_back.jpg) · [Head](recon_head.jpg) |
| Patrol | H-7E, PC-3, BP-2 | [Front](patrol_front.jpg) · [Back](patrol_back.jpg) · [Head](patrol_head.jpg) |
| Assault | H-9, PC-4, CR-3, BP-4 | [Front](assault_front.jpg) · [Back](assault_back.jpg) · [Head](assault_head.jpg) · [Crouch](assault_crouch.jpg) · [Mid-stride](assault_step.jpg) |
| Light carrier | PC-2, BP-3 | [Front](light_front.jpg) · [Back](light_back.jpg) |
| Hydration | G-2, H-2 | [Front](hydration_front.jpg) · [Back](hydration_back.jpg) · [Head](hydration_head.jpg) |
| Respirator | R-4, CR-2 | [Front](respirator_front.jpg) · [Back](respirator_back.jpg) · [Head](respirator_head.jpg) |

The [item definitions](../../../data/items.json) use existing slots, armor, storage and medical behavior. The R-4 and G-2 each occupy headwear, which excludes a helmet. H-2 is a small backpack with an empty reservoir. MK-3 and TQ-1 use the existing treatment system. The plates, electronics and pouches are inventory objects. The H-7E optics are stowed, the spare tablet has a static screen and the chemlights have glowing materials without local lights. No new radio, night vision, water or plate-swapping systems are included. Weight, value, storage and protection are provisional. Loot pools, traders and NPC spawns are unchanged.

## Construction and finish

The [helmet](../../../tools/loot/jcc_head.py) has a raised fabric loop field, edge trim, interior pads, split retention strap and nape dial. Recessed [side rails](../../../tools/loot/jcc_rails.py) wrap the high cut. A three-point [shroud](../../../tools/loot/jcc_shroud.py) carries the folding optics bridge. The H-7E adds wired cups and a boom mic. Loose helmets rest on a side rail or cup.

The [carrier and rig patterns](../../../tools/loot/jcc_carriers.py) have shaped plate bags, woven loops, padded shoulders and separate slides and closures. With both equipped, the rig clips to the carrier in place of the magazine panel. [Packs](../../../tools/loot/jcc_packs.py) use a common shoulder harness when worn alone. The loaded combination follows the neck-to-pelvis axis through a crouch. [Field equipment](../../../tools/loot/jcc_tools.py) includes machined housings, sunken displays, pull tabs and zip tracks.

The [shared 1024 px print sheet](../../../assets/loot/jcc_issue.png) preserves the artwork proportions. Curved badges use the distance along the surface of the patch. The [generator](../../../tools/loot/jcc_common.py) checks each marked triangle for distortion below 1%. The maximum local difference in horizontal and vertical scale was below 0.01% on the final curved panels and 0.17% across all checked prints before projection. Oblique views foreshorten the panel in perspective.

The finish uses local contact shading, faded cloth, grit near hems, scratched coating, worn hinge edges and cleaner optical glass. Compare small equipment with the lower [equipment image](../wear/goods-pair.jpg) and the [Station 07 desk](../../Woodlands/station07/after-desk.jpg).

### Rig and carrier stitching

Compare the [corrected seams](stitching.jpg) with the [archived first pass](stitching-before.jpg) at the same magnification. In the first pass, outlines projected from the front and back traced the edges of overlapping parts. This left stray loops around snaps, doubled seams under the webbing and uneven thread on curved straps.

The [sewing generator](../../../tools/loot/jcc_sewing.py) now lays out the fabric pieces individually. It measures stitches along each path at a nominal 4.1 mm spacing, wraps the pouch sides and follows the shoulder straps over the bend. Look for a shallow channel around the flaps and short rows on the folded tabs. Thread stays clear of hardware and printed marks. Follow the [material standard](../../ArtDirection/MATERIAL_STANDARDS.md#armor-stitching-and-markings) when comparing other armor.

All 12 standalone and mounted carrier and rig meshes use these patterns. The other nine sewing maps retain front and back projections. The change reuses the existing 1024 × 2048 maps and cloth UVs, adds no mesh surfaces or triangles and leaves the insignia UVs intact. The studio export writes temporary `*.seams.json` files alongside the mesh arrays for `weather.py`.

## Asset inventory

Bounds are for the inspection pose, including straps and attachments. The second triangle count is for the combined carrier and rig configuration. The standalone pack harness adds 1,672 triangles. Each of the 33 resources uses one mesh surface. The packer requests Godot mesh LODs above 1,000 triangles. Meshes, sewing maps, shared print and two icon sizes add approximately 23.2 MiB of source assets.

| Model | ID | Width × height × depth in mm | Triangles |
|---|---|---:|---:|
| H-7 Combat Helmet | `helmet_jcc_h7` | 231 × 270 × 269 | 34,088 |
| H-7E Modular Helmet | `helmet_jcc_h7e` | 262 × 287 × 333 | 45,898 |
| H-9 Heavy Helmet | `helmet_jcc_h9` | 252 × 270 × 276 | 43,896 |
| PC-2 Carrier | `armor_jcc_pc2` | 406 × 472 × 438 | 17,602 / 12,446 |
| PC-3 Operator | `armor_jcc_pc3` | 414 × 472 × 438 | 20,282 / 11,470 |
| PC-4 Assault | `armor_jcc_pc4` | 643 × 477 × 438 | 29,546 / 18,246 |
| A-3 Plate | `jcc_a3` | 254 × 240 × 52 | 516 |
| S-2 Soft Armor Insert | `jcc_s2` | 274 × 155 × 33 | 3,064 |
| CR-1 Recon Rig | `rig_jcc_cr1` | 434 × 457 × 400 | 11,446 / 8,656 |
| CR-2 Field Rig | `rig_jcc_cr2` | 480 × 457 × 435 | 16,978 / 14,188 |
| CR-3 Support Rig | `rig_jcc_cr3` | 490 × 460 × 458 | 14,346 / 11,556 |
| BP-1 Daypack | `bag_jcc_bp1` | 357 × 396 × 246 | 21,522 |
| BP-2 Patrol Pack | `bag_jcc_bp2` | 382 × 476 × 265 | 19,846 |
| BP-3 Field Pack | `bag_jcc_bp3` | 407 × 563 × 307 | 25,548 |
| BP-4 Hauler | `bag_jcc_bp4` | 436 × 629 × 348 | 30,860 |
| R7 Radio | `jcc_r7` | 74 × 191 × 64 | 9,452 |
| FIELD OS Tablet | `jcc_tablet` | 262 × 138 × 37 | 11,820 |
| GPN-14 Night Vision Goggles | `jcc_gpn14` | 113 × 60 × 121 | 10,646 |
| R-4 Respirator | `jcc_r4` | 257 × 254 × 264 | 26,558 |
| G-2 Goggles | `jcc_g2` | 194 × 98 × 232 | 12,214 |
| MK-3 Med Kit | `med_jcc_mk3` | 226 × 165 × 115 | 5,178 |
| Utility Pouches | `jcc_pouches` | 251 × 156 × 102 | 7,062 |
| H-2 Hydration Pack | `jcc_h2` | 272 × 381 × 189 | 7,200 |
| TQ-1 Tourniquet | `med_jcc_tq1` | 139 × 64 × 49 | 3,680 |
| Yellow Chemlight | `jcc_chem_yellow` | 17 × 153 × 17 | 2,252 |
| Red Chemlight | `jcc_chem_red` | 17 × 153 × 17 | 2,252 |

## Verification

[Approach at 3.6 m](approach.jpg) · [Pickup at 1.36 m](near.jpg) · [Floor detail](floor.jpg) · [Flashlight with bunker practicals](flashlight.jpg)

The studio sheets use the interactive inspection renderer. Worn views use a temporary profile in the bunker with a cool fill for the player. The floor views disable that fill. The [timings](timings.json) compare the same fixed camera with three different loadouts. Godot 4.7.2 Forward+ on Intel Iris Xe reported a 2000 × 1125 viewport at 1.0 scale, with 1600 × 900 captures. Each sample followed 40 warmup frames and measured 100 frame intervals with VSync disabled.

| Metric | Unequipped | Patrol | Assault |
|---|---:|---:|---:|
| Mean frame time | 21.27 ms | 21.90 ms | 22.07 ms |
| p95 / p99 | 23.35 / 25.34 ms | 23.31 / 23.59 ms | 23.95 / 24.62 ms |
| Worst frame | 26.88 ms | 24.30 ms | 24.63 ms |
| CPU / GPU render | 1.07 / 20.17 ms | 0.97 / 20.94 ms | 1.11 / 20.94 ms |
| Draws / primitives | 44 / 239,673 | 53 / 491,674 | 58 / 569,810 |
| Video / texture memory | 1101.76 / 923.80 MiB | 1113.00 / 930.86 MiB | 1215.01 / 1009.52 MiB |

The measurements cover the whole scene with each complete outfit. The assault sample includes cached assets from the tablet and earlier outfits. The bunker reported shader instance buffer errors before equipping gear and seven leaked texture handles on exit. These conditions limit confidence in wider performance estimates. Outdoor fog, dusk, flashlight in complete darkness, a post-processing toggle, motion at 5 m, all outfit and weapon combinations, multiplayer density and cold load times remain unchecked.

| Check | Result |
|---|---|
| JCC material, bounds, icon, save and equipment tests | 270 checks passed. All six changed icon pairs rebaked successfully. |
| Stitching | All 488 paths across 12 maps passed the checks for self-crossings, collapsed segments and map margins. The generator rejected deliberately invalid samples for all three cases. |
| Compile and source review | 572 game scripts compiled. Catalog check reported 0 errors and 16 existing review warnings. All marked meshes passed the distortion check. |
| Material suite | 22 failures in 26,175 checks on Redline equipment, Rook ammunition, HR70 and airframe kit materials. |
| Graphical item verifier | 37 failures in 6,159 checks on the same other families, including two icon paths. |
| Earlier inventory, profile, helmets, scav gear and player body run | 5 failures in 6,872 checks on player strafing and HAHA thermal mode. |
| Earlier full game suite | Stopped at the bunker menus after the sandbox blocked test saves. The narrower gameplay suites ran with a writable disposable profile. |

## Rebuild just this set

Use the [loot toolchain](../README.md) from the project root with Python, NumPy, SciPy and Pillow. The inventory audit and transfer arrays are temporary. The two review scenes write into this directory. Use a graphical Vulkan session for baking and captures.

```powershell
$godot = '.\Godot_v4.7.2-stable_win64_console.exe'
$items = (Get-Content -Raw data/items.json | ConvertFrom-Json).items
$ids = $items.PSObject.Properties.Name | Where-Object { $_ -match '^(helmet_|armor_|bag_|rig_|med_)?jcc_' }
& $godot --headless --path . --import
& $godot --headless --path . res://tools/loot/review.tscn -- audit
python -B tools/loot/studio.py @ids
python -B tools/loot/weather.py @ids
& $godot --headless --path . --script res://tools/loot/pack.gd
& $godot --headless --path . --import
$display = @('--path','.','--position','-5000,-5000','--resolution','1600x900','--disable-vsync')
& $godot @display res://tools/icons/bake_item_icons.tscn -- ($ids -join ',')
& $godot --headless --path . --import
& $godot @display res://tools/loot/jcc_sheet.tscn
& $godot @display res://tools/loot/jcc_review.tscn
& $godot @display res://tools/loot/jcc_review.tscn -- assault motion
$env:LH_SUITES = 'art_direction,scav_gear'
$env:LH_TESTS = 'jcc'
& $godot --headless --path . res://tests/test_runner.tscn
```

# Supplied armory

The Arms Dealer sells the eleven builds and their ammunition. The Gunsmith sells the removable parts. Weapon crates can also yield the new builds, ammunition, PMAGs and VZOR-4. See the [catalog](../../../../data/armory.json), [asset inventory](../inventory.csv) and [rebuild instructions](../../../../tools/weapons/armory/README.md).

[![Original inventory with eleven builds, 34 removable parts and four ammunition types](inventory.jpg)](inventory.jpg)

The current set has 42 removable parts. See the [separation and lens review](../Fidelity/armory.md) for individual triangle counts, fixed modules and factory comparisons. The sheets on this page document the original import.

## Rates and damage

Damage is the game's base hit value with standard ammunition. The damage scale retains existing ammunition modifiers. The compact 9 mm builds trade damage for handling. The VSS hits slightly harder than the Val with a smaller factory magazine. The bolt rifles trade high damage for slow cycling. These values are balance choices and still need raid playtesting.

| Build | Cartridge | Capacity | Game RPM | Damage | Basis |
| --- | --- | ---: | ---: | ---: | --- |
| GHM9G Custom | 9 mm | 33 | 450 | 34 | Full auto in game. The rate is a balance choice. [B&T manual](https://bt-usa.com/wp-content/uploads/2024/07/GHM9-Manual.pdf#page=6) |
| SLR AR-15 | 5.56 NATO | 30 | 480 | 46 | Assumed a semi-auto 5.56 build. [Colt family reference](https://www.colt.com/wp-content/uploads/2023/02/ar-15_semiautomatic_rifle__carbine.pdf#page=7) |
| AS Val | 9×39 mm | 20 | 900 | 49 | Upper end of the [800–900 range](https://old.weaponsystems.net/weaponsystem/AA04%20-%20AS%20Val.html) |
| VSS Vintorez | 9×39 mm | 10 | 900 | 53 | [VSS cyclic rate](https://weaponsystems.net/system/263-VSS%20Vintorez) |
| CheyTac M200 | .408 CheyTac | 7 | 30 | 138 | Two-second manual cycle. [CheyTac catalog](https://cheytac.com/wp-content/uploads/2026/03/MIL-Catalog-2026.pdf#page=2) |
| L115A3 | .338 Lapua Magnum | 5 | 40 | 112 | 1.5-second manual cycle. [British Army specifications](https://www.army.mod.uk/learn-and-explore/equipment/small-arms-and-support-weapons/l115a3-long-range-sniper-rifle/) and [Soldier](https://soldier.army.mod.uk/media/dq0hd3fx/soldier-oct-2015.pdf#page=45) |
| M249 Field | 5.56 NATO | 100 | 800 | 43 | Midpoint of the 650–950 range in [US Army TC 3-22.249, table C-1](https://rdl.train.army.mil/catalog-ws/view/100.ATSC/4BEFBB3D-7A12-4E22-97A6-50E841CF90C3-1495568587177/tc3_22x249.pdf#page=154) |
| M249 Para | 5.56 NATO | 100 | 800 | 41 | Same M249 family rate. Field and Para distinguish the two supplied configurations in game. |
| FMG-9 | 9 mm | 31 | 480 | 31 | Full auto in game. The rate is a balance choice. [Magpul prototype sheet](https://media.cdn.lexipol.com/pdfs/Magpul-FMG9-Info.pdf#page=5) |
| QBZ-191 | 5.8×42 mm | 30 | 750 | 47 | [Australian Army DATE entry](https://date.army.gov.au/equipment/qbz-191) |
| QBZ-97 | 5.56 NATO | 30 | 650 | 45 | Family estimate using the [MCIA handbook, A-3](https://info.publicintelligence.net/MCIA-ChinaHandbookAppendices.pdf#page=3). Used the supplied folder identification for the DG-56 mesh. |

Semi-auto and bolt-action RPM values set the shortest game interval between shots. Neither action has a fixed automatic cyclic rate. The new ammunition items are 9×39 mm subsonic, 5.8×42 mm ball, .338 Lapua Magnum and .408 CheyTac.

## Fit and handling

Unload before detaching or replacing a magazine. Loose rounds stay in the inventory system. Fit a compatible magazine before reloading. Val and VSS magazines interchange and set capacity to 20 or 10. The SLR and QBZ-97 share magazines. The two M249s share drums. The three AK PMAG finishes replace the standard AK-47 magazine in its existing animated socket. Removing an optional PMAG restores the original AK magazine.

The Field and PARA holographic sights fit top rails and accept a removable riser. Both M249 magnifiers use the raised PARA hinge and provide a fixed 3× view behind compatible dots, including the VZOR-4. Each sight works alone. Removing it returns its riser and magnifier to inventory. The three pieces move together when repositioned on a rail. The SLR, QBZ-191 and both M249s have removable paired iron sights. The SLR and QBZ-97 have removable factory muzzle fittings. The FMG sight handle, SLR light and foregrip, long rifle optics and other fitted accessories have separate inventory models. The Val and VSS integral suppressors have separate meshes. Their muzzle slots stay closed.

The importer retains the supplied color, normal and material maps and derives edge and recess masks for the game's finish treatment. Close views show wear on exposed corners, handled grips, magazine faces and sight housings. The mounts, magazine pivots and sight axes use the supplied geometry. Hand motion uses existing weapon profiles. The source pack came from the project owner. Redistribution rights remain unverified.

## Detachable optics review

The supplied Field housing and riser retain 4,779 and 2,954 triangles respectively. The raised PARA magnifier contributes 11,438 triangles. The split adds one separately rendered part to each factory setup. The Field now uses the scope viewport during magnified aim. Frame time changes remain unmeasured.

The first contact audit found gaps on the AK side mount and Hornet. Lowering the unraised Field housing by 2 mm cleared both. The [repeat fit audit](optics/fit.csv) screened 380 builds across 18 hosts. Its automated bounds checks do not establish visual clearance at every stop. The [Woodlands aiming checks](optics/ads.csv) measured a maximum offset of 0.43 pixels at 1024 × 576.

| Setup | First-person view |
|---|---|
| Factory M249 | [Field](optics/00001.jpg) and [PARA](optics/00002.jpg) |
| M4 with rotated VZOR-4 | [Alone](optics/00003.jpg) and [with Field magnifier](optics/00004.jpg) |
| M4 with Field holo | [Alone](optics/00005.jpg), [low 3×](optics/00006.jpg), [raised 3×](optics/00007.jpg) and [generic 3×](optics/00008.jpg) |

## Woodlands verification

Open the [ready, aim and reload captures](handling.jpg) and [interior and pickup captures](world.jpg) for all eleven builds. The last handling row shows the yellow PMAG on the AK. These sheets use downsampled Godot frames. Pickup views use an inspection camera above the loose item.

Godot 4.7.2 Forward+ ran at 1920×1080 on an RTX 4090. Each build went through a save round trip, equip, aim, reload and single shot. Each shot consumed one round and used the expected cooldown. The 150-frame idle samples compare the same Woodlands view. The SLR had the most draw calls in the first pass at 1,475 against 1,461 for Parallax. One concurrent run showed severe stalls on the L115 and M249s. On repeat those three averaged 2.35–2.40 ms with 3.24–3.29 ms p95, against Parallax at 2.48 ms and 3.53 ms p95. Memory totals include previously loaded builds. These samples do not establish performance on lower-end hardware, under sustained fire or across weather conditions.

The attachment, weapon, weapon part, inventory, Parallax and thermal suites passed 19,771 checks. All 631 scripts compiled. The loot audit found geometry, both icons and shop access for all 49 additions. Rebuilding from the 12 supplied imports reproduced all 45 GLBs and their metadata byte for byte, with identical decoded texture pixels. Godot reported old attachment UID fallbacks, navigation warnings and retained resources at test shutdown.

The grip suite exercised 23 weapons and 305 assembled pairs. The M4 with vertical grip and MCX with angled grip still exceed the moving body wrist tolerance. Both failures reproduced on the original weapon code at the same distances, 21.97 and 20.42 mm. Full finger contact through interrupted animations and every possible accessory combination still need visual review.

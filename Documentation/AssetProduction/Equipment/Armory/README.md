# Supplied armory

The Arms Dealer sells the thirteen builds and their ammunition. The Gunsmith sells the removable parts. Weapon crates can also yield the original eleven builds, their ammunition, PMAGs and VZOR-4. See the [catalog](../../../../data/armory.json), [asset inventory](../inventory.csv) and [rebuild instructions](../../../../tools/weapons/armory/README.md).

[![Original inventory with eleven builds, 34 removable parts and four ammunition types](inventory.jpg)](inventory.jpg)

The armory catalog has 58 removable parts. See the [separation and lens review](../Fidelity/armory.md) for individual triangle counts, fixed modules and factory comparisons from the original import.

## Native textures

The [Woodlands comparison](native-textures.png) pairs the old and restored player views at identical pixel scale. The [verified source packs](../Fidelity/recovery.md) supplied 36 maps at 4096², 54 at 2048² and three at 1024² across nine builds. The [converter](../../../../tools/weapons/armory/build.py) now keeps native resolution up to 4096 per side. The two AKs already had their 4K sheets. The FMG-9 and VSS retain their 2K originals. Project-authored finishes and art without a matching higher-resolution source remain unchanged. The original redistribution restrictions still apply.

| Build | Restored sheets | Extra scene texture memory |
| --- | --- | ---: |
| GHM9G | 4K shared set | 32 MiB |
| AS Val | 4K exterior and internals, 2K stock and magazine | 88 MiB |
| M200 and L115A3 | 4K rifle and scope sets | 64 MiB each |
| M249 Field and Para | 4K shared artwork at both existing paths | 64 MiB each |
| QBZ-191 | 4K body and magazine | 64 MiB |
| QBZ-97 | 4K body and 2K magazine | 40 MiB |
| SLR | Fifteen 2K sets and the 1K dust cover | 108 MiB |

The [matched measurements](native-review.csv) cover 150 warmed frames per view in Godot 4.7.2 Forward+ on an RTX 4090 at 1080p High. The scene totals include all loaded textures. Draw calls matched for each pair. The restored views averaged 2.22–2.63 ms per frame. Concurrent tests affected timing, especially startup. The JPEGs add 495 MiB on disk. Lower-memory GPUs and populated raids remain untested.

The [Station 07 desk](../../../Woodlands/station07/after-desk.jpg) and [equipment wear comparison](../../../Loot/wear/goods-pair.jpg) guided the close review. The M249 cover shows finer scratches during reload. The difference on the darker QBZ surfaces is subtler in shade. Each build completed the save round trip and twelve raid captures, including Station 07 and floor pickup. The inventory capture showed FIELD OS, so it does not establish rotating inspection quality.

After the GHM9 pilot, the [dimension test](../../../../tests/test_weapons.gd) caught the 90 remaining reduced maps. All 132 checks passed after import. A second conversion reproduced all 93 replacements and six existing AK maps byte for byte. Geometry and surface reports matched for 24 assemblies and 139 loose parts across default and four custom part finishes. The six gameplay suites passed 85,107 checks. Navigation and shutdown diagnostics remain open. The material and inventory checks both reported the same seven missing sewing or wear bindings on the Redline cap, wrap, gloves and Rook ammunition.

## AKS-74U

The [4K retest in Woodlands](aks74u-4k.jpg) shows the factory sights and the directly fitted compact holographic sight at three positions. Godot 4.7.2 on an RTX 4090 at 1080p High measured 2.32 ms mean, 2.79 ms p95 and 1,463 calls in the factory view. The focused weapon and attachment run passed 66,424 checks including old saves, part swaps and sight clearance.

The AKS-74U and AK-105 take optics directly on their railed covers. Older saves and Gunsmith designs keep their sights and absorb the old mount into the receiver. The compact stock, pistol grip, 30-round magazine and PBS suppressor all fit the AK-105. The AK-105 folding stock, pistol grip, brake and magazine fit the AKS-74U. Both use the existing 5.45×39 ammunition and AK motion clips. Unload before exchanging magazines. Suppression follows the PBS. The two AK-105 handguards do not fit the shorter AKS-74U. Its handguard remains fixed.

[Factory builds in Woodlands](aks74u-comparison.jpg) · [Swapped builds](aks74u-swaps.jpg) · [Blender profiles](aks74u-profiles.jpg) · [Empty and tactical reloads](aks74u-motion.jpg) · [Rail positions](aks74u-opticpair.jpg)

The left column shows the AKS-74U. The right column shows the AK-105, except in the reload sheet, which shows the AKS-74U from four angles. The mixed AKS-74U uses the AK-105 brake, magazine, stock and grip with a VZOR-4 on its own rail. The earlier mixed AK-105 capture shows all four AKS-74U parts and the retired rail. The rail review shows a compact holographic sight and a VZOR-4 with a 3× magnifier.

The supplied `krinkov-aks-74u/source/AKSU-74_final.fbx` contains the separate accessories and the tan furniture. The [import](../../../../tools/weapons/armory/README.md#aks-74u) uses its matching color, normal, metallic and roughness maps at the supplied 4096 × 4096 resolution. The three compressed maps with mipmaps occupy about 42.7 MiB, up from 10.7 MiB at 2048². Occlusion is neutral. The folded display variant and its unrelated maps are excluded. The author and redistribution rights remain unverified. Keep the source private and hold public release pending clearance.

The first Godot view showed a solid rear blade obscuring the post. A narrow channel in the Blender mesh exposes the post below screen centre in the [matched retest](aks74u-sights.jpg). The two magazine widths measured 29.7 and 24.3 mm in the imported art. The motion test checks each against its own mesh. Older AK-105 saves regain the three newly separated parts once. Removing them now persists. Its complete empty weight and price remain 3.18 kg and 3,050.

Godot 4.7.2 measured 54,112 triangles across eight surfaces on the AKS-74U and 17,825 across seven on the AK-105. Every surface had tangents, a normal map and LODs. Automatic detail retained 8,499 triangles at 18.81 m and 8,497 at 18.26 m respectively. The initial 2K review in Woodlands High at 1080p on an RTX 4090 measured 2.34 ms mean, 2.89 ms p95 and 1,463 calls for the AKS-74U. The AK-105 measured 2.99 ms, 4.01 ms and 1,462 calls. Concurrent work limits timing comparisons.

The seven weapon, inventory and trading suites passed 85,775 checks. The expanded weapon and part tests passed 67,274 checks on repeat. The loose parts retained geometry, normal maps and LODs in all four finish checks. The wider run reproduced 19 grip failures and ten script errors with the previous catalog and scripts. Navigation and exit resource diagnostics remain open. Network playback, lower-end hardware, close inspection of the small stock lettering and finger contact during interrupted actions still need review.

## AK-105

Choose **Optic** in [Modify](ak105-slots.jpg) to fit a sight directly to the 49.1 mm high rail. The [Godot comparison](ak105-optics.png) shows the compact holographic sight on the left and the VZOR-4 with a 3? magnifier on the right after saving and loading. Rows show the nearest, default and farthest positions, then the view from the hip. Loose rails refund 295 scrip each.

In Modify, use **Handguard** for the factory or short guard, **Under rail** for a foregrip and **Pistol grip** for the trigger hand. The [factory lower rail](ak105-vertical.webp) accepts 16 grips and hand stops. The [short handguard](ak105-short.webp) uses the existing compact AK artwork. Switching to it returns the longer HERA grip to inventory. The RK3A joins the two 5.45 pistol grips on the AK-105. Earlier saves and Gunsmith designs recover the factory guard once. Removing it now leaves the slot empty after loading.

The 1,763 triangles of the supplied `HAND_GUARD` retain the 4K maps. The factory rifle still totals 17,825 triangles, 3.18 kg empty and 3,050 in value. All eight surfaces have tangents, normals and LODs. The short guard moved forward 5 mm to meet the collar. The [reload comparison](ak105-contact.png) shows the first RK3A test on the left and the corrected AK-105 hand pose on the right.

Godot 4.7.2 Forward+ on an RTX 4090 at 1080p recorded 1,463 calls and 490 MiB of scene textures on the factory rifle. The short guard, vertical grip and RK3A recorded 1,467 calls and 508 MiB. The 150-frame samples averaged 4.06 and 3.59 ms respectively with other work running. The seven suites passed 87,493 checks before the final fit corrections. The retest passed 68,391 checks including hand contacts, saved designs and fit options. Navigation and shutdown warnings remain open. Network play and lower-end hardware remain unverified.

The player supplied `ak-105/source/ak105spraypainted.fbx` and five texture maps. Creator and redistribution rights remain unverified. The [import](../../../../tools/weapons/armory/README.md#ak-105) preserves the original UVs, worn sand paint, normal map and packed occlusion, roughness and metallic channels. Only the seated magazine remains. The inverted spare, its exposed rounds and the binder were removed.

[Woodlands comparison with the AK-47](ak105.jpg) · [Empty reload from four angles](ak105-reload.jpg) · [Sight correction](ak105-ads.jpg)

The [texture comparison](ak105-4k.png) shows 2K on the left and the restored 4K maps on the right at the same camera positions. Godot 4.7.2 loaded the 4096 × 4096 albedo, normal and packed material maps on all seven surfaces. The albedo matches the supplied JPEG byte for byte. The normal and packed maps use the armory's quality 98 JPEG encoding. On Woodlands High at 1080p, reported texture memory rose from 454 to 486 MiB. Both runs recorded 1,462 draw calls. The five GLBs were unchanged and 599 focused checks passed.

The rear notch hid the post in the first Godot capture. Raising the front sight mesh restored the post just below screen centre. The AK-105 uses the AK-47 pose, draw and shot clips, hand profiles and reload logic. Model transforms, magazine rotations and hand weights matched across 1,998 samples per rifle at 120 Hz covering sprint, inspection, clearing, empty reload and both tactical reloads. The magazine and action have their own attachment points.

Before separating the stock, grip and brake, Godot 4.7.2 imported 17,825 triangles across four surfaces with tangents, normal maps and LODs. The distance sweep retained 8,917 triangles at 18.26 m. Woodlands High at 1080p on an RTX 4090 averaged 3.07 ms per frame with 1,459 calls for the AK-105 and 2.51 ms with 1,467 calls for the AK-47. Other tests ran concurrently, so the timings do not isolate weapon cost. The review also covered Low in rain, Station 07, pickup, third person and a save round trip. Network playback and lower-end hardware remain unverified.

The focused weapon and catalog run passed 59,423 checks, including loading, firing, alternate reload selection, magazine removal, save restoration and sight clearance. The nine-suite run recorded 31 failures in 82,315 checks. The same 19 grip failures, 12 missing reliability profiles, ten script errors and shutdown diagnostics reproduced with the pre-import code and catalog. These issues remain open.

## SLR attachments

The Gunsmith offers a PEQ-15, a SureFire EDC1 and a paired option that places one device on each side. The SLR also accepts a CQB stock, skeletonized pistol grip, BCM foregrip and GEMTECH ABYSS suppressor. The receiver keeps its original stock and grip surfaces in separate nodes named `FactoryStock` and `FactoryGrip`. Preserve these names when rebuilding so each upgrade hides only the matching factory surfaces.

The player supplied `new_attachments/ar-15/source/AR15.fbx`, `new_attachments/peq-15/source/PEG15_Close.fbx` and the accompanying texture folders. Creator credits and redistribution rights remain unverified. Blender 4.5.17 exported the selected meshes with their UVs. The PEQ gloss and specular maps were converted to approximate roughness and metal response.

Run `godot --path . res://tools/weapons/raid_review.tscn -- OUTPUT rifle_slr slr_kit studio roundtrip` with an absolute output directory. Godot 4.7.2 showed 108,209 triangles on the fitted rifle before LOD, up from 100,007 on the factory build. The paired setup passed the save and rail tests. The stock joint closed after a 13 mm placement correction in the model preview.

## Rates and damage

Damage is the game's base hit value with standard ammunition. The damage scale retains existing ammunition modifiers. The compact 9 mm builds trade damage for handling. The VSS hits slightly harder than the Val with a smaller factory magazine. The bolt rifles trade high damage for slow cycling. These values are balance choices and still need raid playtesting.

| Build | Cartridge | Capacity | Game RPM | Damage | Basis |
| --- | --- | ---: | ---: | ---: | --- |
| AK-105 | 5.45×39 mm | 30 | 600 | 44 | Game balance with the AK-47 animation clock |
| AKS-74U | 5.45×39 mm | 30 | 600 | 41 | Game balance for a quicker, less accurate compact build |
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

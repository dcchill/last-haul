# Operator equipment and saved kits

In the bunker wardrobe, choose a slot or click a visible garment or piece of equipment. Drag to rotate. Use **Equipment** for owned gear, **Fabric** for finishes and **Saved kits** to name or recall a build. Move loose purchases from carried bags to the stash for fitting. The wardrobe also sees physical bunker containers. Review the projected changes and use **Equip changes** to commit. Missing items require a choice or **Skip missing**.

**Movement test** uses the current bunker floor. Walk 3 m, sprint 6 m, crouch for 2 m and open inventory. Close inventory and press Escape to return. For a modifiable equipped gun, **Test at range** uses the existing tier-two gunsmith Range tab. Both require a clean fitting. The range uses its own preview ammunition. Leaving preserves the unfinished gunsmith design.

## Integration decisions

The starting point was `fbad3133`. The first working combination used H-7, PC-4, BP-4, parka and the existing wardrobe. The review adds a helmet module, new leg layer, finishes and a named kit, then repeats the trip with PC-4R and occupied storage.

| Starting capability | Change and authority | Main risk and evidence |
| --- | --- | --- |
| Existing slots, inventory, physical grids and weapon parts | Extend [Loadout](../../scripts/inventory/loadout.gd), [ItemStack](../../scripts/inventory/item_stack.gd) and [InvGrid](../../scripts/inventory/inv_grid.gd). Store wearable leaves under `modules` on disk. Weapons keep their existing format. | Cycle refusal, occupied pouch transfer, grid signals, value, carried mass and restart in [wardrobe tests](../../tests/test_wardrobe.gd). |
| Existing draft, undo, fabric and ID recipes | Extend [Outfit](../../scripts/inventory/outfit.gd) and [Wardrobe](../../scripts/ui/wardrobe.gd). Preview reads temporary parent copies. Applying checks live ownership, changed items and return space before moving anything. | Forced save failure restores parent links, storage, dyes and slots. Undo, redo, cancel, partial recall, repeat apply and stale quotes are covered. |
| Ten original slots and three finishes | Append legs, boots and belt. Keep the original work clothes visible for empty slots. Read old recipes without changing new slots. Preserve the former shirt tint on migration. | Version 2 records garment, mount and finish requests alongside weapon designs. Normalize JSON rail stops and version numbers during recall. Retired module records remain inert. |
| Existing rig, gloves, inspect lighting and turntable | Extend [FieldCloth](../../scripts/art/field_cloth.gd), [ItemModels](../../scripts/art/item_models.gd) and [PlayerBody](../../scripts/player/player_body.gd). [Picking](../../scripts/ui/operator_preview.gd) compares posed regions and mounted mesh bounds on release. | Real first- and third-person views, front, side, rear, helmet, belt, pack and 360° drag. Existing switches and sleeves stay on the original skeletons. |
| Loose goggles and respirator, fixed armor and packs | Allow explicit leaves on H-7, H-7E, B-1 and BP-1 through BP-4 in [items](../../data/items.json). The effective head layer carries existing filter and thermal effects. | Test incompatible sockets, duplicate use and mask-to-visor replacement. The visor adds no ballistic rating. The headset and radio grant no new abilities. |
| Existing bunker, range, trader and extraction rewards | Extend [stock](../../scripts/core/trading.gd), [results](../../scripts/ui/results.gd), [bunker](../../scripts/world/bunker_hub.gd) and [bench](../../scripts/gunsmith/panel.gd). Use the existing deCay reserve and restricted-sale rules for nested contents. | Price, eligibility and acquisition tests, [market tests](../../tests/test_ar_economy.gd) and a [rendered round trip](../../tests/operator_review.gd). Safe mode now suppresses movement XP, including slide, dive and traversal. |

**Apparel / Armor** carries the new physical items. Dispatch and resupply pouches add two and four real cells respectively. Changing parents keeps children and contents together. Detaching a pouch returns it intact to the stash. One successful extraction opens resupply pouches, H-7E and PC-3. Three open H-9, BP-4 and PC-4. Five open PC-4R. Existing loot sources and quest rewards retain their rules. Cosmetics follow profile extraction history. Rook 07 is available immediately, Switchback after one extraction and Night Watch after five. Designs survive physical loss. A recipe never replaces a lost item or buys a substitute.

## Four example builds

These examples share the test profile's starting weapons. Values come from equipped stacks, all usable grid cells and the existing wetness-aware clothing calculation. The normal starter rig is removed for this comparison.

| Example | Selected pieces | kg | Cells | clo | Armor class |
| --- | --- | ---: | ---: | ---: | ---: |
| Recon | Mesh shirt, field trousers, trail boots, boonie, BP-1 | 6.599 | 20 | 0.303 | 0 |
| Contractor | Work shirt, fleece, lined trousers, trail boots, beanie, leather vest, hiking pack, B-1 and dispatch pouch | 10.789 | 31 | 1.828 | 1 |
| Assault | Thermal shirt, shell, field trousers, trail boots, H-7 with G-2, PC-3, BP-2, B-1 and dispatch pouch | 17.119 | 31 | 1.170 | 2 |
| Juggernaut | Mesh shirt, parka, lined trousers and boots, H-7 with visor, PC-4R, BP-4, B-1 and resupply pouch | 25.889 | 50 | 2.653 | 2 |

PC-4R weighs 11.9 kg versus 8.6 kg for PC-4. The armor definitions use reduction coefficients of 0.56 and 0.50. The existing armor resolver determines actual damage. Collar, shoulders and apron share one armor record. Carrier finishes and patches have no gameplay effects. Neither rig nor carrier accepts physical modules.

## Source and authoring record

* [Original operator source](../../tools/loot/operator_kit.py) builds the belt, bound apron, tab, folded trousers and paired boots. It reuses the [JCC](../Loot/jcc/README.md) ear cups, visor and pouch construction. Eleven compressed meshes, eight sewing maps and three original tab images live in `assets/loot`. The PC-4R assembles existing PC-4 geometry and the new apron. Ten item IDs have two baked icon sizes in `assets/ui/items`. No downloaded meshes, photo textures or new third-party licenses were added.
* The tab artwork uses the existing IBM Plex Mono Medium [OFL font](../../assets/ui/type/ibmplexmono/OFL.txt). The [survivor sources](../../assets/survivor/README.md) and [hand credits](../../assets/survivor/hands/CREDITS.md) still apply. Reference photos, animation sources and captures stay local. References included the supplied trouser studies, the [JCC stitching](../Loot/jcc/stitching.jpg), helmet and worn views, the [wear comparisons](../Loot/README.md) and [Station 07](../Woodlands/station07/README.md). The optional video was not used.
* New parents use named `mounts` allowlists in the item definition. Add only unstackable leaf items with an actual acquisition source. Give functional storage a container. Author rigid offsets in `ItemModels._attachment` relative to the product before mounting. Check bare and loaded versions on the rig, as drops and in inspection. Preserve the shared pack harness. Use the existing mesh packer's native LOD generation.
* For a garment, register the clothing slot and material properties. Keep the bind-space atlas and test both body and arms wherever visible. Add supported regions and unlock thresholds in Outfit, then map them to fabric or equipment material channels. Keep hardware, authored wear and leather distinct. Add example combinations to `BUILDS` in the wardrobe suite. Create player recipes through `Outfit.recipe` and resolve them through `recall`.

Rebuild from the root in an imported development checkout. Use a private Godot data directory for review. Keep the generated texture imports with their sources.

```sh
export XDG_DATA_HOME="$PWD/.godot/buildcraft/data"
mkdir -p "$XDG_DATA_HOME" .godot/buildcraft/after .godot/buildcraft/review
uv run --with scipy,numpy,pillow python -B tools/loot/operator_kit.py
godot --headless --script res://tools/loot/pack.gd -- operator
godot --headless --import
godot res://tools/icons/bake_item_icons.tscn -- cloth_field_trousers,cloth_lined_trousers,cloth_trail_boots,cloth_insulated_boots,jcc_belt,jcc_zip,jcc_roll,jcc_visor,jcc_comms,armor_jcc_pc4r
godot --headless --import
```

## Verification

```sh
LH_SUITES=wardrobe,ar_economy,inventory,profile,profile_migration,thermal,items_thermal,weapon_parts,scav_gear,bunker_hub,trading,helmets,compile,service_record,field_case,ui_kit godot --headless res://tests/test_runner.tscn
LH_STUDIO_REVIEW=1 LH_SUITES=wardrobe LH_KIT_CAPTURE="$PWD/.godot/buildcraft/after" godot --resolution 1920x1080 res://tests/test_runner.tscn
LH_OPERATOR_REVIEW="$PWD/.godot/buildcraft/review" LH_MODULES=1 godot --resolution 1920x1080 --disable-vsync res://tests/operator_review.tscn
LH_SUITES=dpm,player_body godot --headless --fixed-fps 60 res://tests/test_runner.tscn
python3 tools/assets/check_catalog.py
```

The graphical review uses a disposable stocked profile and tier-two bench fixture. It buys a pouch, loads a bandage, swaps two named kits, drives movement inputs, fires one preview shot, then enters Perimeter. It moves to an existing loose fuse and calls its pickup interaction. It invokes the extraction result directly, reopens the saved kit and simulates a subsequent death. Only the profile fixture supplies the starting stock and extraction history. The test does not walk to an exit or build the station.

### Performance evidence

Linux, i7-14700K, RTX 4090, Godot 4.7.2 Flathub, Vulkan Forward+, default settings, 1920 × 1080, 80° gameplay FOV, VSync disabled. Each sample uses 80 warm-up frames and 180 post-draw intervals. CPU and GPU refer to mean root viewport rendering time. Static memory and video allocations are Godot counters. Draws are single-frame readings. Wall times include scheduling. All timing columns are in milliseconds.

The control is H-7, PC-4, BP-4, parka and gloves at 21.857 kg on both builds. The expanded run is PC-4R with modules, independent legs and boots, a bandage and the starter rig at 29.107 kg, 60 cells, 2.720 clo. The review uses the actual hub and daytime Perimeter at the same position. The NPC sample holds two seeded scavengers at fixed marks roughly 4 and 26 m away. To repeat the control, omit `LH_MODULES` and run the same review scene on each revision with its own data directory. The table takes the median of each reported metric over three launches per configuration, with two launches per control for the later NPC sample.

| View | Build | Frame median / p95 | CPU / GPU | Draws | Static / video MiB |
| --- | --- | ---: | ---: | ---: | ---: |
| Bunker | Prior | 4.26 / 6.50 | 2.07 / 0.93 | 2,389 | 439 / 1,215 |
| Bunker | Current | 4.22 / 6.77 | 2.13 / 0.92 | 2,389 | 441 / 1,216 |
| Wardrobe | Prior | 4.39 / 7.56 | 2.29 / 0.98 | 2,497 | 449 / 1,385 |
| Wardrobe | Current | 4.15 / 7.47 | 2.27 / 0.96 | 2,510 | 453 / 1,386 |
| Wardrobe | Expanded | 4.32 / 7.90 | 2.32 / 0.98 | 2,512 | 454 / 1,392 |
| Third person | Prior | 4.25 / 8.21 | 1.28 / 0.90 | 1,243 | 626 / 2,173 |
| Third person | Current | 4.22 / 7.67 | 1.27 / 0.90 | 1,243 | 627 / 2,174 |
| Third person | Expanded | 4.65 / 9.74 | 1.47 / 0.90 | 1,261 | 636 / 2,189 |
| First person | Prior | 4.40 / 7.03 | 1.28 / 0.88 | 1,201 | 626 / 2,173 |
| First person | Current | 4.21 / 6.95 | 1.26 / 0.88 | 1,201 | 627 / 2,174 |
| First person | Expanded | 4.68 / 7.88 | 1.35 / 0.88 | 1,201 | 636 / 2,189 |
| NPC pair | Prior | 5.16 / 9.18 | 1.53 / 0.92 | 1,347 | 628 / 2,367 |
| NPC pair | Current | 4.45 / 9.76 | 1.43 / 0.92 | 1,347 | 629 / 2,368 |
| NPC pair | Expanded | 4.32 / 8.83 | 1.32 / 0.92 | 1,347 | 638 / 2,383 |

The expanded third-person medians varied from 4.29 to 5.15 ms across launches, with a headless suite running alongside the slowest one. To isolate gear cost, add `LH_OPERATOR_PAIRS=1` to the expanded command. In one loaded raid the reviewer alternates the standard and heavy equipment twice in ABBA order per camera, with the same finishes and all initial references restored. Across four windows each, third-person median / p95 was 4.59 / 9.15 for standard and 4.17 / 6.64 for heavy. First-person was 4.50 / 8.74 and 4.61 / 8.54 respectively. GPU means differed by under 0.01 ms. The NPC control p95 varied from 7.64 to 10.72 ms on the prior revision. These samples show timing noise and extra third-person draws. They do not establish a portable frame budget.

The last matched launches measured 53.9 and 52.8 ms to construct the panel. Across 32 cached finish changes per launch, median / p95 to the next draw was 12.61 / 16.62 before, 13.24 / 14.80 after and 14.74 / 18.15 expanded. The final expanded pouch toggle run measured 15.58 / 19.44. Thirty open, remove, commit, reapply and close cycles measured 463.20 / 467.68 / 463.20 MiB static memory at start, sampled peak and settled end. Node and resource count deltas were both zero. Existing caches hold 24 recent products and 64 custom icon assemblies. New assets and their imports add 3.62 MiB.

### Checks and open issues

* **Passed** 83,135 headless checks across the listed suites and 660 rendered wardrobe checks. The 1280 × 720 build and product subset passed 163 checks. An isolated save written by the prior revision retained an H-7 at 33 durability, eight rounds, 0.411 fouling, a packed medical kit, stashed R-4, dyes and its old named recipe. A 360° drag left the active tab alone. A subsequent click picked the helmet. The loaded pouch followed both kit swaps and extraction. The next loss removed the equipment while both recipes and Night Watch remained.
* **Corrections verified** The initial side view showed a buried belt and low pack pouch. The adjusted belt follows the pelvis with more clearance and the pouch sits higher. Mask and goggle captures exposed lost StringName keys in pre-JSON previews. The normalized mount keys restored both. The safe course exposed five mobility XP from a slide. Repeating the circuit preserved the character, currency, stats and carried items. The range preserved the real gun and pending work order.
* **Pre-existing checks remain open** The movement and player-body suites had six identical failures on both revisions, covering directional sprint speeds and perspective assumptions (291 prior, 293 current checks). The broader kit tests flagged the existing weapon and infected rematerialization atlases on both. The graphical loot audit flagged the same eight checks on both revisions (6,233 prior, 6,327 current) for Redline cap, wrap and glove finishes, Rook ammo wear and the local AR15 icon source. The acquisition workbook check reported zero errors and 16 existing warnings. Linux reported the unavailable latency extension, existing navigation warnings and shutdown resource warnings, including seven texture RIDs on both rendered builds.
* **Review limits** Trouser and boot variants share the skinned lower-body topology. The close-ups retain the existing pocket depth and folds. Continuous strap contact across every posture, low-end hardware, multiplayer and final art approval remain open. The range is the existing weapon-only simulation. The bunker course uses actual locomotion and encumbrance without raid weather or damage. No map geometry, global lighting, NPC distribution, quest or raid loot table changed.

The local evidence copy is under `.animation-local/operator-review/`. Open `index.html` for the comparison slider and frames. `old3` and `new3` are matched controls, `last` holds the expanded run, `pairs` holds the same-raid test and `after` holds the four builds and equipment details. The raw test and performance reports are in `logs`. Regeneration writes to `.godot/buildcraft/`. These generated views stay out of Git.

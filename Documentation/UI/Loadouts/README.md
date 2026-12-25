# Bunker loadouts and gunsmith

**[Current fitting room and workbench review](Presentation/README.md)** · See the [earlier studio review](Studio/README.md) for Field Kit and previous measurements. The captures below document the first implementation.

In the bunker, choose **Wardrobe & loadouts** in the pause menu or quarters. Right-click equipped gear in [FIELD OS](inventory.jpg) to start at that slot. Turn the operator by dragging, pan vertically with the right button, and zoom with the wheel. **Equip changes** commits the fitting. Displaced items go to the stash with their contents. A container tooltip lists its contents.

The primary and sidearm slots offer the existing quick modification panel. With a completed gunsmith station, **Open gunsmith** targets the equipped instance at the highest available tier. The bench’s **Presets** tab also opens a matching kit’s weapon design for planning. To rebuild a lost kit, assemble the replacement weapon there, then recall the kit. **Skip missing items** requires explicit selection and leaves unresolved slots alone.

## Workbench review

| [Original editor](before_smith_open.jpg) | [Revised editor](after_smith_open.jpg) |
| --- | --- |
| ![The owned optic appears eighth below offers](before_smith_open.jpg) | ![Owned optic first and reachable mounts below the model](after_smith_open.jpg) |

The previous picker hid the mount list and mixed owned parts with offers. The order summary repeated unchanged parts even on a free swap. The revised view keeps the picker and adds visible, focusable mounts, fitting marks, owned-first rows, filters, changed stats and explicit returns. The same weapon stays in view. [Paired mount](after_riser_fitted.jpg) · [Physical bench mode](studio_benchview.jpg)

| Task from first opening the bench with the intended weapon | Earlier actions | Revised actions |
| --- | ---: | ---: |
| Owned optic, initial optic slot | 4 | 3 |
| Available paid optic, initial optic slot | 4 | 4 |
| Owned part on another visible mount | 6 | 4 |
| Parent and compatible child, then review and confirm | 7 | 6 |

Count one open, one per part choice and one per commit button. Changing slots took two selections in the picker and takes one on the mount strip. Excludes optional scroll, camera motion and time to find the station. These are scripted paths, with no additional screen changes after opening. Spending keeps both review and confirmation.

[Preview owned](owned.jpg) → [reopen Marsh light](reopened.jpg) → [assemble](assembled.jpg). Two Godot processes wrote and loaded the favorite and recipe. The second consumed the exact owned optic, retained 11 rounds and 0.31 fouling, and left 1,800 scrip. The [paid alternative](quote.jpg) shows 3,150 plus 315 service. A changed balance invalidated that confirmation.

## Four fittings

Real equipped totals in an isolated, stocked fixture with five extractions. Each kit uses the same starter weapons. Cells include available carried grids. Insulation uses the thermal clothing calculation.

| Kit | Construction and finish | kg | Cells | clo | Armor class | Views |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| Recon | H-7, CR-1, BP-1, Moss shell, Riverbed trousers | 7.97 | 28 | 0.48 | 0 | [Front](Recon_front.jpg) · [Back](Recon_back.jpg) |
| Heavy | H-9, PC-4, CR-3, BP-4, Riverbed parka, Clay trousers | 22.02 | 58 | 2.33 | 2 | [Front](Heavy_front.jpg) · [Back](Heavy_back.jpg) |
| Salvage | Beanie, leather vest, hiking pack, Clay fleece, Moss trousers | 8.62 | 29 | 1.41 | 1 | [Front](Salvage_front.jpg) · [Back](Salvage_back.jpg) |
| Contract | Redline enclosed helmet, field armor, recon rig, patrol pack, Slate shell, Night pine trousers | 15.92 | 28 | 0.53 | 2 | [Front](Contract_front.jpg) · [Back](Contract_back.jpg) |

[Recall Recon over Contract](recall.jpg) · [Cloth selections](cloth.jpg)

The separate raid fixture starts with a paramedic. It [saves First aid](deployment.jpg), deploys in [third person](raid.jpg), checks [first-person sleeves](sleeves.jpg), takes damage, uses treatment, recovers loot and moves to a scripted [extraction](return.jpg). **Return to wardrobe** opens the surviving loadout and [saves Riverbed](unlocked.jpg). The next raid ends in death. Reload retains the patterns and recipes while the physical equipment is gone. The third sortie uses a stash weapon and ends in abandonment. Infected are cleared and the extraction position is scripted.

## State and integration

- [Gunsmith panel](../../../scripts/gunsmith/panel.gd) extends the existing view. WeaponParts still resolves mounts and stats. [Order](../../../scripts/gunsmith/order.gd) still quotes, re-plans and commits. Single free eligible swaps reuse the preview ticket. Paid, batch, AR and personalization work retain review. Failed writes also restore the optic session state. FIELD OS keeps its field restrictions. Existing finish, lists, import/export, range and physical display paths remain.
- [Wardrobe](../../../scripts/ui/wardrobe.gd) drives [Outfit](../../../scripts/inventory/outfit.gd). The session references live items. The [preview](../../../scripts/ui/operator_preview.gd) displays detached copies with a disabled Player in a private viewport. A scratch stash checks returns before a single save. Failure restores the original instances and grids.
- [Profile](../../../scripts/core/profile.gd) adds an optional wardrobe dictionary. Old profiles default to empty. Recipes contain slot IDs, weapon designs and finishes. An already-equipped exact match wins. Ambiguous storage matches require a choice. Exact weapons, top-level bunker containers and stash are supported. Empty requests unequip. Bag contents travel with their original item. Recipes never refill supplies or buy substitutes.
- Riverbed unlocks at one successful extraction and Night pine at five, including prior progress. Application is free. Colors confer no protection. Gloves must be equipped to show a tint. Their trim uses the base tone. Existing plate, faction markings, damage and storage rules stay on the physical items. The optional mannequin was deferred in favor of the isolated operator and existing station displays.

## Asset and rights ledger

| Resource | Source, treatment and status |
| --- | --- |
| [Field cloth](../../../shaders/field_cloth.gdshader) and [rig adapter](../../../scripts/art/field_cloth.gd) | Original procedural patterns, yoke, cuff, shell and parka loft, reinforced field knees and hems. Authored in the project. Uses existing [fibre](../../../assets/loot/wear/fibre.png) and survivor PBR maps. No additional image set or external model. |
| [Buzzcut](../../../assets/survivor/LICENSE.txt) | Existing owner-supplied rig. Commercial clearance remains under review. The body surface has 21,012 vertices and 24,557 base triangles. UV2 adds two bind-space coordinates per vertex. All six importer LOD array entries remain. At most one mapped mesh each for body, view body and hands. No extra skinned draw per dye. |
| Clothing and equipment | Base item data has 16 clothing entries including two rigid devices, 7 helmets, 8 armor entries, 13 rigs and 14 packs. Existing [JCC](../../Loot/jcc/README.md), Redline and civilian items retain their product art and IDs. Clothing shares the active rig. Trousers are cosmetic variants of one cut. No separate pants slot or transferable dye item. |
| External leads | Reviewed [DanlyVostok jacket](https://sketchfab.com/3d-models/low-poly-tactical-jacket-0d883d962375451f8d50f830d3b41380), [arc4de M65](https://sketchfab.com/3d-models/m65-field-jacket-cdf099621d4e45a0897a24281d37cefb) and [Marko1937 clothing](https://sketchfab.com/3d-models/clothing-asset-pack-74d6c1687d764468a9a427732ca664ab). Provenance and fit to the live skeleton were insufficiently verified for import. No third-party downloads or private reference photos are distributed here. |

Initial inspection found a twisted leg silhouette and a weapon that had yet to settle into the hands. The preview now settles the hold before drawing. [Survivor skinning](../../../scripts/art/survivor_model.gd) aligns severely reversed leg frames to the boot and solved segment. Rechecked front, side, rear, first-person and raid views and the motion lab. Headwear uses the head socket. Remaining fit review includes all headwear, moving poses and combinations of stacked gear.

## Measurement and verification

Godot 4.7.2 Flatpak, Linux, Forward+ Vulkan, RTX 4090, Dummy audio. Fullscreen settings selected 3988 × 2243. Evidence is reduced to 1280 wide. The small startup FPS overlay in stills is unreliable. Measurements below use monotonic time.

| Operation | Original | Revised |
| --- | ---: | ---: |
| Warm optic list rebuild, median / p95 of 24 | 57.3 / 73.2 ms | 41.2 / 44.4 ms |
| Open, preview and commit owned optic, median | 211.5 ms | 197.8 ms |
| Open, preview and commit paid optic, median | 210.8 ms | 201.0 ms |
| Stationary third-person raid, mean of two frame-time medians | 8.406 ms | 8.408 ms |
| Same raid, draw calls / video bytes | 509 / 4,827,977,536 | 509 / 4,827,977,536 |

The bench comparison alternated the original panel at `a8539723` and the revised view in one process against the same order service. After warmup, five runs per path summed synchronous open, fit and button-handler work. These exclude rendering waits, player decision time and pointer travel. Cold preview can exceed 200 ms. The raid comparison toggled the body material in place, using two 120-frame samples each after warmup in original, fitted, fitted, original order. P95 was 8.58–9.90 ms original and 9.28–9.34 ms fitted. This isolates the material cost at one station.

Eight wardrobe opens with Heavy recalls took 147 ms on the first open, about 17 ms warm and 1.9 ms per warm recall. The first and eighth Heavy samples reported 470 MiB static and 602 MiB video, 72 draws and 195 then 194 nodes. These are whole-process readings. The preview redraws on change or orbit.

| Check | Result |
| --- | --- |
| 27 headless suites against staged scripts | Pass, 101,184 checks. Inventory, migration, order rollback, stale quotes, budget, capacity, dependency and recovery paths included. |
| Graphical wardrobe, equipped-slot entry, visor, compatibility editor and real station | Pass, 270 checks. Retired fixture IDs were replaced with active service rifle fixtures. A test-only durability definition exercises the optional loose-part wear branch. The visor fixture now selects its required first-person camera. |
| Saved kit and item identity | Pass. Fixed an empty search hiding kits. Duplicate packs require selection. Missing, invalid and retired references, explicit partial apply, nested contents, old profiles, failed writes and repeat apply exercised. |
| Raid and economy | Pass, 37 graphical loop checks, including return and loss. Separate deCay transaction, shipment, auction and recovery probes passed. |
| Attachment fit, weapon scale, animation | Pass, 25,123 builds with zero warnings or failures and 20 switching passes. Scale register checked 170 items. Human motion lab passed 55 checks. No weapon mesh or calibration edits. |
| Layout and input | Partial. Checked focus, Escape, tablet handoff and selections. Apply controls and mount strip fit at 1280 × 720 and 1920 × 1080 at 85% and 105%. Physical controller, comprehensive keyboard traversal and first-time player study untested. |
| Asset catalog and finishes | Catalog passed with 16 existing rights warnings. Material audit failed 7 of 26,331 checks. Reproduced with original renderer. Redline cap, wrap and gloves lack the audit’s sewing and wear bindings. Rook ammunition lacks a wear binding. Original Redline PBR copies retained. |
| Runtime diagnostics | Open. Linux lacks the latency upscaling extension. Existing Everglades UID and navigation warnings remain. Seven texture handles reported at exit also occurred in the original station test. The combined headless run reported 26 objects and five resources at shutdown. A narrower verbose run identified a weapon sound resource. No claim of leak-free extended play. |
| Further coverage | Unverified on other hardware, extended play, multiplayer, every moving fit and every ADS/hand combination. Motion lab used the DPM documentation because the older human-animation README was absent. |

### Reproduce

Run at the repository root with imported resources. Use a fresh capture directory. The harness uses test profiles. The editor comparison comes from `test_compatibility_editors`. [Wardrobe fixtures](../../../tests/test_wardrobe.gd) define the four kits, transactions and saved rifle. [Loop fixture](../../../tests/test_loop.gd) records the raid and optional material timing.

```sh
mkdir -p "$HOME/.cache/lh-review"
LH_SUITES=wardrobe,inventory,profile,profile_migration,build,build_ui,build_world,weapons,weapon_parts,attachments,ar_equipment,ar_economy,ar_display,meridian,meridian_persistence,parallax,trading,survivor,player_body,third_person,helmets,thermal,field_os,ui,bunker_hub,loop,grips LH_RAID_LOAD_TIMEOUT_MS=150000 godot --headless --fixed-fps 60 res://tests/test_runner.tscn -- --test
LH_KIT_CAPTURE="$HOME/.cache/lh-review" LH_COMP_CAPTURE="$HOME/.cache/lh-review" LH_SUITES=wardrobe,weapon_parts,build_world,helmets,bunker_hub LH_TESTS=compatibility_editors,fitting_transaction,earned_cloth,specific_instances,kit_library,assembly,gunsmith_hub,visor_follows,inventory_keys godot res://tests/test_runner.tscn -- --test
LH_KIT_CAPTURE="$HOME/.cache/lh-review" LH_KIT_BENCH=1 LH_SUITES=loop LH_RAID_LOAD_TIMEOUT_MS=150000 godot res://tests/test_runner.tscn -- --test
godot --headless res://tools/weapons/attachments/fit_review.tscn -- "$HOME/.cache/lh-review" --scale --stops --finishes --cycles
godot --headless --fixed-fps 60 res://tools/human/lab.tscn -- check
godot --headless res://tests/decay.tscn
godot --headless res://tests/check_finishes.tscn
python3 tools/weapons/scale/verify.py
python3 tools/assets/check_catalog.py
```

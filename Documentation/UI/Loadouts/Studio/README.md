# Operator, Gunsmith and Field Kit

This earlier review records the first redesign. See the [current visuals and verification](../Presentation/README.md) for the second correction.

**25 December 2026** · Godot 4.7.2 · Linux · Forward+ · RTX 4090

In the bunker, open **Wardrobe & loadouts**. Choose a slot, try an owned item, then select **Equip changes**. Select **Primary** or **Sidearm** to open [Field Kit](modify_open.jpg) or the [completed gunsmith](route.jpg). Field Kit changes real equipment. The gunsmith keeps a draft until assembly.

Drag to turn, right-drag to pan and scroll to zoom. Choose **Close-up** for the current region or a fitted component. **Full body** and **Frame** restore the respective views. On the studio weapon, click a fitted component or use the mount strip. A check marks a fitted part and a dot marks a built-in component. Drag a movable selection along its rail or use the step controls. **Build report** opens a [detailed comparison](report.jpg). **Back to editor** leaves the order unconfirmed.

## Matched gameplay captures

| Before this rebuild | Current |
| --- | --- |
| [![Heavy in the original wardrobe](before_Heavy_front.jpg)](before_Heavy_front.jpg) | [![Heavy with pictured equipment](Heavy_front.jpg)](Heavy_front.jpg) |
| [![Optic browser and the fixed report](before_smith_open.jpg)](before_smith_open.jpg) | [![Optic browser and visible mounts](smith_open.jpg)](smith_open.jpg) |
| [![Inventory modification](before_modify_open.jpg)](before_modify_open.jpg) | [![Field Kit](modify_open.jpg)](modify_open.jpg) |
| [![Text dye choices](before_cloth.jpg)](before_cloth.jpg) | [![Fabric swatches](cloth.jpg)](cloth.jpg) |

These are separate runs of the same fixtures. Instance numbers and instantaneous FPS vary. The review copies are scaled to 1280 or 1600 pixels wide. The private comparison gallery pairs these captures with the owner's local reference files. The repository contains only game captures. Reference numbers below refer to the Part 2 interface folder.

## Fittings and deployment

| Example | kg | Storage cells | Insulation, clo | Class | Views |
| --- | ---: | ---: | ---: | ---: | --- |
| Recon · Moss and Riverbed | 7.97 | 28 | 0.48 | 0 | [Front](Recon_front.jpg) · [Back](Recon_back.jpg) |
| Heavy · insulated parka and hauler | 22.02 | 58 | 2.33 | 2 | [Front](Heavy_front.jpg) · [Back](Heavy_back.jpg) |
| Salvage · fleece, leather and hiking pack | 8.62 | 29 | 1.41 | 1 | [Front](Salvage_front.jpg) · [Side](Salvage_side.jpg) · [Back](Salvage_back.jpg) |
| Contract · Redline, Slate and Night pine | 15.92 | 28 | 0.53 | 2 | [Front](Contract_front.jpg) · [Back](Contract_back.jpg) · [Helmet](portrait.jpg) |

The stocked test survivor has five extracts. [Recall Recon](recall.jpg) shows the changes over Contract before equipping. The four names are player recipes. Gear, storage and protection still come from the physical items.

The separate raid test equipped [First aid](deployment.jpg), checked [third person](raid.jpg) and [first person](sleeves.jpg), took damage, used treatment, recovered loot and [extracted](return.jpg). The player returned directly to the wardrobe and [saved the newly unlocked Riverbed](unlocked.jpg). Death on the next raid and abandonment on the third exercised item loss and persistence. The fixture clears infected and moves the survivor to extraction.

## Assembly evidence

- **Owned.** [Micro Red Dot](owned.jpg) → [inspect](detail.jpg) → [reopen Marsh light](reopened.jpg) → [assembled](assembled.jpg). Two separate Godot launches verified the saved favorite and design. The second fitted the exact stash instance. The rifle retained 11 rounds and 0.31 fouling. Balance stayed at 1,800.
- **Paid.** A [6× quote](quote.jpg) specified 3,150 for parts and 315 for service. Changing the balance invalidated confirmation. A fresh review and confirmation [installed the scope](purchased.jpg), returned the old optic and charged 3,465 once. The 50,000 test balance finished at 46,534 after the deliberate one-scrip change.
- **Personalization.** A mouse-input fixture equipped the helmet and shell, applied Clay, entered the bench from [Primary](route.jpg), selected an owned optic, [previewed a Woodland coat and Tan optic](personal.jpg), then confirmed and [returned](equipped.jpg). The test supplied the name Wren through the submission handler. The [deCay quote](delivery.jpg) reported no eligible scope listing for the seeded market and made no purchase.
- **Other models.** [SLR studio](fitted.jpg) · [physical display](benchview.jpg) · [paint](finish.jpg) · [preset](preset.jpg) · [acquisition list](acquisition.jpg) · [range](range.jpg). The simulated shot changed no profile data. [Sentinel review](sentinel_order.jpg) and [Field Kit](sentinel_modify.jpg) distinguish charged optic instances. [Riser](riser_fitted.jpg) shows a dependent choice and shortage. [Parallax](integrated_optic.jpg) has a fixed optic and stays reference-only.

Counting opening the bench, one selection and each commit press gives three actions for a simple owned optic and four for a paid one. Selecting another visible mount adds one. These counts preserve the [first pass](../README.md#workbench-review) and exclude scrolling and decision time.

## Visual review and corrections

The first captures showed a boxed operator, crowded text, a low-contrast weapon and a static report repeating unchanged values. The first rebuild overlit the face, left little room for the FPS display and made the physical rifle too small. Repeated captures guided lower exposure, a conditional top margin, full-size kit captions, projection-based framing and a quieter background. The first paper target obscured the rifle. It now draws behind the viewport. The final review covered all four kits, both editor routes, the two bench views, the target, orders and raid return.

These are visual judgments for the inspected configurations. The reference games informed layout and interaction. The military gear photos informed the checks of layering, pack depth and sleeve coverage.

| Category | Assessment | Comparison and evidence |
| --- | --- | --- |
| Composition | Meets benchmark | 01 and 06. Heavy stays centered between pictured slots and the selected category, with space around boots and helmet. |
| Typography | Meets benchmark | 11. One heading face and monospaced labels separate the model, mount, price and action. Long names retain tooltips. |
| Character presentation | Meets benchmark | 01, 04 and 06. The same posed rig turns from full-length to visor detail. The hauler and daypack change the rear outline. |
| Weapon presentation | Meets benchmark | 11 and 19. The service rifle fills the width of the stage. The mounted dot remains centered in the close-up. |
| Lighting | Meets benchmark | 04 and 12. Visor reflection, shell edges, rail relief and fabric remain distinct under the shared key and fill. |
| Materials | Meets benchmark | 06 and 12. The patterned coat, worn metal, visor and webbing remain distinguishable at the reviewed distances. |
| Navigation | Meets benchmark | 01 and 18. The selected primary opens the same instance. Both model selection and mount buttons worked. |
| Information hierarchy | Meets benchmark | 11 and 14. Owned options appear first. The review identifies the returned item, amount and remaining balance. |
| Responsiveness | Meets benchmark | 15 and 19. Swatch selection updates the detached rig, and matching search rows keep their controls. See timings below. |
| Customization depth | Meets benchmark | 12, 14 and 15. Separate component finishes, earned cloth, named builds and four different functional kits survived the tested flows. |
| Consistency | Meets benchmark | 01 and 11. Field Kit, Operator and Gunsmith share imagery, selection colors, camera gestures and headers. |
| Polish | Meets benchmark | 04 and 19. Focus brackets leave the material visible. Empty, unavailable, integrated, preview and installed states have distinct feedback. |

## Verification

The [test commands](../README.md#reproduce) use isolated profiles. For the physical scene set `LH_SMITH_CAPTURE` to an existing directory. For the AR optics use `LH_AR_STATION` with `LH_SUITES=ar_equipment` and `LH_TESTS=native_previews`. Run bunker construction tests serially. Concurrent Flatpak sessions can share a process number and conflict on the construction test profile.

| Check | Result |
| --- | --- |
| 27 headless suites | 101,193 checks passed against the staged scripts. |
| Graphical tests | 149 wardrobe and compatibility, 63 bunker station, 61 AR and FIELD OS, 37 raid checks passed. The Sentinel test initially missed its button after the tooltip changed. Restoring the item name fixed selection of the exact unit. |
| Layout | At 1280 × 720 and 1920 × 1080 with 85% and 105% UI scale, both commit buttons and the mount strip fit. |
| Lifecycle | A headless material diagnostic occurred during the bench transition. The stand now reuses an unchanged assembly and retired displays release at frame end. The focused headless retest passed without that diagnostic. |

At 1280 × 720 the same service rifle and loose optic were opened seven times per version in separate processes. Medians exclude the first cycle and measure synchronous work with a monotonic clock. For search, each cycle used seven edits including clearing the query. These samples exclude rendering waits and pointer travel.

| Operation | Before | Rebuilt |
| --- | ---: | ---: |
| Warm wardrobe open | 16.01 ms | 17.03 ms |
| Warm gunsmith open | 78.45 ms | 42.35 ms |
| Preview owned part | 71.43 ms | 37.98 ms |
| Search, median of cycle medians | 17.69 ms | 5.08 ms |
| Same optic list, median / p95 over 24 refreshes | 39.97 / 40.88 ms | 0.27 / 0.42 ms |
| Warm wardrobe static / video memory | 464 / 380 MiB | 467 / 516 MiB |
| After closing both editors | 460 / 308 MiB | 462 / 447 MiB |

The first rebuilt preview took 186 ms. The unchanged-list test measures reuse, not cold validation. Memory figures cover the whole process. The rebuilt editor retained 139 MiB more video memory after closing. Readings stayed at 462 / 447 MiB and 19 nodes across six warm closes. The operator samples the disabled rig at up to 24 Hz when visible, unless reduced motion is active. Static weapons redraw on demand.

The raid fixture alternated the standard atlas and fitted cloth for four 120-frame samples after warmup at 3988 × 2243. Median frame times were 12.19 and 10.97 ms standard, 10.97 and 11.04 ms fitted. Both reported 509 draws and 4,806,547,264 video bytes. This is one stationary comparison, with no claim of a speedup.

Linux extension, Everglades navigation and UID diagnostics remain. Shutdown still reports resources, including seven texture handles in the bunker test and UI audio on immediate exit after buying. See the [asset and rights notes](../README.md#asset-and-rights-ledger) and earlier material audit. No external art was imported. This pass keeps the supported slots and baked-in markings. Independent eyewear, boots, patches and communication slots were not added. Controller-only use, multiplayer, all moving combinations, prolonged play, other GPUs and independent player acceptance remain unverified.

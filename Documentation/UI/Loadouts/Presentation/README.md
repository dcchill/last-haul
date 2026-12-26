# Fitting room and workbench

25 December 2026 · Linux · Godot 4.7.2 Forward+ · RTX 4090 · 1920 × 1080

Open **Wardrobe & loadouts** in the bunker. Choose a slot, try a stored item and use **Equip changes**. Select **Primary** and **Open gunsmith** at a completed station. Pick an owned optic and choose **Apply owned part**. A paid swap adds a separate review and payment. **Profile** squares the weapon to the camera. **Frame** returns to the angled view.

[Full kit](Heavy_front.png) · [Helmet](portrait.png) · [Owned optic](owned.png) · [Assembly review](quote.png) · [First person](sleeves.png)

The private gallery in Downloads, `Last_Haul_Customization_Visual_Review/index.html`, pairs native game frames with the supplied references. Its before frames come from the preceding studio build. Its evidence folder holds logs and local probes. The pack remains outside the project.

## What changed

| Finding | Cause, correction and retest |
|---|---|
| O-01, O-05 | Rotating the same centered stance made the character look rigid. The detached fitting body now offsets the pelvis, solves stepped feet and carries the weapon with a slight lean. Closer framing keeps the boots in view across the twelve outfit views. Raid locomotion keeps its own pose. |
| O-02, O-03 | The shared skin flattened cuffs and trousers. Bind-space folds, compressed cuffs, quilting and cargo detailing follow the skin. The Redline carrier sits lower at the shoulder. Check Contract side, garment and sleeves. |
| O-04 | Broad ambient light flattened the head. Side lighting and helmet framing separate the visor, shell and chin. The underlying face and skin remain simpler than the photographic references. |
| O-06, O-07, O-08 | The slot tiles repeated borders and obscured tints. A single illustrated list now faces owned choices, condition and fitting deltas. A second tint pass reduced excessive icon brightness. Icons approximate fabric patterns. The empty slot now shows bare hands. See the [apparel review](../../../Apparel/README.md). |
| G-01, G-02, G-03 | The same M16 materials showed separation under a lower sky contribution and softer reflections. Kept the source textures and material channels. Compare owned, profile and detail with both K-45 optic close-ups. A narrow reflection remains on the scope. |
| G-04, G-05 | A compact mount strip and directional stat changes replace competing controls. Build report keeps changed values together. The component remains selectable in the model. |
| G-06, G-07 | Moved budget and quantity into Order settings. Review lists returns, cost and final balance. Duplicate guns retain instance numbers. Blocked orders now keep the work order heading. The finish name follows undo and redo. |
| S-01, S-02 | Diffuse locker lighting and a dark work surface replace the bright vertical bands. The two rooms share type, action placement and selection accents. |
| P-01 | The overlay alone could not establish sustained stalls. Profiling isolated synchronous model loading and repeated part filtering. The bench prefetches up to four owned candidates and reuses compatibility hints. A trace isolated another 20 ms in the part browser. Unchanged rows now follow the new trial while changed options rebuild. The Sentinel test confirms the retained control fits the new draft. The existing optional FPS display remains available. |

No replacement meshes, outside artwork or new texture licenses. The new stage, swatches and fabric shading use project code and existing inputs. The [asset and rights ledger](../README.md#asset-and-rights-ledger) still applies, including the survivor clearance review and existing material audit findings.

## Visual review

These are author assessments against the supplied comparisons. Names below identify gallery frames or test methods.

| Gate | Assessment | Evidence |
|---|---|---|
| Operator hero | Meets | Heavy front, side and back retain full boots, visible weight shift and pack depth. |
| Equipment | Meets | Recon, Heavy, Salvage and Contract differ at the shoulders, waist and pack. Portrait and garment show separate webbing, shell and visor edges. |
| Weapon hero | Meets | Owned and profile show receiver wear, stock and handguard. Sentinel and Spectre detail show different rail feet and housings. |
| Art direction | Meets | Portrait and owned keep edges readable against separate stages without changing the gameplay weapon finish. |
| Hierarchy | Meets | Cloth and quote keep the subject visible while showing the pending action and cost. |
| Typography and icons | Meets at tested scales | Scale captures at 720p and 1080p, 85% and 105%, keep mounts and actions inside the window. The smallest secondary labels are dense at 720p. |
| Operator UX | Meets | Routed helmet, shell, Clay and apply sequence. Kit library and fitting transaction cover recall, missing gear, stale sources and full storage. |
| Gunsmith UX | Meets | Assembly, report, purchased and delivery show a free swap, reviewed purchase, returned optic and blocked offer. |
| Cohesion | Meets | Route, personal and equipped share navigation, selection color and focus return. |
| Robustness | Meets for tested routes | Separate process reload retained the exact optic, 11 rounds, 0.31 fouling and 1,800 scrip. Raid, return and unlocked cover extraction and persistent fabric. The loop also tests death and MIA. |
| Performance | Approaching | Raid cost held steady. Rapid assembly still misses 16.7 ms on update frames. Next task is to separate synchronous assembly planning and model attachment from the input frame, then rerun the same stress probe. |

## Timing and coverage

With VSync off and no engine cap, the local playerperf probe waited ten frames and sampled 120 process-frame intervals per activity. Figures are median / p95 milliseconds from the middle of three open and close cycles. They exclude PNG writes and do not measure display latency or GPU time.

| Activity | Previous | Current |
|---|---|---|
| Operator idle | 0.350 / 1.430 | 0.263 / 1.446 |
| Turning | 0.734 / 1.512 | 0.453 / 1.514 |
| Dye every fifth frame | 0.438 / 2.869 | 0.386 / 2.106 |
| Portrait | 0.902 / 1.727 | 0.518 / 1.745 |
| Bench idle | 0.272 / 1.216 | 0.369 / 1.363 |
| Alternate fit and preset every tenth frame | 0.618 / 81.622 | 0.483 / 40.727 |

The rapid sequence peaked at 205.96 ms before and 58.74 ms after. A separate repeat recorded 32.03 ms p95 and 55.83 ms peak. An immediate cold optic preview still took 145 ms and apply took 32 ms. First wardrobe construction took 124 ms, then 16 ms. The two editors use one preview each with the underlying operator paused during bench use. Sampled idle draws fell from 112 to 97 and 145 to 138. Final closed node counts were 18 before and 19 after. Static and video memory after cycles two and three held at 468 and 510 MiB. Three cycles cannot establish long-term stability. See before7 and after8 for this pair. The final probe overlapped headless tests and the absolute timings vary with system load.

In the matched raid the two fitted medians went from 3.457 / 3.452 to 3.462 / 3.446 ms at 508 draws. Final p95 was 5.015 / 3.865 ms. Without the override the final medians were 3.453 / 3.454 ms. An earlier concurrent run slowed both paths, so the comparison uses the repeat with no concurrent graphical probes.

Run the following with a test user directory. For native PNGs set LH_STUDIO_REVIEW=1 and point LH_KIT_CAPTURE, LH_COMP_CAPTURE, LH_SMITH_CAPTURE and LH_AR_STATION at existing writable folders. Use LH_KIT_BENCH=1 for the alternating raid test.

```sh
LH_SUITES=wardrobe,weapon_parts LH_TESTS=kit_library,assembly,compatibility_editors godot res://tests/test_runner.tscn -- --test
LH_SUITES=build_world LH_TESTS=gunsmith_hub godot res://tests/test_runner.tscn -- --test
LH_SUITES=ar_equipment,field_os LH_TESTS=native_previews,weapon_modify_initial_frame,modify_after_embedded_popup godot res://tests/test_runner.tscn -- --test
LH_SUITES=loop LH_TESTS=three_raid_loop godot res://tests/test_runner.tscn -- --test
```

The isolated staged scripts passed 101,193 checks across 27 headless suites. A final seven-suite follow-up passed 70,368 checks. An intermediate copy still had the previous panel and failed the row reuse assertion. The retest verified the staged scripts, shaders and tests byte for byte. Graphical runs covered 156 wardrobe and attachment checks, 68 digital optic and Field OS checks and 37 raid checks. The counts overlap. The last name-field revision received a separate 66-check station run and routed input retest.

Linux latency extension, navigation, UID and shutdown diagnostics remain, including texture handles at station and raid exit. Independent player review, controller-only navigation, multiplayer, 4K, other GPUs, extended sessions and every possible moving kit combination remain unverified.

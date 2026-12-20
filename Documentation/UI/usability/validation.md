# Gameplay validation and regression report

[Audit](README.md) · [Issues](ledger.md) · [UI standard](spec.md) · [Review harness](../../../tools/ui/review.gd)

## Evidence

Captured with Godot 4.7.2 stable, Windows, Vulkan Forward+, RTX 4090, VSync disabled, audio driver Dummy. The harness creates a disposable process-specific save. User data directories were isolated. Review scenes exercise the project's actual screens, models, input projection and game state. Screenshots use staged selections and some synthetic outcomes. The separate journey test performs real settlement. These are developer checks. No first-time participant study was run.

| Surface | Earlier | Revised | What to check |
|---|---|---|---|
| Desktop preferences | [Interface](before/interface.jpg) | [Interface](after/interface.jpg) · [bindings](after/bindings.jpg) | Scale and distance, numeric reading, remapping by action |
| Packing | [Inventory](before/inventory.jpg) | [Inventory](after/inventory.jpg) | Grids keep their locations. The selected weapon has a summary, model and specifications control. |
| Reference | [Guide](before/guide.jpg) | [Index](after/guide.jpg) · [cargo manual](after/manual.jpg) | Search across titles and content. Current key names are derived on open. |
| Treatment | [Exam](before/medical.jpg) | [Exam](after/medical.jpg) · [injured state](after/injury.jpg) | Regional injury and systemic loss can coexist. The selected body part and treatment effects stay explicit. |
| Counter | [Medical](before/market.jpg) | [Medical](after/market.jpg) · [filtered purchase](after/trading.jpg) | Search, quoted costs and result. Bulk sale is absent while filtering. |
| Raid prep | [Desk](before/deployment.jpg) | [Desk](after/deployment.jpg) | Destination, forecast, insertion, known exits and equipment together |
| Navigation | [Chart](before/chart.jpg) | [Chart](after/chart.jpg) | Roads, footprints, notes, fit, orientation and beacon procedure |
| Pause | [Session](before/pause.jpg) | [Session](after/pause.jpg) | Look up current controls without moving the character |
| Settlement | [Extracted](before/results.jpg) | [Extracted](after/results.jpg) | File recovery versus synchronization |
| Shop entrance | [Original stencil](before/clinic_approach.jpg) | [At approach](after/clinic_approach.jpg) · [at reach](after/clinic_counter.jpg) | Dark lettering clears the pipe. The ordinary interaction prompt takes over at the desk. |

The main pairs use 1600 × 900. The original stencil view is 1920 × 810 and already has the redundant service label removed. The earlier raid capture follows the initial binding work and precedes the chart and HUD revisions. Times, weather, visual settling and inventory can vary. [Small layout](after/small.jpg) uses 1024 × 600, 105% desktop and 130% tablet distance setting. [Wide layout](after/wide.jpg) uses 1920 × 810 with reduced motion and effects. Nine projected sample points across the display returned within 0.00014 tablet pixels in the reviewed runs. This tests the coordinate transform, not physical mouse accuracy or all possible aspect ratios.

### Journey and advanced sessions

* **Fresh journey** — [test_loop](../../../tests/test_loop.gd) passed 26 checks. The test deletes only its runner profile, creates a paramedic through the creator, enters the bunker, deploys, applies a deterministic melee hit, checks directional feedback and bleeding, opens Navigation and Medical, applies a carried bandage, searches a reachable container and transfers loot. The first raid extracts. Home actions sell salvage, purchase and use a suppressant. Later raids test death, persistence, re-equipping and abandonment. To isolate those transitions the test clears infected, moves the player to test points, seeds a recoverable item and triggers death explicitly. It does not walk a route or test live enemy pressure.
* **Advanced session** — [facility](after/management.jpg) · [modified weapon](after/bench.jpg) · [purchase](after/trading.jpg). The review supplies materials and a tool, advances a test clock through real construction, fits an owned optic to an M4, completes two upgrades and reloads the save. It opens tier three management and the parts panel, then buys a bandage under an active search. The capture verifies that sufficient funds are spent and the query survives. The completed bench displays current services and parts fee. The earlier fixture displayed the commissioning cost again. Separate PC tests cover blocked unfinished and remote access, a live local link, explicit archival and duplicate exchange protection. The established character is a generated fixture.
* **Regions** — Actual raid startup, player camera and tablet captures in [all four active regions](README.md#environmental-review). The probe uses invulnerability for repeatable screen review. The injured capture adds low health, thirst, instability and fatigue, then briefly enables real damage for a left arm hit. It does not change a player save or production balance.
* **Review limitations** — A first pass on the existing capture tool stopped at a retired HELIX refresh call. The corrected baseline and revised hub runs reached their end markers. Some early combined invocations stalled during scene transitions. The journey now allows initial raid setup before abandonment through pause. The tablet transition test waits for scene and physics frames around teardown. The original random first container could be behind a counter. Its replacement checks reach and line of sight and still requires the live transfer UI to open.

### Assets and physical readability

The [art bible](../../ArtDirection/LAST_HAUL_ART_BIBLE.md), [Woodlands](../../Woodlands/README.md), revised [Station 07 entrance](../../Woodlands/station07/after-door.jpg), [wear comparison](../../Loot/wear/goods-pair.jpg) and [quality checklist](../../AssetProduction/QUALITY_CHECKLIST.md) informed the review. The eight shop boards use their original physical mount and aged finish. Only their lettering changes. No additional collision, sign mesh or hovering vendor tag is needed.

Two previously missing air cargo thumbnails used placeholder world geometry. The [workshop generator](../../../tools/loot/workshop.py) builds a sealed transport tube with collars, markings and closures, and a rigid handle-and-latch repair case. The existing material and bake pipeline supplies the worn finish, contact edges, print and icon variants. These are closed packages. Item IDs, contents, pickup rules and combat values stay unchanged. The reported full meshes are 10,398 and 5,132 triangles respectively, plus native levels of detail. That is more geometry than the former placeholders. Their isolated frame cost has not been measured.

[At approach](after/cargo_approach.jpg) · [nearby](after/cargo_near.jpg) · [case inspection](after/kit_airframe.jpg) · [tube inspection](after/rocket_hr70.jpg). The cargo route stages loose items near the clinic solely for camera review. The production bunker receives no items. The 701-item audit, scoped icon bake and catalog test cover registration. Recheck distant LOD, very dark rooms and lower-spec GPUs separately.

## Performance

Single matched 1600 × 900 runs, 100 post-draw intervals per measured state. Values are earlier → revised. CPU and GPU are mean main viewport render times in ms. The frame column includes scheduling and subviewport work. Draws, primitives and video memory are end-of-sample counters. Navigation here is the bunker survey archive. These figures do not measure a populated raid, the item meshes in isolation or minimum hardware.

| State | Mean ms | p95 ms | p99 ms | CPU ms | GPU ms | Draw calls | Primitives | MiB |
|---|---|---|---|---|---|---|---|---|
| Title | 4.17 → 4.17 | 4.96 → 4.64 | 5.10 → 4.82 | 0.06 → 0.05 | 0.05 → 0.06 | 16 → 16 | 174 → 174 | 296.7 → 296.7 |
| Bunker | 8.32 → 7.25 | 9.45 → 8.08 | 9.78 → 8.55 | 4.86 → 4.26 | 1.33 → 1.15 | 6849 → 6833 | 770307 → 769911 | 1060.6 → 1065.4 |
| Inventory | 8.12 → 7.94 | 9.22 → 9.34 | 10.39 → 10.02 | 4.57 → 4.51 | 1.68 → 1.71 | 7025 → 7011 | 765884 → 765097 | 1159.2 → 1162.7 |
| Navigation | 8.13 → 7.33 | 9.21 → 8.22 | 9.68 → 8.30 | 4.68 → 4.21 | 1.68 → 2.00 | 6904 → 6890 | 762961 → 762563 | 1160.7 → 1164.2 |
| Stowed | 8.45 → 7.32 | 9.44 → 8.51 | 9.92 → 9.17 | 4.88 → 4.33 | 1.34 → 1.80 | 6843 → 6827 | 770004 → 769608 | 1166.5 → 1169.9 |

Inventory p95 rose by 0.12 ms. Its largest sample rose from 10.64 to 13.40 ms. The archive and stowed samples show higher main viewport GPU time. Later states retain around 3.5 MiB more video memory. Both tablet viewports suspend on stow. Background work, warm caches and the shader allocation errors below limit attribution. These observations do not establish a speedup.

## Regression results

Godot console results are per invocation. Suites overlap. Do not add their counts. The working tree was already in active development and weapon code changed during review. A temporary parse error in the concurrently added rail controls was gone on recheck. The post-integration compile, UI run and advanced workbench capture include those controls.

| Run | Outcome |
|---|---|
| Script loader | 653 scripts compiled with zero failures at recheck |
| UI, UI kit, overhaul, FIELD OS, evidence reader, third person, build, build world and build UI | 4,629 checks, zero assertion failures. Includes the new search, alert, binding, sprint and guide tests. Exit diagnostics reported eight ObjectDB instances and three resources still in use. |
| Fresh journey | 26 checks, zero failures. Three real Everglades deployments in a disposable profile. |
| Profile, trading, build, build UI, build world, survival, map availability, bunker hub, creation, HELIX | 3,797 checks, zero assertion failures. Includes all eight real counter interactions and blocked sightlines. Dummy renderer and physics cleanup diagnostics include leaked resources. |
| Inventory, weapon parts and attachments | 14,479 checks and a later 13,814 checks, zero assertion failures in both. Assertions and attachment data changed between runs. The later run started before integration of the latest rail UI. |
| Vehicle, vehicle use, aircraft | 493 checks, zero failures at a fixed 60 Hz. No hardware pilot evaluation. |
| deCay | Dedicated scene passed reload, trades, assembly, auction and NPC settlement, migration and recovery. |
| Two local co-op peers | The host and guest both reported success in the raid trade scenario, including contested pickup and host-first extraction. Separate co-op checks reported 111 checks and one Badlands population bounds failure. No separate machines or live microphones. |
| DPM and free aim | 325 checks, six failures. Omnidirectional speed ordering and five perspective or aim-axis assertions in DPM. The solver test injects intent and bypasses local sprint key handling. The separate third-person and sprint input tests passed. |
| Grips, AI, reliability and machines | 3,237 checks, 19 failures. Three origin or wrist failures, two enemy behavior failures, 13 missing weapon reliability profiles and one passive body-change check. The body reach test also called reset on a null object. |
| Broad project runner | Incomplete. A run launched before the interface edits was stopped after stalls and repeated thermal errors involving a freed object. In addition to the above groups it recorded 53 map-scene and 14 room-layout failures, including surface stability and Everglades bathroom fixtures. Its original loop search failure was reproduced and addressed in the test setup. This run crossed working-tree changes and cannot establish fault attribution. |

### Remaining issues

1. **Rendering.** Both comparable hub runs emitted 2,246 shader-instance buffer allocation errors each. The advanced bench route emitted 2,453 allocation and 564 duplicate-instance errors. The captures rendered, but correct shading for every instance is unverified. Leave the shared rendering budget unchanged pending a separate renderer pass.
2. **Failed assertions and teardown.** Investigate the groups above, navigation-edge merge warnings, object/resource leaks and the interrupted broad run. The focused results do not constitute an all-green regression suite. Do not tune movement, reliability, populations or AI to make interface tests pass.
3. **Playability.** Walk every entry, exit, staircase and interior with human players under poor light and weather. The four active zones were sampled at spawn. The three frozen maps received source review only. Evaluate live enemy pressure, quest chains, actual radio and subtitle timing, unfamiliar keyboard layouts, hardware controllers, longer sessions, 4K and lower-spec devices. The screenshots cover selected states. They cannot rule out clipping in every localization, inventory, pinned app combination or modded item name.
4. **Capability gaps.** Generic furniture crafting, radio and medical actions are placeholders. A centralized faction reputation system is absent. The interface keeps the implemented alternatives and existing disclosures without adding progression rules. Analog on-foot movement and a complete controller-only path remain outside the verified controls.

### Reproduction

From the project root, set a disposable APPDATA and LOCALAPPDATA on Windows. Use the console executable as `godot` below. Run the script and suite commands in a clean environment without unrelated suite filters.

```powershell
godot --headless --path . --script res://tests/check_compile.gd
$env:LH_SUITES='loop'
godot --headless --path . res://tests/test_runner.tscn
$env:LH_SUITES='ui_overhaul,ui_kit,field_os,third_person,evidence_reader,ui,build,build_world,build_ui'
godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
Remove-Item Env:LH_SUITES
godot --headless --path . res://tests/decay.tscn
godot --headless --path . res://tests/coop/checks.tscn
py -B tests/coop/run.py 2 --godot (Get-Command godot).Source --raid --trade
godot --path . --resolution 1600x900 --disable-vsync res://tools/ui/review.tscn -- .tmp/review/hub hub counter
godot --path . --resolution 1600x900 --disable-vsync res://tools/ui/review.tscn -- .tmp/review/raid everglades fast stress
godot --path . --resolution 1024x600 --disable-vsync res://tools/ui/review.tscn -- .tmp/review/bench advanced fast large
godot --path . --resolution 1280x720 --disable-vsync res://tools/ui/review.tscn -- .tmp/review/cargo cargo
godot --path . --resolution 1280x720 --disable-vsync res://tools/ui/review.tscn -- .tmp/review/survey woodlands fast survey
```

The review tool also accepts `fronts fast` for both camera positions at every shop, `hub fast reduced` for reduced effects and `hub fast large` for maximum scale. Replace the survey region with `badlands` or `whiteout` for the other views. The full hub run collects the 100-frame samples. The fast flag omits those timings. Set LH_TEST_TRACE to 1 to see each suite method start.


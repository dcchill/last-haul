# B03 field review

15 December 2026 · [Encounter and radio design](Overseer.md) · [Quality checklist](../AssetProduction/QUALITY_CHECKLIST.md)

![First person at the B03 visibility range during the perimeter call](validation/overseer/first.jpg)

## In-engine inspection

| View | Observations |
| --- | --- |
| [Approach](validation/overseer/approach.jpg) and [valley](validation/overseer/valley.jpg) | The instrument heads, open stair, steel supports, signage and marked hoist gap identify the range. The rail leaves a clear view over the campus. |
| [Nearest playable distance](validation/overseer/near.jpg) and [profile](validation/overseer/profile.jpg) | The supplied snow garment, enclosed visor, short mantle, articulated side braces and red sensor read against the ridge. Inspect hand alignment in motion as well as in these stills. |
| [Observation](validation/overseer/radio.jpg) and [arm fault during treatment](validation/overseer/repair.jpg) | Compare the upper-body pose and amber coupling indicators. Speech and actuator cues use separate players. |
| [First person](validation/overseer/first.jpg), [third person](validation/overseer/third.jpg) and [B03 interior](validation/overseer/interior.jpg) | The strip stays above the weapon and outside the center sightline. The opaque backing maintains contrast against sky, snow and corridor lighting. |
| Low at dusk with fog and post effects off | [Approach](validation/overseer/dusk-approach.jpg), [close](validation/overseer/dusk-near.jpg), [incoming call](validation/overseer/dusk-first.jpg), [chase camera](validation/overseer/dusk-third.jpg) and [recovered helmet on the player](validation/overseer/dusk-worn.jpg). The visor covers the starter head and the collar tucks into the shirt. The red lamp and orange railing remain visible against blue haze. |
| [Original valley frame](validation/overseer/valley-before.jpg) and [repeat](validation/overseer/valley-after.jpg) | Matched map review camera away from B03. No pre-construction capture exists at the dedicated B03 camera. |

These are Godot captures. The photo fixture holds the character for inspection, stages the injury and selects transmissions. The receiver, rendered rig and HUD are live. They are separate from the moving headless encounter tests. The reference set was [Woodlands](../Woodlands/README.md) and [revised Station 07](../Woodlands/station07/README.md).

| Grounded realism | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | 2 | 2 | 1 | 1 | 2 | 2 | 1 |

Provisional visual review by Codex. Fine handling wear on the range uses shared materials. Flashlight-only conditions and a neutral studio review remain open. The supplied helmet remains part of the corpse skin when the independent item is taken. Player head fit across other outfits and continuous pose transitions remain visual risks. The captures show the day exterior, dusk and lit interior. They do not certify clipping across all animations.

## Acceptance evidence

The files below retain the test output and measurements. Repetitive engine diagnostics are omitted. Multiple scenarios repeat setup assertions.

| Exercise | Result and scope |
| --- | --- |
| [Direct hit](validation/overseer/os_attack5.txt) | 101 checks passed. Helmet reduction, instantaneous warning, hostile latch, competing crews, observed shelter, interrupted withdrawal, all seven component faults, actuator cue, corpse and profile round trip. |
| [Deliberate aim](validation/overseer/os_ads5.txt) | 100 checks passed, extending the [earlier 90 checks](validation/overseer/os_ads4.txt). Sustained, brief, interrupted and lowered aim, survey suspicion, terrain and building occlusion, evidence aging, shared report, combat and recovery. |
| [Proximity and escape](validation/overseer/os_escape5.txt) | 59 checks passed. Confirmed neutral at 100.1 m and immediate warning at 99.9 m, threshold and recovery, actual movement from the landing into B03, unobserved removal, silence and rejected redeployment. An [earlier close approach](validation/overseer/os_escape3.txt) also passed 56 checks. |
| [Independent receiver](validation/overseer/rx_final2.txt) | 24 checks passed. A second sender queues independently. Global and local reception, interruption, duplicate and spacing checks, expiry, cancellation, invalid owner, missing audio, mute, subtitle timing, spectrum response, idle state and bus release. Measured normalized peak 0.820. |
| [Presentation](validation/overseer/os_photo4.txt) | 12 checks passed. Rig and deployment, three HUD views, suppression when UI is open, captions off with reduced motion and a new impression in the shared snow pool. |
| [Low at dusk](validation/overseer/os_dusk2.txt) | 13 checks passed, including equipping the standalone helmet on the player. |
| [Selected project suites](validation/overseer/os_target.txt) and [native rerun](validation/overseer/os_target2.txt) | 6,497 checks passed in each run across FIELD OS, Whiteout, inventory, profile, Parallax and audio. |
| [Full shift](validation/overseer/os_ridge.txt) | 10 checks passed. The raid reached its MIA deadline at 3,000.1 s with the original commander active. He observed, searched, patrolled and watched, travelling up to 18.79 m from his post. |
| [Script compilation](validation/overseer/compile.txt) | 465 scripts compiled with zero failures after the shared Raid dependency fix. |
| [Native squad integration](validation/overseer/os_director.txt) | 100 checks passed with the Windows native extension loaded. All six allied groups stored the player's observed position in native group memory. Seven opposing groups were excluded. The harness counts native records separately from temporary character bodies. |
| [Map review](validation/overseer/os_after2.txt) | 100 synchronized tiles and zero empty tiles. 886 local paths, 15 insertion snaps, 4 actor routes, 1,004 surface probes and 1,204 scenery probes passed. Both runs recorded 21 overlying hits. |

The roll 13 deployment found all six stops. The commander at approximately (−282.3, 212.17, −82) saw the exposed insertion about 545 m away and retained that observation after cover. A separate probe placed the observer behind a confirmed terrain collision. Every allied shift member received the snapshot. Opposing squads were excluded and the roster stayed fixed. Geometry, hostility, evidence, item transfer and terminal states are asserted directly. The scripted fixtures reposition the test player, control ADS and injury timing, deplete four magazines and force the optional roll. The actual shot, cycle refusal, reload duration, health floor, medical spend, movement, damage, corpse search grid and save reload use game code.

The hoist descent landed at about 207.91 m elevation with unchanged health. A separate ordinary 6 m fall cost health. An invalid destination exercised retry throttling and abandonment. A repeat initially took the stairs because an earlier, unrelated investigation [left 7.65 s of gate cooldown](validation/overseer/os_attack4.txt). The isolated fixture now advances the cooldown before testing that link. Gameplay retains the original fallback. A visible interior arrival prevented removal, including on a long final tick, and the player could still defeat the commander inside. The recovered key passed both existing credential checks. The optional cuffs were forced for transfer coverage. Their random drop frequency was not sampled statistically.

The long run used a protected observer, the rolled Borealis weather and 10 physics ticks per second. After 30 s the observer was held behind terrain so a neutral patrol could continue. No steps skipped the raid clock. The commander logged 10,001 player scans, 19,901 sight rays and 246 path queries over the shift. The queries totalled 1.452 s. The trace shows the actor returning between the 210 m floor and 212 m platform via shared access. A slower underground observer trial was stopped after its five-minute sample. The long run and matched performance comparison used the original crew implementation before the concurrent native AI integration. Use `LH_LEGACY_SCAVS=1` to select that crew implementation for comparison.

## Project checks and remaining coverage

The [broad regression run](validation/overseer/regression-partial.txt) was stopped after four failures as memory use rose. Perimeter spawned 13 scavengers against an expectation of 10. An infected brute skipped its charge. The Galil reliability profile check failed. A synthetic thermal simulation took 3,084 µs per tick against a 1,000 µs guard while other tests ran. A [thermal suite rerun](validation/overseer/thermal.txt) after the Raid compile fix recorded 2,436 µs and failed the same guard. The other 16 thermal checks passed. These failures are outside the dedicated Whiteout scenarios. Their causes have not been established here. No unrelated balance or test expectations were changed.

The map emitted navigation edge-merge warnings in both baseline and repeat runs. Jolt also reported job pool pressure in some builds. While the native scav extension was being rebuilt, some launches warned about a missing DLL. After the director was connected to Raid, two conflicting private fields in its body script prevented Raid from compiling. The rename restored compilation. The native integration run above checks the working extension. The director, native simulation, its activation in Raid and the native squad lookup in the commander were added concurrently in the shared workspace.

Coverage is strongest at B03. Door availability across all facility states, every ledge and shelter, a moving observer during a storm, extended faction battles, all HUD transitions, audio intelligibility on different speakers, other languages and a packaged build remain unverified. The catalog check reported 0 errors and 12 warnings, including the pending source review for MSH-010.

## Matched performance

[Baseline](validation/overseer/os_before.txt) · [Initial integration](validation/overseer/os_after1.txt) · [Compressed textures](validation/overseer/os_after2.txt)

Godot 4.7.2 stable, Forward+ Vulkan, Intel Iris Xe, High at 1280 × 720, scale 1.0, post effects on, no frame cap or VSync. Populated Whiteout, roll 13, rock shelter, clear day, short route review. Each fixed view has 150 measured frames after warm-up. CPU and GPU are the viewport render counters in milliseconds. Frame time is measured between completed draws. Calls and primitives are sampled at the end of each view. Graphics memory is Godot's reported allocation. The near benchmark is the existing map camera, separate from the close character photo.

| Camera and run | Mean ms | p95 | p99 | Max | CPU | GPU | Draw calls | Primitives |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Valley before | 18.30 | 19.28 | 21.45 | 21.63 | 3.47 | 17.58 | 1,694 | 2,094,848 |
| Valley after | 19.46 | 24.19 | 25.55 | 25.88 | 3.43 | 18.65 | 1,708 | 2,107,663 |
| Near before | 25.77 | 26.29 | 26.62 | 26.90 | 3.22 | 25.12 | 1,618 | 2,691,673 |
| Near after | 25.94 | 26.40 | 26.74 | 29.53 | 3.25 | 25.28 | 1,632 | 2,704,488 |
| Ice before | 16.76 | 18.38 | 21.28 | 25.61 | 3.16 | 15.96 | 1,286 | 1,909,881 |
| Ice after | 16.71 | 18.52 | 26.90 | 30.56 | 3.23 | 15.73 | 1,300 | 1,922,696 |

| Metric | Before | After |
| --- | ---: | ---: |
| Raid ready, ms | 18,371 | 17,980 |
| Navigation, ms | 3,214 | 3,355 |
| Navigation polygons | 355,784 | 355,863 |
| 886 paths, ms | 13,786 | 13,839 |
| Review load including checks, ms | 36,395 | 35,869 |
| Video memory, MiB | 1,479 | 1,518 |
| Texture memory, MiB | 1,113 | 1,148 |
| Humans and infected | 15 and 70 | 16 and 70 |
| Commander scans and sight rays at initial roster sample | 0 and 0 | 14 and 14 |

The added actor was active during the 180-tick roster wait. At 3.49 s of raid time he was observing with zero path requests. The final direct hit and ADS fixtures recorded 119 and 202 sight rays and 8 and 6 path requests respectively. Their summed path times were 254 and 303 ms, including forced failures. These counters exclude shared ballistics, physics and navigation internals.

The first integrated run reported 1,572 MiB video memory and 1,202 MiB textures. Its three means were 31.32, 33.66 and 31.19 ms. GPU compression with mipmaps at the original imported resolution reduced the measured video increase from 93 to 39 MiB. The final views each added 14 calls and 12,815 primitives over baseline. Parallel project work and other tests affected scheduling. These are samples, so the frame-time difference cannot be attributed to the character or compression alone. None of the three final means met 16.67 ms on this device. The [target hardware](../ArtDirection/PERFORMANCE_STANDARDS.md#targets), higher resolutions, moving HUD combat and worst storm are unmeasured.

### Native director follow-up

The [later populated review](validation/overseer/os_after3.txt) used the same camera sequence with the newly integrated native crew system. It counted 16 humans including the commander, 70 infected and one active human body at insertion. The 180-tick sample again measured 14 scans, 14 rays and no requests for a path. The roster, 886 paths, tile checks and surface survey passed again. Raid ready took 38,050 ms, navigation 4,488 ms, the path batch 17,437 ms and the review load 59,999 ms. Godot reported 1,421 MiB video and 1,062 MiB textures.

| Camera | Mean ms | p95 | p99 | Max | CPU | GPU | Draw calls | Primitives |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Valley | 32.44 | 45.54 | 61.87 | 73.69 | 4.26 | 20.05 | 1,708 | 2,107,663 |
| Near | 45.28 | 81.42 | 134.16 | 160.60 | 3.62 | 35.54 | 1,632 | 2,704,488 |
| Ice | 23.81 | 41.54 | 48.06 | 49.07 | 3.30 | 17.06 | 1,300 | 1,922,696 |

Other Godot jobs were running during this sample. The ordinary crew representation changed between the two sets of measurements. The native results document current behavior under load. A separate controlled native baseline would be needed to attribute the difference.

## Reproduction and controls

Use the console build in the project root. Create `.tmp` if absent. Tests use disposable saves. Use a normal audio clock for the spectrum test. Repeat the encounter command with `ads` and `escape` in place of `attack`.

```powershell
$godot = ".\Godot_v4.7.2-stable_win64_console.exe"
& $godot --path . --headless --import
& $godot --path . --headless --script res://tests/check_compile.gd
& $godot --path . --headless res://tests/field_radio.tscn
& $godot --path . --headless --fixed-fps 60 res://tools/maps/whiteout/overseer.tscn -- attack
& $godot --path . --headless --fixed-fps 15 res://tools/maps/whiteout/overseer.tscn -- duration
& $godot --path . --headless --fixed-fps 10 res://tools/maps/whiteout/overseer.tscn -- duration ridge
& $godot --path . --resolution 1280x720 res://tools/maps/whiteout/overseer.tscn -- photo
& $godot --path . --resolution 1280x720 res://tools/maps/whiteout/overseer.tscn -- photo dusk
& $godot --path . --resolution 1280x720 res://tools/maps/whiteout/review.tscn -- .tmp/b03 live populated short routes
$env:LH_SUITES = "field_os,whiteout,inventory,profile,parallax,audio"
& $godot --path . --headless res://tests/test_runner.tscn
Remove-Item Env:LH_SUITES
python tools/assets/check_catalog.py
```

Use **F3** in a debug build for the action, hostility, HP, treatment stock, visibility, confidence, last known point, route line, exit, components, receiver phase, current event and queue depth. Transitions log to the console. Adjust the controller's tuning dictionary and the senses' perimeter, aim radius and hold duration for development trials. No new debug display is enabled in play by default.

## Files and dependencies

Paths below are relative to the project. Godot script UIDs and asset import sidecars accompany their corresponding files.

| Area | Files changed or added for this work |
| --- | --- |
| Deployment | `scripts/raid/raid.gd`, `scripts/world/zone_whiteout.gd` including navigation revision 28, `scripts/world/whiteout/observatory.gd` |
| AI and presentation | `scripts/ai/overseer.gd`, `overseer_senses.gd`, `overseer_route.gd`, `overseer_gear.gd` in that directory, `scripts/ai/scavenger.gd` for definition-driven sound parameters and `scripts/art/scav_model.gd` for optional pose offsets |
| Receiver | `scripts/field_os/radio.gd`, `scripts/field_os/radio_strip.gd`, `data/radio.json`, `scripts/core/game.gd`, `scripts/ui/main_menu.gd` |
| Survey and equipment | `scripts/player/player.gd`, `scripts/ui/hud.gd`, `scripts/inventory/eframe.gd`, `scripts/art/item_models.gd`, `data/whiteout_items.json` |
| Character | `tools/scavs/rig_new_scav.py`, `tools/scavs/overseer_helmet.gd`, `assets/scavs/overseer.glb`, `overseer_SOURCE.txt` and the three `overseer_texture_0*.png` maps alongside it, `assets/props/helmet_overseer.res` |
| Icons | `assets/ui/items/` and its `large/` directory contain PNGs for `helmet_overseer`, `eframe_mobility`, `eframe_stabilizer`, `overseer_orders` and `overseer_key` |
| Audio | `tools/audio/field_voice.ps1`, `tools/audio/field_mix.py`, `assets/audio/field/` WAVs named watch, breach, perimeter, challenge, strike, glass, lost, fault, withdraw, open, close, servo and slip |
| Evidence and provenance | `assets/audio/CREDITS.md`, `assets/third_party/CREDITS.md`, `Documentation/AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx` entry MSH-010, `Documentation/FieldOS/README.md`, `Documentation/Whiteout/README.md`, `Overseer.md`, this report and `validation/overseer/` beside it |
| Tests | `tests/field_radio.gd` and its scene, `tools/maps/whiteout/overseer.gd` and its scene, `tools/maps/whiteout/review.gd` for the population sample |
| Compile dependencies | Two explicit local types in the concurrently edited `scripts/world/terrain/cove_crossings.gd` let Raid compile. The new Raid dependency `scripts/ai/scav/scav_agent.gd` needed two private cover variables renamed to avoid collisions with Scavenger. No change to the crossing layout or the native AI rules. |

The original download stays outside the project. Blender 5.3 and the rig converter generated the body. Godot extracted the 4,470-triangle item from the imported 61,925-triangle body. Windows System.Speech with Microsoft David Desktop, NumPy and SciPy regenerate the 22.05 kHz audio. Runtime uses only the imported assets. The [catalog](../AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) and [source notes](../../assets/scavs/overseer_SOURCE.txt) record the missing generation metadata. Confirm the Meshy distribution grant and desktop voice output terms before public release.

# Human animation and weapon feedback

This ledger tracks the Animation Fluidity, Physical Weapon Feedback & Performance master goal against the production player, human and infected paths. The review starts from `bfc9f15a` on the local `animation-fluidity` branch. The animation and weapon sources stay in their original locations. Candidate footage, telemetry and failed takes live under `.animation-local/master/` and are excluded from Git.

## Pose and event ownership

| Channel | Production owner | Contract and update order |
| --- | --- | --- |
| Input, movement, stance and traversal | [Player](../../scripts/player/player.gd), [DPMController](../../scripts/dpm/dpm_controller.gd), `DPMIntent`, `DPMState` | Read intent, authoritative movement, velocity, acceleration, body yaw, eye height, stance and restrictions at physics rate. |
| Aim and camera | [PlayerWeapons](../../scripts/player/player_weapons.gd) `_update_free_aim`, `_update_aim`, `_aim_direction`, `_apply_shot_recoil`; [DPMView](../../scripts/dpm/dpm_view.gd) | The player's `_yaw`, `_pitch` and DPM free-aim actual offset retain shot authority. The physics update positions the head and cameras, and the view composes the chase camera after the body. The head bob preference also gates the existing roll and landing response. |
| First-person carry and weapon root | `PlayerWeapons._animate`, [WeaponCarry](../../scripts/player/weapon_carry.gd), [DPMWeapon](../../scripts/dpm/dpm_weapon.gd) | Compose camera-relative pose offsets once, layer movement/aim, action carry, physical inertia and impulse response, then combine authored motion and free-aim pivot. The weapon root is a rigid transform. The existing camera parent compresses depth at hip for framing and restores depth at ADS. |
| Authored view clips | [AK47Motion](../../scripts/player/ak47_motion.gd), [M4Motion](../../scripts/player/m4_motion.gd), [P9Motion](../../scripts/player/p9_motion.gd) | Sample existing receiver-relative tracks. P9's hidden source skeleton is manually evaluated. The equipped build's moving parts and wrist targets are evaluated from the same action clock. The former M4 ID is absent from the live catalog. |
| Magazine, action and hand transfers | [WeaponHandling](../../scripts/player/weapon_handling.gd), [WeaponHands](../../scripts/player/weapon_hands.gd), [GripResolver](../../scripts/player/grip_resolver.gd), [ViewHands](../../scripts/player/view_hands.gd) | At equip or compatible part change, resolve local grip and prop frames on the actual assembly. Apply current hand and part targets after the weapon pose. Solve the rig against those targets. `PlayerBody` consumes the same target and moving-part data for the world representation. |
| Third-person base and feet | [PlayerAnimator](../../scripts/player/player_animator.gd), [PlayerBody](../../scripts/player/player_body.gd), [TerrainFeet](../../scripts/player/terrain_feet.gd) | Manually sampled clip blends, distance-driven phase and per-action weights. Body follows the interpolated movement root. Solve pelvis/spine, feet and arms, write joints, then skin and weapon/gear transforms. Terrain contacts are cosmetic. |
| Worldmodel aim and muzzle | `PlayerBody._hold_weapon`, `_weapon_pose`, `held_weapon_point`; `PlayerWeapons.muzzle_origin` | The weapon anchors to the chest and hand targets are solved relative to the receiver. The existing visible muzzle provides the origin and obstruction endpoint. Third-person convergence is owned by `DPMView`. This existing coupling needs checking for every presentation change. |
| Human NPCs | [Scavenger](../../scripts/ai/scavenger.gd), [ScavAgent](../../scripts/ai/scav/scav_agent.gd), [ScavModel](../../scripts/art/scav_model.gd), [human locomotion](../../scripts/human/locomotion.gd) | AI/motor owns travel, stance, target, action and ammo. The rig consumes those values, maintains planted feet and solves hands to the assembled weapon. Separate actor hitboxes and AI eye positions retain gameplay authority. Human pose scheduling is shared with remote player bodies. |
| Human condition and interaction | [expression](../../scripts/human/expression.gd), [interaction](../../scripts/human/interaction.gd), [seated](../../scripts/human/seated.gd), `PlayerBody._solve` | Existing health, injury, cold, heat, stamina and fatigue inputs, physical prop claims, treatment and seat-specific poses. Near rigs use full contact correction. |
| Infected | [Infected](../../scripts/ai/infected.gd), [Drifter director](../../scripts/ai/drifters/director.gd), [proxy](../../scripts/ai/drifters/proxy.gd), [skin](../../scripts/art/infected_skin.gd) | Special infected retain their procedural animation, state curves and existing living/death contracts. Drifter records own gameplay, while pooled proxies and distant representations follow the director LOD. Some infected hitboxes and eye positions are attached to animated joints, so skipping their pose arbitrarily would change combat. |
| Shot, audio and effects | `PlayerWeapons._try_fire`, `_fire`, `_apply_shot_recoil`, `_cycle_action`; [Ballistics](../../scripts/combat/ballistics.gd), [Sfx](../../scripts/audio/sfx.gd) | Confirm a shot once, decrement rounds, schedule cadence, derive direction, spawn projectile, apply existing authoritative recoil. Reuse the same shot event for local sound, flash, mechanics, casing and presentation. Dry fire and failure paths do not enter `_fire`. Existing `Stimuli` events and impact cues remain authoritative. |
| FIELD OS, items, seats | [InventoryScreen](../../scripts/ui/inventory_screen.gd), [PlayerCondition](../../scripts/player/player_condition.gd), `Player.board`, `leave_vehicle`, `board_aircraft`, `leave_aircraft` | Lower and restore the existing weapon in response to item use and tablet state; preserve input and seat restrictions. Equipment changes use the selected `ItemStack` signature to rebuild the assembly. |
| Co-op | [CoopWorld](../../scripts/coop/world.gd), [relevance](../../scripts/coop/relevance.gd) | Host consumes aim/fire/reload flags. Snapshots include body heading, stance, speed, ADS, phase and appearance. Replicas reconcile the existing phase and sample the held object locally. No new per-bone network stream. |

`_animate` and `_pose_view_arms` run together in the weapon controller's render update. The player body is evaluated later in scene order with the interpolated root; unarmed first-person arms use process priority 1 to follow the body's wrists. The debug overlay reads results at priority 2. The gameplay ballistics path can use a previous rendered muzzle pose when an input event comes between pose samples, an existing limitation that requires live obstruction and perspective tests before changing ordering.

## Action contract

| Action | Clock and authoritative operation | Presentation and interruption |
| --- | --- | --- |
| Draw and holster | `request_slot`, `SWAP_TIME`, `draw_time`, `_set_weapon`; actual equipment comes from the loadout. | Existing outgoing pose and hand inheritance, then new receiver and rest targets. Clear old pulse and pending cosmetic state when rebuilding. |
| Aim | `ads_t`, weapon stats and existing free-aim controller. | Compose from current spring pose. `Sight` and scope camera retain their existing alignment reference. |
| Fire | `_try_fire` validates mode, cooldown, chamber, magazine, stoppage and restrictions; `_fire` owns the shot counter and round decrement. | Reuse the confirmed event. P9 Fire track, AK/M4 shot clip, generic impulse, action tween and existing SFX/flash. Retriggered AK/M4 motion returns from its last evaluated cosmetic pose. |
| Magazine reload | `start_reload`, `_process_reload`, queue at 18%, 62%, 86% for empty close and 100% complete. | Hand and moving parts follow current progress. Existing interruption keeps actual committed ammo and restores the hands. |
| Shell reload and cycle | `_reload_events`, `_finish_shells`, `_needs_pump`, `_pump`. | Per-round contact and moving action, existing cues. Fire can interrupt loaded shell sequences. Delayed casing callbacks belong to the fired assembly. |
| Inspect / clear | Existing inspection cue queue (0.55, 1.2, 1.9 s) and clearing duration. | Inspection is cancelled when a valid item/holster/fire/reload action takes over. Clear inspection cues at interruption. Reload and malfunction state commits stay in their owning controller. |
| FIELD OS / medical | UI and condition controllers own whether use is permitted and when inventory changes. | Lower the weapon, finish no pending burst or inspection cue, return via the same pose spring and existing grip recovery. |
| Movement, seat, death and rescue | DPM, vehicles, condition and raid own state. | Suppress gait in traversal, water, seats and item use. Reset cosmetics on equipment change, significant root displacement, seat transition and suspension. |

The original clip libraries and proprietary rig source files are unchanged. [Motions](motions.csv) and [rigs](rigs.csv) are the existing provenance registers. `python tools/human/audit.py` was run (1226 files, 25 skins, 118 rows). Its broad scan also labeled wildlife clips with inappropriate human-rig classifications, so the original human register was retained. New playback changes use the existing rig and authored assets. No new third-party motion was acquired.

## Tuning

- The existing [DPM configuration](../../scripts/dpm/dpm_config.gd) has `weapon_stride_swing` (0–1, default 0.72) and `weapon_stride_follow` (1/s, default 12). Swing scales the oscillatory portion of the procedural sprint carry, preserving its mean carry position and phase. The old swing is 1.0. The follow rate controls suppression when action or traversal restrictions change.
- `DPMWeapon.spring_coefficients` provides an elapsed-time solution for the existing position and orientation springs. Stiffness is in 1/s², damping in 1/s. Existing physical profiles and equipped mass determine the spring characteristics. A malformed nonpositive or nonfinite coefficient uses the previous default (130 stiffness, 15 damping). No separate gameplay recoil profile is introduced.
- `PlayerWeapons.POSE_W` controls the existing pose follow frequency in 1/s. Impulse springs keep their current weight-based stiffness and half-critical damping. Impulse velocities are bounded at 2 m/s and 8 rad/s; position and rotation limits retain the existing per-axis caps. The shot retrigger blend is 0.035 s and operates only between existing authored visual shot poses.
- F6 opens the existing free-aim developer overlay. Comma and period adjust sprint swing preview, backslash switches between the default and the original swing, and Backspace restores the default. Closing the overlay discards the preview. It displays phase/state, layer weights, the impulse, shot count and visible wrist error. Use the gameplay replay to export traces. The existing Head bob setting reduces camera motion; authoritative recoil remains as before.
- Add equipment through the existing model markers and grip resolver. Recheck the assembled receiver, handguard and sockets at hip, ADS, action transitions and closest visible view. Use the [matching pipeline](../../tools/local_animation/MATCHING.md) for new clips, [reload review](../../tools/local_animation/RELOAD_REVIEW.md) for moving prop contacts, and the [human lab](../../tools/human/lab.gd) for live rig, contact and terrain checks.

## Review setup

Godot 4.7.2 (`ed1daf0bf`, Flathub), Linux, Intel i7-14700K, NVIDIA GeForce RTX 4090, Vulkan Forward+, Jolt, 60 physics ticks/s. The player replay uses the production movement range or the actual Woodlands raid, 1280×720, High, 80° hip FOV, day/clear, a fixed seed and a disposable profile. Frames, game settings, model scale, state, ammo, shot sequence and pose traces are retained in the private evidence directory. A shadow of the baseline scripts and a shadow with only the animation changes support interleaved comparisons while other repository work continues. The game also runs directly from the working tree for regression checks.

From the repository root, substitute the local Godot console executable for `godot` where necessary. Use a fresh ignored output directory. Fixed FPS renders compare simulated motion; uncapped `perf` runs measure actual frame intervals. Never compare image-write overhead as rendering performance.

```sh
# Pose and event trace, actual imported player and weapon in the DPM arena
godot --headless --path . --fixed-fps 60 res://tools/human/weapon_replay.tscn -- "$PWD/.animation-local/master/review" rifle_ak47
# Render the equipped alternate AK in a real raid with the tablet transition
godot --path . --fixed-fps 60 --resolution 1280x720 --disable-vsync res://tools/human/weapon_replay.tscn -- "$PWD/.animation-local/master/review-raid" rifle_ak47 raid alternate tablet film contacts
# Actual uncapped raid replay with scoped pose timing (34 seconds)
godot --path . --resolution 1280x720 --disable-vsync res://tools/human/weapon_replay.tscn -- "$PWD/.animation-local/master/review-perf" rifle_ak47 raid perf
# Human rig checks and particle-free contact film
godot --headless --path . --fixed-fps 60 res://tools/human/lab.tscn -- check
godot --path . --fixed-fps 60 res://tools/human/lab.tscn -- film "$PWD/.animation-local/master/human-film"
# Existing horde benchmark (real Drifter director and visible moving population)
godot --path . --disable-vsync res://tools/drifters/benchmark.tscn -- 20 50 100 --scene=corridor --seconds=30 --repeat=3
python tools/human/compare_replay.py .animation-local/master/baseline/rifle_ak47-60 .animation-local/master/candidate2/rifle_ak47-60
```

## Checkpoint

| Phase | Status | Evidence and outstanding work |
| --- | --- | --- |
| 0. Discovery and baseline | technically validated | Unchanged human lab 55/55. Original AK, P9, Model 700 and SLR range footage, actual Woodlands AK footage, 30/60/120 headless AK event traces and initial uncapped raid trace. Broad baseline suite recorded pre-existing failures (FIELD OS and DPM) before termination, so compare focused runs separately. Linux optional latency extension is absent in both runs. |
| 1. Composition and stability | technically validated | Analytic spring and impulse response, exact same-rate replay shot/ammo counts; 93 spring tests passed. A 30 Hz AK burst fired seven rounds versus eight at 60/120 in the original controller; the same-rate event sequences are preserved. Do not alter firing cadence to eliminate this pre-existing render-rate quantization. |
| 2. Carry and feedback | candidate | Restrained, phase-driven carry, P9 gait synchronized to body phase, shared visual retrigger and decaying flash. Representative 60 Hz movement displacement reductions measured. Final rendered comparisons and matched performance pending. |
| 3. Contacts and action interruption | technically validated in focused tests | Existing 25-weapon grip/action matrix and P9 clip test passed in the first carry candidate. New item lower/inspection/burst and perspective/hidden recoil checks passed. Retest final integration and actual alternate builds. |
| 4. Third person and humans | candidate | Existing travel-gait switch blends from evaluated pose, short stops retain NPC phase, NPC kick decays through a skip. Human lab matched technical metrics and 55/55. Rendered close and live contextual review pending. |
| 5. Crowds and scale | candidate | Existing LOD preserved. Fixed infected gait profile cache, pooled identity refresh, exact-zero impact spring skip, single scheduled human crouch pose. Original distributed and visible crowd measurements underway. |
| 6. Roster | candidate | Twenty-five live weapon IDs from ItemDB and representative rigs are covered by the existing checks; full default-build replay and selected qualified attachments pending. |
| 7. Handoff | not started | Final evidence, scope-specific limitations, review videos and regression/performance summaries will be recorded here. |

Baseline observations still open include camera/shot-origin coupling, high foot speeds at selected swing boundaries, a P9 fire transition with approximately 61 mm maximum per-sample root movement at 60 Hz, and square overlay artifacts observed in the original Woodlands capture. The latter requires separate rendering investigation and is outside the animation source change. Previous approval is retained only for its original asset/capture.

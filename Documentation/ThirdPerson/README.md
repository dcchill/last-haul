# On-foot third person · candidate

This is a playtest build on `candidate/third-person-immersion`. The existing first-person start remains in effect until the visual and gameplay review passes. The start preference lives in settings. It does not migrate or rewrite a survivor profile.

See the [playtest report](PLAYTEST.md) for recordings, comparisons, performance, regression results and remaining release gates.

| Action | Default | Behavior |
| --- | --- | --- |
| Change camera | H | Ground vehicles and aircraft start in third person and remember your last choice separately for driving and flying. The on-foot choice returns on exit. |
| Hold aim | Right mouse | First use of a weapon starts over the shoulder. Release returns to exploration. |
| Choose sight or shoulder | Wheel up or down during aim | Selection belongs to that stack for this player session. First person keeps its prior wheel zoom. |
| Change shoulder | Caps Lock | The pre-aim side returns on release. Change the binding in the Aim tab. |
| Change magnification | = or - | Adjustable optics during aim. Both actions can be rebound. |
| Personal inventory | Tab or I | Use the on-foot composition in third person, with the stash in the bunker. |
| Open or search | F | The normal search and lock rules still apply. In spatial loot, cycle eligible searched sources in solo play or as host. Guests use a fresh host-authorized session. |
| Inspect an item | J while hovering | Drag to rotate. Escape returns to the grid. Escape from the grid restores control. |
| FIELD OS | F5 | Reader apps and advanced inventory remain accessible. |

Use **Start in third person (playtest)** to persist the entry choice. Reduced motion shortens the camera change to an instant, skips panel unfolding and suppresses the inventory depth effect. The camera and UI update separately from the simulation.

## Baseline and test plan

Use revision `71f77e072a4d812825b0f29a07654bf57dbfa87e` with the same [review scene](../../tools/third_person/review.tscn) on both sides. Keep captures and the disposable application data in the ignored .animation-local directory. The candidate branch isolates the work. Return to the starting revision in a separate clean checkout for comparison. Do not reset the working tree or migrate profiles.

* Measure a warmed Everglades deployment, first at rest and then looking at a searched grid. Record population, viewport timings, memory, draw calls and primitives outside screenshot encoding. Compare the same seed, resolution and rendering method. Review motion at 30 fps and poses at contact changes.
* Exercise standing, reversing, strafing, sprint, injury, crouch, jumping, shoulder swap, held aim, both wheel directions, optical zoom, release, obstruction, inspection, body, small and large container, tablet and driving. Check a bunker interior separately. Test damage, dismissal during entry, removal, out of range, blocked line, drag recovery, focus, inventory conservation and source changes. Test controls with motion reduction.
* Compile the project, run the movement arena and existing suites including co-op, and inspect real gameplay captures before expansion. No default switch or broad NPC migration until visual and player approval.

## Ownership

[Player](../../scripts/player/player.gd) owns the eye, collision capsule, stamina, seats and authoritative use ray. [DPM](../../scripts/dpm/dpm_controller.gd) integrates one intent per physics step, including traction, slope contacts, posture clearance, water and traversal. [PlayerAnimator](../../scripts/player/player_animator.gd) samples synchronized in-place steps, limbs and actions on a hidden skeleton. [PlayerBody](../../scripts/player/player_body.gd) maps the resulting pose to a 52-bone A-pose survivor, solves grips and mounts the actual loadout. The [clip data](../../data/player_clips.json) and [credits](../../assets/survivor/anim/LICENSE.txt) identify the existing Quaternius, 100STYLE and keyed sources. The [body rights review](../../assets/survivor/LICENSE.txt) is still open.

[PlayerWeapons](../../scripts/player/player_weapons.gd) owns weapon events, aim, view hands, optics and thermal rendering. [Game](../../scripts/core/game.gd) binds controls and saves preferences separately from [Profile](../../scripts/core/profile.gd). [InventoryScreen](../../scripts/ui/inventory_screen.gd) owns tablet focus and target lifetime. [InventoryPanel](../../scripts/ui/inventory_panel.gd) owns edits and transfers. Dead scavengers create LootContainer nodes. Infected harvesting is a different action. [Co-op storage](../../scripts/coop/storage.gd) accepts host sessions, revisions and stack handles. Visibility from a displaced view must never extend the eye ray or grant a storage session. World and door physics layers are 1 and 7, player 2, enemies 3, hitboxes 4 and interaction areas 5.

## Changes and boundaries

1. DPM resolves horizontal wishes in camera space, brakes against current velocity and turns the body into travel. Sprint is constrained by alignment. Existing traction and condition multipliers still run. Aim, firing and special actions can interrupt the pivot. Collision, stairs and traversal are still driven by physics. No second root displacement is added.
2. The [candidate animation library](../../assets/survivor/anim/travel.res) adds 22 corrected gait and idle clips, six pivots, two half-step transitions and two searches. The existing AnimationTree selects velocity and stance, synchronizes phase and layers action and injury state. The body then applies torso, load, fatigue, gaze, [terrain feet](../../scripts/player/terrain_feet.gd), grip and equipment corrections. Boot probes skip airborne and incompatible actions. They do not adjust the collision capsule. The fixed low search has its own supporting knee and boot contacts. Static boots on sloping ground during this action still require review.
3. [DPMView](../../scripts/dpm/dpm_view.gd) sweeps a sphere outward from the capsule, retracts on contact and damps recovery. Screen centering, shoulder changes, aim and sight travel are independent of input yaw. Eye and weapon rays retain their gameplay origins. A separate trigger convergence ray guides the eye for nearby use. The existing sight-aligned view hands take over on the way into the optic.
4. [Spatial inventory](../../scripts/field_os/spatial_inventory.gd) reuses the FIELD OS SubViewport, mapped input and inventory controls. It searches candidate views, checks the panel centre and corners and holds the result until a change requires a new solution. Damage, focus loss, invalid targets and cancellation end the interaction. The native inventory returns a grabbed stack and preserves completed moves. Control returns before the cosmetic fade finishes. An obstructed composition can refuse to open. Move clear or use the reader for personal inventory.
5. [Co-op world](../../scripts/coop/world.gd) transmits body yaw, aim, search, phase and travel state. The host checks storage visibility and owns actions. [Public equipment](../../scripts/coop/survivor_pose.gd) includes worn and weapon part IDs without grids or contents. Remote bodies reduce update frequency beyond 16 and 40 metres. Both ends should use the same build. No migration of faction logic, NPC rigs or maps is included.

## Motion production

The [manifest](motions.json) identifies the input bytes, edit, duration, loop and stride source for every candidate. The source glTF and matching binary are local inputs. Keep original files read-only. Follow the [existing credits](../../assets/survivor/anim/LICENSE.txt) for the [Quaternius library](https://quaternius.com/packs/universalanimationlibrary.html) and [Ian Mason's 100STYLE](https://www.ianxmason.com/100style/). The CC BY 4.0 attribution applies to the adapted recorded motions, including the lateral pivot sources. The supplied survivor mesh has separate, unresolved rights. Keep the Blender copy and renders private.

The [motion pass](../../tools/third_person/motions.py) uses the measured A pose, metres, +Y up and +Z forward. The runtime rotates that result a half turn. It fits the arms to the source wrists, limits loaded chest pitch, places the rear boot and corrects the inverted leg hinge in the existing locomotion set. The gait adapter checks that none of the original joint centres move during axial correction. [The resource writer](../../tools/third_person/bake.gd) stores hips position and 22 local rotation tracks at 60 samples per second. Root motion is in place. The original movement graph retains left and right strike phases 0 and 0.5. The added transitions and searches emit no item, noise or damage events.

[Blender controls](../../tools/third_person/control_rig.py) build a separate working copy with four armature properties named `IK_LeftHand`, `IK_RightHand`, `IK_LeftFoot` and `IK_RightFoot`. Zero uses FK. Match the target and pole to the current pose before blending to one. The matching goal controls hand or foot rotation. The 30 finger joints are available in the Finger FK collection. The mount references are non-deforming. The actual game sockets remain authoritative. Use the natural bend plane of the elbow and knee, avoid hyperextension and keep the pole off the limb axis. As authoring guides, keep elbow and knee flexion under 150°, wrist deviation within 30° and individual finger curls under 80°. These are review limits. The rig disables IK stretch and leaves FK ranges editable. The 12 sample actions use FK channels reconstructed from the same local tracks as the runtime. The Blender working copy is for adjustments and review. It does not overwrite the shipped rig or automatically publish edits.

## Reproduction

Run from the repository root in PowerShell with the existing NumPy and SciPy environment. The tracked library already works without the raw inputs. The first two build commands regenerate it and the manifest. The private preview inputs go under `.animation-local/third-person-bake`.

```powershell
$godot = '.\Godot_v4.7.2-stable_win64_console.exe'
$env:APPDATA = [IO.Directory]::CreateDirectory("$PWD/.animation-local/third-person-local").FullName
python -B tools/third_person/motions.py .tmp/AnimationLibrary_Godot_Standard.gltf
& $godot --headless --path . --quit-after 20 --script res://tools/third_person/bake.gd
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' -b --factory-startup --disable-autoexec 'Documentation/development/Player art/Buzzcut_Rigged.blend' --python-exit-code 1 -P tools/third_person/control_rig.py
& $godot --path . --resolution 1280x720 --fixed-fps 30 res://tools/third_person/compare.tscn
& $godot --path . --resolution 1280x720 --fixed-fps 30 res://tools/third_person/review.tscn -- playtest
& $godot --path . --resolution 1280x720 --fixed-fps 30 res://tools/third_person/review.tscn -- bunker-candidate
& $godot --path . --resolution 1280x720 --disable-vsync --max-fps 60 res://tools/third_person/review.tscn -- bench-isolated
& $godot --headless --path . --script res://tests/check_compile.gd
$env:LH_SUITES = 'third_person,player_body,attachments,ui_overhaul,field_os,dpm,vehicle_use'
& $godot --headless --path . --fixed-fps 60 res://tests/test_runner.tscn
& $godot --headless --path . res://tests/coop/checks.tscn
python -B tests/coop/run.py 2 --raid --impair
python -B tests/coop/run.py 2 --raid --rejoin
```

The [regression fixture](../../tests/test_third_person.gd) uses the DPM range and the FIELD OS test raid. The review scene uses disposable profiles and staged searched containers in a live raid. Its scripted camera and direct inventory calls make repeated comparisons possible. They do not demonstrate a human playthrough. Use the game itself for the final control and interaction review.

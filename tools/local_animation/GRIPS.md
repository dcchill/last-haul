# Weapon hand placement

[Grip preview](../animation_review/grips.tscn) · [Grip tests](../../tests/test_grips.gd) · [Reload review](RELOAD_REVIEW.md) · [Survivor rig](../../assets/survivor/README.md)

## How the hands follow an assembly

[WeaponModels](../../scripts/art/weapon_models.gd) records the original receiver sockets and each installed part's actual pivot and grip markers while it builds the weapon. This works for separate add-ons and for parts merged into the receiver. The old scene markers stay available to existing consumers. No second traversal is needed to find a flattened part.

[GripResolver](../../scripts/player/grip_resolver.gd) runs at equip or rebuild. It starts at GripL and GripR, then evaluates the installed slots in WeaponParts.ORDER. Each side has its own winner. Higher priorities win. Equal priorities keep the first slot in that order, including after a save round-trip.

| Default priority | Source | Normal use |
| --- | --- | --- |
| 0 | Weapon | Both base contacts |
| 1 | Other explicit socket or override | Optional platform-specific contact |
| 5 | Stock | Fore-end on the bolt-action chassis |
| 10 | Handguard | Support palm |
| 15 | Pistol grip | Firing hand |
| 20 | Under rail | Foregrip, stop or rail behind folded legs |

The four original handguards reuse their fitted weapon poses. Separate fits cover the remaining handguards, rear grips and under-rail shapes. The folded grip clears the Hornet shroud and Galil lip with separate offsets. The folded bipod leaves the palm behind the hinge. A part without a new pose can reuse the host's fingers at a new marker. An invalid override leaves the preceding contact intact. Missing weapon data produces diagnostics and a generic rifle or pistol fit. Missing markers fall back to the receiver and the dominant muzzle axis.

[WeaponHands](../../scripts/player/weapon_hands.gd) holds the resolved poses and two [animation channels](../../scripts/player/animation_ik_bridge.gd). The wrist in weapon space is the socket transform multiplied by the pose's wrist transform. The first-person solver applies the final weapon transform, including recoil and sway. The [body solver](../../scripts/player/player_body.gd) uses its own presentation transform and the same wrist with a rig correction. It seats long guns 80 mm nearer the shoulder, allows up to 50 degrees of clavicle rotation and 65 mm of shoulder glide, and limits the reach of the two fixed-length arm segments. The carry adjustment is constant across attachments. Neither solver writes the aim ray, player camera, recoil spring or weapon stats.

The [view arms](../../scripts/player/view_hands.gd) have an open shoulder edge. On long forward mounts the solver swings the shoulder below the camera's lower field of view around the planted wrist, then calculates elbow position and distributes twist. The preview checks for an exposed shoulder, excessive wrist bend and a missed target.

Keep physics interpolation disabled on the first-person `ViewModel` branch. The weapon transform and wrist bones are sampled together in `_process`. Interpolating the rigid gun a second time makes it trail the skinned hand on screen even when the wrist solver reports zero error. The camera and world retain their usual interpolation.

At equip time `WeaponModels.align_held_meshes` gives the local player's rigid weapon meshes a common origin at the receiver. This keeps the renderer from separately rounding the positions of the sight, magazine and furniture kilometres from the map origin. The original pivots still drive moving parts. The [equipment shader](../../shaders/equipment.gdshader) subtracts the vertex offset when sampling wear. The scope display keeps its optical centre at the lens. Both player views reuse the adjusted meshes until the stack changes. Loose items, inventory previews and remote players keep the source meshes.

The translation uses Godot 4.7's ArrayMesh surface layout. Run `test_held_part_origins` and the geometry checks when changing the engine or import settings. The test compares original and held vertex positions, materials and cache reuse. Skinned and blend-shape meshes are excluded.

Existing injury, traversal, treatment, carrying and sling layers still control whether the body reaches for a weapon. Visible moving parts on the body follow cached links to the sampled magazine, action, trigger and other animated meshes. Changing perspective keeps the same grip controller. Remote players use the existing body schedule, every frame below 16 m, every 50 ms to 40 m and every 100 ms farther away. Fine finger posing runs on near characters. Replicas resolve the ordinary stack locally. A replica with only equipment data can show the hold. Action playback also needs the relevant state and clock. No save schema, message or bone replication changed.

## Author a grip

Run the preview from the project root with Godot 4.7.2.

~~~powershell
& $env:GODOT --path . --resolution 1440x900 res://tools/animation_review/grips.tscn
~~~

1. Choose a weapon and compatible furniture. Fit a railed handguard first where needed. The preview uses a private ItemStack and the normal fit and removal rules.
2. Select Left or Right and a starting pose. The panel identifies each winning source, priority and procedural weight. Camera cycles through both sides, the underside and the player view. Axes shows the socket, wrist and forearm. Red segments cross a visible part's triangles.
3. Edit local X, Y and Z in millimetres, then Euler angles in degrees. Use Reload / stop to interrupt an exchange. Check the thumb against the rail, index against the guard and the grip through the nearest playable angle. Reset rebuilds the current stack.
4. Save pose writes a unique `.tres` under `user://` and prints its absolute path. The saved wrist already includes the edited socket delta. Put the accepted resource under `res://` and use its path in the definition. The example path below is illustrative.

~~~json
{
  "grip_profile": {
    "left": {
      "pose": "res://assets/weapons/my_platform/support.tres",
      "priority": 25
    }
  }
}
~~~

Put the field inside the existing weapon or part object. Each side can also specify `position` as three metres and `degrees` as three Godot YXZ Euler angles in XYZ component order. Supplying either replaces the socket with a frame relative to the weapon root or part pivot. Omitted components of that frame default to zero. Omit both to retain the resolved socket. Priority applies to attachments. Use positive integers.

[Hand poses](../../scripts/player/hand_pose.gd) contain a wrist, 15 parent-local view rotations, a body transform correction, 15 body rotations relative to rest and a transition duration of 0.03 to 0.6 seconds. Each finger runs from base to tip in thumb, index, middle, ring, little order. Palm Y runs toward the middle knuckle and X toward the thumb. Call `retarget(side)` after editing the view rotations to recalculate body rotations from the measured rest chains. Body rotations may also be edited independently. Use a deep duplicate for edits because library resources are shared.

## Author an action

Existing [handling tracks](../../scripts/player/weapon_handling.gd) compute their approach, part contact and return arcs from the active support and firing frames. They keep their original timing and cancel velocities. The M4 adapter retains its two magazine transforms and timed wrist turn. The lowest part of the first-person exchange goes below the lens. The body solver raises the hand and magazine together to end that arc at the waist pouch.

The [clip adapter](../../scripts/player/clip_hand_ik.gd) calibrates the P9's idle wrist frames once and reads released contacts from its animated skeleton. That skeleton supplies motion only. The survivor's view and body rigs render the hands. Local playback follows the authored slide pull. The procedural replica uses a thumb release. The resolver caches the two wrist fits separately in the same library and shares their finger data. Both perspectives of a given player use the same resolved contacts. Keep the procedural wrist entries in `GripResolver.PROCEDURAL_WRISTS` in sync with the release target when refitting the pistol.

For an additional action, send a distinct token to the required side before its pose update. Update the target and normalized phase while active. The target is the final wrist frame in **weapon space**. A Curve value of zero gives control to the action and one leaves the underlying track unchanged. A null pose preserves the current fingers. End or cancel with the same token.

~~~gdscript
var channel := weapons.grip_hands.channels[0]
channel.track(&"mag_check", magazine.transform * grasp, pose, 10, ik_curve, phase)
# On the finish or cancel event
channel.release(&"mag_check")
~~~

The highest priority active token wins, with lexical ordering for ties. A late release cannot clear another owner. The outgoing wrist and finger rotations blend into the current target, including when the same weapon is rebuilt during a return. Use unique tokens for separate overlapping actions. Resolve the current channel again after a rebuild.

## Rebuild the calibration and run checks

Keep captures in a fresh ignored folder. The contact exporter needs the imported weapon meshes and both skeletons. The fitter uses NumPy and SciPy. It writes candidates into the job directory. Review the generated differences before adopting new rest chains or attachment rows in `scripts/player`.

~~~powershell
$job = (New-Item -ItemType Directory ".animation-local/grips-$(Get-Date -Format yyyyMMdd-HHmmss)").FullName
& $env:GODOT --headless --path . res://tools/animation_review/grip_contacts.tscn -- $job
python tools/local_animation/fit_attachment_grips.py $job
& $env:GODOT --headless --path . --script res://tests/check_compile.gd
$env:LH_SUITES = "grips"
& $env:GODOT --headless --path . res://tests/test_runner.tscn -- grip_geometry
Remove-Item Env:LH_SUITES
& $env:GODOT --path . --resolution 1440x900 res://tools/animation_review/grips.tscn -- "$job/studio"
~~~

The ordinary grip suite validates profiles, actual mount winners, save order, fallback, interrupted actions, live changes, fixed arm lengths, both skinned rigs and reload continuity. Adding `grip_geometry` checks finger bone segments against the assembled triangles. This catches deep crossings. It cannot prove skin clearance or distinguish every intentional pad contact. Inspect both sides and use [the handling measurements](RELOAD_REVIEW.md) for the moving contact windows. The P9 in the generic handling sampler exercises its fallback poses. The clip test checks the rendered view wrist after moving the support anchor and interrupting the local reload.

## Validation record

Godot 4.7.2, Windows, Intel Iris Xe, Vulkan Forward+, 1920 × 1080 High. Local evidence is under `.animation-local/grip-ik`. The `before` and `solo` captures use the same five-part Galil Collector save round-trip. Views include side profile, chase, sights, reload, walking, Station 07 approach and interior, night, torch, pickup and inventory. The `studio5` set shows six assemblies from both sides, with player views, axes, release and recovery. Compare `part_afg_keymod_player.jpg` in `studio4` and `studio5` for the M16 shoulder correction. Use `p9final/profile.jpg` and `p9final/reload.jpg` for the P9. Combat interrupted the later P9 station entry. The Galil run completed that route.

| Woodlands sample | Before | Revised |
| --- | ---: | ---: |
| Mean frame, ms | 42.12 | 42.97 |
| 95th percentile, ms | 47.08 | 53.53 |
| 99th percentile, ms | 59.59 | 59.33 |
| Worst frame, ms | 70.40 | 64.74 |
| CPU / GPU, ms | 2.25 / 40.38 | 2.11 / 40.44 |
| Draw calls | 1327 | 1327 |
| Primitives | 1,115,575 | 1,117,567 |
| Video / texture memory, MB | 659 / 461 | 659 / 461 |

All 150 measured frames in both runs exceeded 16.67 ms. GPU time dominated. The last timing pass ran without the headless tests. Other revised runs with concurrent tests averaged 41.00 to 44.21 ms. These samples cannot isolate the cost of IK. Verify frame budgets on target hardware.

The catalog covers 12 weapons, 47 contact parts and 176 compatible single-part assemblies with their required furniture. It does not enumerate every simultaneous combination. Other limitations include extreme camera angles, all possible gear and injury combinations, network latency and multi-client playback. The preview uses procedural handling for the P9, so verify its authored motion in a raid.

| Check | Result |
| --- | --- |
| Grip suite with geometry | 1,503 checks passed in `grip_verification.log`. No detected finger segment crossings on the 176 tested holds. Simulated replica recovered from a magazine exchange after a distance change. |
| Body reach | 20 builds in ready, chase, sights and sprint. Both wrists within 1 mm after settling. |
| Finger correspondence | Mean distance between corresponding joints was 9.88 mm on the Galil and 10.10 mm on the MCX. The largest difference was 23.63 mm. These are different skeletons. |
| Customized reloads | Six builds at 120 Hz, maximum joint step equivalent to 21.13 degrees at 60 Hz, maximum solved wrist error below 0.001 mm. |
| Handling review | 81 clips, 22,760 samples at 120 Hz, zero flags. Maximum view wrist error 0.00038 mm, wrist bend 73.94 degrees, arm step equivalent to 34.02 degrees at 60 Hz. The P9 fallback thumb finished within 0.094 mm of the calibrated release target. |
| Handling sample time | 0.315 ms mean, 0.516 ms at the 95th percentile, 0.845 ms at the 99th and 7.374 ms worst in `finalmotion.log`. The headless sampler includes weapon motion, part animation and view arms. |
| Compilation and P9 integration | 584 scripts compiled. 606 checks passed in the focused rerun of authored P9 playback, procedural slide release and common contact recovery. |
| Body and camera regression run | 2,895 checks passed including an earlier grip run. Two fixtures explicitly select first person before measuring strafe and scope alignment. |
| Weapon and attachment regression run | 3,196 checks passed including asset dimensions, fit, contact recovery and native P9 playback. |
| In-raid installation and swapping | 28 checks passed on an isolated rerun, including reload interruption and the third-person assembly. |
| Render timing follow-up | 2,942 checks passed across grips with geometry, body, third person, free aim and parallax in `sync_checks.log`. The free-aim fixture now enters first person before settling so the chase camera preference cannot disable free aim. |

For the follow-up timing check, a marker rigidly attached to the MCX sat 26 mm above a second marker skinned to the support wrist. The test compared their rendered separation with the projected offset at 640 × 360 during aim transitions, simulated strafing, turns and five recoil impulses. At 60 Hz physics, peak error fell from 6.88 to 0.41 pixels and mean error from 1.57 to 0.14 pixels over 56 frames. The local `sim_old` and `sim_new` captures illustrate this test. The `sync_raid` Galil run reached Station 07 and averaged 41.41 ms per frame with concurrent checks running.

For the attachment check, a Galil Collector stayed fixed relative to the camera while the player moved and turned. In 14 frames per location at 1920 × 1080, the horizontal distance between the optic silhouette's centre and the receiver edge varied by 1.21 pixels near Station 07 and 4.19 pixels at the far test point. The shared origin reduced those ranges to 0.62 and 0.59 pixels. The magazine ranges fell from 1.21 and 4.28 pixels to 0.76 and 0.97 pixels. The masks in `parts_before` and `parts_actual` measure projected edges, so residual variation includes pixel coverage and perspective. The `held_raid` run used 1,327 draws, 660 MB of video memory and 36.69 ms per frame. Concurrent checks and different raid activity limit timing comparisons.

The broader suite started before the final poses and concurrent P9 asset updates. It was stopped after raid startup failures and a Jolt body-limit error. It also flagged AI behavior, loot transfer, HELIX and packed material checks for five optics and magnifiers. Earlier logs already show the AI and packed material failures. A subsequent mixed run reproduced 20 packed texture failures across the five parts and four finishes. The Galil scope fell back to paths for three shared textures with invalid UIDs. Pistol dimensions and laser fit passed the focused rerun. The full suite remains unverified.

# Reference matching for Last Haul

Use the [project skill](../../.agents/skills/last-haul-animation-pipeline/SKILL.md) and [survivor rig](../../assets/survivor/README.md). Keep generated files private under .animation-local. Review [asset rights](../../assets/survivor/LICENSE.txt) before distribution.

## Reproduce the controlled capture

From the repository root with Windows Python 3.13 and Godot 4.7.2, set GODOT to the console executable. A local graphics context is needed for capture. The runtime probe also needs the game's imported assets. The separate Python environment avoids changing the older Blender and MediaPipe dependencies.

~~~powershell
$env:GODOT = "$HOME/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
py -m venv .animation-local/match-env
$p = '.animation-local/match-env/Scripts/python.exe'
& $p -m pip install -r tools/local_animation/match-requirements.txt
$out = Join-Path $PWD ".animation-local/swing-$(Get-Date -Format yyyyMMdd-HHmmss)"
& $p tools/local_animation/match.py $out
if ($LASTEXITCODE) { throw "Inspect report.json and worker.log" }
$old = $env:APPDATA
try {
    $env:APPDATA = [IO.Directory]::CreateDirectory("$out/profile").FullName
    & $env:GODOT --headless --path . --quit-after 1500 --script res://tools/local_animation/runtime.gd -- $out *> "$out/runtime.log"
} finally { $env:APPDATA = $old }
& $p tools/local_animation/verify_match.py $out
~~~

The verifier targets a fresh walk.json run. Repeat match.py with the same job path to resume an interruption. Use a new folder after changing code, observations, profile, source assets or camera. Do not run two workers in one folder. Check local free space for the PNGs. Missing replies time out after 30 seconds. Check worker.log for rig names, unsupported rendering, permissions or startup errors. If the runtime probe fails, check imported assets and runtime.log. An old candidate file after a failed refinement has no approval.

## Evidence and scope

The proof uses the two arm swings from the existing stand_walk action on the real 52-bone buzzcut body, with the torso and lower body held at rest. Source motion comes from the [clip library](../../assets/survivor/anim/survivor_clips.glb). The worker samples its local rotations only for reference recording. The optimizer reads a lossless video with one visible character image and two auxiliary panels of projected joint markers. The second view is calculated from the same rig. These virtual markers can be observed through skin. No reference rotations or 3D positions enter the numerical solve. The index chains start open because the source library has no finger tracks.

The local arm-swing job produced the following measurements. This is a controlled recovery benchmark with matched proportions and calibrated cameras. Its scores have no established relationship to human ratings or accuracy on monocular footage.

| Measurement | Result |
| --- | --- |
| Sample | 19 timestamps at 24 Hz, first to last 0.750 s |
| Frame zero, rest to replay | 62.41% to 99.37%, worst marker error 16.63% to 0.107% of width |
| Initial interpolation | Frames 1, 2 and 14 exceeded 1.2% despite scores above 95% |
| After insertion | 13 keys, mean 99.08%, minimum 98.64%, maximum displacement 0.860% |
| Mesh | Up to four extreme area ratios among 33,826 tested triangles per final frame. No deep torso hits |
| Game animator | 95 ticks at 60 Hz, six shared tracks, peak step 0.065 rad |
| Cost | 10.75 s inside the job plus startup and game probe, about 64 MB on disk, RTX 4090 OpenGL |
| Missing wrist control | Four evaluations at frame zero, blocked with zero keys |

No production resource changes. The 80 degree approach and near views are isolated review cameras. Full PlayerBody IK, weapon grip, live first-person hands, multiplayer, gameplay cancellation, contacts and detailed self-intersection remain unverified. Review extreme triangles even when under the aggregate mesh guard. The default status stays review required. No bulk generation or automatic promotion.

## Inputs and rig contract

[walk.json](walk.json) configures model, source action, side prefixes, ordered chain suffixes, local marker offsets in metres, camera, sizes, attempts, passes, display alpha, score weights and limits. The rig must have two six-bone chains with matching local rest bases and uniform scale. Each side has upper arm, forearm, wrist and three index segments. Check the arm parent and rest scale when retargeting. The solver reads Godot rest transforms and verifies projected results against Godot. Other topologies require matching changes to Chains, marker groups, constraints, geometry and runtime checks. The hidden game skeleton lacks fingers. The separate first-person rig needs its own mapping.

For synchronized, calibrated external material use the following form.

~~~powershell
& $p tools/local_animation/match.py $out --profile tools/local_animation/walk.json --video take.mkv --crop 640:640:0:0 --landmarks observed.json
~~~

Use a fresh output path. The optional FFmpeg crop must give the configured final square image. Supply JSON arrays seconds (relative to first PTS), points and confidence. Both latter arrays have shape [frames,26,4]. Each row holds normalized front x,y and side x,y in the cropped views, right and down positive. Use finite placeholders with zero confidence for missing coordinates. Order the markers by side then chain then the profile's local offsets. For the built-in capture, observations.json pairs points and confidence per frame. FFmpeg extracts the character and marker panels independently with no frame duplication. OpenCV decodes color IDs by channel with at least five pixels per observation. Missing, offscreen or low-confidence markers block acceptance.

The front camera looks along negative Z at height 1.25 m from Z 1.85 m. The other looks along negative X from the same distance. Both use 44 degrees vertical FOV. Calibrate from known intrinsics and subject position before fitting. The silhouette key assumes the fixed studio background. Arbitrary footage needs segmentation and a calibrated observation adapter. The [older bench](README.md) supports independent MediaPipe pose and hand extraction, planar solving, Blender export and GLB review. Its 24 Hz straight-arm calibration and unassigned hand landmarks cannot supply this two-view contract directly. The original local skill, installed environment and candidate folders were absent here. The older review notes and scripts remain available.

## Fit, compare and revalidate

1. capture.py hashes assets and video, caches frames, PTS and time base, and decodes marker panels with three workers. kinematics.py selects keys by wrist and elbow speed and acceleration using 16, 8, 4 or 1 intervals at 60 Hz scaled to elapsed seconds.
2. Start from the last accepted local pose or rest. SciPy bounded least squares solves shoulder and elbow first, then wrists and index flexion. Forward kinematics projects through both cameras. Residuals include confidence-weighted marker error, small neighboring-pose regularization and a local displacement estimate from nearest rendered and reference contours. The root never moves. Each attempt gets a Godot render at 320 square. The best score seeds the next bounded attempt. Failures retain the best record and halt.
3. In report.json each errors array is side by marker by view. Indices 0/1 are shoulder and upper axis, 2/3 elbow and forearm axis, 4 wrist, 5/6 palm axes, 7 through 12 paired index segment markers. Inspect numbered ref PNGs and fit or pass review strips in order. Panels show reference, candidate, alpha blend, orange missing and blue excess silhouette with marker arrows, then the previous accepted key when available. comparison.mp4 shows reference, fixed rest baseline and final replay.
4. The six component scores in order are wrist, elbow, projected arm directions, projected palm directions, silhouette intersection over union and projected index segment directions. Weights start at 25/20/20/15/10/10. Position credit falls linearly to zero at 10% of frame width, direction credit at 90 degrees. Use the lower coordinate or endpoint confidence without redistributing missing weight. The score is a weighted mean. Keep these provisional weights until evaluated on diverse independently reviewed takes.
5. Require at least 90%, every marker within 1.2% of width, confidence at least 0.6, silhouette IoU at least 0.95, valid hierarchy, projection parity, rotation magnitude limits and speed and acceleration guards in radians per second and per second squared. The first skinned surface is checked for triangle area ratios outside 0.1 to 4, with a 0.1% outlier limit. A torso cylinder checks deep penetration on this upright body. These are proxies. They cannot certify anatomy, every intersection or visual quality.
6. Reduce small local rotation reversals only where projection changes remain small. Rerender changed keys. Reload candidate.tres as an Animation, test a halfway rest blend and seek through every PTS at 640 square. Subdivide failed intervals and repeat within the pass limit. runtime.gd duplicates the resource in memory, maps shared tracks into [PlayerAnimator](../../scripts/player/player_animator.gd), blends into and out of walking and checks playback. It writes no game resources.

Keep posture grounded, preserve the action's timing and weight transfer, and inspect contact holds and release before retargeting. Preserve original clip names, phase, root policy, procedural hand ownership, camera behavior, interruption latency and existing gameplay events. Export review-only local quaternion tracks in seconds. Require separate evidence for a new motion category, rig, camera or performance target.

## First-person weapon matching

Use [gun.py](gun.py) for camera-relative actions with both grips maintained. Use the Python environment and GODOT variable above. Launch from the repository root with a new output folder for each run.

~~~powershell
$out = Join-Path $PWD ".animation-local/gun-$(Get-Date -Format yyyyMMdd-HHmmss)"
& $p tools/local_animation/gun.py $out --item rifle_m4_carbine
~~~

The [isolated scene](../animation_review/gun_match.gd) uses WeaponModels.build_stack, the 54-bone [view hands](../../scripts/player/view_hands.gd), a fixed 80 degree camera and the existing [M4 inspection](../animation_review/m4_inspect.gd) pose and spring path. It uses the standard hold fingers throughout. Source capture records projected anchors and camera-space joints separately from video. The solver receives no source weapon transforms. Other item IDs need four valid markers and a compatible two-hand pose. Only the default M4 has been tested.

To supply external observations append --video take.mkv --markers markers.json. Use calibrated 960 by 540 footage with the same field of view, studio background and weapon assembly. markers.json contains one object per frame with relative PTS t in seconds, uv as four normalized image coordinate pairs ordered GripL, GripR, Sight, Muzzle, and joints as four camera-space metre triples ordered left elbow, left wrist, right elbow, right wrist. Supply eight confidence values in that same combined order. Missing or unreliable tracks block the solve. This path requires synchronized observations. It cannot infer those 3D joints from ordinary video alone.

SciPy fits six rigid pose variables by perspective reprojection, starting at hip or the previous accepted key. Godot solves both arms again for each trial. The score combines projected markers (45%, zero credit at 60 px), arm joints (35%, zero credit at 100 mm) and silhouette IoU (20%). Require at least 90%, each marker within 6 px, joints within 15 mm, silhouette IoU at least 0.93 and each wrist within 1 mm of its intended grip offset. Reject excessive translation or angular speed. The worker saves and reloads gun.tres with two tracks targeting ReviewGun, then replays every timestamp, subdivides bad intervals and checks five resets. The clip requires the review hierarchy and procedural hold callback.

Inspect gun.mp4 for reference, candidate and overlay, gun-report.json for errors, and worker.log for engine failures. The controlled 2.4 s M4 run used 30 keys for 73 samples, including an insertion at frame 7 after silhouette rejection. Mean similarity was 98.73%, minimum 94.98%, peak marker error 5.29 px and maximum wrist drift below 0.001 mm. All five resets restored the rig. The job took 23.92 s after startup on the RTX 4090. Inspect right finger intersections visible around the source grip and replay before considering integration. The reset probe restores the hip pose directly. It does not exercise live state transitions. Finger contact, deliberate releases, moving magazines, reload events, recoil, ADS, accessories and network playback require separate validation. No production asset is approved by this script.

## Finger fitting and review

For attachment contacts, shared hand poses, rig calibration and the live editor, see [Weapon hand placement](GRIPS.md).

The M4 uses separate firing, handguard, empty magazine and fresh magazine poses. ViewHands applies a wrist correction and blends three joints per digit after arm IK. The middle finger closes first. The thumb closes last and opens first. The local solver uses the existing rig's rest and punch axes plus mesh contacts. Occluded poses are inferred from the rig and grip shape.

Use the Python environment and GODOT setting above. From the repository root, capture the current model and fit a candidate in a private job.

~~~powershell
$job = (New-Item -ItemType Directory ".animation-local/fingers-$(Get-Date -Format yyyyMMdd-HHmmss)").FullName
$scene = "res://tools/animation_review/reload.tscn"
$opts = @("--path", ".", "--rendering-method", "gl_compatibility", "--resolution", "960x540", "--audio-driver", "Dummy")
& $env:GODOT @opts $scene -- $job calibrate
& $p tools/local_animation/fit_fingers.py $job
~~~

Inspect fingers.json and finger_poses.gd. The solver leaves production files alone. To preview a new candidate, stage it as scripts/player/m4_finger_poses.gd in a test checkout. The next commands evaluate the profile loaded by Godot. Keep the old render in a separate folder for comparison.

~~~powershell
& $env:GODOT @opts $scene -- $job full 60fps
& $p tools/local_animation/review_fingers.py $job "$job/calibrate.json"
~~~

Add --before followed by a previous 60 fps job to render matched close-ups in fingers.mp4. For fixed grips, pass a completed M4 gun.py job as the first argument and keep the same calibration. Review gun.mp4 alongside finger-report.json. The report checks all 30 joints for sudden rotation above 45 degrees per 1/60 second and estimates per-digit clearance during full contact. It flags penetration over 3 mm or separation over 6 mm, allowing the extended firing index to stay clear. Sparse renders may miss fast motion.

Check the frames visually through reach, extraction, magazine exchange, seating and return. Convex envelopes and estimated finger radii cannot prove skin clearance, especially between adjacent fingers, around the trigger guard or during partial releases. Adapt mesh selection, contact targets, phase windows and clip durations before using other weapons or timings.

## First-person handling across the weapon roster

Use the [reload review guide](RELOAD_REVIEW.md) for the filmed and game observations, M4 and AK contact windows, calibrated four-camera review and alternate tactical pass.

The M4 keeps its own motion library and finger profiles. The other eleven weapons use [weapon_carry.gd](../../scripts/player/weapon_carry.gd) for stride and inspection, [weapon_handling.gd](../../scripts/player/weapon_handling.gd) for release and part timing and [weapon_hands.gd](../../scripts/player/weapon_hands.gd) for two wrists and 30 finger joints. The player supplies foot phase, springs, recoil, ADS and the existing reload event queue. Firing, inventory, audio and networking stay in the game controller.

To reproduce a check, start in the repository root with the Python environment and Godot executable described above. Use a fresh private directory for each capture. The geometry pass uses default assembled stacks. Recalibrate after changing a grip, rig, magazine or moving part.

~~~powershell
$job = (New-Item -ItemType Directory ".animation-local/handling-$(Get-Date -Format yyyyMMdd-HHmmss)").FullName
$geometry = (New-Item -ItemType Directory "$job/geometry").FullName
$opts = @("--path", ".", "--rendering-method", "gl_compatibility", "--resolution", "960x540", "--audio-driver", "Dummy", "--disable-vsync")
& $env:GODOT @opts res://tools/animation_review/contacts.tscn -- $geometry
& $p tools/local_animation/fit_contacts.py $geometry
& $p tools/local_animation/gun.py "$job/stride" --item rifle_m16_service --stride 1.605397
$scene = "res://tools/animation_review/handling.tscn"
& $env:GODOT @opts $scene -- "$job/main"
& $p tools/local_animation/review_handling.py "$job/main" $geometry --encode
& $env:GODOT @opts $scene -- "$job/detail" 240fps near only pistol_p9 clips empty trigger interrupt
& $p tools/local_animation/review_handling.py "$job/detail" $geometry --encode
$wide = $opts -replace '^960x540$', '1920x1080'
& $env:GODOT @wide $scene -- "$job/angles" multi 240fps only rifle_ak47 pistol_p9 clips empty clear
& $p tools/local_animation/review_handling.py "$job/angles" $geometry --encode
~~~

The fitter writes a candidate `weapon_grips.gd` beside the geometry directory. The review loads the project profile. Stage a changed candidate in a test checkout before evaluating it. The stride job compares a controlled fixed-grip Godot sequence with its exported track at 60 Hz. Its score measures replay error. Ordinary monocular references provide timing and visible 2D features only. Keep the footage, decoded timestamps, hashes, landmark measurements and renders in the private job.

The handling scene samples at 120 Hz by default. Use `near` for the support side, `reverse` for the trigger side, `draft` for sparse pictures or `measure` for traces alone. Combine `only` with item IDs and `clips` with walk, run, inspect, empty, tactical, cycle, clear, trigger or interrupt. The P9 interruption passes directly from inspection into a reload and cancels it. Video encoding requires a full render. Each trace includes recovery, moving part transforms, projected markers, arm joints, grip weights and individual finger rotations.

Use `multi` to capture four synchronized views of one pose. At 1920×1080 each tile is 960×540. The top row shows the player camera and an elevated view. The bottom row shows the support and trigger sides. The last three cameras follow the weapon and can reveal the ends of the first-person arm meshes. Judge framing in the player camera. Use the other angles to check forearm twists, finger placement and moving parts.

The report checks camera transforms and joint rotation, and records peak wrist and elbow acceleration. Joint turns are normalized to 60 Hz. The wrist bend check measures the angle between the forearm and the line from wrist to middle knuckle, flagging folds over 90 degrees on either hand for review. The capture rate is a simulation sampling rate, independent of real-time rendering performance.

Check the existing magazine release, seat and bolt cues at 18%, 62% and 86% of the applicable reload. The shell examples use three queued inserts. Inspect the AK and Galil magazine pivots, P9 palm against the base plate, the Rook sleeve leaving view, Farmhand pump and both bolt handles. Check the trigger finger against the guard on both sides. The four models without a separate trigger mesh use side-view estimates. The verifier measures full contacts against local convex envelopes, with the thumb and two leading fingers required on the action. It cannot detect every skin intersection or validate arbitrary attachments. Run the weapon tests and check the player camera in a raid, including immediate interruption and recovery, before using the result.

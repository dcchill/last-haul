# First-person M4 inspection candidate

For current first-person skeletal review, see the [motion lab](MotionLab.md) and [arsenal reload findings](../../Documentation/HumanAnimation/Reconstruction.md#arsenal-reloads).

## Seven motion variants

[M4 variants](m4_variants.gd) extends the earlier candidate. Set check_index or reload_index before a preview and keep that selection for the entire state. The [review scene](variants.tscn) exercises each choice in order at 60 Hz. It never changes the production player script. Each preview includes 24 frames of settling after the state. The inspection notice uses the existing event queue. The reload preview drives the visual clock directly and keeps the model intact. The action is implied below the frame. No live reload, inventory change or networking is simulated.

The corrected local source was MWII M4 reloads in real life.mp4. The local folder .animation-local/m4_takes contains the following evidence.

* reference/manifest.json records the source hash. shots.json holds decoded timestamps, FFmpeg scene scores and whole-frame mean absolute RGB change at 160 by 90. A 0.06 scene score threshold on this video yielded six cuts. Adjacent frames are in boundaries.jpg. The seven silent takes in shots preserve all 2013 video frames in order. Keep them private. Redistribution rights are unverified.
* The reference number on each candidate indicates an editorial pacing reference. The labels describe the original game variants. They are not a classification of actions in the video. The motion data describes image change only. Camera-space pose targets were authored and the existing Godot solver supplied both arms. No source footage or sound is included in the game clips.
* The first draft moved the silhouette completely out of the frame for too long. The next pass kept the upper edge visible, shortened the pauses and added lateral drift. Compare draft/review.jpg and v2/review.jpg. The checks keep the 2.4 second clock. Arc and Drop use 2.3 seconds. Drift and Rebound use 2.9 seconds.
* Open review/index.html locally for playback and frame stepping, review/variants.jpg for the pose sheet or final/variants.blend for a marked timeline. review/review.json records frame ranges, step sizes, model-relative wrist drift, recovery and target-only CPU time. These timings exclude IK and rendering. The Blender bake uses the same default model export as the single inspection.
* The sampled side view uses the test flag. It simulates 63 transitions to idle across three interruption points at 30, 60 and 120 Hz. It checks the restored finger rotations and spring convergence. These tests do not cover actual game input, full contact geometry, alternate appearances or multiplayer. Review remains pending.

### Rebuild the variants

From the project root, create a new capture directory and use the existing local tools. The optional side review takes a separate output directory and the flags side draft test. Leave out bake for that review.

```powershell
$run = (New-Item -ItemType Directory ".animation-local/variants-$(Get-Date -Format yyyyMMddHHmmss)").FullName
$env:APPDATA = (New-Item -ItemType Directory "$run/profile").FullName
& .\Godot_v4.7.2-stable_win64_console.exe --path . --rendering-method gl_compatibility --resolution 960x540 --audio-driver Dummy --log-file "$run/game.log" res://tools/animation_review/variants.tscn -- $run bake
& C:/AI-Animation/.venv/Scripts/python.exe tools/animation_review/package_variants.py $run "$run/review"
& 'C:/Program Files/Blender Foundation/Blender 5.3/blender.exe' -b --factory-startup -t 4 --python-exit-code 1 -P tools/animation_review/bake.py -- $run .animation-local/inspect/candidate/prop.glb
```

## Original single inspection

The [candidate](m4_inspect.gd) subclasses PlayerWeapons for local review. The active player still uses PlayerWeapons. The existing state machine, 2.4 s duration, events, springs, arm IK and default item assembly drive the [review scene](review.tscn). The override adds a two-beat cosmetic arc and blends six finger bones relative to the held pose. All other state targets defer to the parent.

## Local evidence

Open .animation-local/inspect/compare.mp4 for current and candidate at 30 fps. candidate.mp4 and side.mp4 contain 85 frames each, including recovery. sheet/contact_sheet.png samples the candidate. candidate/inspection.blend contains a baked review copy at 30 fps. Godot remains the source of truth for materials and procedural motion.

The user-supplied 5.36 s reference was used locally for broad timing and composition. See reference/manifest.json for its hash and timestamps. motion.json contains 134 screen-space measurements from decoded frames at 25 fps. For the 320 by 180 sky-background proxy, pixels with blue minus red below 30 and green below 160 count toward the foreground centroid, coverage and change in the mask. These are approximate silhouette measurements with unknown confidence. The main change of framing around 2.6 to 3.2 seconds informed the transition into the second pose. Depth, arm poses and finger movement were authored or solved in engine. No reference audio or footage is embedded. Keep the review private pending rights clearance for the video and [hands](../../assets/survivor/hands/CREDITS.md).

The first pass held too long and read low. The next pass raised the arc and added delayed settling. A broad finger adjustment over-relaxed the hand. The final version limits that change to two fingers. At 80 degrees vertical FOV, the default configuration passed the event and recovery checks. Both wrists stayed within 0.001 mm of their original model-local positions. This measures IK drift only. Mesh contact and every possible intersection remain subject to visual review. Five simulated exits restored all finger rotations. The pose and finger functions together averaged 5.819 microseconds over 6000 samples on this machine, excluding the rest of the game and rendering. Godot logged a certificate store error during offline startup. Live gameplay, alternate attachments, network presentation and full frame cost are untested.

## Reproduce from the repository root

Use a fresh output folder. Run the following commands sequentially. For the current pose or side camera, omit bake and select baseline or side with a separate output folder. The test flag exercises cancellation and timing without recording images.

```powershell
$out = (New-Item -ItemType Directory ".animation-local/review-$(Get-Date -Format yyyyMMddHHmmss)").FullName
$env:APPDATA = (New-Item -ItemType Directory "$out/profile").FullName
& .\Godot_v4.7.2-stable_win64_console.exe --path . --rendering-method gl_compatibility --resolution 960x540 --audio-driver Dummy --log-file "$out/game.log" res://tools/animation_review/review.tscn -- $out bake
& .\.animation-local\ffmpeg.exe -framerate 30 -i "$out/%04d.png" -c:v libx264 -threads 4 -crf 16 -pix_fmt yuv420p "$out/preview.mp4"
& 'C:/Program Files/Blender Foundation/Blender 5.3/blender.exe' -b --factory-startup -t 4 --python-exit-code 1 -P tools/animation_review/bake.py -- $out
```

## M4 first-person reload review

The runtime in [m4_motion.gd](../../scripts/player/m4_motion.gd) uses the supplied 60 Hz recording at 9.25 to 12.00 seconds for retention and 13.83 to 16.00 for the empty rifle path. The support hand follows the visible pull at 3.8 to 4.4 seconds. It grips before release and carries the outgoing magazine below the frame before changing grips. The player clock remains 2.3 and 2.9 seconds before modifiers. Magazine release starts at 18%, ammo transfers at 62% and the empty action closes at 86%. Keep the original Cransh resource for shooting and movement.

The review uses the game model and hands at 80 degrees vertical FOV. It tests six interruptions per variant, checks wrist contact on both magazines and records at 60 Hz with the 60fps flag or 30 Hz without it. Run from the repository root with the Python dependencies in [the matching guide](../local_animation/MATCHING.md) and GODOT set to the console executable.

~~~powershell
$out = (New-Item -ItemType Directory ".animation-local/reload-$(Get-Date -Format yyyyMMddHHmmss)").FullName
$old = $env:APPDATA
try {
    $env:APPDATA = [IO.Directory]::CreateDirectory("$out/profile").FullName
    & $env:GODOT --path . --rendering-method gl_compatibility --audio-driver Dummy --resolution 960x540 --log-file "$out/game.log" res://tools/animation_review/reload.tscn -- $out full 60fps
} finally { $env:APPDATA = $old }
& $p tools/animation_review/compare_reload.py "$HOME/Downloads/MWII M4 reloads in real life.mp4" $out
~~~

Keep the per-job footage private. Compare reload.mp4, comparison.mp4 and comparison.json. The comparison aligns normalized phase with the reference. The template tracker measures the front sight only in visible intervals, rejecting correlation below 0.8. Look for finger penetration, unsupported magazines and discontinuities separately. The video lacks depth and finger landmarks. Magazine rotation, support-hand contact and finger curl are authored for this rig. The reference uses different rear sights. This isolated stage excludes gameplay springs, camera shake and player movement. Run test_m4_reload_exchange_and_cancel in the attachments suite for the raid event checks.

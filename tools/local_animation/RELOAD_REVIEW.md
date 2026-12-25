# First-person reload review

Use the [animation pipeline](../../.agents/skills/last-haul-animation-pipeline/SKILL.md) and [matching environment](MATCHING.md#reproduce-the-controlled-capture). Keep source video, frame timestamps, hashes, measurements and review renders in a fresh ignored job. Save a baseline with the same assembly, camera, clock and action before changing a pose.

## What to look for in reference footage

These clips were reviewed at 60 decoded frames per second. The times below identify visible events. Playback edits, occlusion, lens differences and the choice of props limit what can be inferred. Use the silhouettes and timing to guide original motion on the game rig. Model dimensions and contact transforms come from the assembled Last Haul meshes.

| Source | Visible cue | Application |
| --- | --- | --- |
| [Nemsk, filmed AR-pattern handling](https://www.youtube.com/watch?v=pY2gWHoHRjU&t=72s) | Around 73.4 s the incoming magazine and hand rise together. The hand follows through before peeling away. | Compare the speed of the magazine relative to the well and the movement of the palm relative to the magazine separately. |
| [Python, filmed AKM handling](https://www.youtube.com/watch?v=Rh_V9YTPW84&t=2s) | In the opening take the support hand leaves around 2.6 s, the old magazine clears around 3.0 s and the fresh one rises around 3.8 s. The hand rocks it home by roughly 4.5 s and returns forward before the right hand moves around 5.1 s. | Separate the two reaches. Let the support hand take the weight before the right hand lifts. Use the later slow playback for pose inspection only. |
| [M4sked, first-person AR animation](https://www.youtube.com/watch?v=j-FWlbaAM_c&t=384s) and [AK animation](https://www.youtube.com/watch?v=j-FWlbaAM_c&t=254s) | The perspective makes the leading edge, wrist turn and brief seating motion readable. The weapon settles after the hand changes direction. | Review the silhouette at gameplay FOV. Overlap alignment and the last push. Leave time for the fingers to open. |
| [Hopy, first-person AK sequence](https://www.youtube.com/watch?v=tWI4GaSXB4o&t=38s) | The right-hand finish reads from the player camera. | Check how much of the view each forearm covers as the weapon turns. |

Decode by presentation timestamp. Record edits and repeated frames. Keep observed boundaries separate from inferred movement below the frame. An ordinary single view cannot establish 3D finger positions. Compare the same events across takes, then check the full sequence at its original speed. A 240 Hz rig review increases sampling of the authored animation only.

## Current contacts

The in-game reload clock supplies the duration. The existing release, seating and closing cues are at 18%, 62% and 86% of the relevant reload. Keep ammunition, interruption, inventory, firing, recoil and network behavior in the weapon controller.

- [M4](../../scripts/player/m4_motion.gd) uses one magazine per grip. Check extraction at 16.7–32.4% and insertion at 43.5–65.5%. Both meshes may be visible to the renderer during the tactical exchange only while below the viewport. Inspect the top edge as it rises. The grip, mesh and well should converge continuously through 62%. Match the seated transform before switching meshes and keep the fingers closed through contact.
- On an empty M4 reload, check the thumb against the bolt catch at 84%. The charging handle stays latched throughout both reloads. The current model has no separate moving carrier.
- [AK](../../scripts/player/weapon_handling.gd) uses the front lip of the assembled magazine as the hinge at 18–23.4% and 55.6–62%. Check it in receiver space. The [fitter](fit_contacts.py) uses overlapping bands along the magazine because a single convex hull bridges the curve and can hide floating fingers. Refit if the mesh changes.
- On the empty AK, the left hand supports the front before the right hand leaves the firing grip. The right fingers follow the exposed end of the action during the pull at 80.7–83.3% and release for the return. Inspect the opposite wrist during jam clearing. Tactical reloads keep the right hand on the firing grip.
- During a reach, inspect the elbow as the arm nears full extension. Blend the reachable shoulder positions and maintain the palm contact. Check the forearm against the stock from above, then review both hands from the sides. A smooth wrist path alone can conceal an elbow snap.
- Switch slots during insertion and during recovery. The [controller](../../scripts/player/player_weapons.gd) cancels pending events immediately. When swapping away from the M4, lower the outgoing assembly from its last displayed pose with its grip intact. Ordinary cancellation restores the home pose. Re-equip and verify the chamber count on both sides of the seating cue.

## Other first-person assemblies

Compare [filmed pistol, rifle and shotgun handling](https://www.youtube.com/watch?v=pY2gWHoHRjU), [the short magazine exchange](https://www.youtube.com/watch?v=6VB2sYmzoxI&t=35s) and [the shell sequence](https://www.youtube.com/watch?v=hKdmBienxyQ&t=165s) with the [pistol](https://www.youtube.com/watch?v=fi-xAJdvZrE&t=77s), [carbine](https://www.youtube.com/watch?v=v9MwcE4Rg7Q&t=70s) and [launcher and bolt animation studies](https://www.youtube.com/watch?v=D3vshrYt4q0&t=168s). Match events by hand contact. Weapon size, reload clocks and camera angles vary across these takes.

| Assembly | What to check |
| --- | --- |
| P9 | In a first-person raid, fire the last round. The slide stays open through magazine seating. The support hand pulls it back and releases it by 86%. Check that cancelling before seating keeps the slide open. A tactical reload keeps it shut. Check both strokes during a jam clear. The procedural review below still covers the remote replica and its thumb release. |
| M16 and MCX | During an empty reload the old box leaves under its own weight. During a tactical reload the hand carries it down. Review the thumb at the lower edge of each well, then the rear control as the fingers release. |
| Galil | Check the lip in Galil magazine space at 18–23.4% and 55.1–62%. The left hand moves to the side control on empty. Its pivot, grip and action differ from the AK. |
| Hornet and Vektor | Check the short box against the heel of the palm and the longer box against the forearm. Keep the fingertips below the receiver. |
| Parallax | Review the rearward socket from the trigger side. The left hand must be back on the fore-end before the right wrist follows the lever. |
| Model 700 and Farmhand | Inspect the first reach, a repeated round and the last withdrawal. Hand position, thumb pressure and weapon tilt should carry across each queued event. Check top entry on the rifle and underside entry on the shotgun. |
| Rook | The player should see the hand under the sleeve. Check the lift and transfer in the elevated view, then verify the sleeve has left the player frame before removal. The model represents a sleeve exchange. |

For the Farmhand, Model 700 and Parallax, sample the separate cycle clip at 0.20 and 0.38 seconds to verify the two existing impulse cues. Include the lever rotation when checking the rifle grips. Test switching slots during a pickup. Preserve the visible contacts on the outgoing assembly and clear the pending events immediately.

Check the Model 700 at full draw with and without an optic. The shaft should remain inside the fixed bridge as the right hand turns the knob. The empty reload carries the open bolt into the final cycle. A top-up closes during the last withdrawal. The [editable Model 700 action](../weapons/atelier/lodge_action.blend) contains the moving `Bolt` for `Action` and the fixed `Bridge` for `Body`. Keep the original sockets, material atlas and second UV layer when replacing either shell. Rebuild the scoped variant from the split host using [scoped_hosts.py](../weapons/attachments/scoped_hosts.py).

The [review script](review_handling.py) projects loose-part visibility changes into the 80° 16:9 player camera. It checks the first or last visible mesh vertices. A shell consumed by a queued insertion needs visual review at the port. This check does not model occlusion or alternate fields of view.

## Magazine contacts

Capture the factory assembly and use the [contact fitter](fit_contacts.py) to place the index pad and align the palm with the front edge at that height. The [modular fits](fit_armory_hands.py) follow the magazine part across compatible receivers. The AK family keeps its original shared contact. Check both AK variants against the saved rock-in motion. Check the installed part in the game after swapping it. Keep each contact in the moving magazine's frame and inspect the thumb from above.

For a separate magazine report, run the following after setting up the job and standard geometry below. Include the modular geometry in the same private folder. The script samples the game rig at 240 Hz. Render the player and side views separately for visual review.

~~~powershell
& $env:GODOT @opts res://tools/animation_review/contacts.tscn -- $geometry armory
$boxes = & $p -c "import sys; sys.path.insert(0, 'tools/local_animation'); from fit_contacts import BOX_GRIPS, BASE_GRIPS; print(*BOX_GRIPS, *BASE_GRIPS, sep=chr(10))"
& $env:GODOT @opts $scene -- "$job/boxes" measure 240fps only @boxes clips empty tactical
& $p tools/local_animation/review_handling.py "$job/boxes" $geometry --magazines
~~~

Inspect `magazine-report.json` for both takes of each named assembly. For a side grip the index should reach at least 40% of the way up the free magazine and all four pads should clear its base. For a 9mm or .45 reload measure the fingertips against the tilted floorplate. The lower two pads should cup the underside. Step through the upward drive from 58.6% to 62% and check that the palm rebounds without moving the seated magazine. Also sample the P9 in the player camera because its local view uses a dedicated clip. Compare the rigid carry and seated push separately. During the roll the thumb and index keep their purchase as the lower fingers clear the edge. Gaps estimate skin clearance from a mesh envelope. Check the actual glove from both sides. The regular handling report still covers the other grips, wrists and mechanism.

## Reproduce the review

From the repository root, set `$env:GODOT` and `$p` as in [MATCHING.md](MATCHING.md#reproduce-the-controlled-capture). The geometry pass uses default assemblies. The M4 has its own calibration. Keep it alongside the per-item files for this combined review.

~~~powershell
$job = (New-Item -ItemType Directory ".animation-local/reloads-$(Get-Date -Format yyyyMMdd-HHmmss)").FullName
$geometry = (New-Item -ItemType Directory "$job/geometry").FullName
$detail = (New-Item -ItemType Directory "$job/detail").FullName
$opts = @("--path", ".", "--rendering-method", "gl_compatibility", "--resolution", "960x540", "--audio-driver", "Dummy", "--disable-vsync")
$wide = $opts -replace '^960x540$', '1920x1080'
$reload = "res://tools/animation_review/reload.tscn"
$scene = "res://tools/animation_review/handling.tscn"
& $env:GODOT @opts res://tools/animation_review/contacts.tscn -- $geometry
& $env:GODOT @opts $reload -- $geometry calibrate
& $env:GODOT @opts $reload -- $detail full 60fps
& $p tools/local_animation/review_fingers.py $detail "$geometry/calibrate.json"
& $env:GODOT @wide $scene -- "$job/main" multi 240fps only rifle_m4_carbine rifle_ak47 clips empty tactical
& $env:GODOT @wide $scene -- "$job/alternate" multi 240fps alternate only rifle_ak47 clips tactical
& $env:GODOT @wide $scene -- "$job/clear" multi 240fps only rifle_ak47 clips clear
& $env:GODOT @wide $scene -- "$job/others" multi 240fps only pistol_p9 rifle_m16_service rifle_mcx rifle_galil rifle_parallax rifle_rem700 smg_hornet smg_vektor_m45 shotgun_farmhand launcher_rook clips empty tactical cycle
foreach ($take in "main", "alternate", "clear", "others") {
    & $p tools/local_animation/review_handling.py "$job/$take" $geometry --encode
    if ($LASTEXITCODE) { throw "Review $take handling-report.json" }
}
~~~

The M4 is opt-in for the two reload clips. The standard roster pass keeps its previous scope. Check the Godot log for both exchange passes and any assertion failures. Review the [finger clearance estimates](MATCHING.md#finger-fitting-and-review), joint turns, wrist bends, pivot drift, seat timing and mesh visibility. The close cameras follow the gun and can expose the ends of first-person arms. Compare the player view in a raid at normal speed, during an interruption and through recovery. Recheck modified attachments and camera settings separately. Record performance on the same hardware and distinguish pose evaluation time from total frame time.


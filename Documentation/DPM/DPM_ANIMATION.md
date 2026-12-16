# DPM animation

[PlayerAnimator](../../scripts/player/player_animator.gd) blends in-place clips from
[survivor_clips.glb](../../assets/survivor/anim/survivor_clips.glb).
[PlayerBody](../../scripts/player/player_body.gd) adapts the pose to the ground and equipment.
DPM controls displacement. The animation follows the player's actual velocity.

## Forward movement

| Speed | Clip | Quaternius source | Metres per cycle |
| --- | --- | --- | --- |
| 0.95 m/s | stand_walk | Walk_Loop | 1.28 |
| 2.0 m/s | stand_brisk | Walk_Loop | 1.72 |
| 3.4 m/s | stand_run | Jog_Fwd_Loop | 2.30 |
| 5.6 m/s | stand_sprint | Sprint_Loop | 3.20 |

The [builder](../../tools/survivor/anim/build_clips.py) retargets the loops, reduces walking
foot clearance and running torso twist, and plants the feet for the requested stride.
Left and right contacts start at phases 0 and 0.5. Keep the GLB and
[playback table](../../data/player_clips.json) together when rebuilding.
See the [source credits](../../assets/survivor/anim/LICENSE.txt) for reuse terms.

For a front and side check in the DPM arena, run
`godot --path . --fixed-fps 60 res://tools/survivor/anim/walk_film.tscn -- <existing-folder> slow,brisk,walk,sprint`.
The capture mode `walk` uses full forward input, which reaches the 3.4 m/s jog at default settings.

## First and third person

The complete survivor on layer 11 casts shadows and appears in third person.
For the local first-person camera, [SurvivorModel](../../scripts/art/survivor_model.gd)
draws the shirt, hips and full legs through the boots on layer 12. This copy uses the
same materials and bone motion. A separate view skeleton moves the collar behind the
eye and makes space for the forearms when looking down. The offset fades to zero
at the knees. The view copy casts no shadows and is excluded from chase and scope views.

The local camera draws [the supplied first-person hands](../../assets/survivor/hands/CREDITS.md)
on layer 2 alongside the viewmodel. The scope camera excludes this layer. The full survivor
keeps its own skeleton and shadows. Remote and headless players skip the view rig.

[ViewHands](../../scripts/player/view_hands.gd) follows the player's wrists while empty-handed.
The arms hang beside the thighs with a small counter-swing during walking and sprinting.
Looking down reveals the same wrist positions seen in third person. Crawling and traversal
retain their action poses. Melee requests alternate Punch_R and Punch_L. Both strikes reach
extension at source frame 12. Playback follows the existing melee windup. With an item
equipped, the same rig uses the finger pose from that frame and solves both arms against
the animated hand targets. The rig stays under the camera across equipment changes.

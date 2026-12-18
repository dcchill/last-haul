# P9 Service Pistol

The [supplied 9mm pistol](../../../../assets/weapons/pistol/CREDITS.md) replaces the earlier [Umber version](../Settlement/README.md). The item ID, saved parts, ammunition, recoil rules and gameplay timers are unchanged. The [converter](../../../../tools/weapons/p9.py) keeps the slide, barrel, trigger, magazine and top cartridge separate. The 191 mm pistol has 7,161 triangles. All six surfaces have tangents, normal maps and generated LODs. A shared texture atlas carries the metal and polymer finishes. Handling wear is strongest at the rear serrations, grip, corners and magazine floor plate.

The local P9 uses the same survivor hands as the other weapons. The imported rig drives the motion. Its 20,476-triangle glove and sleeve mesh is removed before the scene enters the tree. The firing wrist sits behind the grip and the support wrist wraps in from the left. During inspection and reloading the support palm follows the magazine and rear slide contacts. The [player controller](../../../../scripts/player/p9_motion.gd) samples the two idles, walk, run, draw, holster, fire, inspection and both reloads. The chase camera uses the survivor's own arms and follows the sampled wrists and moving pistol parts. Remote players retain the common handling controller. Loose items and inventory previews use the rigid pistol.

The magazine starts moving at 18% of the reload and seats at 62%. The empty slide closes at 86%. These correspond to frames 7, 35 and 69 in the 24 Hz source. The last shot holds the empty reload's catch pose across cancellation. The source has no jam clip, so clearing repeats the slide check from inspection with the magazine seated.

## Survivor hand fit

Local review files under `.animation-local/p9/` include `P9-player-hands.mp4`, the aimed view in `gripfinal/p9_0118.jpg` and four camera angles in `fit3/`. The review covered drawing, holding, aiming, firing, reloads, inspection, clearing and interruption. The focused run passed 650 checks. Sampling the motion and advancing the grip averaged 0.166 ms over 1,534 updates, excluding the arm solver and rendering. Total frame cost and live co-op were not remeasured for this change.

## Original import review on 2026-12-18

- Compared 599 samples across all ten clips before gameplay blending. Peak position differences were below 0.001 mm for the weapon, slide, magazine, visible cartridge, wrists, forearms, right index tip and left thumb tip. The parked cartridge is hidden during the start of the empty reload.
- Checked Woodlands in daylight, on approach to Station 07, inside, at night and with the light on. Checked the equipped pistol, aim, walking, recoil, both reloads, inspection, the chase and profile views, dropped item, inventory and rebaked icons. A second run verified a saved side attachment in rain at low quality.
- Local evidence is under `.animation-local/p9/`. See `P9-Woodlands.mp4` for a silent 30 fps raid sequence, `first_after/` for the 1080p stills, `fitted/` for rain and `multi3/` for the motion samples. The source GLB stays outside the game.
- [Weapon tests](../../../../tests/test_weapons.gd) cover draw, both reloads, cancellation, last-shot lock, two clearing strokes, inspection and holster. The focused run passed 914 checks. The broader run had 25 failures in five unrelated optics. The original loader reproduced all 25.
- All 584 scripts compiled. Rebuilding from the original GLB reproduced both models and seven texture files byte for byte. The project material review reported nine failures in Redline clothing, Rook ammunition, the HR70 rocket and the airframe kit. No P9 failures appeared in either review.

## Original import frame cost

Godot 4.7.2 Compatibility on Intel Iris Xe, Woodlands High at 1920 × 1080. One deployment alternated new, old, old, new with 150 measured frames in each warmed interval. The previous P9 used its original meshes and textures in a private scene. The table reports frame times in milliseconds.

| Model | Mean | p95 per run | p99 per run | Draw calls | Frame primitives |
| --- | ---: | ---: | ---: | ---: | ---: |
| Previous | 30.32 | 89.23 / 86.79 | 96.33 / 105.63 | 1,188 | 915,838 |
| Supplied | 30.77 | 85.28 / 93.87 | 96.21 / 105.63 | 1,191 | 926,169 |

Background load varied more than the mean difference. Separate clean launches reported 268 and 274 MiB of texture memory respectively. Both logged four OpenGL texture warnings on shutdown. The paired run kept resources cached between intervals. Live co-op, Forward+ and dedicated GPU performance remain unverified.

# M4 Carbine review

The factory M4 uses [AR Fps animset by Cransh](https://sketchfab.com/3d-models/ar-fps-animset-313208732e6440d490411c44c5897651) from the supplied FBX and matching local textures. The local metadata names the author and provides no redistribution licence. Verify rights before distribution.

The source FBX SHA-256 is `CADE4F52F3FB1326B0A119AD419091CDC966A2629C5D65B4A7CDD25B794130DF`.
Blender 5.3.1 imported the motion as one take at 25 Hz. The [motion controller](../../scripts/player/m4_motion.gd) samples frames 1–13 for recoil, 13–65 and 66–145 for reloads, and 146–179 for idle. The remaining frames move the model out of the held pose. The game keeps its own arms, locomotion, draw and inspection. The imported receiver and animations stay on the M4 across part swaps. The 0.84 m factory build uses the shared barrel, carry handle and a rail-mounted front sight. The imported red dot is removed.

Godot 4.7.2 Forward+ rendered these isolated views at 960 × 540 on Intel Iris Xe. The model has 25,551 visible triangles at rest across 13 meshes. The extra magazine shares its mesh. The scene embeds 1024-pixel materials with mipmaps.

| Distance | First person | Reload |
| --- | --- | --- |
| [Approach](approach.png) | [Held](held.png) | [Midway](reload.png) |
| [Profile](profile.png) | [Aim](aim.png) | [Contact](contact.png) |
| [Close](close.png) | | [Return](return.png) |

Both reloads produced finite poses and restored magazine visibility on cancellation at 101 progress samples each. The factory, optional optic, customized, long and stripped builds retained their animation nodes. The targeted Godot tests passed 2,900 checks. Live raid, inventory UI, co-op and frame-time comparisons remain unverified.

## Attachment checks

Compare the [factory handle](handle.png), [optional red dot](dot.png), [scope](scope.png) and [paired optic](paired.png) on the imported receiver. The [custom build](custom.png) and [reload](custom-reload.png) show the same receiver with alternate furniture. Existing inventory slot rules still apply.
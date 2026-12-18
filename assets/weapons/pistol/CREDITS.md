# P9 Service Pistol

Adapted from [9mm Pistol | First Person Animations](https://sketchfab.com/3d-models/9mm-pistol-first-person-animations-c26d7f5aa72f4b01a6da4578caa8f07f) by [1Matzh](https://sketchfab.com/1Matzh), licensed under [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/).

- [9mm Pistol](https://skfb.ly/oqQWx) by [Urpo](https://sketchfab.com/Urpo)
- [Modern Soldier](https://sketchfab.com/3d-models/modern-soldier-358b4fb07f0146cb9b9063342db5897a) by [Blue Spirit](https://sketchfab.com/Blue-Spirit), edited by 1Matzh
- Rig and animation by 1Matzh

The owner supplied `9mm_Pistol_Anim.glb` on 2026-12-18. Source SHA-256 is `10db69efab13744b31e18b60c10d805d7d61dee8f105516409c9435f2a04a1e3`.

Last Haul changes include separating the rigid pistol from the camera rig, removing the demo environment, target and unused magazine, converting the axes, repacking the textures and adding localized wear. The ten action clips are baked relative to the pistol. Gameplay supplies the clock, aim alignment and empty state. The slide check also supplies the two clearing strokes.

## Rebuild

Run [the converter](../../../tools/weapons/p9.py) with NumPy, SciPy and Pillow. Pass the original GLB and an empty staging directory. Copy the two GLBs and seven PNGs here, retaining the JSON and Godot import settings. Keep the camera rig at 24 Hz with the animation optimizer disabled to preserve the peak recoil frame. Import in Godot, run `res://tools/icons/bake_item_icons.tscn -- pistol_p9` and import the two icons.

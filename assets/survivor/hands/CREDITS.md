# First-person hands

The user-supplied *fps arms* folder provides the mesh, UVs and skin weights
from `FPS ARMS RIG 1.blend` and the 1024 × 1024 skin texture `new_diff.png`.
The folder contains no author or licence file. The test animation and FBX
copies are unused.

The rig and five actions come from *Fists 2025 [First Person Animations]*.
Its author.txt credits 1Matzh for animation and
[NoneCG](https://www.renderhub.com/nonecg/adult-male-arms-and-hands)
for the original model. Verify redistribution terms for both packages before release.

Run the [export script](../../../tools/survivor/export_hands.py) from the project
root with Blender 5.3. Pass the folder containing the base blend and PNG after
`--`. Neither source file is saved.

```sh
blender -b --factory-startup --disable-autoexec "fists-2025-first-person-animations/source/fists_anim.blend" --python-exit-code 1 --python tools/survivor/export_hands.py -- "fps arms"
```

The exporter fits the arms to the 54-joint bind pose used by
[ViewHands](../../../scripts/player/view_hands.gd), distributes forearm twist,
and keeps the shoulder openings outside the first-person view. The result has
8,152 triangles and one matte skin material. The supplied texture has no matching
normal map. Keep `fists.glb`, Godot's extracted `fists_new_diff.png` and both
import files together.

# First-person hands

The supplied *Fists 2025 [First Person Animations]* package credits 1Matzh for
the animations and [NoneCG](https://www.renderhub.com/nonecg/adult-male-arms-and-hands)
for the arms and hands. The package's author.txt identifies the model source.
The redistribution terms for this package have not been verified.

The [export script](../../../tools/survivor/export_hands.py) reads the original
fists_anim.blend with its sibling package textures folder. Keep the original
source layout. The FBX contains the same named takes. Only one rig is needed.

Run from the project root with Blender 5.3.

```sh
blender -b --factory-startup --disable-autoexec <package>/source/fists_anim.blend --python-exit-code 1 --python tools/survivor/export_hands.py
```

The GLB contains 10,644 triangles, the color and normal maps, 54 weighted joints
and five baked actions. Godot extracts the two PNGs on import. Keep the GLB,
the PNGs and their import settings together.

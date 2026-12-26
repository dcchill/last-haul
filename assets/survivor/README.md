# Survivor model

The player and creator share [one textured character](buzzcut.glb). The [editable rig](../../Documentation/development/Player%20art/Buzzcut_Rigged.blend) includes the mesh, the armature and the four packed source maps. The original file in Downloads is unchanged. See [source and rights](LICENSE.txt), the [art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and [Godot captures](../../Documentation/AssetProduction/Survivor/README.md).

## Construction

The 1.80 m character wears a black T-shirt, cargo trousers with flapped pockets and lace-up boots. Shirt seams, pocket edges and boot hardware use the supplied UVs and 2048 px base color, tangent normal, roughness and metallic maps. The glTF packs roughness in green and metallic in blue. Godot extracts three textures, generates mipmaps, compresses for VRAM and builds LODs. Keep their import sidecars. The runtime softens specular highlights and uses anisotropic filtering.

The character has a 24,557-triangle body and a 20,544-triangle pair of [tactical gloves](hands/CREDITS.md). Both surfaces share the 52-bone skeleton with up to four weights per vertex. The rest pose is an A pose with boot soles at floor level. The glTF faces +Z. The runtime rotates it into the body frame. DPMBody supplies the solved joints, including the wrists. The head moves with the neck. No facial rig or baked clips are included.

## Hands

In Blender, select Armature in Pose Mode. Each wrist parents five three-bone chains. For example, LeftHandIndex1 through LeftHandIndex3 articulate the left index finger. Rotate around local X to flex toward the palm. Both thumbs have their own axes for opposition. The mesh has extra geometry along the knuckles and fingertips.

In Godot, SurvivorModel.apply accepts optional curl_l and curl_r values from 0 (open) to 1 (fully flexed). Unspecified values follow the current relaxed or grasping pose. The world and creator use this rig. First person uses [separately fitted arms](hands/fists.glb) for the same gloves.

New saves use soldier and buzzcut. The original cosmetic IDs survive save and load. All profiles display the same active model, with equipment handled separately. Missing character assets still use the DPM fallback.

## Rebuild

Run from the project root in PowerShell with Blender 5.3 and Godot 4.7.2. First regenerate the bare [first-person arms](hands/CREDITS.md) and the editable body. Save manual edits separately. The final fitting step needs NumPy, SciPy and Pillow. It updates both bare GLBs and leaves the source Blender files unchanged.

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' -b --factory-startup --disable-autoexec "$HOME/Downloads/Meshy_AI_Soldier_Buzzcut_Character_20261214_texture.blend" --python-exit-code 1 -P tools/survivor/rig_buzzcut.py
python tools/survivor/fit_gloves.py "$HOME/Downloads/tactical-combat-gloves-3d-model/source/glove.glb"
.\Godot_v4.7.2-stable_win64_console.exe --path . --headless --import
.\Godot_v4.7.2-stable_win64_console.exe --path . --resolution 1920x1080 res://tools/survivor/review.tscn -- "$PWD/.tmp/survivor" studio
.\Godot_v4.7.2-stable_win64_console.exe --path . --resolution 1920x1080 res://tools/survivor/review.tscn -- "$PWD/.tmp/survivor"
```

The older parts below are retained for reference. The active model has no dependency on them.

## Original survivor sheet

The original parts use the [survivor sheet](../../Documentation/design/survivor_sheet.png) and the cmodel pipeline.

| Folder | Parts | Triangles |
| --- | --- | --- |
| `bodies/` | scavenger, ranger, operator, shadow, winter, civilian | 2.4k to 2.8k, skinned |
| `heads/` | beanie, hood, cap, helmet, balaclava | 0.9k to 1.2k, static, origin at the Head bone |

### Rebuilding the original parts

Each part starts as a full 1.8 m T-pose character. Crop its reference from the sheet, then run from the cmodel folder:

```
python pipeline\cmodel.py run <crop>.png --name sv_<kind>_s21 --pose-only --seed 21 --prompt-extra "<identity>"
python pipeline\cmodel.py run <posed>.png --name sv_<kind> --posed <posed>.png --seed 21 --height 1.8 --faces <n>
```

`<kind>` is `body_<id>` or `head_<id>`. Bodies use 3200 faces. Heads use 6000 because only the part above the neck is kept. The scavenger concept uses seed 47, because seed 21 turned the red hip strip into a wide belt.

Then split them at the neck and import:

```
blender -b --factory-startup -P tools/survivor/split_survivor.py -- <cmodel output> <repo>/assets/survivor
godot --headless --path . --import
```

Each `*_palette.png.import` must keep `mipmaps/generate=false` and `detect_3d/compress_to=0`, so the 16 px colour swatches stay exact.

## Empty glove slot

The two equipped source scenes still include tactical gloves. PlayerBody selects the geometry-only [body](bare_body.res) and [arms](bare_arms.res) with intact hands for an empty slot. The same skeletons and atlas materials drive both states. See the [apparel review and recovery commands](../../Documentation/Apparel/README.md).

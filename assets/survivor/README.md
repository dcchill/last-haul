# Survivor models

> Match the Woodlands standard for believable anatomy, scale and material response. Preserve rig and equipment interfaces. See the [current art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md).

Faceted low-poly player parts generated from `docs/design/survivor_sheet.png` with the cmodel pipeline (`C:\Users\daria\Desktop\cmodel`). Any head fits any outfit, which gives 30 combinations.

| Folder | Parts | Triangles |
| --- | --- | --- |
| `bodies/` | scavenger, ranger, operator, shadow, winter, civilian | 2.4k to 2.8k, skinned |
| `heads/` | beanie, hood, cap, helmet, balaclava | 0.9k to 1.2k, static, origin at the Head bone |

## Rebuilding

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

## In the game

`SurvivorLook` lists the options and `Profile.look` stores the choice. `SurvivorModel` builds the chosen parts and copies the solved `DPMBody` joints onto the skeleton. Animation never moves the player. If the assets are missing, `DPMBody` keeps its generated segments.

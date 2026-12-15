# Infected models

Live raids use the [Drifter cohort and distant model](drifter/CREDITS.md). The standalone Runner remains for legacy yards and asset inspection.

> Preserve the existing rig and authoring contracts. Match the approved style in material response, anatomy and localized biological detail. See the [current art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md).

Textured low-poly skinned models for the Runner, Brute and Stalker, generated with Meshy on
2026-12-08. Task ids, prompts and licence terms are in each folder's `LICENSE.txt`.

1. `text_to_image`: a T-pose front view.
2. `image_to_3d`: `meshy-t2.5` with `pose_mode: t-pose` and a `meshy-n1` texture.
3. `rig_model`: `skeleton_template: mixamo`.
4. `tools/meshy/adapt.py` strips animations and the bone prefix, scales to height, downsizes the
   texture and enforces the triangle limit:

```
blender -b --factory-startup --disable-autoexec -P tools/meshy/adapt.py -- <kind> <rigged.glb>
godot --headless --path . --import
```

| Kind | Triangles | Limit | Texture | Height |
|---|---|---|---|---|
| runner | 5001 | 6000 | 512 px | 1.8 m |
| stalker | 5561 | 6000 | 512 px | 1.8 m |
| brute | 7131 | 8000 | 512 px | 2.4 m |

A `roughness` in `InfectedModels.SKINNED` keeps the model's own texture (nearest filtering with
mipmaps) in place of the matte treatment. The textures carry colour only.

The brute's weak point is the rear of the growth on its back (`Brute._build_hitboxes`); move
the hitboxes if the model's growth moves.

`InfectedModels.build()` loads these GLBs and falls back to the procedural part rigs if they are
missing. `InfectedSkin` creates the usual joint proxies at the bone positions. It folds the T-pose
arms down to the per-kind `splay` angle in `InfectedModels.SKINNED` and drives the skeleton from
the proxies, so AI animation, hitboxes and posed previews work unchanged.

`tools/build_infected_models.py` is an alternative hand-authored generator. It builds
vertex-coloured models with the arms already down; remove `splay` from `SKINNED` if you use it.

To check the models in the engine:

```
godot --path . res://tests/screenshot.tscn -- infected_poses:<kind> out.png
godot --path . res://tests/screenshot.tscn -- infected_hitboxes out.png
godot --path . res://tests/screenshot.tscn -- infected_anim:<kind>:<walk|run|idle|attack|charge|stalk|hit|death> out.png
```

The last view is a side-on filmstrip of the procedural animation (`Infected._animate`): eight
frames left to right through one gait cycle, attack or collapse.
- `limp` puts the bad leg on the camera side. Each infected picks a random bad leg and dead arm;
  the archetype's `limp`, `drag` and `limp_run` gait values set how broken it moves.
- `death` (shot from the front) and `death_back` run real ragdolls. `InfectedRagdoll` fits
  physics bodies to the skinned mesh and takes over the skeleton on death, starting from the
  body's momentum and the killing shot.

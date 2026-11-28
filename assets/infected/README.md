# Infected models

Faceted low-poly skinned models for the Runner, Brute and Stalker, generated from the infected
reference sheet with the cmodel pipeline (`C:\Users\daria\Desktop\cmodel`, default `--style faceted`):

1. Qwen-Image-Edit re-poses each front view from the sheet into a T-pose concept and redraws it
   as a low-poly character. The prompt extras below keep each monster's identity through the
   redraw.
2. TRELLIS.2 turns the concept into a textured mesh.
3. Blender blocks it out, collapses it to ~3k flat-shaded triangles, colours each face from a
   24-colour palette texture and auto-rigs it (Mixamo-style names, hand bones only).

| Kind | Concept seed | Triangles | Height |
|---|---|---|---|
| runner | 21 | ~3.1k | 1.8 m |
| brute | 21 | ~3.1k | 2.4 m |
| stalker | 21 | ~3.0k | 1.8 m |

To reproduce a model, run from the cmodel folder. `<crop>` is the kind's front view cut from the
sheet, and the `--prompt-extra` text is the identity list in `output/lp3_<kind>_s21` (for
example, the runner's is "Keep this infected zombie's identity: lean gaunt body, bald pinkish head
with a wide open screaming mouth and teeth, ...").

```
python pipeline\cmodel.py run <crop>.png --name lp3_<kind>_s21 --pose-only --seed 21 --prompt-extra "<identity>"
python pipeline\cmodel.py run <posed>.png --name lp3_<kind> --posed <posed>.png --seed 21 --height <m>
blender\blender.exe -b --factory-startup -P pipeline\blender_process.py -- --input output\lp3_<kind>\lp3_<kind>_trellis.glb --outdir output\lp3_<kind>_f3200 --name lp3_<kind>_f3200 --faces 3200 --height <m>
```

Copy `output/lp3_<kind>_f3200/lp3_<kind>_f3200_rigged.glb` to `<kind>/<kind>.glb`.
- Godot's importer extracts the `<kind>_lp3_*_palette.png` texture.
- Its `.import` disables mipmaps and 3D compression, so the 16 px colour swatches stay exact.
- `InfectedModels` samples the palette with nearest filtering.

The default 2k triangles lost the runner's open mouth, so the game uses 3.2k.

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

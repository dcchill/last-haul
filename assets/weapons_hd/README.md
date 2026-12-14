# HD weapon models (experimental)

> This document describes existing assets and implementation choices. For new visual work use the [current art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and the approved Woodlands reference.

High-detail remakes of the bare CC0 guns in `assets/weapons/`, made with the hymodel pipeline (Hunyuan3D 2.1 for
shape and PBR paint, Qwen-Image-Edit-2511 for the concept). The low-poly set stays the default. Turn the HD set
on with **Settings → HD weapon models (experimental)** (`hd_weapons` in `user://settings.cfg`). Weapons that have
no HD asset keep their low-poly model.

Each folder has the same contract as `assets/weapons/<model>/`: `<model>.glb` with `Body`, `Mag` and `Action`,
plus `<model>.json` with the markers. The GLB's materials are kept as authored: albedo, metallic/roughness and a
normal map baked from the full-resolution Hunyuan shape. They don't go through the palette or grime treatment in
`WeaponModels._matte`.

## Pipeline

The engine lives outside the repo in `C:\Users\daria\hymodel` (override with `HYMODEL_DIR`):

| Part | What |
|---|---|
| `Hunyuan3D-2.1/` | Tencent's repo. `custom_rasterizer` is patched for MSVC (`int64_t` in place of `long`, casts in `torch::zeros`) |
| `venv-hy/` | Python 3.10, torch 2.14 cu130, Hunyuan requirements. Not installed: `bpy` (no 3.10 wheel) and `deepspeed` |
| `venv-img/` | Python 3.12, torch 2.14 cu130, diffusers (git), bitsandbytes, gguf |
| `cuda/` | CUDA 13.5 toolkit from conda-forge (micromamba), used only to build the extensions (`build_ext.bat`) |
| `blender/` | Blender 5.3, portable |
| `hy_run.py` | Hunyuan shape / paint, one stage per process |
| `qwen_edit.py` | Qwen-Image-Edit-2511: GGUF Q5_K_M transformer, NF4 text encoder, CPU offload |
| `hf/` | Hugging Face cache (Qwen, Hunyuan paint, DINOv2). Hunyuan shape weights are in `~/.cache/hy3dgen` |

Run from the repo root:

```
python tools/weapons/hy_weapons.py ref <model>                      # Godot render of the CC0 asset, on white
python tools/weapons/hy_weapons.py concept <model> --seeds 1,2,3    # Qwen redraw, ~1 min per seed
python tools/weapons/hy_weapons.py mesh <model> --concept <png>     # shape ~1 min, paint ~6 min, bake ~1 min
python tools/weapons/hy_weapons.py parts <model>                    # preview, then cut + export once laid out
```

`all <model>` runs every stage with seed 1. Outputs are written to `<hymodel>/output/hd_<model>/`. The part
layout is in `tools/weapons/parts_hd.json`. It uses the same format as `parts.json`, but every marker is an
`[x, z]` position, because the HD meshes have no cmodel sockets. Read the positions off
`preview/<model>_side.png`.

## License

Hunyuan3D 2.1 is under the Tencent Hunyuan 3D 2.1 Community License. Tencent claims no rights in the outputs.
The license does **not apply in the EU, UK or South Korea**, and its outputs may not be used or displayed there.
Before shipping this set to players in those regions, check with a lawyer or keep the HD set out of those
builds. Qwen-Image-Edit-2511 is Apache-2.0. The source guns are Quaternius' CC0 *Ultimate Gun Pack*.

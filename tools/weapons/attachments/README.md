# Attachment production

Start with the [current attachment standard, tests and recovery evidence](../../../Documentation/AssetProduction/Equipment/Attachments/README.md). The showroom and batch notes below describe the original library. The live registry and the shared evaluator determine game eligibility.

The development showroom and production tools use the [original 62-model manifest](../../../assets/weapons/attachments/manifest.json). The [game catalog](../../../data/attachments.json) also includes models from the supplied art collection.

## Supplied art collection

[supplied.py](supplied.py) reads the ten source folders in `temp/new attachments` or `LH_ATTACH_SRC`. The sources are user-supplied third-party art. Redistribution rights have not been verified. The exporter separates 15 grip meshes and nine optic models, preserves authored maps where available and bakes 512 px polymer maps from the grip meshes in Blender. The polymer pass uses the source relief for occlusion, localized dust and edge burnishing. Glass stays on a separate material.

Set `LH_ATTACH_SRC` to the available source library and `LH_ATTACH_REVIEW` to a fresh absolute directory outside both the project and the originals. Run `python -B tools/weapons/attachments/supplied.py export` for intact candidates. Only set `LH_ATTACH_BUDGETS` for a separate comparison in a different directory. It accepts a JSON object keyed by individual exporter IDs such as `optics/mro_dot`. Inspect the model and glass, compare all distances in Godot and transfer only reviewed exports. The earlier kitbash archive was absent at the latest review. Do not replace these runtime files with guessed reconstructions. Run `python -B tools/weapons/attachments/build_catalog.py --catalog-only` only for a reviewed change to registration and check the resulting diff for accidental losses. Follow the [complete bake and validation sequence](../../../Documentation/AssetProduction/Equipment/Attachments/README.md).

[build_catalog.py](build_catalog.py) uses 22 of the supplied models. The Micro Red Dot and Compact Holographic Sight replace the legacy Red Dot Sight and Holographic Sight in shops, loot and saved inventories.

The Micro Red Dot, Compact Holographic Sight and Open Reflex Sight open the Magnifier slot. The 3× Magnifier uses this slot and keeps the powered dot visible in the magnified view. Removing the base sight returns both items to inventory. Old saves with the 3× Magnifier in the optic slot receive a Micro Red Dot and retain the magnifier in its new slot. The Compact 3× Magnifier remains a standalone optic.

## Visual references and existing assets

The [current art bible](../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) governs style. For the catalog, the supplied brief and existing Last Haul assets are the reference set. Silhouette variations are original art interpretations. Use current playable hosts, including the optional HD factory build where applicable.

| Host | Production reference | Visual notes |
|---|---|---|
| AK-47 | `assets/weapons/ak47/ak47.glb`, `tools/weapons/ak47/ak47.blend` | Blued receiver, reddish hardwood or mottled brown grip. The source separates the stock, handguards and dust cover. |
| M4 | `assets/weapons/ar15/receiver.glb`, `tools/weapons/ar15/m4.blend` | Shared AR receiver with short fore-end and collapsible stock. |
| M16 | `assets/weapons/ar15/receiver.glb`, `tools/weapons/ar15/m16.blend` | Same AR interface with rifle-length furniture. |
| Vektor M45 | `assets/weapons/vektor_m45/vektor_m45.glb`, `tools/weapons/vektor_m45/vektor_m45.blend` | Modular polymer silhouette and recessed controls. |
| SMG | `assets/weapons/smg/smg.glb`, `tools/weapons/ump45/ump45.blend` | K-45 Hornet with a squared body, narrow handguard and folding outline. |
| Galil | `assets/weapons/galil/receiver.glb`, `tools/weapons/galil/galil.blend` | Rigid stamped outline, classic wood and modern rail references. |
| Model 700 | `assets/weapons/rem700/rem700.glb` | Bolt-action host with a one-piece stock and receiver mesh. |
| Parallax | `assets/weapons/parallax/receiver.glb`, `tools/weapons/parallax/parallax.blend` | Eidolon bullpup with angular dark composite surfaces, inset electronics and restrained indicators. |

The initial export inventory had 43 GLBs under `assets/weapons` and one experimental HD AK under `assets/weapons_hd`. The modular AR-15 folders contain the existing rails, sights, optics, grips, suppressor, stocks and barrels. The Galil has its own optic, grips and furniture. Parallax's existing thermal optic is the reference for the two larger Eidolon sensor packages.

The wooden AK furniture reuses editable source geometry and the original packed 512-pixel wood PBR. The AR carbine flash hider and SMG folding stock are extracted from existing GLBs and linked back to their editable generators. The Vektor skeleton stock uses the existing editable skeleton, hinge, and shoulder pad with catalog finishes.

## Asset conventions

Author in Blender with +Y forward and +Z up. Export GLB with −Z forward and +Y up. Pivot placement is stored separately in `godot_visual_origin` for static inspection. Existing hosts with their own import conventions are presented in a separate development scene. Planned attachment meshes have cosmetic exterior surfaces and static lens or indicator materials.

Run at the project root with Blender. Clay previews stay under `.tmp`.

```powershell
blender -b --python-exit-code 1 -P tools/weapons/attachments/build.py -- A clay
blender -b --python-exit-code 1 -P tools/weapons/attachments/build.py -- A export
blender -b --python-exit-code 1 -P tools/weapons/attachments/build.py -- A render
```

Batch source files live under `source/`. Each named collection is an editable attachment whose parts share a local visual pivot. The source opens with one collection visible. Use Blender's Outliner to switch between assets. GLBs live under `assets/weapons/attachments/`.

The black, tan, olive, and worn finishes are shared Godot materials under `assets/weapons/attachments/shared_materials/`. The Blender material library is in `source/shared_materials.blend`. The finish selector switches coated surfaces and preserves rubber, optics, steel accents, and wood.

## Godot review

Open [showroom.tscn](showroom.tscn) and run the current scene with **F6**. Choose an asset, view, light and finish. **Host · existing configuration** lets you inspect the eight baseline weapons. **Existing attachment · side by side** compares the selected asset with an existing category reference at the same scale. Host preview placement is showroom data.

On Windows, `review_batch.ps1` runs clay or final review for one batch. After visually checking the resulting sheets, `record_review.py` records the reviewed batch using the Godot validation log and existing images.

```powershell
./tools/weapons/attachments/review_batch.ps1 -Batch A -Stage export -Blender 'C:/Program Files/Blender Foundation/Blender 5.3/blender.exe'
python tools/weapons/attachments/record_review.py A .tmp/attachment-validate-A.log
```

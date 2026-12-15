# MCX Dispatch

The new `rifle_mcx` item starts with all five slots empty. The base mesh excludes the supplied sight, folded sights and suppressor. The catalog provides the optional accessories. Holt sells the item and it has a rare entry in military crates. The game uses the existing carbine balance, audio and thermal profiles.

[Studio model](quarter.png) · [Station 07 approach](approach.jpg) · [First person inside](entered.jpg) · [Dropped item](pickup.jpg)

## Artwork and provenance

The project owner supplied `mcx kitbash publish.blend` and `kitbashed mcx.fbx` for this request. The Blender scene provided the exterior. The FBX, spare collection, source lettering and source textures are excluded. The package did not document the creator or redistribution licence. Confirm rights and attribution before release.

The muted olive coating separates the panels from the graphite trim. A faded ochre stripe and HELIX 07 inventory stamp tie it to the dispatch office. The new 2048² color, OpenGL normal and packed occlusion, roughness and metallic maps use exposure and edge curvature to vary dirt, scratches and polish. All three use mipmaps and GPU compression.

To regenerate from the repository root, run Blender 5.3 in background mode on the supplied scene with automatic scripts disabled and [build.py](../../../../tools/weapons/mcx/build.py) as its Python script. Run [finish.py](../../../../tools/weapons/mcx/finish.py) with Python, NumPy, SciPy, Pillow and Arial Bold available. The scripts share a temporary triangle cache under `.tmp/mcx`. Import in Godot, bake only `rifle_mcx` with the [icon baker](../../../../tools/icons/bake_item_icons.gd) and import the icons. The source files remain external.

## Review on 15 December 2026

Godot 4.7.2 restored the bare item with zero parts. The inventory preview, player view, reload and floor pickup used the same finish. The final weapons suite passed 2,301 checks. A separate attachment pass covered placement, order, restoration and all 33 compatible catalog items individually through equip, serialization and removal. It passed 2,049 checks. The broader six-suite run on the earlier fitted version passed 9,033 checks with navigation warnings and shutdown resource diagnostics.

The bare model has 13,177 triangles and five surfaces. All five have tangents and normal maps, four have generated LODs. Woodlands on Intel Iris Xe, Vulkan Forward+, Low, 1920 × 1080 at 67% render scale averaged 15.89 ms over 150 frames, with a 17.51 ms p95 and 722 scene draw calls. This measures the whole scene. No matched frame-time comparison or target GPU run was performed.

The visual review sampled the bare item and customized builds. Exhaustive combinations, all finish variants, High preset and matched benchmark approval remain open.

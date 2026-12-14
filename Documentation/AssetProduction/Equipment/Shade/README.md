# Forest shade and editable source review

The Hornet now has a lighter blue-gray coating above its charcoal lower panels. The ochre bars remain visible in the forest. A lighter sage paint separates the two service models' broad panels from their darker trim. The service models still look similar in first person. The desk lamp brings out their different profiles more clearly. Dark surfaces remain dark in an unlit room. The flashlight views show the surface transitions without changing shared lighting or exposure.

Only two albedo maps changed. The normal and packed occlusion, roughness and metal maps matched the earlier files byte for byte. All three models have new grid and inspection icons. The Parallax remains the original owner-selected shape and finish.

## Inspection sheets

Columns show the previous finish, revised finish and the supplied Parallax. The right column was captured again during this pass. Each row below links to nine Blender views and twelve Godot views.

| Model | Profile | Geometry | Surface | Day | Night | Player | World |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Hornet | [Sides](hornet-studio.jpg) | [Rear and top](hornet-shape.jpg) | [Clay and wire](hornet-surface.jpg) | [Forest and desk](hornet-woodlands.jpg) | [Light and motion](hornet-light.jpg) | [Poses](hornet-pose.jpg) | [Pickup](hornet-world.jpg) |
| M4 | [Sides](m4-studio.jpg) | [Rear and top](m4-shape.jpg) | [Clay and wire](m4-surface.jpg) | [Forest and desk](m4-woodlands.jpg) | [Light and motion](m4-light.jpg) | [Poses](m4-pose.jpg) | [Pickup](m4-world.jpg) |
| M16 | [Sides](m16-studio.jpg) | [Rear and top](m16-shape.jpg) | [Clay and wire](m16-surface.jpg) | [Forest and desk](m16-woodlands.jpg) | [Light and motion](m16-light.jpg) | [Poses](m16-pose.jpg) | [Pickup](m16-world.jpg) |

## Measurements

All four 1920 × 1080 High deployments restored the serialized selections. The ten default assembly measurements, including geometry fingerprints, matched the earlier JSON byte for byte. The weapons, weapon_parts, attachments and parallax suites passed 5,479 checks. The headless run still reports navigation warnings.

| Item | Mean ms | p95 ms | Draw calls | Texture MiB |
| --- | --- | --- | --- | --- |
| smg_hornet | 1.90 | 2.43 | 1091 | 325 |
| rifle_m4_carbine | 2.01 | 2.69 | 1107 | 336 |
| rifle_m16_service | 1.93 | 2.43 | 1104 | 336 |
| rifle_parallax | 1.92 | 2.51 | 1083 | 328 |

These are short scene samples on the RTX 4090. Other export work overlapped some captures. The texture resolution and model geometry stayed constant. These numbers cannot establish a performance change on slower GPUs.

## Blender round trip

The [family exporter](../../../../tools/weapons/woodlands_sources.py) packs and reopens 23 Blender files outside the resource tree. It checks mesh validity, UV layers, triangle counts and embedded image availability. The two Parallax exports use a single UV layer. The 106 other standard game exports retain the second mask layer. A pair of triangles with opposite winding shared indices in one source. The importer now splits their indices in a temporary copy so Blender preserves both faces.

An independent comparison with the [inventory](../inventory.csv) matched 729,796 triangles in 108 files, including retired and companion assets. There were 67 packed image entries across the families. The optional HD asset lives in a different directory and has a [separate review](../Outfitter/README.md). Each collection in an editable file represents one original asset. Only the first collection is visible on open. The local output is under `~/.codex/backups/last-haul/shade/packed`. The owner's original and textured Blender files remain separate.

[Equipment report](../README.md)

# AR holographic sight provenance

Both AR-1 Sentinel and AR-2 Spectre adapt [EOTech XPS2-1 holographic scope](https://sketchfab.com/3d-models/eotech-xps2-1-holographic-scope-85bafd78f4ca4b8c85d8cc63637cd37d) by [3DGunsmith](https://sketchfab.com/3DGunsmith), [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/). Modified for Last Haul. Credit applies to the models, their derived textures, rendered icons and images. No endorsement is implied.

## Acquisition record

- Downloaded 2026-12-23 as `85bafd78f4ca4b8c85d8cc63637cd37d.glb` from the [Objaverse archive, shard 000-079](https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/000-079/85bafd78f4ca4b8c85d8cc63637cd37d.glb). SHA-256 `f241d29003a9183570e7373efcbfd65a2fb0d0b79a151160c1ad08e9f58f2ed5`.
- Verified the [publisher record](https://api.sketchfab.com/v3/models/85bafd78f4ca4b8c85d8cc63637cd37d) against the embedded glTF `asset.extras` title, author, source and CC-BY-4.0 license. The [license terms](https://creativecommons.org/licenses/by/4.0/legalcode.en) allow commercial copying, adaptation and distribution with attribution, a license link and notice of changes. Retain this notice with distributions, including builds that omit source files. The original creator retains rights in their work.
- Catalog ID `SF-AR-XPS2`. Inspected the Sketchfab GLB in Blender via MCP. Twelve mesh nodes, 8,049 triangles, split normals, UV seams, separate dot and glass, detailed hood, rear controls, cap and side hardware. The archived finish maps are 1,024 px. The published source resolution did not determine the export resolution.

## Changes and outputs

Reoriented and uniformly scaled the shared base, replaced the mount for the project rail, removed the baked dot and redundant glazing, mapped the rear aperture for the transparent display, removed original product markings, and revised the surface maps and wear. Added controls, seals, electronics, optics, fasteners, recessed indicator, fictional serials and maker marks. The Northline unit retains a compact hood. The Eidolon derivative has an independent sensor array, reinforced enclosure and larger power and processing assemblies.

| Unit | Packed Blender source | Runtime GLB | Sidecar | Triangles |
| --- | --- | --- | --- | ---: |
| Northline AR-1 | [Sentinel](../../../../tools/weapons/attachments/source/ar_sentinel.blend) | [Sentinel](ar_sentinel.glb) | [Field markers](ar_sentinel.json) | 22,401 |
| Eidolon AR-2 | [Spectre](../../../../tools/weapons/attachments/source/ar_spectre.blend) | [Spectre](ar_spectre.glb) | [Field markers](ar_spectre.json) | 39,300 |

Godot extracts the prefixed material maps alongside each GLB. The inventory renders are `part_ar_sentinel.png` and `part_ar_spectre.png` in [items](../../../ui/items/), [large](../../../ui/items/large/) and [inspect](../../../ui/items/inspect/). Also retain the in-game credit when packaging the game.

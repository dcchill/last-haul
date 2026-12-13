# K-45 Hornet

[Studio comparison](studio.jpg) places the old Hornet at left, the revision in the center and the supplied Parallax at right. [Player detail](detail.jpg) shows the revised finish under trees and beside the Station 07 desk.

## Design review

The existing compact outline suits the K-45's role. Its gray surfaces ran together in shadow. The right profile also had a dark triangular shading defect at the rear. I compared [Harbor and Oxide](concepts.jpg) under identical lighting. The cool Harbor finish separates from the warm dispatch office and gives the fictional Kestrel Works line its own identity alongside Eidolon. Two ochre bars and a small factory mark repeat across the housing. The revised label sits inside the raised border. The charcoal stipple, recessed shadows and lightly polished edges respond differently to the desk lamp.

The new mesh derives from the existing game asset. The art pass recalculated face orientation, reduced dense surfaces and weighted normals across broad faces. The triangular artifact disappeared in the revised profile. The [rear and overhead views](shape.jpg) and [clay, textured and wireframe views](surface.jpg) show the revised silhouette. Node names, animation groups and transforms remain intact. Item definitions, compatibility rules and gameplay data are unchanged. The old working copy and local art scripts are backed up outside the import tree under ~/.codex/backups/last-haul/hornet.

## Validation

- [Woodlands deployment, Station 07 approach and desk](woodlands.jpg)
- [Night, flashlight and movement](light.jpg)
- [ADS, reload and inventory](pose.jpg)
- [Chase, profile and pickup](world.jpg)
- [Three builds including rain](variants.jpg). Both alternate runs changed six slots. The two catalog orders yielded visibly different profiles.
- [Full and automatic detail](comparison.png). Full geometry held through 1.53 m. At 15.41 m the renderer used 5,052 triangles with 98.67% silhouette overlap.

The revision uses 19,856 triangles and 16 surfaces, down from 48,884 and 33. The 16 animated and static meshes share one 2K atlas set with mipmaps and VRAM compression. The set contains color, baked occlusion with roughness and metallic channels, and tangent-space normals. All 16 surfaces have imported LODs, tangents and normal maps. The regression checks enforce the requested 12,000 to 20,000 range and verify the shared material.

Godot 4.7.2 Forward+, RTX 4090, High 1080p, 150 warmed frames per deployment. These are viewport measurements. Background workloads and map revisions varied.

| View | Mean ms | p95 ms | GPU ms | Calls | Texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before | 1.93 | 2.42 | 1.32 | 1,107 | 315 |
| Revised | 1.86 | 2.30 | 1.34 | 1,091 | 325 |
| Alternate in rain | 2.02 | 2.60 | 1.31 | 1,107 | 326 |
| Reverse order | 2.01 | 2.50 | 1.29 | 1,104 | 326 |

The markings read in the side and inventory artwork. Fine print is too small to judge in chase view. Dark alternate accessories still need close individual review. Lower-tier hardware and exhaustive combinations remain open.

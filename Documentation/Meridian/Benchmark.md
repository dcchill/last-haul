# PC-9 Meridian · Phase 1 reference audit

23 December 2026 · baseline `6cc729e2` · Godot 4.7.2

## Which M4 to compare

The catalog retired `rifle_m4_carbine` in `a4a55658`. Its last factory appearance used [Cransh](../../assets/weapons/m4/cransh.scn). The retained [Checkpoint](../AssetProduction/Equipment/Checkpoint/README.md) art supplies two loose items. The older palette mesh in `m4/m4.glb` has no active weapon ID. Directly requesting the retired ID from the current catalog failed the selection check.

For these measurements a temporary scene loaded the last factory definition, carry handle definition, module metadata and assembly logic from `a2c6c003` against the current game meshes. The second M4 row uses the older Checkpoint shell and matching sight arrangement with the same current companion assets. This explains the difference from the historical 29,083-triangle Checkpoint result. The [matched camera test](../../tools/weapons/meridian_compare.gd) constructs the same 26,879-triangle Cransh exterior directly. No retired item was restored to the game.

## What the player sees

* The Cransh quarter view separates cool metal, warm matte furniture and darker joints. Highlights roll over the lips of the inset panels. The top edge and open slots still read in forest shade, where small lettering disappears. In the earlier [Checkpoint interior](../AssetProduction/Equipment/Checkpoint/m4-entered.jpg) the silhouette, edge lighting and rear sight dominate the first-person image.
* The approved [Parallax](../AssetProduction/Equipment/Meshy/preview.png) separates a bright shell from graphite at seams. [Forest light](../AssetProduction/Equipment/Meshy/day.jpg) keeps the face of the optic legible. The [Vektor M45](../AssetProduction/Equipment/Vektor/detail.jpg) uses a small V on a recessed dark field directly in the player's view.
* For the PC-9, favor the supplied graphite metal and dark gray polymer over the M45's green shell. Carry the family V onto both side profiles. Keep the three amber accents narrow and separate the optic housing from the rear silhouette. Inspect cutout walls, grip texture, lettering direction and broad reflections on the nearest faces. Use the [Station 07 desk](../Woodlands/station07/after-desk.jpg) for join detail and the lower [hard goods comparison](../Loot/wear/goods-pair.jpg) for rub marks and settled dirt. Sheltered panels should remain quiet.

## Measurements

[Source audit](../../tools/weapons/audit_art.py) passed for 251 GLBs including the optional set. The native Cransh scene falls outside that GLB inventory. The table counts visible full-detail assemblies without player arms. Every surface had a material, a normal map, tangents and packed occlusion, roughness and metal data. All sampled normals and tangent vectors had unit length within 0.001.

| Assembly | Triangles | Surfaces with LOD / total | Atlas size | Median texels per scene metre | p95 UV stretch |
| --- | ---: | ---: | --- | ---: | ---: |
| Cransh M4 | 26,879 | 10 / 17 | 1K body and furniture, 2K companions | 1,899 | 1.53× |
| Checkpoint M4 | 30,411 | 25 / 25 | 2K | 2,533 | 1.83× |
| Parallax | 5,528 | 5 / 10 | 2K | 2,171 | 1.47× |
| Vektor M45 | 19,266 | 7 / 7 | 2K | 2,107 | 1.06× |

UVs fall within the unit square. Density is the square root of texel area divided by scene triangle area. Stretch is the longest divided by the shortest local texture scale. Percentiles use triangle area as weight. Excluding collapsed or near-zero triangles retained at least 99.96% of each assembly's surface area. Check for visible distortion separately, especially on labels. A starting target of 2,100 texels per scene metre and p95 stretch around 1.5× is consistent with these views.

The GLB imports request tangents, automatic LODs and shadow meshes at unit scale. The 2K Checkpoint and M45 sets use mipmapped S3TC. Parallax uses BPTC for color and S3TC for the other two maps. The native [equipment material path](../../scripts/art/equipment_surface.gd) preserves a shared packed texture with AO enabled, normal strength and anisotropic filtering. Measure LOD coverage after import since a request does not guarantee a generated level.

## Initial rendering sample

Cransh exterior on the MCX preview pose, clear Woodlands northwest at 09:30, seed 1647517155, no population, hidden HUD, 80° camera, High at native 1920 × 1080, VSync off, RTX 4090, Vulkan Forward+. After 100 settling frames the [viewport sampler](../../tools/maps/woodlands/review.gd) recorded 150 intervals. Mean 7.26 ms, p95 7.92, p99 8.22, maximum 8.30, zero above 16.67 ms. Mean CPU and GPU render times were 1.14 and 7.13 ms. Last frame showed 1,390 calls, 2,904,639 primitives, 1,366 MiB video memory and 955 MiB texture memory. Setup took 10.67 s.

These figures include the whole view and loaded preview resources. Use the matched retest for relative cost. This sample cannot establish full raid performance or certify another GPU. The initial run logged missing Linux latency upscaling support and temporary scene ownership warnings. Early headless runs also reported an unavailable native scavenger library. No upscaler or NPCs were used in this sample.

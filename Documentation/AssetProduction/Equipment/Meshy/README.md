# M-77 Parallax texture pass

| Supplied mesh | Field 07 textures |
| --- | --- |
| ![Untextured](original.png) | ![Textured](preview.png) |

The source was the owner's Meshy_AI_Eidolon_M77_Parallax_LowPoly_20261208_generate.blend. The packed copy is Eidolon_M77_Parallax_Textured.blend beside the original in Downloads. Reopening the copy confirmed the source vertex positions, triangle order and polygon assignments. Blender reports 2,826 vertices and 2,990 faces. Both versions triangulate to 5,528 triangles.

The original Field 07 albedo, packed occlusion, roughness and metallic map and OpenGL normal map were 2048 square. To recover that set with its geometry, read `assets/weapons/parallax/` at revision `c6b74936`. The live paths now contain the [Whiteout replacement](../../../Parallax/README.md). The pale instrument casing carries small Eidolon graphics, with graphite contact surfaces and restrained wear on raised edges. The game export groups existing disconnected islands under the project's visual nodes. The source Blender copy remains one mesh.

## Godot 4.7.2

- [Daylight](day.jpg), [approach](approach.jpg), [inside Station 07](entered.jpg), [night](night.jpg) and [flashlight](torch.jpg)
- [ADS](ads.jpg), [reload](reload.jpg), [movement](walking.jpg), [chase](third.jpg) and [profile](profile.jpg)
- [Inventory](inventory.jpg), [pickup](pickup.jpg) and [import measurements](assemblies.json)

Nine surfaces have materials, normals and tangents. Five have automatic LODs. The 1080p High Woodlands deployment sample on an RTX 4090 measured 2.47 ms mean, 3.02 ms p95 and 328 MiB of texture memory across the viewport. This short run does not isolate the model's frame cost.

The six regression suites passed all 7,226 checks on the supplied model. The asset test now checks for the 5,528 triangles of the supplied mesh plus UVs, tangents and color and normal maps on every surface. The material regression also accepts native Godot surfaces with all three packed texture channels. This preserves the owner's model below the initial target range.

[Studio views](../studio.jpg) cover both sides, top, rear, three-quarter, perspective, clay, material and wireframe. [Full versus automatic detail](../comparison.png) showed 5,528 triangles through 2.18 m and 4,924 at 21.99 m, with 99.6% silhouette overlap at the far sample. The supplied low-poly contours are visible in clay and remain unchanged.

The [rain preset](wet.jpg) and [alternate accessory preset](tan.jpg) completed the same Woodlands route, including the Station 07 interior. Their short viewport samples were 2.14 and 2.02 ms mean respectively. The dark rain profile makes small details difficult to judge. Other combinations, long sessions and lower-end hardware remain unverified.

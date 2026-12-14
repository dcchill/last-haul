# Material standards

The [art bible](LAST_HAUL_ART_BIBLE.md) uses physically believable surfaces at gameplay distance. Compare the [stream bank](../Woodlands/after/water.jpg), [leaf litter](../Woodlands/after/understory.jpg) and [interior](../Woodlands/station07/after-office.jpg). Keep perceived detail coherent across assets.

## Authoring and import

| Channel | Rule |
|---|---|
| Albedo | Use sRGB color, remove baked directional light and retain material-specific variation. |
| Normal | Use linear OpenGL normals. Confirm orientation, tangents or world projection and scale in glancing light. |
| Roughness | Match the surface finish and its variation. Polish follows touch. Wet patches darken and smooth where water gathers. |
| Metallic | Exposed metal follows a conductor response. Paint, corrosion, wood, cloth and tissue are dielectric. |
| AO and height | Keep occlusion local to small recesses. Use height when it improves blending or surface relief at the viewing distance. |
| Packed data | For ORM use red occlusion, green roughness, blue metallic in linear space. Check the consumer's channel order before reuse. |
| Cutouts | Preserve branch and blade coverage through mip levels. Test alpha clipping, compression and shadow edges in motion. Reserve blended transparency for surfaces that need it. |

Choose resolution from object size, UV coverage, distance, reuse and memory. Woodlands uses 1K repeating color and normal maps with 512 px packed data for several ground families. Treat those as tested examples. Use mipmaps, VRAM compression and linear filtering for world surfaces, with anisotropy on oblique ground and roads. Check compression artifacts, shimmer, tiling and close readability. Avoid blanket downsampling, palette reduction and global import changes.

## Reuse and variation

Start with [the shared library](../../assets/materials/CREDITS.md) and [Woodlands sources](../../assets/terrain/cove/CREDITS.md). Reuse consistent families, trim sheets, atlases and decals. Preserve original UVs and authored PBR sets where the integration supports them. Legacy key-based materials remain valid for their supported meshes. Verify material remapping and batching before deciding how to export.

Separate large-scale variation from near grain. Blend by use and geography. Check asphalt at grazing angles and seams between the ribbon and ground. Keep organic and artificial surfaces distinguishable in shade. Change material response with wear and reserve geometry damage for the appropriate condition.

Keep licenses and source links beside the assets. See the [pipeline](../AssetProduction/ASSET_PIPELINE.md) and [earlier family and variant implementation](MATERIAL_STANDARDS_LEGACY.md).

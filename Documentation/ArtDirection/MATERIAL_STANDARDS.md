# Material standards

For architectural and landscape surfaces, use the [architecture skill](../../.agents/skills/last-haul-architecture/SKILL.md) and [regional standard](../Environment/STANDARD.md). Check real stock dimensions, exposed edges, local wear, channel conventions, PEDS bindings and matched close and street views before accepting a recipe.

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

## Prop and item wear

Apply this finish to all new and revised furniture, set dressing, modular parts, pickups, clothing, equipment and inventory items. Include imported assets, procedural builds, prompts, variants and alternate states. Before work, open the closest [revised Station 07 view](../Woodlands/station07/README.md) for scale and construction. For armor, helmets and rigs match the [JCC set](../Loot/jcc/README.md) and review [stitching and markings](#armor-stitching-and-markings). For other items match the **lower image** in [clothing](../Loot/wear/clothes-pair.jpg) or [hard goods](../Loot/wear/goods-pair.jpg).

- At [approach distance](../Loot/wear/approach-pair.jpg), break up broad panels with uneven fading, handling and dirt near the floor or hem. Keep original colours, markings, labels and silhouettes readable.
- [Up close](../Loot/wear/near-pair.jpg), show where hands rub, edges scrape and dust lodges in seams or recesses. Carry the change through roughness and surface relief. Leave sheltered faces quieter. Maintained and sterile items can show fine handling marks while staying clean. Avoid uniform noise, identical edge outlines and indiscriminate rust.
- Give carriers, vests, webbing and garments woven fibres, recessed stitching, tension folds and rubbed bindings on both faces. Scuff helmet crowns and rims. Let polymer burnish, paint chip to the substrate and wood abrade along its grain. Keep details specific to the material underneath.
- Preserve authored UVs and PBR maps. For shared world materials use the appropriate PbrRemat mappings or KitLib material keys. Keep placement wear adjustable where supported. For inventory items follow the [loot build and review workflow](../Loot/README.md). Check every variant and state, including exposed interiors.

Compare Godot captures at both distances in normal and contrasting light. For portable items also check the 40 px inventory icon, rotating inspection, pickup and equipped views where supported. Record the reference, captures, checks and performance impact in the [review checklist](../AssetProduction/QUALITY_CHECKLIST.md). Automated checks can catch missing maps and bindings. Visual review decides whether the wear reads at play scale.

Run the [material checks](../../tests/check_finishes.gd) from the project root after import. They cover registered props, modular states, kit materials and inventory models. For item work also run the graphical verifier in the [loot workflow](../Loot/README.md#editable-sources-and-rebuild).

```powershell
& .\Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/check_finishes.tscn
```

## Armor stitching and markings

Use the [JCC rig close-up](../Loot/jcc/stitching.jpg) for [armor](LAST_HAUL_ART_BIBLE.md#armor-quality-standard). Trace the sewn edge of each fabric piece. Keep thread spacing and inset even through corners and around curves. End each run at a real join or fastening. Check both faces and each mounted variant for stray diagonals, doubled lines or stitches projected across gaps, hardware, printed marks and neighboring panels.

Keep insignia at their source proportions along the surface of a curved patch. Rotate the item under side light to check the relief, then pull back to gameplay distance. Fine thread should fade smoothly without turning into a bright outline or flickering as the item moves.

# Worn inventory materials

For armor, helmets and rigs use [JCC standard issue](../jcc/README.md). The old gear pair is archived here with the original inventory measurements. For other props and items use the lower image in each pair as the [finish reference](../../ArtDirection/MATERIAL_STANDARDS.md#prop-and-item-wear).

[Carriers, vests and helmets](gear-pair.jpg) · [Clothing](clothes-pair.jpg) · [Everyday supplies](goods-pair.jpg) · [Approach](approach-pair.jpg) · [Close pickup](near-pair.jpg) · [All items](../index.html)

The upper image in each pair is the previous inventory overhaul. The lower image shows this surface pass. The scope is the loot catalogue, including the same items when dropped, inspected or worn. The meshes, shapes, graphics, item rules, rig offsets, map scenery and global rendering settings are unchanged.

## Where wear accumulates

- Carrier and vest webbing has compression at the stitch rows, dulled loop pile, shoulder reinforcement and dirt under raised layers. Worn fitted pieces retain their original dye maps. Leather picks up a more polished edge and mottled grain.
- Jackets, shirts and gloves use seam channels, topstitching, folds, cuff grime and lighter raised areas. Coated shells suppress the coarse weave. Sleeve and pocket details follow the folded shapes. The helmet paint thins near the rim, with local abrasion at the crown. The command shell keeps its original artwork, normal and material maps.
- Other inventory props share fine scoring, surface deposits, fading and chipped finishes. Ink and glossy faces receive reduced wear. No new condition or damage states are implied. The dedicated equipment shader applies these changes to compatible surfaces while retaining its existing exclusions for special materials.

The [source](../../../tools/loot/weather.py) generates two original repeating maps and 18 front/back maps from the existing studio arrays. The generator does not edit game meshes. Each new map uses linear data, BC7 on the tested renderer, mip filtering and no alpha border repair. The packed channels are specific to these shaders. The original files add about 24.3 MiB on disk.

| Map | Red | Green | Blue | Alpha |
|---|---|---|---|---|
| patina | Broad fade | Deposits and splash marks | Broken coating | Fine scoring |
| fibre | Twill | Canvas weave | Folds | Leather pores |
| Item chart | Stitch contrast | Height | Seam dirt | Surface depth |

The chart covers 0.625 mm per pixel. Depth rejects hidden layers and the normal selects a front or back chart. The edges blend with the object-space finish. The shared textures stay attached to the object while it moves. The [loot shader](../../../shaders/loot.gdshader) uses surface gradients for relief. Both it and the [equipment shader](../../../shaders/equipment.gdshader) share [the projection functions](../../../shaders/loot_wear.gdshaderinc). Follow the [rebuild instructions](../README.md). After a panel changes, rerun the studio export and pass the same IDs to `weather.py` to regenerate only those sewing charts. Reimport and rebake before publishing the gallery.

## Checks

The graphical verifier passed **2,893 checks**, including surface binding on all 182 general inventory items and paired chart size and identity on the 18 sewn items. All 479 scripts compiled. The asset catalog returned zero errors and 12 warnings. Godot rendered all 519 fixed thumbnails. Comparing [previous hashes](previous-thumbnails.json) with the [manifest](../manifest.json) shows **489 changed previews**. All 182 general loot IDs changed. Thirty dedicated equipment views retained identical 96 px output. Each variant records `wear_icon_change`. A matching thumbnail cannot establish how a surface looks from every angle.

Godot captured both turns and the floor crop for all 519 views with zero capture failures. The verifier checked the PNG layouts and import settings separately. Rerunning the plate carrier and glove charts produced identical files. The eight regression suites covering inventory, UI kit, profiles, migration, thermal items, vehicle parts, trading and learning passed 4,689 checks. The runner reported an ObjectDB instance at exit and navigation synchronization warnings. Bunker captures still logged the existing shader instance buffer errors and seven leaked texture RIDs at exit. No global renderer changes were made.

The rear view of the parka shows a gap behind the original hood trim. Its geometry remains unchanged in this texture-only pass. The loose-item screenshots and turn checks do not establish fit in every animation.

## Matched Godot measurements

The [review scene](../../../tools/loot/wear_review.gd) places 32 ordinary LooseItem instances under a fixed directional light and sky-colored fill. The neutral floor exposes both lit and shaded surfaces. The three studio sheets above use the real FIELD OS preview. The near and approach tests use a 66° field of view. Godot 4.7.2, Vulkan Forward+, Intel Iris Xe, 1600 × 900 output, VSync off, 40 settling frames and 100 measured intervals per view. Values are before → after. Root viewport render times and draw-to-draw intervals are milliseconds.

| View | Mean | p95 | p99 | Worst | CPU render | GPU render | Draws | Primitives |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Approach | 11.17 → 11.67 | 11.91 → 15.47 | 12.28 → 22.30 | 12.36 → 22.32 | 0.82 → 0.97 | 10.61 → 10.83 | 188 → 188 | 397,952 → 397,952 |
| Near | 12.20 → 12.65 | 12.91 → 16.05 | 14.10 → 22.36 | 15.87 → 25.34 | 0.78 → 0.94 | 11.63 → 11.81 | 219 → 219 | 730,930 → 730,930 |

The [first trial](first-trial.json) used separate fine texture samples and anisotropic filtering on every projected layer. Its near mean was 33.50 ms during heavy machine load. The revision selects a fine map by substrate, uses linear mip filtering for projected layers and retains anisotropy for printed graphics. Hardware activity varied between runs. These short samples cannot isolate the cost of any one edit.

Godot reported 249.58 → 286.52 MiB of video memory, 298.62 → 301.87 MiB static at the near view and 14.95 → 24.35 ms to build the warmed 32-item group. Late frames exceeded 16.67 ms. This is a presentation stress scene on one integrated GPU. Full target hardware, varied weather, temporal artifacts in long sessions and every outfit in motion remain unverified. The [existing release checks](../VALIDATION.md) still apply.

The [additional bunker run](../after/performance.json) overlapped other processes and regression work. Dense loot averaged 19.28 ms against 16.66 ms previously. Rapid inspection switching averaged 35.31 ms against 29.86 ms. Reported video memory was up about 28 MiB in both workloads. These runs include the scene errors above. Repeat under controlled load before drawing a frame budget conclusion.

[Before measurements](before/performance.json) · [Revised measurements](after/performance.json) · [Initial reconstruction measurements](pre-wear.json)

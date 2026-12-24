# Eidolon M-77 Parallax · Whiteout

![Whiteout in Godot](quarter.webp)

[Right profile](right.webp) · [Left profile](left.webp) · [Receiver detail](detail.webp) · [Equipped](first.webp) · [Aimed view](aim.webp) · [Accessory build](kit.webp)

## Source and review

Codex, 23 December 2026. [Whiteout export hashes](sources.json) identify the replacement for the [Field 07](../AssetProduction/Equipment/Meshy/README.md) build at `c6b74936`. The owner provided the profile sketch. The open grip frame, swept shroud bands, two vent rows, shoulder insert and amber indicators follow that view. The opposite side adds a recessed serial plate. The raised controls, blue filter, grip texture and edge treatment are inferred. The [pale study](pale.webp) had weaker contrast between the markings and the shell. Graphite with olive inserts kept the label readable in shade.

Original game art made in Blender 5.3.1. No external models, downloaded materials or generated images. [Chakra Petch](../../assets/ui/type/chakrapetch/OFL.txt) and [IBM Plex Mono](../../assets/ui/type/ibmplexmono/OFL.txt) come from the project. The [rebuild](../../assets/weapons/README.md#the-m-77-parallax-parallax) writes the editable panels, evaluated meshes and packed textures to an external Blender file. The original model and maps remain available from the previous revision.

[Staged comparison](staged.jpg) · [Equipped against Field 07](before.jpg) · [Cransh M4](m4.jpg) · [Meridian](meridian.jpg)

The comparisons use the same Godot cameras for both profiles, quarter, detail, inventory and the Woodlands poses. The retired M4 uses the reconstructed 26,879-triangle assembly on an MCX pose. The Parallax and Meridian use real item stacks. The staged copy passed the visual review and the equipped retest matched. The support forearm intersects a chest pouch in the third-person reload on both Parallax versions. The stock, hand anchors and movement scripts retain their existing gameplay transforms.

| Visual criterion | Score | Weight | Observation |
| --- | ---: | ---: | --- |
| Concept | 96 | 20% | Both profile openings and the stepped optic read at inventory scale. |
| Geometry and shading | 94 | 20% | The early export filled openings. Rebuilding the cuts and dissolving thin support faces before beveling cleared the holes and folded normals. |
| Materials | 93 | 20% | The checkering, rubbed panel rims and recessed markings stay distinct. Moving the reverse serial clears the optional stabilizer. |
| First person | 93 | 20% | Curved blue glass replaced dark flat discs. The display stays centered with a clear edge. |
| Arsenal fit | 94 | 15% | The finish stays legible beside the Meridian and Cransh references. The stock upgrade now leaves the magazine well in place. |
| Rendering cost | 85 | 5% | Eight additional calls and 4 MiB more viewport memory on the test system. |

Weighted art score 93.55/100. The [quality checklist](../AssetProduction/QUALITY_CHECKLIST.md) scores 2/2 for realism, silhouette, materials, detail, lighting, scale and cohesion. Performance remains provisional at 1/2 pending other hardware.

## Import and runtime

The receiver includes 37,420 triangles, the optic 13,236 and the fixed shroud 2,684. The complete assembly measures 0.99956 m long. All 18 surfaces have normals, tangents, automatic detail levels and a shared 2048-square albedo, OpenGL normal and packed occlusion, roughness and metallic set. The importer keeps VRAM compression and mipmaps. The existing `Eidolon Field 07` material key retains its native roughness adjustment. Blank trim shares grain, with separate readable transfers on opposite faces and eight pixels of padding. Median density across triangles was 2,816 texels/m on the main receiver and 2,903 on the optic housing. The final geometry and UV audit found no collapsed faces. [Distance sweep](distance.csv) measured 22,092 automatic triangles at 21.9 m with 99.63% silhouette overlap.

Godot 4.7.2, Vulkan Forward+, RTX 4090, High, 1920 × 1080 internal and output, VSync off. Clear Woodlands, seed 1647517155, northwest deployment at 09:30, 80° field of view, HUD hidden, no population. The camera settled for 100 frames before 150 measured frame intervals. These are whole viewport costs. Setup includes loading and varies with cache state.

| Version | Mean / p95 / p99 / worst ms | CPU / GPU ms | Calls | Primitives | Graphics / texture MiB | Setup ms |
| --- | --- | --- | ---: | ---: | --- | ---: |
| Field 07 | 5.01 / 5.14 / 5.43 / 5.46 | 0.88 / 4.96 | 1,381 | 2,884,876 | 1,339 / 930 | 9,592 |
| Whiteout | 5.10 / 5.16 / 5.45 / 6.86 | 0.79 / 5.03 | 1,389 | 2,926,596 | 1,343 / 930 | 8,860 |

- Inspected the daylight route, Station 07, dusk, darkness, flashlight, rain and fog, equip transitions, walking, aiming, inspection, reload, loose pickup, rotation and gunsmith. Both icons were rebuilt. The staged and installed profiles, quarter, detail and inventory matched pixel for pixel.
- All 23 customization checks passed, including finish variants, independent fouling, repair, rail stops, restored builds and the complete kit. The dedicated ownership check passed 38 assertions through the Overseer encounter, pickup, extraction and save/load. Thermal occlusion passed.
- The full scale comparison matched 25,123 assemblies and 42,460 refits. All 18 Parallax fit cases cleared the screen check. The enhanced sensor measured 0.03 mm bounding-box separation, below the 1.5 mm check limit. Only the three Parallax bindings and the assembled bounds changed.
- All 768 scripts compiled. Weapons, weapon parts, attachments, Parallax, inventory and thermal passed 93,475 checks across two runs. The catalog reported 0 errors and 16 warnings.
- The checkout lacks the Linux scavenger library and latency extension. Live captures logged both startup errors. The isolated regression copy used a matching local scavenger library and omitted the unsupported latency extension. Existing shutdown resource diagnostics and navigation warnings remain. Both material verifiers repeated the same seven baseline failures for Redline cap, wrap, gloves and Rook ammunition. No Parallax material failed. Long raids, lower-end hardware and continuous motion through every transition remain unverified.

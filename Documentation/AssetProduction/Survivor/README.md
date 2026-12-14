# Buzzcut survivor review

Godot 4.7.2 on 2026-12-14. The lineup shows three instances of one active model. See the [source, rig and rebuild instructions](../../../assets/survivor/README.md), [editable Blender copy](../../development/Player%20art/Buzzcut_Rigged.blend) and [game asset](../../../assets/survivor/buzzcut.glb).

![Front, side and back of the survivor in Godot](studio_views.jpg)

## Hands

| View | Open | Flexed |
| --- | --- | --- |
| Left, outside | ![Left open](hand_open.jpg) | ![Left curled](hand_closed.jpg) |
| Right, palm | ![Right open](palm_open.jpg) | ![Right curled](palm_closed.jpg) |

The hand close-ups use independent curl values with a fixed wrist for each pair. Each digit has three weighted joints. In the reopened Blender file, flexing each joint by 0.65 radians moved 1,556 vertices on each side by over 1 cm. The thumb opposes the fingers. The palm has limited surface detail and the full curl is a stylized grasp. Fine fingertip contact with individual objects remains unverified.

## Visual checks

| Condition | Evidence |
| --- | --- |
| Neutral light | [Earlier outfit lineup](before_studio.jpg) and [current lineup](studio.jpg) at 4.65 m |
| Near view | [Face and collar](studio_close.jpg), [boots](boots.jpg), [bent limbs](studio_bent.jpg) |
| Woodlands morning | [Earlier lineup](before_day.jpg), [current lineup](day.jpg) and [turnaround](day_views.jpg) |
| Station 07 | [Backlit close view](day_close.jpg), [sunlit approach](sun.jpg), [office](office.jpg), [15 m](distance.jpg) |
| UI and camera | [Character creator](creator.jpg) and [isolated first-person layer](first_person.jpg) |

The black shirt and cargo pockets read most clearly in the office and direct sun. Fabric detail falls into shadow under backlighting. One figure is partly hidden by a road barrier at 15 m. The face has a fixed expression. The first-person check isolates the lower legs and boots. The regular first-person camera excludes the upper body. No new first-person arms were added.

## Performance

High preset, 1920 x 1080, Forward+ Vulkan, Intel Iris Xe, VSync off. The [review scene](../../../tools/survivor/review.gd) warms up before sampling 150 frames. The previous run shows the three workwear prototypes in the same layout. Reusing one mesh reduces draw calls. These short runs on a shared machine include the whole scene and cannot isolate per-character cost.

| Woodlands road at 4.65 m | Earlier | Buzzcut |
| --- | ---: | ---: |
| Draw calls | 979 | 943 |
| Primitives | 2,140,920 | 2,006,280 |
| Mean frame time, ms | 46.23 | 44.75 |
| p95 / p99, ms | 63.08 / 71.17 | 53.27 / 56.55 |
| Worst, ms | 74.26 | 57.03 |
| Frames above 16.67 ms | 149 | 149 |
| CPU / GPU, ms | 2.32 / 40.44 | 2.22 / 41.69 |
| Graphics / texture memory, MiB | 551 / 402 | 560 / 413 |

The studio mean went from 8.70 to 8.90 ms and draw calls from 64 to 13. The outdoor run averaged 22.3 FPS, below the 60 FPS target. Continuous LOD changes, long gameplay sessions, all equipment combinations, fog, dusk, flashlight-only, post-processing off and discrete GPUs remain unverified.

## Validation

- The 1.8 m editable copy has 16,865 vertices, 33,832 triangles, one surface, four packed 2K images and 52 bones. All vertex weights are normalized with at most four influences. The GLB includes UVs, tangents, normals and all four material channels.
- Godot compiled 389 scripts. The survivor, profile migration, character creation and DPM suites passed 709 checks including separate finger chains, wrist and ankle placement, walking, imported materials, creator preview and old saves. A full run begun before the model change was stopped after unrelated failures including Everglades route checks.
- The asset catalog check returned zero errors and 11 warnings including [MSH-009](../../../assets/survivor/LICENSE.txt). The supplied source is under review for public distribution. No map, navigation or collision edits were involved.

[Quality checklist](../QUALITY_CHECKLIST.md) scores use 0 to 2 against the [art bible](../../ArtDirection/LAST_HAUL_ART_BIBLE.md) and [Station 07 views](../../Woodlands/station07/README.md).

| Grounded realism | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | 2 | 2 | 1 | 2 | 2 | 2 | 1 |

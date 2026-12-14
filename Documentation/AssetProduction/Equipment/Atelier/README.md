# AK-47 exterior study

**Owner approved · 14 December 2026 · Integrated in the working project**

The owner approved the pilot and requested a playable review of the remaining artwork. The [collection review](Collection/README.md) records the current game and staging split. Only the AK-47 artwork and its six inventory images changed in the working game. The earlier review below preserves the evidence and unresolved questions at the time of the pilot, including its original hold decision. See the [reconstruction history](../Reconstruction/README.md) and [operator guide](../../../../tools/weapons/atelier/README.md).

![Staged Blender study in neutral light](quarter.png)

## Evidence and revisions

The [project register](../Reconstruction/references/rifle_ak47/sources.json) and [owner selections](../Reconstruction/references/rifle_ak47/supplied.json) contain six records and five distinct photographs. The owner’s second image matches the Haynes photograph byte for byte. It supplies the clearest left profile. The other left view helps distinguish background from solid shapes. The two right-hand views show different examples at oblique angles. They support broad differences in relief. Exclude the group display, unrelated accessories and uncertain inscriptions. The [reference layout](../../../../tools/weapons/atelier/pilot.json) retains those decisions. Ends, top, exact depth and the reverse face of the same example remain unverified.

The [art bible](../../../ArtDirection/LAST_HAUL_ART_BIBLE.md), [approved Woodlands captures](../../../Woodlands/README.md) and [revised Station 07 office](../../../Woodlands/station07/after-desk.jpg) set the lighting and close detail standard. The [Field 07 profile](../../../../tools/weapons/atelier/field07.json) records the benchmark’s sparse flat planes, narrow highlight breaks, selective wear and legible material boundaries. Its 5,528 visible triangles span nine surfaces, five with generated LODs. The three 2048² maps include packed roughness values of 0, 115 and 165 at the 10th, 50th and 90th percentiles including padding. Keep the pale color scheme and typography specific to that artwork.

![Parallax on the left and imported study on the right under matching studio lighting](left.jpg)

| Pass | What the images showed | Decision |
| --- | --- | --- |
| First clay | A dark line broke a continuous plane. The first threshold also cut holes through reflected highlights in the photo. | Close the seam and separate the crop threshold from the final mask. Discard the first score. |
| Second and third clay | The lower curve, taper and open spaces follow the primary profile. A second check of the saved scene confirmed that the reviewed coarse geometry still matches the recipe. | Proceed with surface work on the reviewed form. Keep depth approximate within the original game bounds. |
| First finish | The broad dark surface looked cloudy and the wood and fine lower edge were too bright. | Shorten the wear falloff, quiet the broad areas and restore directional grain. |
| Second finish | The Godot export showed a diagonal streak on the lower end face. Only 19 of 23 surfaces received generated LODs. | Separate the coincident faces and share the secondary wear mask at original vertices after baking. |
| Third finish | The exported end view is clean. The narrow side loop, offset relief and long highlights survived the conversion. All 23 visible surfaces have LODs. | Retain this candidate and record outstanding checks before approval. |

![Length-aligned silhouette comparison](difference.png)

The third finish overlaps **93.69%** of the combined silhouette area in the primary left view. At a common length of 1,600 pixels the heights are 464 and 468. Orange shows photo-only pixels, green shows model-only pixels. The largest orange patches include dark backing visible inside openings. Bright reflections produce thin green patches. The score measures one projection and cannot establish accuracy around the object.

## Construction and materials

The Blender scene began empty. Scripted exterior contours establish the silhouette, layered seams and openings. Directional grain uses the existing [ambientCG Planks023A source](../../../../assets/materials/CREDITS.md). Narrow handled edges catch light while sheltered surfaces stay rougher. A separate brown finish distinguishes the muted lower area from the varnished timber. The three 2048² maps contain color, OpenGL normals and packed linear occlusion, roughness and metal. Raster coverage before padding is 28.88% with zero overlapping texels detected. Atlas utilization remains a candidate for improvement.

The editable scene has 114 classified regions, including 17 symmetric, 67 asymmetric, four partially symmetric and 26 unverified. Side membership is a separate field. Forty-seven regions are left-only and 22 right-only. All 114 survive both full and split exports. Indexing reduced 76,920 triangle corners to 21,916 indexed vertices. Comparing expanded corners against the packed scene gave a maximum position error below 0.000000021 game metres. Re-exporting the scene reproduced all four GLBs byte for byte.

| Godot measurement | Baseline | Staged | Field 07 |
| --- | ---: | ---: | ---: |
| Visible triangles | 29,752 | 25,640 | 5,528 |
| Visible surfaces | 23 | 23 | 9 |
| Surfaces with generated LODs | 23 | 23 | 5 |
| Tangents and mapped normals | 23 | 23 | 9 |

The standalone game check allows 25,000–30,000 triangles and the assembled check allows 15,000–30,000. The pilot spends detail on the curved silhouette and player-facing transitions. The working geometry supplied only the public scene contract and dimensional limits. Import preserved gameplay, mount and node fingerprints. The largest bound change was under 0.00000006 game metres. The two default loose views changed from 3,056 and 2,040 triangles to 3,064 and 2,152. The staged geometry and all seven loose surfaces stayed consistent across default, black, tan, olive and worn selections.

## Player review

| Station 07 approach | Nearest room view |
| --- | --- |
| ![Approaching the field office with the staged artwork](approach.jpg) | ![Staged artwork under the office lights](entered.jpg) |

Compare the room with the [original gameplay capture](before.jpg). At the entrance the upper curve catches a narrow reflection. The grain and offset loop remain visible next to the player. Indoors the warmer materials pick up broad light and the dark surface has a fine line along its edge. Night and flashlight captures show separate highlights. The dark side loses small details in forest shade, especially with the dark alternate appearance. The nearest centred view has a broad, plain matte area. Parallax retains stronger separation against the trees. Keep the quality comparison open.

The chase view largely hides both items behind the avatar. The side camera shows one held model and the floor view shows the full outline. The inventory retains the existing two-dimensional icon. The two alternate builds each changed five slots, survived an in-memory save and restore, and appeared visibly different in the room. These are samples of the existing customization system.

The [review scene](../../../../tools/weapons/raid_review.gd) originally caught the tablet mid-animation on Low. Its later camera restore also spoiled the first chase and side frames. The capture tool now waits for the open pose, waits for the closing animation to release the camera and verifies both external cameras with the first-person model hidden. The game’s camera and inventory code are unchanged. The original-art chase and side frames come from a separate capture with the original artwork restored in the sandbox. The timing samples precede the tablet sequence.

## Woodlands measurements

Godot 4.7.2 ran Forward+ on an Intel Iris Xe at 1920 × 1080. The fixed north-west Woodlands view used seed 1, clear 09:30 light, the High preset, native scale, HUD on, grain and retro effects off, VSync off and no frame cap. The review waited 100 frames after setup, then timed 150 post-draw intervals. CPU and GPU are viewport averages. Calls, primitives and memory are whole-scene counters at the end of the sample. Ready time includes setup before warmup.

| View | Ready ms | FPS | Mean ms | p95 | p99 | Worst | Over 16.67 ms | CPU / GPU ms | Calls | Primitives | Video / textures MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Original | 11,244 | 29.9 | 33.47 | 35.11 | 35.75 | 35.86 | 149 | 2.00 / 32.96 | 1,462 | 2,481,676 | 510 / 367 |
| Staged first | 13,704 | 29.2 | 34.25 | 35.49 | 36.18 | 36.44 | 149 | 1.81 / 33.76 | 1,462 | 2,471,372 | 509 / 367 |
| Staged repeat | 11,255 | 20.4 | 49.01 | 77.70 | 97.70 | 144.79 | 149 | 1.98 / 44.61 | 1,462 | 2,471,370 | 509 / 367 |
| Staged final | 11,294 | 29.6 | 33.82 | 35.63 | 36.11 | 36.34 | 149 | 2.07 / 33.36 | 1,462 | 2,471,372 | 509 / 367 |
| Parallax before | 12,573 | 31.1 | 32.20 | 33.78 | 34.07 | 34.22 | 149 | 2.06 / 31.73 | 1,448 | 2,460,594 | 511 / 370 |
| Parallax first | 13,456 | 30.2 | 33.14 | 34.82 | 37.47 | 39.75 | 149 | 2.29 / 32.27 | 1,448 | 2,460,596 | 511 / 370 |
| Parallax repeat | 11,006 | 28.5 | 35.09 | 36.77 | 37.16 | 37.65 | 149 | 1.97 / 34.36 | 1,448 | 2,460,596 | 511 / 370 |
| Parallax final | 18,433 | 29.0 | 34.52 | 36.44 | 37.02 | 37.09 | 149 | 2.04 / 33.97 | 1,448 | 2,460,596 | 511 / 370 |
| Staged Low rain | 9,455 | 64.3 | 15.54 | 17.41 | 19.39 | 23.06 | 11 | 1.74 / 14.92 | 833 | 1,175,412 | 429 / 299 |

The first staged sample drew 10,304 fewer primitives at the same call count. Mean frame time rose by 0.78 ms. The unchanged Parallax control rose by 0.94 ms over the same comparison. A repeat with identical artwork included a 144.79 ms frame and substantial GPU time variation. Background workloads varied. These short samples cannot isolate the asset cost. High missed 60 FPS on this integrated GPU. The [target hardware](../../../ArtDirection/PERFORMANCE_STANDARDS.md#targets) remains untested. Low rain uses a separate preset, 0.67 render scale and different weather.

![Godot full detail and automatic LOD across the distance sweep](comparison.png)

The 61-sample automatic LOD sweep used fewer triangles at 57 distances. Near the camera it dropped from 28,456 to 19,222 and around six game metres from 8,826 to 6,448. At the last four samples it drew 106–178 extra triangles, reaching 3,824 at the far end. Across seven image pairs the candidate’s full and automatic silhouettes overlapped by 97.46–99.94%. Fine lines merge at the smallest scale. The separate original-versus-staged comparison at the nearest distance gives 78.16% overlap. That compares two game meshes. The 93.69% value above compares one mesh with the primary photograph.

## Verification and diagnostics

Godot compiled 389 scripts with zero failures. The weapons, weapon parts, attachments, Parallax, inventory and thermal suites passed 8,511 checks. A missing standalone fixture initially failed two checks in the disposable project. Its copy now includes both files and verifies their hashes. The corrected run and the final art pass both passed. Eleven Python pipeline tests cover stale evidence, side membership, clipped masks, camera state, index seams and portable packaging.

The first scan of the final files reported two `get_multiple_md5` read errors while several scenes queued the same textures. A new scan was clean. All seven source and cache MD5 pairs matched. The importer retained VRAM compression, mipmaps, normal-map handling and generated LODs. The Godot export retained the packed occlusion, roughness and metallic data on each surface. Tests also reported navigation precision and synchronization warnings, a Jolt job limit warning and shutdown diagnostics for 25 objects, five resources and allocator pages. The asset catalog check reported zero errors and 11 warnings. These diagnostics remain in the logs.

## Quality checklist

| [Section](../../QUALITY_CHECKLIST.md) | Finding |
| --- | --- |
| A · Source | Pass for internal review. Locally authored artwork and the credited CC0 grain. Private photographs remain outside the game and archive. No new licensed inputs. |
| B · Scale and construction | Game bounds, facing and player fit passed. Matched reverse, end and overhead photos, independent physical scale and exhaustive intersection checks remain open. |
| C · Geometry and materials | Import, tangent, UV overlap, wear and LOD checks passed. Atlas use is low and continuous movement remains unverified. |
| D · Gameplay | Interface and regression checks passed in the copy. Collision, IDs, balance, loot, maps and navigation were unchanged. Map rebuilding is inapplicable. |
| E · Look | Reviewed studio, daylight, rain, interior, night, flashlight with practical lights, walking and animation poses. Forest shade remains weak. Dusk, isolated flashlight, fog and a separate post-processing toggle remain unverified. |
| F · Performance | High missed 60 FPS on Iris Xe. Target GPUs, higher resolutions, sustained play, full raid load and streaming remain untested. |
| G · Decision | Keep the candidate in staging. Recheck the missing angles, deep shade and target hardware before expanding the roster. |

| Grounded realism | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale in game | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 2 | 2 | 1 | 1 | 2 | 1 | 1 |

## Review location

The local workspace is `../last-haul-staging/atelier-01/` relative to the repository root. Open `candidate/review.html` for the decisions, original and staged cameras, Parallax pairs and local photographic comparison. The editable packed file is `candidate/study.blend`. The four GLBs share three external maps under `candidate/assets/`. Keep that directory tree together. Extract `AK47-visual-study.zip` for the offline review without the private photographs.

The earlier camera runs remain in `finish03/` and `verified/`. Their artwork is identical to the candidate. The 895 original files and SHA-256 register remain in `originals/` and `originals.json`. All matched the working files at verification, including the 12 protected Parallax files.

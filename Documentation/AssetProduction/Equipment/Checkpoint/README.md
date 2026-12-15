# M4 and AK game models

14 December 2026 · Godot 4.7.2 Forward+ · Blender 4.3 Cycles

The starting point is commit `d22419c3`. Both supplied exteriors were already partially integrated there. These are the assemblies exported from the game with their default appearances. The separate [Depot study](../M4Review/README.md) and [Atelier collection](../Atelier/Collection/README.md) remain historical.

| View | M4 | AK |
| --- | --- | --- |
| Before | ![Original M4](m4-before.png) | ![Original AK](ak-before.png) |
| Revised | ![Revised M4](m4.png) | ![Revised AK](ak.png) |
| Station 07 approach | ![M4 outside](m4-approach.jpg) | ![AK outside](ak-approach.jpg) |
| Player view inside | ![M4 inside](m4-entered.jpg) | ![AK inside](ak-entered.jpg) |

## Artwork and integration

The [dispatch desk](../../../Woodlands/station07/after-desk.jpg) and [Woodlands player view](../../../Woodlands/after/deployment.jpg) set the material and lighting reference. The M4's lower profile previously stretched well past the character's hand. The revised shell sits closer to the rig, with warmer matte panels against cooler graphite and darker trim. The original ochre transfer and the atlas wear along exposed edges remain. The AK keeps the rubbed timber grain, with less red on the dark end trim and a separate brown finish on the handled surface. Corrected the camera silhouette, a missing normal, unwrapped strips and an invalid M4 tangent. The profiles remain darker in forest shade than the pale Parallax benchmark.

The [loader](../../../../scripts/art/weapon_models.gd) uses the same Checkpoint meshes for assembled and loose M4 items. The M16 retains its default art. An M4 item moved to it keeps its appearance. The AK uses its modular export for the player camera and edited builds. With the experimental HD preference enabled, the untouched factory item can use the existing one-piece world preview without duplicate geometry. The grid and examine icons were baked from the six current default items. HUD icons depict the default configuration.

**Source review remains open.** This pass adapted the five GLBs and existing maps already in the project. The [M4 builder](../../../../tools/weapons/m4/build.py) references a supplied OBJ archive and the [AK builder](../../../../tools/weapons/ak47/supplied.py) references a supplied FBX. The original packages were unavailable for a fresh end-to-end bake. The shipped meshes were adjusted from their existing exports while preserving triangle order, UV seams and animation parents. The earlier studies' credits do not establish rights for these inputs. Verify the original authors, terms, redistribution permission and credit requirements before release. The optional HD entry OTH-007 also remains under review. No new external art was acquired.

## Checks

* All three interface hashes for gameplay, mounts and non-mesh nodes matched the starting commit for both items and the M16. In the [current audit](../assemblies.json), the other eight default assembly fingerprints matched the previous report. Both revised items retain normal maps, tangents and imported LODs on every surface. The 2K atlases use VRAM compression and mipmaps.
* Godot measured 29,083 triangles on 25 surfaces for the M4 and 19,307 on 13 for the AK, unchanged from this pass's starting point. The M4 source scene alone contains 22,239 triangles. At the far end of the automatic LOD sweep, the M4 used 4,919 triangles at 18.61 m with 97.44% silhouette overlap against full detail. The AK used 5,985 at 19.11 m with 98.77% overlap. The four loose items also passed the sweep.
* Verified JSON round trips and inspected daylight, walking, close camera, reload, inventory, chase, side, approach, interior, night, additional light and pickup frames. Also sampled alternate appearances on Low in rain at 67% scale and reversed catalog order on High. Both passes changed seven M4 and five AK slots. All 90 loose items loaded in the default and four color passes with no missing materials. The four revised loose items retained identical geometry across colors.
* The first six-suite run had five failures. The AK test now compares both exports with the supplied artwork and checks the asymmetric extent of its combined animation group. The original camera clearance checks remain. The final weapons, weapon_parts, attachments, parallax, inventory and thermal run passed 8,570 checks. All 421 scripts compiled. Catalog validation returned 0 errors and 11 warnings. The first imports logged texture checksum errors. The final imports completed without those errors. Tests still report navigation warnings, 25 leaked objects, five resources in use and allocator pages on exit.

## Woodlands performance

RTX 4090, High, native 1920 × 1080, clear 09:30, northwest spawn, VSync off, 100 settle frames and 150 measured intervals per run. Whole viewport counts include the map and HUD. No interval exceeded 16.67 ms. Other work was running on this machine, so the timing variation cannot be attributed solely to these meshes.

| Item | Mean / p95 / p99 / max ms | CPU / GPU ms | Calls | Primitives | Video / textures MiB | Setup ms |
| --- | --- | --- | ---: | ---: | --- | ---: |
| M4 before | 2.25 / 2.93 / 3.43 / 4.62 | 0.73 / 1.27 | 1,102 | 1,831,441 | 491 / 349 | 4,224 |
| M4 revised | 2.53 / 3.67 / 4.20 / 4.79 | 0.78 / 1.28 | 1,102 | 1,831,441 | 491 / 349 | 4,343 |
| AK before | 2.00 / 2.46 / 3.19 / 3.19 | 0.64 / 1.25 | 1,092 | 1,821,081 | 481 / 339 | 3,877 |
| AK revised | 2.04 / 2.45 / 2.61 / 3.69 | 0.67 / 1.34 | 1,092 | 1,821,079 | 481 / 339 | 4,466 |

The side profiles show the same imperfect finger contact as the baseline. The shared avatar pose remains unchanged. Some subpixel triangles still have nearly collinear UVs. Further review should include the shared hand pose, continuous animation, fog, dusk, post-processing off, lower-end hardware and a fresh bake from the source packages. This is an integration review, pending visual and source approval.

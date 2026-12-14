# Ember finish

The original red lacquer and dark metal remain distinct. The new grain bends around two small knots, and the broad upper curve carries a more continuous reflection. A faded green band and warm white inventory number repeat on the standalone and customizable art. They are fictional depot markings. The [Station 07 desk](../../../Woodlands/station07/after-desk.jpg) informed the varnish and lettering.

## Player review

These comparisons show the earlier asset, Ember and the owner-supplied Parallax, in that order. The [source comparison](sources.jpg) shows the standalone model, split source and default Godot assembly. The wood grain and paint stay aligned across the three versions. Individual speckles vary between atlases. In the forest, the dark top still has less contrast than the pale Parallax. The warm interior makes the lacquer easier to see. The narrow player view shows a broad expanse of metal, which needs further review during movement.

- [Profiles and quarter](ak-studio.jpg), [rear and perspective](ak-shape.jpg), [clay, texture and wireframe](ak-surface.jpg)
- [Forest and interior](ak-woodlands.jpg), [night and flashlight](ak-light.jpg), [poses and inventory](ak-pose.jpg), [third person and pickup](ak-world.jpg)
- [Default and two alternate previews](ak-variants.jpg) with five changed slots in each alternate. The three runs each captured twelve 1920 × 1080 frames. The sheets use crops for some views.

## Sources and verification

The fourteen GLBs derive from the existing working tree. Backups and local scripts are under ~/.codex/backups/last-haul/ember. The geometry pass used meshoptimizer with border preservation. Node data and material names match the backups. Both wood sources use the same spatial grain treatment. The new UVs share two compressed, mipmapped 2048-square sets with color, OpenGL normals and packed occlusion, roughness and metal channels. Thirteen pairs of icons were refreshed.

The standalone GLB fell from 43,872 to 26,820 triangles. The split GLB fell from 43,732 to 25,040. An earlier reduction left the latter at 24,300 and failed the project's 25,000 minimum. Restoring the original density on the upper curve added 740 triangles. The assembled game model now fits the 30,000 target.

| Game art | Previous triangles | Revised | Nearest full-detail overlap |
| --- | ---: | ---: | ---: |
| Default | 50,444 | 28,200 | 99.95% |
| Side mount | 2,776 | 1,516 | 99.65% |
| Railed cover | 3,360 | 1,914 | 99.45% |
| Wood handguard | 6,796 | 3,464 | 99.92% |
| Polymer handguard | 5,814 | 2,988 | 99.83% |
| Short | 6,206 | 3,152 | 99.82% |
| Extended | 6,574 | 3,312 | 99.65% |
| Wood stock | 6,498 | 3,314 | 99.81% |
| Polymer stock | 7,418 | 3,782 | 99.81% |
| Skeleton | 5,450 | 2,780 | 99.75% |
| Tactical | 7,732 | 3,942 | 99.63% |
| Precision | 7,096 | 3,616 | 99.71% |
| Ergonomic | 3,898 | 1,980 | 99.71% |

The [default contour](default.png) changed 98 of 200,152 covered pixels at the nearest sample. The [twelve accessory contours](accessories.png) use orange for pixels lost and green for pixels gained. The [default data](default.csv) and [accessory data](accessories.csv) record both camera distances since the framing adapts to bounds.

- [Left](detail-left.jpg), [right](detail-right.jpg), [rear](detail-rear.jpg), [top](detail-top.jpg), [quarter](detail-quarter.jpg)
- [Perspective](detail-first_person.jpg), [clay](detail-clay.jpg), [texture](detail-textured.jpg), [wireframe](detail-wireframe.jpg)

## Cost

All 18 visible default surfaces and 32 loose surfaces have tangents, mapped normals and LODs. The [automatic sweep](distance.png) starts at 28,084 triangles versus 39,834 previously. Beyond the first sample, automatic geometry costs more. At 19.09 m it uses 2,966 triangles versus 1,466 previously, with silhouette overlap against the corresponding full model increasing from 94.64% to 97.58%. Check distant scenes with many instances on lower hardware.

| RTX 4090 scene | Mean ms | p95 ms | GPU ms | Calls | Texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Previous | 2.58 | 3.49 | 1.35 | 1,094 | 321 |
| Ember during rendering | 4.32 | 6.26 | 1.35 | 1,094 | 336 |
| Ember repeat | 2.00 | 2.61 | 1.29 | 1,094 | 336 |

The sampled scene gained 15 MiB of texture memory. Timing varied under concurrent workloads. These samples cover the regular game model. The optional HD asset remains outside this pass.

[Equipment review](../README.md)

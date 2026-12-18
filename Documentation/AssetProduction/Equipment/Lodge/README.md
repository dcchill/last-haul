# Model 700 and Lodge finishes

The previous wood had repeating stripes in the player view. The dark palette on the main mesh also gave the highlights a patchy green tint. The revised art pairs satin blue-grey metal with flowing grain, two areas of fine diamond relief and a brass-colored North Ridge trail emblem. The emblem is fictional set dressing drawn from the map at the [Station 07 desk](../../../Woodlands/station07/after-desk.jpg). It is primarily visible in the profile and inventory views. In play, the most visible changes are the lighter metal reflection and the grain at the bottom of the frame.

## Review

The columns show the earlier game model, Lodge and the supplied Parallax. The last sheet shows the default appearance and two alternate previews, each changing five slots. Each of those runs produced twelve 1920 × 1080 frames.

- [Profile and quarter](m700-studio.jpg), [rear, top and perspective](m700-shape.jpg), [clay, material and wireframe](m700-surface.jpg)
- [Forest, approach and interior](m700-woodlands.jpg), [night, flashlight and movement](m700-light.jpg), [player poses and inventory](m700-pose.jpg), [third person and pickup](m700-world.jpg), [alternate previews](m700-variants.jpg)

The wood stays legible in the warm interior. Dark metal loses contrast on the forest floor. The original broad contours remain soft around the top of the model. Review that geometry again before declaring full parity with the Parallax. The alternate captures are samples and leave other saved combinations open.

## Loose artwork

These are Godot exports with the original local axes. The rear camera shows the long profile on these assets.

- [Profile](detail-rear.jpg), [quarter](detail-quarter.jpg), [top](detail-top.jpg), [first end](detail-left.jpg), [opposite end](detail-right.jpg)
- [Perspective](detail-first_person.jpg), [texture](detail-textured.jpg), [clay](detail-clay.jpg), [wireframe](detail-wireframe.jpg)

| Measured game asset | Triangles | Mapped surfaces with LOD | Lowest silhouette overlap across seven distances |
| --- | ---: | ---: | ---: |
| [Default](rifle_rem700.png) | 28,138 | 4/4 | 97.00% |
| [Wood](part_bolt_stock_wood.png) | 6,496 | 2/2 | 95.16% |
| [Olive](part_bolt_stock_polymer.png) | 6,458 | 2/2 | 95.50% |
| [Dark](part_bolt_chassis_skeleton.png) | 8,930 | 4/4 | 96.85% |
| [Tan](part_bolt_chassis_precision.png) | 9,186 | 3/3 | 96.89% |
| [Pad](part_cheek_rest.png) | 5,624 | 3/3 | 99.00% |

## Original finish pass and cost

The base art derives from the project's CC0 Quaternius remake and the five local accessory files. The source backups and texture scripts are in ~/.codex/backups/last-haul/lodge. Two shared 2048-square sets use compressed mipmapped color, normal and packed occlusion, roughness and metal textures. The two base GLBs share one set and the five accessories share another. A source comparison across all seven GLBs matched node data and indexed positions, normals and UV2 masks exactly. UV0 and vertex indexing changed. The six grid and large icon pairs were refreshed. The separate procedural animation visual remains hidden in the default pose.

| RTX 4090 desktop scene | Mean ms | p95 ms | GPU ms | Calls | Texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Previous | 2.03 | 2.68 | 1.34 | 1,080 | 315 |
| Lodge during studio rendering | 4.04 | 6.32 | 1.36 | 1,080 | 336 |
| Lodge repeat | 1.89 | 2.43 | 1.29 | 1,080 | 336 |

The 21 MiB increase warrants a lower-tier check. Timings varied with other workloads. The default still uses 28,138 triangles at full detail, falling to 1,188 at 23.15 m in the [distance sweep](../distance.csv). Source GLBs include hidden geometry. The standalone fallback contains 38,490 triangles and the split source contains 38,092. Both exceed the default assembly target when counted in full. The pad also remains above the small accessory target.

## Bolt and grip revision

The captures and distance sweep above predate the animation revision. The [new Blender artwork](../../../../tools/weapons/atelier/lodge_action.blend) replaces the incomplete moving shell and adds the fixed bridge in the existing Lodge finish. The [source inventory](../inventory.csv) now counts 37,362 triangles in the fallback, 38,072 in the split host and 37,085 in the scoped host. The split hosts each lost 20 triangles and kept the same material surfaces and maps.

The [first-person review](../../../../tools/local_animation/RELOAD_REVIEW.md) covers the handoff between loading and cycling. The grip calibration now includes the wooden fore-end. Daylight Woodlands captures in Godot showed the shaft at full draw with and without the 6× optic. The open edge of the support arm mesh stayed out of view. The review also covered the loose pickup and inventory slot. At 60 Hz an early pass showed the firing hand leaving the stock after a top-up. The revised recovery holds the settled wrist in place.

The next visual check is the open bolt with the alternate stocks under indoor and night lighting. The original performance and distance measurements above have not been repeated for those builds.

[Equipment review](../README.md)

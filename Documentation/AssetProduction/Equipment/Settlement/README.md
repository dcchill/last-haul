# P9 Service and Mason 12 Farmhand

The [finish studies](concepts.jpg) compare umber with slate and walnut with honey. Umber keeps the P9's red-brown accent visible against the charcoal frame. The slate study lost that distinction in shadow. The darker walnut gives the Farmhand a warm identity without competing with the orange desk light in Station 07. The fictional Civic and Mason markings are surface graphics. The existing inventory names and gameplay data remain in place.

Both props have new silhouettes, UVs, baked occlusion and individual 2048-square color, normal and packed ORM textures with mipmaps. Small worn edges catch the desk light. The inset badge and stamped lettering on the P9 are most visible in inspection views. Its first lettering pass clipped the border. The revised Farmhand rounds the broad sides of the initial study and tones down the mottling across the wood. Both inventory icon sizes were refreshed.

## Visual review

Read each sheet from the previous asset through the revision to the textured Parallax. The variant sheets compare the default, rainy alternate and second alternate runs. Each run produced twelve 1920 × 1080 frames. Some panels crop the player view for detail. The old P9 studio perspective cropped the silhouette, so the new inspection camera pulls back for tall assets. Use gameplay panels for scale.

| Review | P9 | Farmhand |
| --- | --- | --- |
| Profiles and quarter | [Studio](p9-studio.jpg) | [Studio](m12-studio.jpg) |
| Rear, top and perspective | [Shape](p9-shape.jpg) | [Shape](m12-shape.jpg) |
| Clay, texture and wireframe | [Surface](p9-surface.jpg) | [Surface](m12-surface.jpg) |
| Forest and Station 07 | [Day](p9-woodlands.jpg) | [Day](m12-woodlands.jpg) |
| Night, flashlight and walking | [Light](p9-light.jpg) | [Light](m12-light.jpg) |
| Player poses and inventory | [Player](p9-pose.jpg) | [Player](m12-pose.jpg) |
| Chase, profile and pickup | [World](p9-world.jpg) | [World](m12-world.jpg) |
| Alternate previews | [Variants](p9-variants.jpg) | [Variants](m12-variants.jpg) |
| Automatic and full detail | [Distance](pistol_p9.png) | [Distance](shotgun_farmhand.png) |

Both revised silhouettes read clearly in the side views. The P9 occupies less of the frame than the Parallax and its small graphics disappear in the forest. The Farmhand wood remains distinct at the desk. Both are dark in unlit scenes, particularly the P9 on the floor. The player pose frames sample animation at specific moments. They leave continuous motion and other accessory combinations open for review.

## Cost

| Asset | Triangles | LOD surfaces | Mean ms | p95 ms | GPU ms | Calls | Texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Previous P9 | 23,040 | 3/3 | 2.33 | 3.00 | 1.37 | 1079 | 315 |
| Umber | 12,588 | 3/3 | 1.82 | 2.25 | 1.29 | 1079 | 325 |
| Previous Farmhand | 38,946 | 2/2 | 1.95 | 2.54 | 1.32 | 1078 | 315 |
| Walnut | 23,128 | 2/2 | 2.03 | 2.64 | 1.29 | 1078 | 325 |

Godot desktop runs on the RTX 4090 measure the whole scene. Concurrent workloads varied. Treat timing differences as samples. Both default scenes gained about 10 MiB of texture memory with unchanged draw counts. All five visible surfaces have tangents, normal maps and LODs. At the farthest sampled distance the P9 retained 99.24% silhouette overlap at 3,146 triangles. The Farmhand reached 92% at 1,918 triangles around 21 m. Check that last transition in motion on lower hardware before sign-off.

A [closer sweep](transition.png) shows automatic detail at left and full detail at right, enlarged 2× from 11.25 to 21.24 m. The largest absolute difference was 20 of 326 silhouette pixels at 14.17 m. The last row differs by 12 of 150 pixels. Thin edges break up at that scale in both columns. No whole region disappeared in the automatic version. The normal import settings remain in place.

[Return to the equipment review](../README.md)

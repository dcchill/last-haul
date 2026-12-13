# Service geometry and shared accessories

Both default models now fall inside the 15,000–30,000 triangle range. The [earlier texture review](../README.md#service-rifle-texture-pass) covers the original paint decisions. This revision preserves those six texture files byte for byte. The subdued olive finish is still darker than the Parallax in forest shade. The inset markings stay readable in the studio, and the broad curves and highlights survive the reduction in the desk views.

| Default game art | Previous | Revised | Nearest full-detail silhouette overlap | Surfaces with LOD |
| --- | ---: | ---: | ---: | ---: |
| M4 | 40,018 | 27,078 | 99.95% | 32/32 |
| M16 | 39,904 | 26,954 | 99.93% | 31/31 |

The standard columns show the previous textured model, optimized model and supplied Parallax. The alternate sheets compare the default preview with two variations, one in rain. Some panels crop the 1920 × 1080 frame for detail.

| Review | M4 | M16 |
| --- | --- | --- |
| Profiles and quarter views | [Studio](m4-studio.jpg) | [Studio](m16-studio.jpg) |
| Top, rear and perspective | [Shape](m4-shape.jpg) | [Shape](m16-shape.jpg) |
| Clay, texture and wireframe | [Surface](m4-surface.jpg) | [Surface](m16-surface.jpg) |
| Forest and Station 07 | [Day](m4-woodlands.jpg) | [Day](m16-woodlands.jpg) |
| Night, torch and walking | [Light](m4-light.jpg) | [Light](m16-light.jpg) |
| Poses and inventory | [Player](m4-pose.jpg) | [Player](m16-pose.jpg) |
| Third person and pickup | [World](m4-world.jpg) | [World](m16-world.jpg) |
| Other builds | [Alternates](m4-variants.jpg) | [Alternates](m16-variants.jpg) |
| Automatic versus full detail | [Distance](rifle_m4_carbine.png) | [Distance](rifle_m16_service.png) |

## Art and geometry

The source snapshots and local scripts are under ~/.codex/backups/last-haul/service-geo. All 23 working-tree GLBs retain their node data and material names. Meshoptimizer reduced the eight previously textured meshes using their original UV islands. The other fifteen now share a 2048-square color, normal and packed ORM set with mipmaps and VRAM compression. The olive and brass bands echo Station 07 inventory markings. The darker rubber has a finer embossed pattern. Godot imported normal maps, tangents and distance levels on all 51 surfaces across the 22 loose catalog entries. The icon bake covered both defaults and all 22 entries.

- [Left](detail-left.jpg), [right](detail-right.jpg), [top](detail-top.jpg), [rear](detail-rear.jpg), [quarter](detail-quarter.jpg)
- [Perspective](detail-first_person.jpg), [clay](detail-clay.jpg), [texture](detail-textured.jpg), [wireframe](detail-wireframe.jpg)

The [default contours](default.png) and [accessory contours](accessories.png) show the two full-detail captures and the pixel differences. Orange indicates lost coverage and green indicates new coverage. See [default measurements](default.csv) and [accessory measurements](accessories.csv) for all seven distances and triangle counts. The nearest fully framed accessory pairs had at least 98.51% overlap.

Several initial images intersected the camera near plane. For example, one pair went from 34.1% in the clipped sample to 99.64% at the next distance. The legacy shader drew backfaces and the new native materials cull them, so the inside of a clipped object can look different. The comparison tool now labels framed samples and uses the first pair clear of the viewport edges on the sheet. Check for clipping separately. The CSV retains every sample. An initial import also reported file-hash errors during shared texture reimport. The second import and subsequent icon import ran cleanly.

## Desktop performance

These RTX 4090 timings cover the whole scene. The previous rows use the last textured run before reduction. Concurrent rendering affected the other runs, including the M16 repeat. Default draw counts and texture memory stayed constant. Some alternate previews reached 348 MiB.

| Model and run | Mean ms | p95 ms | GPU ms | Calls | Texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| M4 previous | 2.57 | 3.30 | 1.32 | 1,107 | 336 |
| M4 revised | 4.20 | 6.12 | 1.41 | 1,107 | 336 |
| M4 repeat | 1.96 | 2.58 | 1.29 | 1,107 | 336 |
| M16 previous | 1.92 | 2.42 | 1.27 | 1,104 | 336 |
| M16 revised | 4.80 | 6.76 | 2.00 | 1,104 | 336 |
| M16 repeat | 4.29 | 4.74 | 2.39 | 1,104 | 336 |

The closest automatic samples dropped from 38,506 to 26,704 triangles on the M4 and from 36,010 to 26,322 on the M16. The farthest samples increased from 5,146 to 5,592 and from 4,936 to 5,418 respectively. The M16 reaches 94.32% silhouette overlap with full detail at 21.82 m. Recheck distant groups and moving transitions on slower hardware. The captures sample alternate appearances and leave individual optical and lighting effects across all builds open for review.

[Equipment review](../README.md)

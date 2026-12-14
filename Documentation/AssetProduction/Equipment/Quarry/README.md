# Collector finish

The existing game description ties this asset to the Collector at the Terminal. Worn ochre bands and a fictional inventory stencil distinguish his equipment. The blue-grey finish catches the desk lamp, while the wood retains a warmer cast. The grip surfaces have fine relief. The amber details remain visible during the player animation. In the forest shade the broad dark surfaces lose more separation than the Parallax. Review moving footage in that lighting before final acceptance.

## Comparison

The first three columns on the standard sheets show the previous asset, the revised Galil and the owner-supplied Parallax. The variant sheet compares the default preview and two alternate appearances. Both alternate runs changed five slots. Each run captured twelve 1920 × 1080 frames. The sheets crop the forest and desk scenes for detail.

- [Side views](galil-studio.jpg), [rear and perspective](galil-shape.jpg), [clay, material and wireframe](galil-surface.jpg)
- [Forest and Station 07](galil-woodlands.jpg), [night, light and walking](galil-light.jpg), [player poses and inventory](galil-pose.jpg), [third person and pickup](galil-world.jpg), [alternate previews](galil-variants.jpg)
- [First pass and correction](revision.jpg) shows the right stencil crossing a panel boundary. Moving it onto the lighter face reduced the contrast in direct light. Restoring the original mesh density on that panel removed a dark corner crease. The final assembly gained 1,682 triangles over the first pass.

## Geometry and materials

The twelve inputs came from the working project's Galil directories. Source snapshots and local authoring scripts are under ~/.codex/backups/last-haul/quarry. The revision used meshoptimizer 1.3.0 with border preservation and normal weighting, xatlas, Cycles occlusion and two compressed 2048-square texture sets with mipmaps. The base and alternate collections each share color, OpenGL normal and packed occlusion, roughness and metal maps. All twelve node lists and material names match their backups. Both icon sizes were refreshed for eleven catalog entries.

The [assembled contour comparison](default.png) and [loose comparison](accessories.png) show previous and revised full detail followed by coverage differences. Orange pixels disappeared and green pixels appeared. The camera scales to model bounds. Review the [default distances](default.csv) and [accessory distances](accessories.csv) for small differences in framing. The [comparison script](../../../../tools/weapons/compare_contours.py) measures silhouette coverage from a single moving camera, so it cannot evaluate shading or hidden faces.

| Asset | Previous triangles | Revised | Nearest overlap |
| --- | ---: | ---: | ---: |
| Default assembly | 36,790 | 28,936 | 99.97% |
| Long | 7,752 | 5,736 | 99.84% |
| Classic wood | 6,962 | 5,148 | 99.94% |
| Modern | 5,928 | 4,382 | 99.74% |
| Folding | 6,538 | 4,836 | 99.99% |
| Modern stock | 7,308 | 5,404 | 99.97% |
| Vertical | 3,382 | 2,502 | 99.92% |
| Polymer | 6,314 | 3,908 | 99.82% |
| Extended | 6,826 | 4,194 | 99.94% |
| Precision | 8,342 | 5,168 | 99.88% |
| Ergonomic | 3,898 | 2,416 | 99.89% |

The main source dropped from 15,538 to 13,216 triangles and the uncatalogued scope from 7,044 to 5,210. Both small grip visuals are still above 2,000 triangles. The source studio sheets include the uncatalogued mesh. Its runtime appearance remains unverified.

- [Left](detail-left.jpg), [right](detail-right.jpg), [top](detail-top.jpg), [rear](detail-rear.jpg), [quarter](detail-quarter.jpg)
- [Perspective](detail-first_person.jpg), [clay](detail-clay.jpg), [texture](detail-textured.jpg), [wireframe](detail-wireframe.jpg)

## Performance

All 28 visible default surfaces and all 27 loose surfaces have tangents, normal maps and LODs. The [distance comparison](distance.png) shows 3,902 automatic triangles at 18.86 m with 97.22% overlap against the revised full mesh. The first automatic view uses 26,854 triangles. The previous version used 29,694 there. Some middle distances now draw more triangles than the old automatic levels. The full-detail savings vary by distance.

| RTX 4090 scene | Mean ms | p95 ms | GPU ms | Calls | Texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Previous | 3.11 | 4.54 | 1.49 | 1,102 | 315 |
| Revised during rendering | 4.55 | 6.69 | 1.34 | 1,102 | 325 |
| Revised repeat | 1.94 | 2.44 | 1.27 | 1,102 | 325 |

The default scene used 10 MiB more texture memory. Alternate previews reached 336 MiB. Other workloads varied during the samples. Recheck on lower hardware and with saved variants.

[Equipment review](../README.md)

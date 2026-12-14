# Final 26 accessory finishes

Four 2048 square texture sets share color, tangent-space normals and packed occlusion, roughness and metal maps. The Eidolon set uses restrained teal markings on charcoal. The other families use brushed metal, textured coatings and short inspection stripes. All 17 smooth window and indicator materials match their original glTF definitions. Godot keeps the two runtime transparent overrides. The owner's Parallax mesh and default texture maps remain unchanged. All 52 grid and inspection icons were rebaked.

## Studio checks

[Left](detail-left.jpg) | [Right](detail-right.jpg) | [Top](detail-top.jpg) | [Rear](detail-rear.jpg) | [Quarter](detail-quarter.jpg) | [First Person](detail-first_person.jpg) | [Clay](detail-clay.jpg) | [Textured](detail-textured.jpg) | [Wireframe](detail-wireframe.jpg)

[Contour comparison](accessories.png) and [frame measurements](accessories.csv)

The loose catalog total for this group changed from 132,279 to 104,568 triangles. The closest framed samples kept at least 99.73% contour overlap. Across seven distances per item the smallest overlap of automatic and full detail was 97.10%. One runtime mesh retains full detail across its three surfaces. All four texture sets use mipmaps and VRAM compression.

## Restored previews

| Selection | Player | Poses | Lighting | World |
| --- | --- | --- | --- | --- |
| Parallax variants | [Field](parallax-field.jpg) | [Pose](parallax-pose.jpg) | [Lighting](parallax-lighting.jpg) | [World](parallax-world.jpg) |
| Service and AK | [Field](service-field.jpg) | [Pose](service-pose.jpg) | [Lighting](service-lighting.jpg) | [World](service-world.jpg) |
| Hornet and Vektor | [Field](compact-field.jpg) | [Pose](compact-pose.jpg) | [Lighting](compact-lighting.jpg) | [World](compact-world.jpg) |

All six 1080p High deployments preserved the serialized item and captured twelve views each. The default Parallax column comes from the earlier matched session. The teal and ochre markings are clearest at inspection distance. The tan override remains distinct from the default Parallax casing. The thermal display appears much darker than the surrounding daylight.

Short whole-scene samples on the RTX 4090 measured 2.01 to 2.37 ms mean, 2.56 to 3.35 ms at p95, 1,089 to 1,134 draw calls and 339 to 379 MiB of texture memory. Background work overlapped some runs. These figures cannot isolate the cost of individual items or predict lower-tier hardware performance. The captures sample representative combinations.

[Equipment report](../README.md)

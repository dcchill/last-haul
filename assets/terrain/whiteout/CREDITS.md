# Borealis Field Station winter surfaces

The `snowline` directory holds original 1K JPEGs with local channel names. Each set supplies color and OpenGL normals. Poly Haven sets also include the packed ambient occlusion, roughness and metallic map. The ambientCG sets include the separate roughness map. The licenses are [Poly Haven CC0](https://polyhaven.com/license) and [ambientCG CC0](https://docs.ambientcg.com/license/).

| Scan | Credit | Use and projection |
| --- | --- | --- |
| [Asphalt Snow](https://polyhaven.com/a/asphalt_snow) | eye-candy.xyz, Poly Haven | Salt-stained exposed road at 2 m |
| [Snow 05](https://polyhaven.com/a/snow_05) | Rob Tuytel, Poly Haven | Pressed tread and slush mapped along each 3 m lane |
| [Snow Field Aerial](https://polyhaven.com/a/snow_field_aerial) | Rob Tuytel, Poly Haven | Distant escarpment and accumulation zones at 80 m with a second cross-slope sample at 47 m |
| [Snow006](https://ambientcg.com/view?id=Snow006) | ambientCG | 2.5 m sun crust on the grade and loaded boulders. Closer projections on windrows and loaded boughs |
| [Ice003](https://ambientcg.com/view?id=Ice003) | ambientCG | Pressure plates across 9 m of the reservoir, bent by broad wind bands |

Poly Haven file hashes matched the publisher's API on download. The ambientCG 1K-JPG ZIP SHA-256 digests were `442ff74e547014523aaa7a4579ba6bf3e61992644e44a8cb539dd430cda1a321` for Snow006 and `df5279cdfd8b2f9adac595086bc5a17a96492647eabd9459d2ccb77358f86325` for Ice003.

[Spruce](../../../tools/maps/whiteout/spruce.py) builds the original geometry in `treeline`, including the wind-pruned sapling, broken stem, limbs, needle sprays, draped snow and matching eight-view atlases. It uses the [Woodlands tree frame and rasterizer](../../../tools/maps/woodlands/cove_canopy.py). The [Woodlands credits](../cove/CREDITS.md) cover Pine Bark, Fir Tree 01, Gravel Ground 01, Rock Face 03 and Rock Moss Set 02. The latter's scanned geometry and UVs are shared via the existing Woodlands recovery library. All five source sets are CC0. The former [Snow 02 inputs](../../../data/terrain/CREDITS.md) stay available for archived scenes.

No reference photograph is mapped onto the game. The [regional review](../../../Documentation/Environment/Photoreal/Whiteout/Pass/Ground/README.md) records the sites, image comparisons and remaining checks.

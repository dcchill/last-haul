# Woodlands • asset provenance

The following source data came from [Poly Haven](https://polyhaven.com/license) under CC0 1.0. The authoring script reads 1K source maps and checks download hashes. No online connection is required by the game.

| Source | Derived files |
| --- | --- |
| [Forest Leaves 03](https://polyhaven.com/a/forest_leaves_03) | duff color, normal, ORM |
| [Leafy Grass](https://polyhaven.com/a/leafy_grass) | sward color, normal, ORM |
| [Forest Ground 04](https://polyhaven.com/a/forest_ground_04) | earth color, normal, ORM |
| [Pine Bark](https://polyhaven.com/a/pine_bark) | pine color, normal and wear on order sign |
| [Fir Tree 01](https://polyhaven.com/a/fir_tree_01) | twig diffuse and alpha for bough and crown cards |
| [Fern 02](https://polyhaven.com/a/fern_02) | diffuse and alpha for a cut frond |

The sedge blades, frost cracks, sign layouts, dispatch form, generated meshes and placement are authored here. Signs use rasterized lettering from the installed Arial Bold. No font file ships with these assets. The scene reuses project props from assets/realism_props and PBR finishes listed in [material credits](../../materials/CREDITS.md), including ambientCG CC0 surfaces. The existing [terrain attribution](../../../data/terrain/CREDITS.md) covers the USGS survey. No artwork, maps, models or textures from Road to Vostok or the supplied references are distributed.

To recook on Windows run `python tools/maps/woodlands/canopy.py <cache-directory>` with Pillow, NumPy and requests, then import in Godot. Preserve the checked-in import sidecars for mipmaps and VRAM compression.

## Station 07

The dispatch office mesh, print layouts, fictional survey sketch and wear masks are original project assets. The atlas uses rasterized Arial Bold, Consolas, Consolas Bold and Segoe Script lettering from Windows. No fonts ship with the project. Existing PBR surfaces retain their [material credits](../../materials/CREDITS.md).

Run `py tools/maps/woodlands/station_print.py` on Windows with Pillow and NumPy. Run Blender 4.5 with `-b --factory-startup -P tools/maps/woodlands/station.py`, then run Godot 4.7.2 with `--headless --path . --import`. Keep the import sidecars. The GLB uses metres in station-local coordinates and named material slots bound by the station script.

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

## Timberworks, valley scenery and site fittings

[Versioned sources](../../../tools/maps/woodlands/fidelity) produce `timberworks.glb`, `valley_props.glb`, `sitework.glb`, `endgrain.jpg` and `transfers.png`. The end rings and milling marks are generated. The transfer atlas uses rasterized Arial Bold from the build machine. No font file is distributed. The wall notices crop the original Station 07 form artwork. The scenic library includes local reworks of project meshes from `assets/realism_props`. The [manifest](../../../Documentation/Woodlands/fidelity/manifest.json) records the source ID and treatment for each copy.

Runtime surface inputs are existing project textures from the [material library](../../materials/CREDITS.md) and the pine set credited above. [Construction photographs and rebuild steps](../../../Documentation/Woodlands/fidelity/PRODUCTION.md) document the references. All photographs stay outside the game assets and review packet.

The [hay generator](../../../tools/maps/woodlands/fidelity/hay.py) creates the three `hay_*.png` maps from an original periodic field of bent stems. The [bale generator](../../../scripts/world/terrain/cove_hay.gd) builds compressed sections, ties and frayed end faces at deployment.

## General Store verge

[Poly Haven CC0 1.0](https://polyhaven.com/license), individual listings checked and acquired 22 December 2026. No attribution required. The geometry and 1K maps in `store_verge` are derived from the following models.

* Rob Tuytel and Rico Cilliers supplied [Fir Tree 01](https://polyhaven.com/a/fir_tree_01), [Fern 02](https://polyhaven.com/a/fern_02) and [Nettle Plant](https://polyhaven.com/a/nettle_plant).
* Rico Cilliers supplied [Grass Medium 02](https://polyhaven.com/a/grass_medium_02) and [Shrub 02](https://polyhaven.com/a/shrub_02).

Run `python tools/maps/woodlands/store_verge.py <cache-directory>` with NumPy, SciPy, Pillow, meshoptimizer 0.2.30a0 and curl, then reimport in Godot. The converter downloads each original glTF and its masks, checks their supplied MD5 values, selects variants, applies growth axes and material UV transforms, simplifies the geometry and fits needle sprays to the fir's terminal twigs. The local shader uses sRGB cutouts, OpenGL normals and linear AO, roughness and metallic maps. The site script batches repeats, follows the surveyed grade and reserves both near and far plant layers. The General Store installation is owner-approved.

## Mill Creek Grocery & Feed

The editable [building](../../../tools/maps/woodlands/storefront.py) and [retail fixtures](../../../tools/maps/woodlands/market.py) use the original local metre frame. Run the corresponding `_print.py` files with Pillow and NumPy, then execute the model scripts in Blender 5.3 and reimport in Godot. Storefront lettering uses Liberation Serif. The stock atlas uses the project fonts. Other finishes reuse the [project material library](../../materials/CREDITS.md).

Poly Haven [CC0 1.0](https://polyhaven.com/license) listings checked and downloaded 22 December 2026. No attribution required. Includes original glTF assemblies, a corrected opaque crate material and JPG diffuse, OpenGL normal and ARM maps. Stock sizes below precede instance scaling.

| Asset | Author | Local use |
|---|---|---|
| [Brick Wall 001](https://polyhaven.com/a/brick_wall_001) | Rob Tuytel, Dimitrios Savva | Facade and reveals, 1.19 m, 14 courses |
| [Painted Worn Brick](https://polyhaven.com/a/painted_worn_brick) | Dimitrios Savva | Interior limewash, 1.47 m |
| [Wood Floor Worn](https://polyhaven.com/a/wood_floor_worn) | Dimitrios Savva | T&G floor, 1.62 m |
| [Cracked Concrete 02](https://polyhaven.com/a/cracked_concrete_02) | Charlotte Baglioni | Pours and drainage, 2.23 m |
| [Leaf Scattered Gravel](https://polyhaven.com/a/leaf_scattered_gravel) | Dimitrios Savva | Runoff bed, 1.80 m |
| [Asphalt 02](https://polyhaven.com/a/asphalt_02) | Rob Tuytel | Drop-off and turn, 3.00 m |
| [Industrial Wall Lamp](https://polyhaven.com/a/industrial_wall_lamp) | Kuutti Siitonen | Porch and loading dock, 0.43 m high |
| [Mounted Fluorescent Lights](https://polyhaven.com/a/mounted_fluorescent_lights) | Ulan Cabanilla | Ceiling and entry lenses, 0.91 m |
| [Plastic Crate 02](https://polyhaven.com/a/plastic_crate_02) | Fabi_G | Produce trolley, 0.51 × 0.41 × 0.25 m |
| [Modular Metal Gutter](https://polyhaven.com/a/modular_metal_gutter) | Maxim Domnin | Canopy collection and outfall, 1.51 m stock |

## Regional Woodlands

Poly Haven [CC0 1.0](https://polyhaven.com/license) listings checked on 22 December 2026. Each model's textures are included under the same terms. The [converter](../../../tools/maps/woodlands/woodlot.py) checks the API digests and derives the distant views from the selected tree meshes. The firs, nettles, shrubs, medium grass, ferns, road asphalt and storefront materials above are reused in this map.

| Source | Artist | Installed use |
|---|---|---|
| [Forest Ground 06](https://polyhaven.com/a/forest_ground_06) | Charlotte Baglioni | Soil and field rows, 2.94 m |
| [Forest Leaves 02](https://polyhaven.com/a/forest_leaves_02) | Rob Tuytel | Forest duff, 3.38 m and rotated 2.04 m |
| [Grass Ground](https://polyhaven.com/a/grass_ground) | Charlotte Baglioni | Meadow and cut-and-cover berm, 4.39 m |
| [Gravel Floor 03](https://polyhaven.com/a/gravel_floor_03) | Charlotte Baglioni | Crushed shoulder stone, 1.99 m |
| [Gravel Road](https://polyhaven.com/a/gravel_road) | Amal Kumar | Unpaved routes, 3 to 3.45 m |
| [Mossy Rock](https://polyhaven.com/a/mossy_rock) | Rob Tuytel | Steep banks, 3.13 m |
| [Gravel Stones](https://polyhaven.com/a/gravel_stones) | Amal Kumar | Channel sediment and wet banks, 1.64 m |
| [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01) | Kless Gyzen | Three UV-preserving rock scans, footbridge, dry ridge and headwaters |
| [Tree Small 02](https://polyhaven.com/a/tree_small_02) | Rico Cilliers | Broadleaf stems, boughs and terminal sprays with three baked bearings |
| [Dry Branches Medium 01](https://polyhaven.com/a/dry_branches_medium_01) | Rico Cilliers | Two deadfall sprays under the canopy |
| [Dead Tree Trunk 02](https://polyhaven.com/a/dead_tree_trunk_02) | Jenelle van Heerden, Rico Cilliers | Fallen timber on forest slopes |
| [Tree Stump 01](https://polyhaven.com/a/tree_stump_01) | Rob Tuytel | Cut stump in clearings |
| [Grass Bermuda 01](https://polyhaven.com/a/grass_bermuda_01) | Rico Cilliers | Three rooted stolon groups at near and far ranges |
| [Painted Wooden Cabinet 02](https://polyhaven.com/a/painted_wooden_cabinet_02) | Kirill Sannikov | Farmhouse kitchen dresser |
| [Modern Arm Chair 01](https://polyhaven.com/a/modern_arm_chair_01) | Vibrant Nordic | Farmhouse sitting room |
| [Painted Wooden Chair 02](https://polyhaven.com/a/painted_wooden_chair_02) | Kirill Sannikov | Farm desk and cottage chair |
| [Bar Chair Round 01](https://polyhaven.com/a/bar_chair_round_01) | Dairon Sanchez | Dining counter stools |
| [Sofa 03](https://polyhaven.com/a/sofa_03) | Fran Calvente | Farmhouse parlor |

The checkout equipment, stock, shop fronts, millwork, lettering, seating, lights, farm machinery and static vehicle bodies in the two new Blender libraries are original project geometry and artwork. See [Main Street](../../../tools/maps/woodlands/main_street.py), [lettering](../../../tools/maps/woodlands/main_street_print.py) and [fleet](../../../tools/maps/woodlands/fleet.py). The lettering generator uses the project's IBM Plex Mono and system Liberation fonts. The map-only water normal is synthesized from periodic wave slopes.

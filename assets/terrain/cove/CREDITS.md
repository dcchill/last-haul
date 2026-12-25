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

## Woodlands corrective benchmark · checkpoint A

The trial covers the two road sections, meadow, lookout, Cove Farm tractor and Cove Diner. The [acquisition catalog](../../../Documentation/AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) records the individual downloads and original builds. These assets are in the game for review. Owner approval and wider deployment remain open.

### Land and vegetation

The following [Poly Haven](https://polyhaven.com/license) and [ambientCG](https://docs.ambientcg.com/license/) assets were acquired and checked on 22 December 2026 under CC0 1.0. Commercial use, changes and redistribution are permitted without attribution. The bundled Woodlands photographs were used for study only.

| Source | Artist | Use in the trial |
|---|---|---|
| [Sparse Grass](https://polyhaven.com/a/sparse_grass) | Amal Kumar | Meadow substrate, 2 m |
| [Forest Leaves 04](https://polyhaven.com/a/forest_leaves_04) | Rob Tuytel | Litter in sheltered ground, 1.5 m |
| [Forest Ground 05](https://polyhaven.com/a/forest_ground_05) | Charlotte Baglioni | Exposed forest soil, 2 m |
| [Gravel Ground 01](https://polyhaven.com/a/gravel_ground_01) | Rob Tuytel | Loose aggregate and verge, 3 m |
| [Stony Dirt Path](https://polyhaven.com/a/stony_dirt_path) | eye-candy.xyz | Compacted fines, tracks and scree, 2.17 m |
| [Worn Asphalt](https://polyhaven.com/a/worn_asphalt) | Amal Kumar | Sealed road, 2 m |
| [Rock Face 03](https://polyhaven.com/a/rock_face_03) | Dario Barresi, Rico Cilliers | Exposed bedrock, 2.7 m. Woodlands has its own 2K maps. |
| [Grass Medium 01](https://polyhaven.com/a/grass_medium_01) | Rob Tuytel, Rico Cilliers | Curved tillers, upright seed heads and distant meadow patches |
| [Dandelion 01](https://polyhaven.com/a/dandelion_01) | Rob Tuytel, Rico Cilliers | Reduced flowering plant in meadow openings |
| [Rock Moss Set 02](https://polyhaven.com/a/rock_moss_set_02) | Kless Gyzen | Rock ledges, talus and small loose fragments |
| [Jolcham Oak Bark 01](https://polyhaven.com/a/jolcham_oak_bark_01) | Charlotte Baglioni | Lichen and fissures on rough hardwood stems |
| [Trident Maple Bark](https://polyhaven.com/a/trident_maple_bark) | Charlotte Baglioni | Plated bark on maple and hemlock forms |
| [Leaf Set 005](https://ambientcg.com/a/LeafSet005) | Lennart Demes | Serrated leaves on hardwoods and coppice shoots |
| [Leaf Set 010](https://ambientcg.com/a/LeafSet010) | Lennart Demes | Lobed leaves on maple shoots |

[Canopy scan preparation](../../../tools/maps/woodlands/canopy_scans.py) checks the leaf archives and bark maps and reuses Fir Tree 01 from the General Store verge for needle sprays. The [tree generator](../../../tools/maps/woodlands/cove_canopy.py) builds five original branching structures, curved cutouts and eight color and normal views per tree in `canopy/`. The [terrain converter](../../../tools/maps/woodlands/cove_recovery.py) checks the Poly Haven digests and builds `woodlot/recovery/understory.glb` and its maps. The coppice uses the canopy's serrated leaf atlas. Runtime bindings use sRGB color, linear OpenGL normals and linear occlusion, roughness and metallic channels.

### Tractor and diner

The [tractor](../../../tools/maps/woodlands/fidelity/farm_tractor.py) in [fleet.glb](fleet.glb) is original scenery. Its fitted wheels, tread, engine, operator controls and worn finishes use the existing [project materials](../../materials/CREDITS.md), including ambientCG Metal046B, Metal032, Rubber004, Rust009 and the shared wear mask. The [diner furniture and service fittings](../../../tools/maps/woodlands/lunch_room.py) and [upholstery, surfaces and printed graphics](../../../tools/maps/woodlands/lunch_finishes.py) are original. The printed sheet uses the project's [IBM Plex Mono](../../ui/type/ibmplexmono/OFL.txt), Liberation Serif and Liberation Sans. The diner supplies rasterized graphics and adds no font files.

### Rebuild

The Blender MCP connection was unavailable. These original models were built using Blender 5.3.1 in background mode. Use an external cache, the Python dependencies listed for the General Store verge, and Pillow and NumPy in Blender. Keep the checked-in Godot import settings for compression, mipmaps and mesh detail.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/maps/woodlands/cove_canopy.py -- /external/cache
python tools/maps/woodlands/cove_recovery.py /external/cache
blender -b --factory-startup --python-exit-code 1 -P tools/maps/woodlands/fleet.py
python tools/maps/woodlands/lunch_finishes.py
blender -b --factory-startup --python-exit-code 1 -P tools/maps/woodlands/lunch_room.py
godot --headless --path . --import
```

## Woodlands regional recovery · Checkpoint B

The [installation ledger](../../../Documentation/Environment/Photoreal/Woodlands/Pass/README.md) traces the checkpoint A scans and original meshes into their Woodlands deployments. No new third-party assets were acquired for this stage. The research photographs remain outside the game. The additional original models use the existing project materials and new authored print and fabric sheets. See [dwellings](../../../Documentation/Environment/Photoreal/Woodlands/Pass/Homes.md), [Main Street](../../../Documentation/Environment/Photoreal/Woodlands/Pass/Shops.md) and [vehicles and workshops](../../../Documentation/Environment/Photoreal/Woodlands/Pass/Fleet.md) for sources and rebuild commands. Build the farm and chapel fittings from the root with Blender 5.3.1 and keep the tracked Godot import settings.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/maps/woodlands/grange.py
godot --headless --path . --import
```

## County and works infrastructure · Woodlands redevelopment

| Source | Creator | License | Converted use |
| --- | --- | --- | --- |
| [Utility Box 02](https://polyhaven.com/a/utility_box_02) | James Ray Cock | CC0 1.0 | Grounded electrical cabinet, 6,268 triangles |
| [Fire Hydrant](https://polyhaven.com/a/fire_hydrant) | Gonçalo Felício | CC0 1.0 | Aged cast-metal variant, 9,999 triangles |

Both 1K glTF archives and their included maps were checked against Poly Haven's published MD5 digests on 2026-12-24. The glTF digests are `e73af61886eedd147d66e7e295543142` and `85c3205fe0cdb2b23390ee1205d035c3`; the binary digests are `bff3e7d9375d8c5ea5723ad007e45258` and `636cd237cd1c9a793e3fc3edbf7f6a15`. The [converter](../../../tools/maps/woodlands/regional_utilities.py) selects the aged hydrant, retains physical material maps, sets the ground origin and reduces the dense model. The combined [utility kit](regional_utilities.glb) uses ordinary static collision at six installations. [The redevelopment review](../../../Documentation/Architecture/Richmond/woodlands/redevelopment/README.md) records their inspected context.

The aerial canopy uses top projections of the existing approved five tree species from the original canopy generator. [The top-projection baker](../../../tools/maps/woodlands/aerial_canopy.py) reuses the established source materials and is required only when their authored canopy changes.

## Photorealism and environmental integration

The individual Poly Haven listings below and their [CC0 1.0 terms](https://polyhaven.com/license) were checked on 24 December 2026. The original JPG diffuse, OpenGL normal and ARM maps are retained with native resolution, GPU-compressed mipmapped imports and metre-scale UV projection. The download script verifies the published MD5 for every map. Exact download URLs, authors, dimensions, resolution and hashes are in [sources.json](fidelity/sources.json).

| Source | Creator | Scale and resolution | In-game use |
| --- | --- | --- | --- |
| [Concrete](https://polyhaven.com/a/concrete) | Rob Tuytel | 4 m, 4K | Cast service foundations, aggregate and form marks |
| [Concrete Wall 008](https://polyhaven.com/a/concrete_wall_008) | Charlotte Baglioni and Dario Barresi | 2.7 m, 4K | Lime render and weathered masonry details |
| [Road Damaged](https://polyhaven.com/a/road_damaged) | Dimitrios Savva | 2.2 m, 4K | Street and surveyed rural asphalt repair |
| [Herringbone Pavement](https://polyhaven.com/a/herringbone_pavement) | Charlotte Baglioni | 2 m, 2K | Clay pedestrian paving |
| [Worn Brick Wall](https://polyhaven.com/a/worn_brick_wall) | Amal Kumar | 2 m, 2K | Weathered painted brick on residential and service studies |

Existing approved Woodlands foliage, paper debris and industrial fittings are reused at the actual drainage and wall interfaces. The [fidelity review](../../../Documentation/Environment/Photoreal/Woodlands/Fidelity/README.md) records the resulting scene comparisons. The owner-supplied real photography was used as authoring reference.

## Main and 18th

The Woodlands Deane trial adapts six models by tevy under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The [source register](../../../tools/maps/woodlands/fidelity/deane/sources.json) records the walk signal, transformer utility pole, family sedan, delivery van, pickup truck and shopping trolley set. See the [conversion notes](../../../tools/maps/woodlands/fidelity/deane/README.md) for changes to geometry, maps, pivots and materials.

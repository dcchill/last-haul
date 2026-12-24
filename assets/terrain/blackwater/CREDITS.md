# Blackwater Everglades

[Ground review](../../../Documentation/Environment/Photoreal/Everglades/Pass/Ground/README.md) · [Building sources](../../../Documentation/Environment/Photoreal/Everglades/Pass/Buildings/README.md)

The [Woodlands source register](../cove/CREDITS.md) covers the shared CC0 scans and local models. Blackwater uses sparse grass, forest ground 05, forest leaves 04, stony dirt path, gravel ground 01 and worn asphalt from the recovery set, the fitted understory meshes, maple and oak bark, needle and serrate leaf atlases, and the fleet. [Damp sand](../../third_party/polyhaven/damp_sand/LICENSE.txt) by eye-candy.xyz is CC0. Source photography remains outside the game.

* [basin.res](basin.res) is a compressed 2048 × 2048 texture made by [tide_field.gd](../../../tools/maps/everglades/tide_field.gd). The channels encode proximity to pavement and tracks, canopy influence and centimetres below datum. These feed material blends only.
* [patches.scn](patches.scn) stores the original four ProtonScatter outputs on the actual raid floor. [tide_grass.gd](../../../tools/maps/everglades/tide_grass.gd) uses the existing grass_tuft_upright mesh, modifier stacks, scales, seeds and 15 m cells. Reproject after changing the terrain, scatter sources, geometry exclusions or water limits.
* [registration.png](registration.png) is a fictional print sheet drawn by [registration.py](../../../tools/maps/everglades/registration.py) with Noto Sans Black. The rendered sheet carries the type. No font is distributed with it.
* The [timber spans](../../../scripts/world/terrain/blackwater_crossing.gd), [wetland trees](../../../scripts/world/terrain/blackwater_trees.gd) and [shore plants](../../../scripts/world/terrain/blackwater_shore.gd) are generated locally from surveyed placements.

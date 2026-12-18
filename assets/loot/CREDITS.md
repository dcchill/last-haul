# Loot art sources

The fabric, spatter, scratches and projected panel masks under `wear/` are original generated textures. The [authoring script](../../tools/loot/weather.py) uses seeded noise, drawn marks and the existing project mesh arrays. The [material review](../../Documentation/Loot/wear/README.md) covers the packed channels and renders.

Original Last Haul mesh, surface and print work for this project. The editable masters are in [tools/loot](../../tools/loot/), with the material in [loot.gdshader](../../shaders/loot.gdshader). The generated meshes, labels, book covers and neutral grain use no downloaded product art. The shared rigs and fitted pieces retain their existing project sources and attribution.

Display lettering uses Chakra Petch Bold by the Chakra Petch Project Authors. Secondary type uses IBM Plex Mono Medium by IBM Corp. Both are unmodified project fonts distributed under SIL Open Font License 1.1. See the [UI credits and licence files](../ui/CREDITS.md).

Visual references came from [Woodlands](../../Documentation/Woodlands/README.md) and the [revised Station 07 desk](../../Documentation/Woodlands/station07/after-desk.jpg). The [production record](../../Documentation/Loot/README.md) covers generation, implementation, evidence and limitations.

## JCC standard issue

Original project geometry, stitching and lettering developed from the supplied JCC concept sheet. The [Federal Shield](../../Documentation/Lore/JCC_Federal_Shield_Flat.png) supplies the colour embroidery and the field stencil. [Gibson & Barnes](https://gibson-barnes.com/products/ops-core-fast-tactical-helmet-sf-super-high-cut-black) and [Atomic Defense](https://www.atomicdefense.com/products/ops-core-fast-sf-high-cut-maritime-helmet-system) provided photographic reference for the FAST SF helmet profile and suspension. The photographs are excluded from the game assets. See the [production notes and captures](../../Documentation/Loot/jcc/README.md).

## Field equipment

The [29 field items](../../Documentation/Loot/field/README.md) use original project meshes built with [field_gear.py](../../tools/loot/field_gear.py) and the existing JCC garment, pack and helmet tools. The field print sheet uses the project fonts above, new drawn motifs and existing faction marks. The rebuilt HAHA uses the project-generated woodland cover from [haha.py](../../tools/loot/haha.py). Its earlier imported mesh and the older detached scav props are outside the current equipment build.

## Historical HAHA thermal helmet

The project owner supplied `Meshy_AI_IVAS_Helmet_Goggle_Combo_20261215_generate.glb` and a separate colour reference on 15 December 2026. The source contains 16,647 triangles and no materials. The account plan, task link and redistribution terms were not supplied. See MSH-011 in the [catalog](../../Documentation/AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) before distribution.

[The adapter](../../tools/loot/haha.py) verifies the original SHA-256, fits the shell, separates the chin harness, adds slotted side plates, lens retainers and curved smoked glass, and generates a 1024 px woodland cover. The shell has 18,500 triangles and the worn harness adds 3,027. Both use the shared loot finish and generated mesh LODs.

Use the [field equipment rebuild](../../Documentation/Loot/field/README.md#rebuild) for the current shell and harness. Running the historical adapter and packing its output replaces both meshes with the archived design.

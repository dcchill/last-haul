# Sources, materials and deployment

The [reference matrix](reference_matrix.csv) uses filenames relative to the supplied `Last_Haul_Environment_Overhaul_Master_Goal/Last_Haul_Environment_Overhaul/references` directory. Its manifest records individual credits, URLs, rights notes and file hashes. Study uses the 20 bundled photographic references, 14 material examples and 45 earlier in-game views. Unbundled links are not counted as images. Photographs, reference textures and HABS reports are study material only. No external photographs or new audio files ship with this change.

## Construction studies

- The [Wilkins Farm survey, page 4](https://tile.loc.gov/storage-services/master/pnp/habshaer/wv/wv0400/wv0465/data/wv0465data.pdf#page=4) distinguishes clapboards from wide boards and narrower cover strips. That informs the change of stock between domestic and service walls. The game uses a 303 mm repeating bay for River Bend battens.
- The [Desert Queen Ranch survey, page 11](https://tile.loc.gov/storage-services/master/pnp/habshaer/ca/ca1800/ca1812/data/ca1812data.pdf#page=11) shows how sheet roofing relates to gabled desert structures. Check the building's local slope before orienting seams.
- [Darden, page 7](https://tile.loc.gov/storage-services/master/pnp/habshaer/va/va2300/va2354/data/va2354data.pdf#page=7) informed the relationship between upper windows and lower lean-to roofs. The Cove service awnings, benches and hardware are original layouts.
- The [approved door](../Woodlands/station07/after-door.jpg), [desk](../Woodlands/station07/after-desk.jpg), [Woodlands](../Woodlands/README.md) and [lower wear comparison](../Loot/wear/near-pair.jpg) set the construction, setting, handling and finish targets for the new work. See the separate [plant room and equipment sources](Interiors/README.md), [desert studies](Badlands/README.md) and [forest studies](Woodlands/README.md).

## Shipped inputs

| Owner | Source and use |
|---|---|
| Regional board shader | [Project material credits](../../assets/materials/CREDITS.md), ambientCG by Lennart Demes under CC0. Existing Planks023A set and wear mask. The stored albedo is a normalized detail signal. The paint and accent uniforms carry the color. Normal maps use the OpenGL convention and ORM stays linear. The board shader reads the source by grain row, uses explicit gradients at course boundaries and applies local variation, end joints and changes in roughness. |
| River Bend recipes | [Palette](../../scripts/world/badlands/building_palette.gd), [wall shader](../../scripts/world/badlands/building_finish.gdshader), [edge geometry](../../scripts/world/badlands/bend_cladding.gd) and [boards](../../scripts/world/regional/boards.gdshader). Existing wood, brick, concrete, tile, soil, painted metal, asphalt and plaster inputs follow the project credits. No global change to Mats, PbrLib, export scale, normal convention or import compression. |
| Terrain and sound | Existing [terrain credits](../../data/terrain/CREDITS.md), [rock and sand sources](../../assets/third_party/CREDITS.md), [Cove credits](../../assets/terrain/cove/CREDITS.md), deployed sound cues and original procedural geometry. See [wash dependencies](Badlands/dependencies.csv) and the [Woodlands integration record](Woodlands/README.md). |
| Construction, furnishings and equipment | Original procedural code and existing project kits, materials and props. See [workplace ownership](Interiors/README.md). No new storefront branding or inventory ID. |

The [deployment receipt](runtime.csv) records baseline Git blobs and SHA-256 of revised files with LF line endings for text. The [map catalog](../../tools/architecture/catalog.json) maps each program to its owners. The two regional board files are used by Badlands and Woodlands. Their caches belong to the local palettes. The Woodlands heightfield calls the riffle builder at three existing reaches. Its scene is the only map referencing that terrain script. The three excluded maps use none of these new bindings.

## Review dimensions

| Assembly | Working dimensions and limits |
|---|---|
| Bend horizontal boards | 177 mm exposure, 22 mm toe to 6 mm head with a 2 mm edge cut. Wall opening boundaries clip each section. The near mesh uses the existing 58 m range and 8 m margin with the material continuing past it. |
| Bend upright stock and ribs | Timber strips on 303 mm bays, pressed metal at 194 mm pitch. Handles full and clipped end sections. Roof seams use 472 mm pitch and turn with the dominant ridge direction. |
| Cove and floorboards | 184 mm siding exposure and 149 mm floor course. Cove uses the existing construction meshes. The Meadow Cabin weather target keeps its existing materials. |
| Service side | Braced awnings project 1.10 or 1.61 m. The apron is 1.83 m wide, with a 2.32 m run graded from the sill. The two lane strokes span 3.04 m. These are pedestrian connections. Existing shop entry logic remains at the front. |
| Household water | The seven formed ribs and crown share a turned vessel. The new inlet, valve and sight tube use the existing roof leader and pad alignment. It remains a visual utility with no invented drink or search prompt. |

Visible material improvement still needs review under different distances, weather, monitor exposure and hardware. The sheet and lap profiles are easiest to evaluate under raking light. Some ground-floor plaster and small enamel panels show little practical difference at the current cameras.

# Cove dwellings and homesteads

The 12 × 11 m Farmhouse keeps the working kitchen, rear laundry, yard access, 3 m stair rise and sleeping gallery. The smaller 7–10 m houses keep the direct path from the porch between the hearth and sleeping or work bay. The [Tipton Place kitchen and galleries](https://www.nps.gov/places/tipton-place.htm), [Carter Shields Cabin](https://www.nps.gov/places/carter-shields-cabin.htm) and supplied photographs `manufactured_home_interior.jpg` and `gravel_cabin_road.jpg` informed the kitchen return, shaded stoops, layered window textiles, reading corner and path through the canopy. These are study references. The [previous lot survey](../../../../Architecture/phase2/woodlands/README.md) records site dimensions, access and earlier installations.

## Migration and placement

| Previous gap | Built source and matched review |
|---|---|
| Blank farmhouse lining and repetitive kitchen furniture | [Residential assembly](../../../../../scripts/world/terrain/cove_residence.gd) fits block-printed paper, wainscot and crown to the actual cased openings. A lamp, local prints, open book, work apron, crockery, pots and towels distinguish daily use. Replaced the bulletin board obscured by shelving and moved the study bookcase away from the sash. Review `farmhouse_inside`, `farmhouse_sofa`, `farmhouse_kitchen`, `farmhouse_reverse`, `farmhouse_study` and `farmhouse_washroom`. |
| Repeated square dining set and bare bedding | [Building adapter](../../../../../scripts/world/terrain/cove_building.gd) preserves fixture IDs, dormant search pivots and solids. The residential `valley_props.glb` dining and coffee tables give way to `homestead.glb` meshes `dining`, `breakfast` and `reading`. Four bent backs flank turned table legs. Woven checks follow the hanging cloth. Throws fold over the existing bed frames. Confirm the 764 mm dining surface and 440 mm reading table in the Farmhouse first. |
| One-room cabins lacked distinct use | For `meadow_cabin`, `ridge_cabin`, `hollow_cabin`, `potter_house` and `orchard_cottage` inspect `_table`, `_inside`, `_detail` and `_reverse`. Meadow pairs breakfast and the tackle bench. Ridge has dry gear and a radio, Hollow an open book and fishing gear, Potter display crocks, Orchard a potting table. Moved the porch light off the Meadow shutter to the structural post. Kept the original Meadow PEDS shell slots separate from fittings and near trim. |
| Bare gables and repeated porch profiles | [Frontage](../../../../../scripts/world/terrain/cove_frontage.gd) carries the cabin rake cuts into the other houses, with louvred shutters, flashed chimney pots, bracketed porches, suspended planting, screens and rain collection where applicable. Check `farmhouse_drive`, `farmhouse_approach`, `farmhouse_jamb`, `farmhouse_side`, `farmhouse_roof` and `farmhouse_rear`. Repeat the five exterior suffixes on the open cabins, `creek_cabin`, `orchard_house`, `tenant_house`, `mill_house`, `boarding_house`, `parsonage`, `riverside_house`, `tenant_cottage` and `hill_cottage`. |
| Sealed dependencies and isolated upright posts | Keep the closed access at `hunting_shack`, `forestry_shack`, `henhouse`, `pump_house`, `smokehouse` and `joinery`. Check the smaller boarded leaves, hood and gable in `_approach` and `_jamb`. Compare the remaining sloped wall, brace and scattered courses at `old_homestead_rear`, `burned_homestead_pitch` and both `_side` views. |

## Rebuild and retest

Original artwork uses the existing fabric, drywall, wood and metal maps through [Cove fittings](../../../../../scripts/world/terrain/cove_fittings.gd). The Poly Haven dining table was 2.26 m long against a 1.60 m support. Blender MCP was offline, so the fitted assembly used the project CLI pipeline with Blender 5.3.1. Run from the repository root with Python, Pillow, NumPy and Godot 4.7.2.

```sh
python tools/maps/woodlands/homestead_textiles.py
blender --background --factory-startup --python-exit-code 1 --python tools/maps/woodlands/homestead.py
godot --headless --path . --import
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy res://tools/environment/regional.tscn -- /tmp/house_views woodlands range preview select farmhouse_inside farmhouse_drive meadow_cabin_table
```

The [imported kit](../../../../../assets/terrain/cove/homestead.glb) includes [five mipmapped print sheets](../../../../../assets/terrain/cove/homestead/). Rebuilding reproduced the sheets, geometry, indices, materials, UVs and normals. Tangents differed by at most 0.000101. A temporary Godot probe checked 24 components, 96 material surfaces and 180 generated surface LODs. Seed 1 passed all 119 farmhouse route samples plus 246 floor and capsule checks through the six open entries. PEDS Low and High installed and rolled back on Meadow. Dormant supports remained at seven for the farmhouse and one per smaller dwelling. Four insertions, zero containers, loose items or exits.

At 1920 × 1080 Ultra, 80° FOV, Forward+ on RTX 4090, clear full-scene draw calls rose from 2,721 to 3,837 at `farmhouse_inside` and 1,923 to 2,295 at `meadow_cabin_table`. Concurrent vegetation and farm updates prevent attributing the change to the house kit alone. Overhead foliage obscures several Ridge, Hunting and Forestry roof views. Verify those roof pitches from unobstructed secondary positions before sign-off. The probes cover central routes, leaving free movement around individual furnishings and low-end frame times open.

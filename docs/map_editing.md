# Editing the Outbreak Perimeter map

The map is a set of Godot scenes. Edit them, save, and the next raid uses them. Navigation is rebaked on load.

## Where things are

Open `scenes/maps/outbreak_perimeter/outbreak_perimeter.tscn` to see everything together. Edit in the scene that owns the piece:

| Scene | Holds |
|---|---|
| `districts/campus.tscn`, `neighborhood.tscn`, `office_park.tscn`, `city.tscn` | Building placement, paving, outdoor props, spawns, map labels |
| `districts/streets.tscn` | Roads, vehicles, street furniture, checkpoints |
| `districts/wilderness.tscn` | Ground, boundary walls, woods, grass, insertions, extracts |
| `buildings/*.tscn` | One building each: shell, doors, rooms, furniture, loot, lights, decals |
| `meshes/*.res` | Baked shell and paving meshes |

To reach a building from the main scene, click the film-strip icon beside its node.

## Common edits

- **Move, duplicate or delete a building:** in its district scene, under `Buildings`. Rooms, loot, spawns, landmarks and its map outline follow. To give a copy its own interior, right-click it and choose *Make Local*, or save its scene under a new name.
- **Add a piece:** duplicate a similar node (Ctrl+D) and change its fields, or add a node of one of the types below.
- **Rearrange a room:** move the `MapFurniture` and `MapContainer` nodes under its `MapRoom`.
- **Grass:** `Scatter` nodes in the wilderness hold one patch each. Move or delete a patch, or edit its `points`.

## Node types (`scripts/world/map/`)

| Node | What it is |
|---|---|
| `MapProp`, `MapScatter` | Decorative prop, or a patch of many |
| `MapFurniture` | Unsearchable furniture, inside a building |
| `MapContainer`, `MapCatalogContainer`, `MapLoose` | Loot: searchable furniture, catalog props, loose items |
| `MapRecord` | Readable note, board or terminal |
| `MapDoor`, `MapSign`, `MapFence`, `MapMark` | Doors, signs, chainlink, ground stains |
| `MapBuilding`, `MapRoom` | A building; a room's mood and air space |
| `MapSpawn` | Infected spawn, with a patrol relative to the node |
| `MapInsertion`, `MapExtraction` | Player start; extract beacon and its zone |
| `MapPoi`, `MapRegion`, `MapLandmark` | Raid map text, raid map areas and roads, named test positions |
| `MapSwitchgear`, `MapMachineSite` | Campus power; thermal machines |

Lights, decals, collision shapes and navigation links are ordinary Godot nodes. Lights in the `power_lamps` group stay off until campus power is restored. A yellow warning triangle marks a wrong kind, loot table or id.

## Limits

- Walls, floors, stairs, roofs and roads are fixed meshes. To change one, replace the mesh and its collision boxes.
- Two faces in different materials must not share a plane, or they flicker. Keep them at least 2 mm apart. `tools/maps/repair_meshes.gd` finds and separates them.
- Baked meshes and ground marks use still materials (`Mats.still`), because PSX vertex wobble cracks walls. Props keep the wobble.
- A door node can be moved, but the hole in the wall stays.
- Light fixtures are two nodes: the glowing fixture is a `MapFurniture` and its light is an `OmniLight3D`. Move both.
- Roads drawn on the raid map are `MapRegion` nodes and do not follow the road mesh.
- New insertions also need an entry in `ZonePerimeter.INSERTIONS`.
- Map pieces are removed once a raid has built from them. Do not keep references to them in gameplay code.
- AI tests use the open landmark `ai_field` and the door at `ai_door`; keep both usable.

Run `tests/test_runner.tscn` with `LH_SUITES=map_scene,layouts,raid` after large edits. It checks ids, kinds, room contents and that every place can be walked to.

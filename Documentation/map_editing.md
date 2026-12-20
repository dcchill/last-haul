# Editing the Outbreak Perimeter map

Apply the mandatory [architecture and environmental loot standard](ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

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
| `MapFitting` | One movable prop in a building: its mesh, collision and anything resting on it are children. Meshes are merged at raid start |
| `MapSearch` | Makes something already drawn searchable: an interaction box and a loot table, no model |
| `MapContamination` | A box of contaminated air that raises HELIX infection while you stand in it |
| `MapRecord` | Readable note, board or terminal |
| `MapDoor`, `MapSign`, `MapFence`, `MapMark` | Doors, signs, chainlink, ground stains |
| `MapWater` | Swimmable water: the node is the surface, `depth` reaches down; rotate around Y only |
| `MapPath` | A curved road or trail drawn on the raid map |
| `MapRiverTerrain`, `RiverChannel` | Ground with riverbeds sunk into it, filled with water (see Rivers) |
| `MapBuilding`, `MapRoom` | A building; a room's mood and air space |
| `MapSpawn` | Infected spawn, with a patrol relative to the node |
| `MapInsertion`, `MapExtraction` | Player start; extract beacon and its zone |
| `MapPoi`, `MapRegion`, `MapLandmark` | Raid map text, raid map areas and roads, named test positions |
| `MapSwitchgear`, `MapMachineSite` | Campus power; thermal machines |

Lights, decals, collision shapes and navigation links are ordinary Godot nodes. Lights in the `power_lamps` group stay off until campus power is restored. A yellow warning triangle marks a wrong kind, loot table or id.

## Rivers

1. Add a `MapRiverTerrain` and set `size` to the ground it covers. It is flat ground at y = 0, so delete any other ground mesh or collider inside it. Don't rotate it.
2. Add `RiverChannel` children and draw each with the Path3D tools. `width` is bank top to bank top, `depth` is bed below ground, `bank` is the horizontal run of the slope. Only the curve's x and z are used.
3. For the sea or a lake, tick `filled` and draw its outline. Run the outline a little past the terrain edge so no bank forms there.
4. Overlap channels to join them. The deeper cut wins, so a loop of channels leaves an island.

- Swimming needs 1.35 m of water at the feet. With the default `water_level` of -0.3, use a `depth` of at least 2.0 for deep water, or about 1.0 for a ford (the infected still avoid it).
- Keep `bank` above `depth` x 1.2, or nothing can walk out. The node warns about this.
- A bridge is ordinary collision with its deck top at y = 0, reaching both bank tops. The infected path over it.
- Props, scatter and spawns don't follow the banks. Keep them on the flat; `height_at()` gives the ground height for tools that need it.
- Keep buildings with floors below `water_level` outside the terrain's rectangle, or they flood.
- Ground in the terrain is not drawn on the raid map. Add `MapRegion` areas for the water.

The infected never enter deep water. A hunter whose prey is in water, or across it with no dry way round, runs away.

## Maps

`Raid.make_zone(id)` builds `perimeter` (`ZonePerimeter`), `everglades` (`ZoneEverglades`) or `terminal` (`ZoneTerminal`); the hub picks one. Both extend `ZoneOutdoor`, which owns the sky, fog, sun and district grading. The Everglades scenes were generated by `tools/maps/everglades`; see `docs/development/River Map/brief.md` before running it again, as it overwrites them. Add `--zone everglades` to map QA, and set `LH_ZONE=everglades` for the screenshot harness. The Shipping Terminal's scenes are generated by `tools/maps/terminal` (all positions in its `layout.gd`, floor plans in `specs.gd`, outdoor dressing in `dressing.gd`); see `docs/development/Terminal Map/MAP_PLAN_PROGRESS.md` before running it, as it overwrites `scenes/maps/shipping_terminal/`.

## Limits

- Walls, floors, stairs, roofs and roads are fixed meshes. To change one, replace the mesh and its collision boxes.
- Two faces in different materials must not share a plane, or they flicker. Keep them at least 2 mm apart. `tools/maps/repair_meshes.gd` finds and separates them.
- Keep structural geometry and marks stable. Preserve `Mats.still` for older batches. New surfaces follow the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) with physically grounded shading and stable geometry.
- `MapWater` has no collision and does not carve the ground. Water deeper than 1.35 m needs a bed that far below the surface, so lower the ground there. Water more than 0.35 m over the ground is cut from the navmesh.
- A door node can be moved, but the hole in the wall stays.
- Light fixtures are two nodes: the glowing fixture is a `MapFurniture` and its light is an `OmniLight3D`. Move both.
- Roads drawn on the raid map are `MapRegion` nodes and do not follow the road mesh.
- New insertions also need an entry in `ZonePerimeter.INSERTIONS`.
- Map pieces are removed once a raid has built from them. Do not keep references to them in gameplay code.
- AI tests use the open landmark `ai_field` and the door at `ai_door`; keep both usable.

Run `tests/test_runner.tscn` with `LH_SUITES=map_scene,layouts,raid` after large edits. It checks ids, kinds, room contents and that every place can be walked to.

## Distance fades

Props, plants and trees must not pop. Each one comes and goes by its own distance from the
player, whatever batch or tile it is drawn in.

- `DistanceFade` (`scripts/art/distance_fade.gd`) makes fading copies of meshes and
  materials. Props dissolve over the last 15% of their range; ground plants grow out of the
  ground. Shared `Props` and `Mats` originals stay as they are.
- `PropBatch` does this for every batched prop and tree, so pieces placed in map scenes need
  nothing. A tree's distant mesh is complete before its full mesh starts to go.
- A batch made anywhere else needs `DistanceFade.mesh()` for the mesh and
  `DistanceFade.reach()` on the node. Setting `visibility_range_end` alone drops the whole
  batch at once, measured from its middle.
- A single object or a merged building uses the engine's fade: `DistanceFade.settle()`.
- A new shader for batched props includes `shaders/distance_fade.gdshaderinc` inside
  `#ifdef LH_DISTANCE_FADE`, as `shaders/surface.gdshader` does. Shaders without it are
  drawn as they are and cut off at the node's range.
- `DemTerrain` scatters its vegetation tiles on worker threads and builds them before
  anything in them can show. Code called from `_plan_grass` or `_plan_trees` must only read.

`tools/realism/fade_review.tscn` walks a camera through a real raid and reports how far the
picture jumps between steps. Compare its worst steps before and after a change.

# Godot implementation

Checked 2026-12-01. Read the code you're about to rely on; it wins over this page.

## Project configuration

Godot 4.7.2, Forward+ and Jolt. Consult [current performance guidance](../../../../Documentation/ArtDirection/PERFORMANCE_STANDARDS.md). Use the active quality settings, verify actual render scale and compare gameplay views. The older MapRiverTerrain examples below differ from Woodlands, which uses DemTerrain and localized materials.

## How a map is built

`Raid.make_zone(id)` instantiates the map scene (`perimeter` or `everglades`). The zone calls `emit()` on every `MapPiece`, removes the pieces, flushes the prop batches, then bakes navigation at runtime from static colliders. Ordinary nodes (meshes, bodies, decals, lights) stay as authored. So:

- Don't add a `NavigationRegion3D` or bake navigation in a map scene. `NavigationLink3D` nodes are authored where needed.
- Don't keep references to map pieces in gameplay code.
- Editor previews are not the game. Judge the raid.

| Path | Holds |
|---|---|
| `scenes/maps/<map>/<map>.tscn` | Root with the zone script, district instances, buildings |
| `.../districts/`, `.../buildings/`, `.../meshes/` | Split scenes and baked meshes |
| `scripts/world/zone*.gd` | Bounds, nav height, environment, districts, insertions |
| `scripts/world/map/` | Map piece types (`docs/map_editing.md`) |
| `scripts/art/` | `Mats`, `MeshKit`, `Props`, `TreeModels`, prop catalogs |
| `tools/maps/` | Relief, draping, mesh audit and repair, Everglades generator |

Hand-edit `.tscn` files carefully or, for bulk changes, load, modify and save through a Godot tool script (see `tools/maps/drape.gd` for the instantiate, own, pack pattern). Ask the user to close the scene in the editor before a tool or text edit writes it, or the editor may overwrite the change.

## Feature guide

| Feature | In this project | Guidance |
|---|---|---|
| Terrain | `MapRiverTerrain` + `RiverChannel` | `terrain_geography.md` |
| `MeshInstance3D` | Baked shells, paving, ground patches, via `map_mesh.gd` | Surface name = `Mats` key; save without materials; never embed or override materials |
| `MultiMeshInstance3D` | Made by `PropBatch` per kind and cell | Use `MapScatter` or `MapProp`; hand-made MultiMeshes bypass collision, ranges and materials |
| `GridMap` | Not used | Don't introduce it for terrain or vegetation; consider it only for a truly modular grid, and ask first |
| `NavigationRegion3D` | Created at raid start | Above |
| Terrain materials | Triplanar `shaders/surface.gdshader`; grime computed per pixel | Reuse keys such as `grass`, `grass_dry`, `dirt`, `gravel`, `sand`, `asphalt`, `water`. `mud` is a footstep surface drawn with `dirt` |
| Shader terrain blending | None | Use the transition techniques in `terrain_geography.md`. A new blend shader is shared rendering work: propose it first |
| Decals | `Decal` nodes and `MapMark` | Follow `last-haul-maps` settings; about 2,600 per map; `check_look.py` checks them |
| LOD | Tree LOD meshes at about 90 m (cells of 80 m). Imported meshes may get Godot's automatic LOD; code-built ones have none | Build distant things simple instead of relying on LOD |
| Visibility ranges | `PropBatch.vis_range` by mesh size; see `background_world.md` | A custom baked mesh has none unless set. Set ranges only on small local chunks, never on silhouettes that must persist, and check popping |
| Occlusion culling | `OccluderInstance3D` on buildings | Large solid landforms or walls that really hide scenery may justify a simple occluder, set slightly inside the visible shape. Foliage is not an occluder |
| `WorldEnvironment`, sun, sky | `ZoneOutdoor` | None in map scenes |
| Fog and grade | `ZoneOutdoor`, `ZoneGrade.MOODS`; districts in `ZoneGrade.PERIMETER_DISTRICTS` or the zone's `DISTRICTS` | Adding or moving a map's district rect is map work. Changing a mood, density or sky is global or shared: ask first. Don't use fog to hide unfinished edges |
| Volumetric fog | Thin haze, 40 m, player-toggleable | Don't rely on it for outdoor depth; no `FogVolume` without a measured reason |
| GI | SDFGI on the Ultra preset | Backdrop geometry: `gi_mode` disabled |
| Shadows | Sun shadows reach at most 200 m (140 m on High) | Turn shadow casting off for backdrop and tiny plants |
| Raid map | `MapPath`, `MapRegion`, `MapPoi`; zone draws rivers (`_map_rivers` in the Everglades) | Terrain and meshes don't appear by themselves; keep the map screen true to the world |

## Proton Scatter

`addons/proton_scatter` (4.0) is enabled in `project.godot`, but a search of maps, scripts and tools found no use. Search again first; if the project has since adopted it, follow that established use.

A `ProtonScatter` node is not a `MapPiece`. From reading the pipeline and addon (not tested in this project), a live node would:

- bypass `PropBatch`, so it gets no per-size visibility ranges, tree LOD, tree family selection or prop collision metadata
- rebuild when the raid loads (`force_rebuild_on_load` defaults on), outside the order the zone builds and bakes navigation
- be invisible to `drape`, the relief check and map QA, which understand map pieces
- need ground colliders for projection that `MapRiverTerrain` only creates in its preview and at raid build

So the default is `MapScatter`. If the user wants Proton Scatter for its modifiers (Poisson, along-path, relax, clustering), the lowest-risk route is to use it as an **authoring aid** and bake its resulting transforms into `MapScatter` arrays with a tool script, leaving no live node in the shipped map. Prove that on one small patch first (determinism, positions, height on relief, collision, cost) before wider use. Using it live in game is an architecture change that needs the user's approval and those same checks. Don't rewrite existing vegetation just to move it to a different system, and don't disable or remove the addon as part of environment work.

`addons/zylann.voxel` is also unused. New plugins or dependencies need a stated gap the current systems can't fill, an evaluation of cost and compatibility, and approval.

## Performance rules

- Batch: shared kinds, few variants per area, merged baked meshes split by area.
- No scene instance per plant or rock; no script or `_process` on scenery.
- Collision only where play needs it, as simple boxes; none on background or soft plants. Don't scale physics bodies.
- Few new materials; transparent and double-sided surfaces sparingly.
- No new real-time effects, shadowed lights or particle systems for scenery without a measured reason.
- Measure draw calls and primitives before and after; also note navmesh bake and load time from the QA log, since more colliders slow them.

## Compatibility and non-destructive work

- Bump `Zone.GEOMETRY_VERSION` when navigable geometry changes (terrain, colliders, solid props that alter paths).
- Keep ids, landmarks, spawns, extracts, insertions and loot intact; `tests/test_map_scene.gd` and others check them.
- Heights: the game assumes ground at y = 0 in many places. Search before assuming something works on relief.
- Keep faces of different materials at least 2 mm apart.
- Generators and tools: report mode first, write only what they own, never rerun the Everglades build over hand edits without asking.
- Don't edit the QA tool, checker or tests to make a change pass. A new map may need `relief.gd`, `relief_check.gd`, `drape.gd`, `mesh_audit.gd` or tests extended; say so.

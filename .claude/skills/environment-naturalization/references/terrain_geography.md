# Terrain and geography

## Contents

1. The terrain system and its limits
2. Relief recipes
3. Flat-ground rules and tools
4. Water
5. Roads and paths
6. Siting points of interest
7. Transitions

## 1. The terrain system and its limits

`MapRiverTerrain` (`scripts/world/map/map_river_terrain.gd`) is a grid at y = 0. Each direct `RiverChannel` child (a `Path3D`; only curve x and z count) shapes it. It builds its own mesh, collision and water, in tiles of about 120 m. Read the script before relying on this table, as relief support is recent.

| `RiverChannel` field | Effect |
|---|---|
| `width` | Bank top to bank top, for open (unfilled) features |
| `depth` | Depth below ground, or height above it when `raised` |
| `bank` | Horizontal run of the slope |
| `filled` | The curve is an outline: basin, lake, sea or plateau |
| `raised` | Builds up: ridge, berm, or mound when `filled` |
| `dry` | A cut that never holds water |
| `smooth` | Rounded foot and lip, steeper in the middle |

| Terrain field | Effect |
|---|---|
| `size`, `cell` | Extent and grid spacing (0.5-4 m) |
| `water_level` | One level for the whole terrain, always below zero |
| `ground_material`, `shore_material`, `bed_material`, `bed_below` | Raised ground and ground above -0.01 m use ground; lower triangles use shore, then bed |

**Limits that shape the design:**

- Where cuts overlap, the deepest wins. Where rises overlap, the highest wins; heights don't add. A cut beats a rise.
- Height is constant along a feature. For a changing bed or crest, use several features with different `depth` or `width`.
- No noise, sculpting, overhangs, caves or raised water. Shading is per triangle, so relief looks faceted; a coarse `cell` makes it more so and rounds off narrow features. A feature narrower than a few cells won't read.
- Walkable means about 40 degrees or less (`MAX_SLOPE`; the navmesh allows 42). Linear banks need `bank` >= 1.2 x `depth`; `smooth` banks need >= 1.8 x. An open feature reaches full depth only if `width` >= 2 x its run.
- Don't rotate the terrain, and leave no other ground mesh or collider inside `size`.

If the geography needs more than this (a large hill with a summit, a cliff coast), say so and offer options: a baked `MeshKit` landform with its own collision, a change to the terrain script, or a new dependency. The last two need the user's approval. Outside the playable area, a visual-only backdrop mesh is usually enough (`background_world.md`).

## 2. Relief recipes

Real landforms are asymmetric and uneven. Combine overlapping features with different sizes rather than drawing one clean shape. Starting points, to be judged in renders:

| Landform | Settings | Notes |
|---|---|---|
| Rolling ground | Several large `raised filled smooth` outlines, `depth` 0.4-1.5, `bank` 8-25 | Different heights, partly overlapping |
| Ridge or spoil bank | `raised smooth` open curve, `depth` 0.8-2.5, `width` >= 2 x `bank` | Break it where water or a road passes |
| Road or rail embankment | `raised` open curve with a flat top wider than the road | The road mesh and its collision must sit on the crest; the flat-ground rules forbid relief under existing paving |
| Drainage ditch | `dry smooth` open curve, `width` 3-6, `depth` 0.5-1.2 | Follows roads and field edges, ends at lower ground or water |
| Dry hollow | `dry filled smooth`, `depth` 0.3-1.0, wide `bank` | Taller vegetation in the bottom |
| Levee beside water | Raised curve set back from the bank | Overlapping cuts erase the rise |

Relief matters for play: it hides crawling threats and breaks sightlines. Check fights on slopes.

## 3. Flat-ground rules and tools

Rises and dry cuts must stay about 1.8 m clear of buildings, paving, fences, doors, large props, extracts, insertions, ground marks and certain test landmarks (`tools/maps/relief.gd` holds the exact list; `tests/test_map_scene.gd` enforces it). The check does not cover wet cuts: confirm by eye that rivers don't undercut structures or flood floors below `water_level`.

Props, scatter, spawns and patrols don't follow new terrain by themselves. After changing relief, with the map closed in the editor:

```
<godot> --headless --path . res://tools/maps/relief_check.tscn -- --zone perimeter --png <file outside repo>
<godot> --headless --path . res://tools/maps/drape.tscn --                  # report only
<godot> --headless --path . res://tools/maps/drape.tscn -- --write          # applies
```

For the Everglades use `--zone everglades` with `relief_check`, but the bare word `everglades` with `drape`. `drape --write` rewrites district scenes (and, for the Perimeter, the draped ground-patch mesh), so say so before running it and review the diff. It records offsets in node metadata so it can be rerun. Keep that metadata. It does not move pieces inside buildings.

`relief_check` bounds and the draped patch paths are hard-coded; a new map needs them extended.

## 4. Water

- **Rivers** curve at more than one scale and change width. Narrow reaches run deeper and faster; wide ones are shallow with silt. Outer bends get steeper banks, inner bends gentle ones. Because banks share one `bank` value per feature, split a river into overlapping runs to get this.
- **Continuity:** water comes from somewhere and goes somewhere. A river enters and leaves through the background or joins a lake or the sea. A channel that ends in a blunt cap inside the map needs a cause (culvert, sluice, silted dead end).
- **Shorelines** are irregular: inlets, points, shoals, roots, wrack lines. Draw filled outlines with unequal segment lengths. Run sea outlines past the terrain edge.
- **Confluences, islands and estuaries** come from overlapping channels.
- **Wetlands:** shallow wet cuts. Water depth is `depth` minus the magnitude of `water_level`. At the Everglades' -0.3, `depth` 0.35-0.6 gives 5-30 cm: visibly flooded and still walkable by infected (limit 0.35 m). Vary it with overlapping patches and leave dry hummocks between them.
- **Ponds and drainage:** small filled basins sit in low ground; ditches connect them to larger water.
- **Depth is gameplay:** swimming needs about 1.35 m of water at the feet; infected avoid water deeper than 0.35 m, and deep water is carved from the navmesh. Every deepening, new channel or flooded road changes routes and AI reach. Provide crossings (bridge deck top at y = 0, or a marked ford) and run the nav check and the `water` suite.
- **Flooded roads:** cut shallow water across a road only after handling its mesh and collision, or the road floats over the cut. Read the water depth against the 0.35 m limit.
- `MapWater` is a plain swimmable rectangle with no collision and no carving. Prefer terrain-owned water.
- Maps without a terrain still need ground, banks and collision before water means anything.

## 5. Roads and paths

- Every route **starts and ends somewhere**: another route, a POI, a resource, or off the map. A dead end shows why it ends.
- Routes follow terrain: along high ground and contours, across water at narrow points, around obstacles. Engineered highways may run straight, with causes for any bend. Dirt tracks curve gently and unevenly; avoid regular zigzags.
- Show a hierarchy: highway, local road, dirt track, footpath. Width, surface and upkeep step down. Secondary paths branch where someone needed a shortcut: dock to shed, house to house, road to water.
- Aftermath states, each with a cause and, where it blocks travel, a detour: abandoned, cracked or washed out, blocked, overgrown, partly submerged.
- Road edges are never clean: shoulders, ditches, gravel spill, grass invading from the side.

**Building them.** Existing road surfaces are baked meshes with collision, so reshaping one means replacing both (follow `last-haul-maps`; reuse the generator where the map has one, minding its overwrite behaviour: the Everglades builder has a road-ribbon helper in `tools/maps/everglades/world.gd`). `MapPath` and `MapRegion` draw routes on the **raid map only**; they build nothing in the world, and they don't follow a changed mesh, so update both. A footpath can be suggested with ground patches, `MapMark`, bent or cleared vegetation and a gap in a fence. Keep new surfaces at least 2 mm from others to avoid z-fighting.

## 6. Siting points of interest

Before placing or keeping a location, answer:

| Test | Question |
|---|---|
| Ground | Is it dry and level enough? What did builders do where it wasn't (fill, stilts, retaining wall)? |
| Access | How did people and vehicles arrive? Is that route still readable? |
| Infrastructure | Where do power, water and waste go? |
| Context | Why here: water frontage, junction, view, isolation? |
| Orientation | Do fronts, doors, docks and yards face the road or water they used? |
| Neighbours | What belongs around it: parking, sheds, tanks, fences, paths? |
| Story | What happened here and how does it connect to the next place? |
| Gameplay | Why visit, from which directions, with what exposure? |

Group buildings around a shared yard, street or shoreline. Vary footprint, setback, rotation and spacing by cause, not at random. Between POIs, leave connective traces (poles, fence lines, tracks, debris trails) so the space between belongs to the same world. Moving an existing location changes gameplay and the raid map, so propose it first; usually it is better to build the ground, access and surroundings around where it already stands.

## 7. Transitions

No two ground types should meet in a ruler line without a built cause. Without splat blending, soften boundaries with: a middle band (grass, dry grass, dirt, sand, water) following an irregular outline; ground patches overlapping the seam; vegetation straddling it; decals and `MapMark` within their budgets; and a physical edge (bank, ditch, curb, root line). Terrain material changes follow triangle boundaries, so a gently sloping shore gives a smoother band than a steep one. A blending shader would be a change to shared rendering; propose it only if these fail in renders.

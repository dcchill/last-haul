# Background world construction

The playable area must never read as a slab with nothing around it. This is first-class design work with a very small rendering budget.

## Contents

1. What the player can see
2. Distance bands
3. Design by direction
4. The edge transition
5. Vocabulary and asset availability
6. How to build it
7. Performance budget
8. Review

## 1. What the player can see

Design to the fog, not to a map viewed from above. Outdoor fog is exponential. Share of an object's own appearance left at a distance, from the densities in `zone_outdoor.gd` (before district multipliers in `zone_grade.gd`, 0.85-1.15 for outdoor moods):

| Distance | Clear day (0.008) | Dusk, clear (0.0096) | Fog weather (0.028) |
|---|---|---|---|
| 50 m | 67% | 62% | 25% |
| 100 m | 45% | 38% | 6% |
| 150 m | 30% | 24% | 1% |
| 200 m | 20% | 15% | 0% |
| 300 m | 9% | 6% | 0% |

Rain and snow also raise density. Recompute with `exp(-density * distance)` if these values change.

- A dark shape against the pale horizon stays noticeable at lower percentages than a pale or small one. As a working assumption, large silhouettes stop mattering around 250-300 m in clear weather. Confirm with renders.
- The player camera's far plane is 600 m. Frozen screenshot views (`F`) use 900 m, so they can show things players can't see.
- The sky shader fogs its own horizon to match the district fog, so fogged geometry meets the sky without a seam. Keep it that way: don't add a skybox picture, a second `WorldEnvironment` or per-map fog.
- Fog does not hide a nearby edge. At 50 m most of the ground's contrast survives, so a terrain that ends there ends visibly.

Measure all distances from **where the player can stand**, including raised viewpoints (upper floors, roofs, towers), not from the map centre. The middle of a large map may never see its rim; edge insertions and roofs see it first.

## 2. Distance bands

Distances beyond the nearest reachable viewpoint:

| Band | Distance | Content | Fidelity |
|---|---|---|---|
| A: continuation | 0-40 m past the boundary | The same ground, plants, fences and road carrying on | Real props and terrain, no collision |
| B: midfield | 40-120 m | Tree masses with gaps, a few whole structures, water and roads running on, landform | Trees with their LOD, simple shells |
| C: silhouette | 120-300 m | Ridge or canopy lines, roofline clusters, towers, tanks, poles | Flat-sided massing, 1-3 materials, no small parts |
| Beyond | over 300 m | Sky | Build nothing, unless renders from a viewpoint show a need |

**Close the ground first.** No view may show where the ground stops. Either carry ground far enough that fog and cover hide its end, or hide the line behind a landform, vegetation mass or structure. Both current maps give the terrain about 50 m past the play bounds (check `size` against the zone's `BOUNDS`). On 2026-12-01, a ground-level render looking west from near the Perimeter's west edge showed flat grass running to a ruler-straight horizon between spaced trees. Inspect every side.

## 3. Design by direction

Work out what lies beyond each side from the geography statement. Fill a table like this in the plan:

| Direction | What is out there | What the player sees | Why they can't go |
|---|---|---|---|
| North | ... | ... | ... |

Rules:

- **Different sides differ** in landform, density, height and content.
- **Continue what crosses the boundary:** every road, river, power line, fence and drainage line carries on, then leaves by bending, dipping, passing behind something or fading in fog. Nothing stops at the line.
- **Leave openings.** Alternate closed (forest, ridge, buildings) and open (water, marsh, field, road corridor) stretches. A continuous ring at one distance and height is a wall, even if it's made of trees.
- **Layer for depth:** where you want the world to feel large, put two or three overlapping silhouettes at different distances.
- **Imply, don't build:** a few roofs and a water tank suggest a town better than rows of houses.
- **Be sparse about heroes:** one or two distinct distant features per direction. They help the player orient, so don't repeat one.
- **Stay truthful:** don't place an inviting landmark that reads as reachable unless the barrier is obvious. Nothing out there may look like an extract, loot or a threat.

## 4. The edge transition

- Give each stretch of boundary a visible cause: deep water, dense mangrove or thicket, a drainage canal, a steep bank, a quarantine wall or fence, a collapsed bridge, a barricade. Match the existing story (the Perimeter is a walled quarantine; the Everglades has water, roads sealed at the ends and wild country).
- The invisible collision walls stay unless the user wants bounds changed. Put the visible cause **just inside or at** the wall so the player never walks into empty air.
- Dissolve the rectangle: vary vegetation depth, let it cross inward and outward, and avoid anything that traces the bounds in a straight line or even offset. The Everglades generator plants palms in a band 34 m outside its walls; a band like that is a start for band A, not a finished background.
- Keep vegetation, ground materials and colour continuous across the line.

## 5. Vocabulary and asset availability

Check `data/props.json`, `data/prop_models.json` and `scripts/art/` before promising anything. Use the `kind` value in map pieces, not the catalog key where they differ (`vegetation.md`).

| Need | Available at time of writing | Otherwise |
|---|---|---|
| Forest silhouettes | `tree_spruce`, `tree_fir`, `tree_dead`, `tree_palm` | Cypress, mangrove and broadleaf trees don't exist |
| Power and utility | `utility_pole`, `water_tank` (about 6 m, small for a skyline), `floodlight` | Wires, pylons, substations in the distance: bake |
| Radio, comms, water towers | `satellite_dish` only | Bake a lattice mast or elevated tank (the Everglades watchtower in `tools/maps/everglades/world.gd` is a code-built example) |
| Residential, industrial, research, warehouse massing | Existing building scenes are full gameplay buildings | Bake simple shells; **never** instance a gameplay building as scenery, since it brings rooms, loot, doors, lights and spawns |
| Bridges, docks, coast, islands, ridges, pipes, wrecks | Some exist only as baked map meshes | Bake, or shape with terrain inside its extent |
| Infrastructure and fences | `MapFence` node (chain-link), `picket_fence`, `highway_guardrail`, `pipe_section` | Distant runs: bake as one mesh |

Subject ideas by direction: houses, a church or school roof, warehouses, silos, an abandoned MedTac research block, a water tower, a comms mast, power lines along a road, a bridge, industrial pipe runs, far shorelines and islands, marsh with dead snags, a larger settlement's skyline. Use only what fits the map's geography and history.

## 6. How to build it

Keep backdrop content in its own district scene (for example a new `backdrop.tscn` in the map's `districts/` folder) added to the map scene, so it can be reviewed, hidden and measured on its own.

| Method | Use for | Notes |
|---|---|---|
| `MapScatter` with `solid = false` | Band A and B vegetation | Batched; trees switch to LOD at about 90 m; split into patches per area so culling works |
| `MapProp` with `solid = false` | Individual poles, vehicles, tanks | Mind the visibility ranges below |
| Baked `MeshKit` mesh on a `MeshInstance3D` using `map_mesh.gd` | Silhouette buildings, towers, wires, ridges, far shores, canopy masses | The main route for bands B and C |
| `MapRiverTerrain` extent and channels | Ground and water continuing outward | Costs mesh and collision; enlarge only as far as views need |

**Baked backdrop recipe:** write a seeded one-off tool script (pattern: `tools/maps/everglades/gen.gd`); build with `MeshKit` using existing `Mats` keys, surface names equal to the keys; clear materials before saving (`mesh.surface_set_material(i, null)`); save under the map's `meshes/`; add a `MeshInstance3D` with `MapMesh`, **no** `StaticBody3D`, `cast_shadow` off and `gi_mode` disabled. Merge by direction or area, not into one map-sized mesh, so frustum culling works.

**Name these files `backdrop_*`.** `tools/maps/relief.gd` treats any mesh whose filename contains `ground`, `street` or `paving` as paving that forces flat terrain.

**Visibility ranges.** `PropBatch` hides props by the mesh's longest axis: under 1.3 m at 60 m, under 3 m at 120 m, under 6 m at 180 m; 6 m and over stay visible. So fallen trunks, low bushes, cars and short poles vanish from distant views, and may pop. Anything in band C needs a baked mesh or a large prop.

**No collision outside the bounds.** Non-solid pieces and bare meshes add nothing to physics or the navmesh. The consequence: a `MapProp` placed where there is no ground collider is reported as floating by map QA. Keep props over the terrain, use `MapScatter` or a baked mesh farther out, or waive with a reason. Scatter is not float-checked, so verify it in renders.

**Distant forest and landforms.** Past band B, don't plant individual trees. Bake an irregular canopy mass or ridge: a broken, uneven top edge, several overlapping segments at different depths, gaps, and a few individual crowns poking above. A smooth extruded band looks like a wall.

**Not in the project:** impostors, billboard vegetation, HLOD and horizon shaders. Try shared low-detail meshes first. If profiling shows a need, propose the new technique with its cost and test it in fog for card-like flatness and popping. Thin geometry (wires, antenna braces) shimmers because MSAA is off and the 3D view renders at half scale: make members chunkier than real, use fewer of them and drop them in band C.

## 7. Performance budget

- Measure before and after from the same views: `p` screenshot flag for draw calls and primitives, `B` for a breakdown. Report the difference. Numbers depend on the machine and view, so compare, don't quote fixed targets.
- Cost drivers: draw calls (surfaces x batches), primitives from near-LOD trees, alpha and double-sided foliage overdraw, shadow casters.
- Few materials per backdrop mesh. Triangle counts in the hundreds per distant structure are usually plenty.
- No lights beyond the boundary unless one is a deliberate landmark; prefer an emissive material key.
- No collision, scripts, particles, decals or navigation out there.
- Test the Low preset as well as High, and Ultra (SDFGI) if backdrop geometry is large.

## 8. Review

Render outward at eye height in all four directions from points along each edge, from every insertion and from every high viewpoint, in clear day, dusk (`D`) and fog (`O`), and once with `X` (post effects off). Fail the view if you see: ground ending, a straight horizon with no cause, floating or sunk scenery, a repeated silhouette, an even ring, visible popping when you step past a range, a backdrop that reads as flat card, a road or river that stops, or an invisible wall with nothing to explain it.

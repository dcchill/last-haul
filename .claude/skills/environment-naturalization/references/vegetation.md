# Vegetation and natural distribution

## Habitat first

Don't scatter species. Divide the land into habitats, then give each a plant community and density. Drivers:

- water depth
- soil moisture and distance to water
- elevation (even a few tens of centimetres matter in wetlands)
- ground type and salinity
- sunlight: canopy gaps, edges, building shade
- disturbance: mowing, traffic, fire, flooding, building, and time since people left
- exposure: wind, coast

Write the zone table before placing anything. A subtropical wetland example, with the nearest assets:

| Habitat | Condition | Wanted | Available kinds |
|---|---|---|---|
| Open deep water | Deep, flowing | Bare water, snags | `driftwood`; leave most of it empty |
| Still shallows | Calm, 0.1-1 m | Floating mats, in patches near banks and backwaters | `lilypad_cluster`, `lilypad_patch`, `duckweed_mat`, `grass_raft` |
| Marsh margin | Saturated to shallow | Dense reed and sedge stands with water gaps | `sawgrass_clump`, `cattail_reeds` |
| Mangrove coast | Brackish, tidal | Dense tangled shore thicket | **No mangrove asset** |
| Cypress swamp | Seasonally flooded | Domes and strands, knees, moss | **No cypress asset** (`tree_dead` and `root_growth` can only suggest dead wetland wood) |
| Damp hummock | Slightly raised, wet | Palms in groves, thick understory | `tree_palm`, `palmetto`, `bush` |
| Dry upland | Raised, drained | Looser stands, grass, open patches | `tree_palm`, `grass_tuft`, `bush` |
| Beach | Salt, sand | Sparse grass above the wrack line | `grass_tuft`, `driftwood` |
| Abandoned yard or verge | Disturbed | Weeds from edges inward, vines on structures | `grass_tuft`, `climbing_vines`, `leaf_litter` |

Temperate Perimeter woods use `tree_spruce`, `tree_fir`, `tree_dead`, with `bush`, `grass_tuft`, `rock`, `stump`, `fallen_trunk`, `mushroom_cluster`.

**Asset facts to check each time** (`scripts/art/tree_models.gd`, `props_swamp.gd`, `props.gd`, `data/props.json`):

- A `kind` is not always a catalog key. Some keys in `data/props.json` are aliases for a differently named kind plus variants: `bush_cluster` is `bush`, `tall_grass` is `grass_tuft`, `overgrown_tree` is `tree_fir`. Map pieces need the **kind** (the row's `kind` field); an unknown one raises a configuration warning, which `tests/test_map_scene.gd` fails on.
- A family name such as `tree_palm` picks a model from position, so rebuilds are stable. `tree_palm` mixes in dead snags. Spruce and fir families include patches of amber and orange autumn variants, which may not suit a biome.
- Floating plants go on the water surface; rooted ones on the bed.
- Catalog props support variant strings (`base#op,op`) for broken, toppled or overgrown forms. Each unique variant is another batch.
- Don't mix biomes just because a model exists.

**Missing species** are an asset task, not something to fake with a mismatched tree. Say what is missing, what a stand-in would cost visually, and offer to add it: organic models are `MeshKit` code (`last-haul-maps/references/new_props.md`), and trees come from `tools/trees/*.py` as GLBs with a LOD mesh and trunk collision. A new tree needs 2-4 models so a grove doesn't repeat.

## Structure

Natural vegetation has structure at three scales:

1. **Masses and voids** (20-100 m): forests, thickets, open marsh, clearings. Clearings have causes: water, wet or poor ground, fire, storm fall, human use. Design the voids as carefully as the masses; they carry sightlines and routes.
2. **Clusters** (3-20 m): groups with a dense core and a ragged fringe, different sizes, uneven gaps between groups, and satellites thinning outward.
3. **Individuals:** a few isolated trees in open ground as markers, varied age (saplings, mature, dead standing, fallen), rotation and scale.

**Layers:** canopy, understory, ground cover, deadfall. Dense areas have several; open ones have fewer. Dead and fallen wood belongs where water, storms or disease explain it, and fallen trunks near each other often point the same way.

**Edges are the most visible part.** Forest edges are thick with shrubs and young growth, wavy, with fingers and pockets. Waterline bands follow depth, but break them: leave bare bank, mud and access points.

**Human history:** old rows, hedges and ornamentals persist but grow ragged. Regrowth is youngest and densest on land abandoned longest ago that used to be cleared, and worn paths and recent traffic stay thinner.

## Placement rules

Compute or judge, per candidate point:

```
density = habitat base x patch noise x edge falloff x exclusions
```

- Use two noise scales: large for masses and clearings, small for clumping. One noise threshold alone makes similar-looking blobs.
- Pick species from the habitat's weighted list, and let a species cluster with its own kind.
- Use minimum spacing by crown size, with jitter; never a visible lattice. A jittered grid with a small jitter is still a grid.
- Let scale correlate with place (smaller at fringes, wet extremes and poor soil), not uniform random alone.
- Exclude: building footprints, roads and their sightlines, doors, routes, spawns and patrols, loot, extracts, insertions, crossings and fords (their markers must be seen).
- Make sure large trunks don't narrow gaps below navigable width.

**Avoid:** grids, equal spacing, repeated stamps, one density everywhere, one species wall to wall, the same hero tree twice in one view, plants through floors and walls, bushes in deep water, perfect rings around ponds or buildings.

## Authoring in this project

**`MapScatter`** is the standard: one `kind`, a `solid` flag, and parallel `points`, `yaws` (degrees) and `scales`. Points are local to the node.

- `solid = true` only where trunks or logs should block movement and bullets. Grass, reeds and floating plants stay non-solid.
- One node per kind per patch (roughly 60-100 m), named for where it is, so it can be edited or removed.
- For more than a handful, generate points with a seeded tool script and **save them into the scene**. Don't scatter randomly at runtime: geography must be identical each raid, and the navmesh depends on it.
- The Everglades generator (`tools/maps/everglades/world.gd`) shows polygon fills, noise, keep-out tests and chunked output. Reuse its ideas. Running its build overwrites the whole map, so for hand-edited areas write a separate script that replaces only the nodes it owns.
- A generator must be safe to rerun: same seed gives the same result, and it touches only its own named group.
- After relief changes, run `drape` (`terrain_geography.md`). QA doesn't float-check scatter, so look at it.

**Proton Scatter** is installed but unused here; see `godot_implementation.md` before choosing it.

## Cost

Small plants are hidden at short range (`PropBatch.vis_range`: under 1.3 m at 60 m), so dense grass won't help distant views, and bare ground may appear beyond that range; ground material and taller masses must still read. Trees swap to LOD around 90 m. Many different kinds and variants in one area cost more draw calls than many copies of a few. Density is expensive near the player: spend it at edges and focal places and thin it where nobody looks. Check draw calls before and after.

> Supersession (2026-12-07): [Cinematic Low-Poly Biopunk v4](LAST_HAUL_ART_BIBLE.md) overrides conflicting numbers, texture filtering, proportions and visual guidance below. This text records the legacy production system; frozen maps retain it. New adoption is opt-in through the Eden benchmark.

# Geometry standards

Part of the [art bible](LAST_HAUL_ART_BIBLE.md). Budgets are **PROPOSED** ceilings for Stylized Low-Poly Realism (version 3). They are lower than the version 2 budgets that Phase 2 built against, and are not yet validated.

## 1. Budgets

LOD0 triangles, as imported into Godot. Ceilings, not targets; there are no minimums. A material slot is one surface, and so roughly one draw call per unbatched instance.

| Class | `id` in the audit | Size guide | Triangles LOD0 | Material slots | Texture | Examples |
|---|---|---|---|---|---|---|
| Environmental clutter | `clutter` | Scattered, many instances | 12–200 | 1 | Shared atlas | Litter, rubble, bottles, paper |
| Small prop | `small` | Longest side under 0.5 m | 50–600 | 1–2 | Atlas or 512 | Toolbox, microscope, extinguisher |
| Medium prop | `medium` | 0.5–1.8 m | 150–2,000 | 1–3 | Families, or 512 | Desk, cabinet, cart, barrel |
| Large prop | `large` | Over 1.8 m | 800–5,000 (vehicles up to 8,000) | 2–5 | Families + 1K | Rack, machine, car, container |
| Hero asset | `hero` | Focal, one to a few on screen | 3,000–15,000 | 2–5 | 1K–2K | Reactor, containment pod, landmark machine |
| Architecture module | `architecture` | Per module | 12–1,000 | 1–3 | Tiling + trim | Wall bay, door frame, window, column |
| Scav, body and headgear | `character` | Rig and pack are separate items | 3,500–6,000 (rig 1,200–2,500, pack 1,500–3,500) | up to 6 per mesh | 512–1K | Scav, militia |
| Player | `character` | All meshes | 6,000–10,000 | up to 6 per mesh | 1K | Survivor |
| Common infected | `infected` | Many at once | 3,000–8,000 | 1–3 | 1K | Runner, Stalker, Brute |
| Boss | `boss` | One | 12,000–19,000 (unique loose item up to 9,000) | up to 6 per mesh | 1K–2K | Collector, Overseer |
| First-person weapon | `weapon_fp` | With fitted parts | 3,000–10,000 | 2–4 | 1K–2K | Held weapon |
| First-person arms | `arms_fp` | Pair | 3,000–6,000 | 1–2 | 1K–2K | |
| World or NPC weapon | `weapon_world` | Same weapon, LOD | 500–2,500 | 1–2 | Shared with FP | Dropped or carried by a scav |

- Over budget needs a note in the catalog or audit.
- Slot counts come first. A 1,500-triangle cabinet with 12 surfaces costs more than a 3,000-triangle one with 2.
- `tools/assets/audit_models.py`, `tools/kit` and `test_kit` check these ceilings. The Phase 3 rework brought all Phase 2 props and the ceiling module under them; `OVER_BUDGET` is empty.

## 2. Scene budgets

Visible geometry multiplies: shadow passes redraw it. See [performance standards](PERFORMANCE_STANDARDS.md#2-frame-budgets) for the measured baseline and limits.

## 3. Level of detail and visibility

| Asset | Requirement |
|---|---|
| Imported GLB over 1,000 triangles | Godot automatic mesh LOD on (import default). Check it doesn't break silhouettes; low-poly shapes degrade visibly |
| Instanced in MultiMesh and over 1,000 triangles | A hand-made or decimated LOD mesh; MultiMesh picks one LOD for the whole batch |
| Trees and other mass scatter | LOD0 plus a far mesh at about 25 %, as `TreeModels` does now (90 m switch) |
| Characters and infected | LOD1 at about 50 % beyond 20 m; further levels only if measured worthwhile. Test hit readability |
| Everything | A visibility range. Existing rules in `PropBatch.vis_range` scale it by size; reuse them |

## 4. Modelling rules

- **Style:** chunky, simplified forms with a clear silhouette. Handles, frames, rails and trim may be 1.2–1.5 times real thickness. Overall size stays within about 10 % of real.
- **Edges:** a single-segment chamfer or weighted normals where light should catch (furniture 5–15 mm, concrete 15–30 mm); hard edges elsewhere. No multi-segment bevels outside tiers A and B.
- **Shading:** smooth with sharp edges at about 48° for shells, pipes, bags and rolls; flat for hard boxes and cloth folds (DECIDED, D1; matches the owner's [laboratory render choice](LAST_HAUL_ART_BIBLE.md#owners-direction-the-laboratory-render)).
- **Curves:** facets are acceptable if the form reads round at gameplay distance. Typical: 8 for pipes under 100 mm, 12 for barrels and wheels, up to 24 for first-person barrels and optics.
- **Depth threshold:** model recesses, lips and gaps of about 25 mm or more. Smaller detail goes in textures, except on first-person assets.
- **Add geometry when** it changes the silhouette, casts a readable shadow, moves, is gameplay-relevant or is inspected in first person. Otherwise use materials.
- **Hidden faces:** remove faces that can never be seen.
- **Topology:** static props may use triangles and n-gons before export. Deforming meshes need loops at joints and clean quads before triangulation.
- **Floating parts:** every part touches or is supported. The existing Blender checks in `tools/props/blender/propkit.py` enforce this; keep them.
- **Coplanar faces (DECIDED, existing rule):** faces in different materials keep at least 2 mm apart.
- **Moving parts:** doors, lids and drawers are separate hinged parts with their pivot on the hinge.
- **UVs:** every new mesh ships with UV0 without unintended overlap on unique areas. Triplanar world materials may ignore it, but trim sheets, atlases and unique textures need it. UV2 only if lightmapping is approved.
- **Tangents:** export or generate tangents for anything normal-mapped.
- **Vertex colour:** may carry contact darkening, grime pooling and variation; never directional light.

## 5. Scale, frame and naming (DECIDED, existing conventions)

- Metres. Apply all transforms before export. No non-uniform scale in the engine.
- World: x east, −z north, ground at y = 0.
- Props: origin on the floor, front facing +Z. Vehicles run along X, nose at +X. Wall props have their back at z = 0, origin on the bottom edge.
- Architecture spans: see the [kit conventions](../ModularSystems/ARCHITECTURE_KIT.md#2-grid-pivots-and-snapping).
- Weapons keep their JSON markers and part names.
- Names: `snake_case`, matching the prop or item key. LODs end `_lod` (existing tree format) or `_lod1`, `_lod2`.

## 6. Collision

- Simple boxes or convex pieces, authored separately from render geometry. Never trimesh collision on a prop.
- Keep what gameplay uses: surface type, penetration resistance and thickness metadata.
- Collision matches what looks solid. Gaps you can see through, you can shoot through.
- **Replacing a model must keep the existing collision footprint** unless a map QA and traversal run covers the change. Cover, navmesh and loot reach depend on it.

## 7. Current assets against these budgets

Measured from the GLBs at version 2 Phase 1. The [audit](../AssetProduction/EXISTING_ASSET_AUDIT.csv) now flags against version 3: of 262 props, 29 are over their triangle ceiling, 143 have too many materials and 213 lack UVs on some surface.

| Group | Count | Median triangles | Largest | Reading under version 3 |
|---|---|---|---|---|
| `assets/props` | 262 | 781 | 8,794 | Density fits. 49 have UVs on every surface. Some use up to 17 materials |
| `assets/scavs` | 9 | 5,536 | 18,062 | Fits |
| `assets/survivor` | 11 | 2,435 | 2,783 | Separate parts; fits |
| `assets/infected` | 3 | 3,092 | 3,105 | Fits; surfaces don't |
| `assets/weapons` | 40 | 392 | 3,163 | At or under budget; includes parts and retired guns |
| `assets/weapons_hd` | 1 | 40,140 | 40,140 | Far over; licence under review |
| `assets/trees` | 12 | 1,010 | 1,111 | Fits. No UVs |

No model has a normal map embedded.

Existing tests enforce older budgets (modular props: at most 10 surfaces and 4,500 triangles; trees: 200–1,200). Change a test only together with the assets it covers.

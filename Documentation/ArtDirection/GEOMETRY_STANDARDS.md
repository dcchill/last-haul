# Geometry standards

Part of the [art bible](LAST_HAUL_ART_BIBLE.md). Budgets are **PROPOSED** starting points. Phase 2 tested the architecture, small, medium and large classes on 108 assets and kept them; the other classes are untested.

## 1. Budgets

LOD0 triangles, as imported into Godot. A material slot is one surface, and so roughly one draw call per unbatched instance.

| Class | `id` in the audit | Size guide | Triangles LOD0 | Material slots | Texture | Examples |
|---|---|---|---|---|---|---|
| Environmental clutter | `clutter` | Scattered, many instances | 20–400 | 1 | Shared atlas | Litter, rubble, bottles, paper |
| Small prop | `small` | Longest side under 0.5 m | 300–1,500 | 1–2 | Atlas or 512 | Toolbox, microscope, extinguisher |
| Medium prop | `medium` | 0.5–1.8 m | 1,000–5,000 | 1–3 | Families or 1K | Desk, cabinet, cart, barrel |
| Large prop | `large` | Over 1.8 m, including vehicles | 4,000–15,000 (vehicles up to 20,000) | 2–5 | Families + 1K–2K | Rack, machine, car, container |
| Hero asset | `hero` | Focal, one to a few on screen | 15,000–40,000 | 2–5 | 2K | Reactor, containment pod, landmark machine |
| Architecture module | `architecture` | Per module | 50–2,000 | 1–3 | Tiling + trim | Wall bay, door frame, window, column |
| Player and scav | `character` | Full body with worn gear | 15,000–25,000 | 3–6 | 2K body, 1K gear | Survivor, militia |
| Common infected | `infected` | Many at once | 12,000–20,000 | 1–3 | 2K | Runner, Stalker, Brute |
| Boss | `boss` | One | 30,000–45,000 | 4–8 | 2K | Collector, Overseer |
| First-person weapon | `weapon_fp` | With fitted parts | 15,000–30,000 | 2–4 | 2K | Held weapon |
| First-person arms | `arms_fp` | Pair | 8,000–15,000 | 1–2 | 2K | |
| World or NPC weapon | `weapon_world` | Same weapon, LOD | 2,000–6,000 | 1–2 | Shared with FP | Dropped or carried by a scav |

- Under budget is fine if the silhouette holds. Over budget needs a note in the catalog or audit.
- Slot counts come first. A 3,000-triangle cabinet with 12 surfaces costs more than a 6,000-triangle one with 2.

## 2. Scene budgets

Visible geometry multiplies: shadow passes redraw it. See [performance standards](PERFORMANCE_STANDARDS.md#2-frame-budgets) for the measured baseline and limits.

## 3. Level of detail and visibility

| Asset | Requirement |
|---|---|
| Imported GLB over 2,000 triangles | Godot automatic mesh LOD on (import default). Check it doesn't break silhouettes |
| Instanced in MultiMesh and over 1,500 triangles | A hand-made or decimated LOD mesh; MultiMesh picks one LOD for the whole batch |
| Trees and other mass scatter | LOD0 plus a far mesh at about 25 %, as `TreeModels` does now (90 m switch) |
| Characters | LOD1 at about 50 % beyond 15 m, LOD2 at about 20 % beyond 35 m. Test hit readability |
| Everything | A visibility range. Existing rules in `PropBatch.vis_range` scale it by size; reuse them |

## 4. Modelling rules

- **Edges:** bevel or weighted normals on hard edges the player can approach. Bevel width 2–10 mm on furniture, 10–25 mm on concrete.
- **Curves:** enough sides that the outline doesn't facet at 1.5 m. Typical: 12 for pipes under 100 mm, 24 for barrels, 32 for wheels.
- **Depth threshold:** model recesses, lips and gaps of 15 mm or more. Smaller detail goes in the normal map.
- **Hidden faces:** remove faces that can never be seen.
- **Topology:** static props may use triangles and n-gons before export. Deforming meshes need loops at joints and clean quads before triangulation.
- **Floating parts:** every part touches or is supported. The existing Blender checks in `tools/props/blender/propkit.py` enforce this; keep them.
- **Coplanar faces (DECIDED, existing rule):** faces in different materials keep at least 2 mm apart.
- **Moving parts:** doors, lids and drawers are separate hinged parts with their pivot on the hinge, matching the current hard-prop convention.
- **UVs (new requirement):** every new mesh ships with UV0 without unintended overlap on unique areas. Triplanar world materials may ignore it, but trim sheets, atlases and unique textures need it. UV2 only if lightmapping is approved.
- **Tangents:** export or generate tangents for anything normal-mapped.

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

Measured from the GLBs at Phase 1 ([audit](../AssetProduction/EXISTING_ASSET_AUDIT.csv)):

| Group | Count | Median triangles | Largest | Notes |
|---|---|---|---|---|
| `assets/props` | 262 | 781 | 8,794 | 49 have UVs on every surface. Some use up to 17 materials |
| `assets/scavs` | 9 | 5,536 | 18,062 | |
| `assets/survivor` | 11 | 2,435 | 2,783 | |
| `assets/infected` | 3 | 3,092 | 3,105 | |
| `assets/weapons` | 40 | 392 | 3,163 | Includes attachment parts and retired guns |
| `assets/weapons_hd` | 1 | 40,140 | 40,140 | Experimental; licence under review |
| `assets/trees` | 12 | 1,010 | 1,111 | Full-detail mesh, excluding the far LOD. No UVs |

No model has a normal map embedded.

Existing tests enforce older budgets (modular props: at most 10 surfaces and 4,500 triangles; trees: 200–1,200). Change a test only together with the assets it covers.

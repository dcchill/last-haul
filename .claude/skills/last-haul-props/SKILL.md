---
name: last-haul-props
description: Creates, adapts, rematerials and validates Last Haul hard-surface props, furniture, fixtures and architecture kit modules in Stylized Low-Poly Realism (real proportions, low-poly shells, PBR material families, version 3 budgets), from free-asset search through scripted Blender to Godot and the kit tests. Use for any new or reworked prop, container, furniture, fixture, wall/floor/ceiling module, prop family, damage or wear variant, rematerial of an existing prop, or a prompt for one. Also use before modelling anything, to check whether it already exists or was researched. Supersedes lowpoly-props-godot for this project; for human gear use last-haul-humans.
---

# Last Haul props and kit

Props are built so that a player sees **real objects at real size, in an abandoned facility**: clean low-poly shapes with sharp edges, surfaces from the shared PBR library, and wear that belongs to the area rather than to the model. This skill keeps the modelling, validation, naming and export discipline of `lowpoly-props-godot` and replaces its look (flat colours, PSX chunkiness, baked vertex grime) with the project's.

Authority, read only the section you need:

| Question | Read |
|---|---|
| Budgets, facets, chamfers, scale, pivots | `Documentation/ArtDirection/GEOMETRY_STANDARDS.md` |
| Material families, variants, texel density | `Documentation/ArtDirection/MATERIAL_STANDARDS.md` |
| Search, licences, catalog, adapting downloads | `Documentation/AssetProduction/ASSET_PIPELINE.md` |
| Pass or fail | `Documentation/AssetProduction/QUALITY_CHECKLIST.md` |
| Kit module grid, sets, room assembly | `Documentation/ModularSystems/ARCHITECTURE_KIT.md` |

Code wins over these documents where they differ; say so.

## 1. Before modelling: is it already answered?

```powershell
python tools/assets/find_asset.py <words>
```

It searches the kit, the prop registry, the modular props, the existing-asset audit and the acquisition catalog (including rejected candidates and research gaps) and prints only matching rows. It is the research cache: **never search the web for something that has a row**; read the row.

Then decide, in this order (transition plan, "rework before replace"):

| Finding | Do |
|---|---|
| A kit prop fits | Use it (KitLib key); vary it with options, not a new model |
| A code-built or GLB prop has the right silhouette and size | **Rematerial** it (section 5) |
| A licensed free asset fits after adaptation | Adapt it (section 4) |
| Nothing fits | Original (section 3); add or update the research-gap row saying why |

Only when nothing is recorded: search the free libraries in the pipeline's order, verify the licence on the asset's own page today, score it, and add a catalog row (`Discovered`, `Rejected` with a reason, or `Approved`) so nobody repeats the search. The workbook is edited by hand; run `python tools/assets/check_catalog.py` after.

## 2. The standard

- **Proportions are real.** Measure the real object (or a catalog row's dimensions) and build to it; state the size you chose. No 1.25x pickups, no chunky exaggeration.
- **Budgets are ceilings** (version 3, `kitlib.CLASSES`): architecture 1,000 triangles and 3 material slots, small 600 / 2, medium 2,000 / 3, large 5,000 / 5. The build fails over them.
- **Shells are smooth, edges sharp:** one-segment chamfers on the edges that catch light, smooth shading split at 35°. Curves: 8 sides for pipes and small round parts, 12 for larger ones, 14 only where the silhouette is round at reach.
- **Materials are library keys, by name.** Each surface is named with a `pbr_<family>_<colour>` key; the GLB carries no textures. A model never bakes grime or wear: wear is chosen per area at runtime (`wear: "abandoned"`). A key may fix a material state that is part of the design (`@rusted` pipe, `@aged` glass).
- **UVs are one unit per metre**, written by the build, so the families tile at the same density on every prop.
- **No coplanar faces of different materials** (2 mm apart), no floating parts; the build checks both.
- **Moving parts** (doors, drawers, lids, sashes) are separate parts with their pivot at the hinge or slide start.

## 3. Original props and modules

Originals are Python generators in `tools/kit/blender/`, on top of `kitlib.py`:

| File | Holds |
|---|---|
| `components.py` | Shared parts: `carcass`, `door` (shut, ajar, hanging, gone), `drawer` (shut, pulled, gone), `handle`, `plinth`, `shelf` |
| `props.py` | Props: `@prop(name, cls, bounds)` for one, `@family(name, cls, bounds, variants)` for related ones |
| `arch.py` | Architecture modules; heights and states share generators (`per_height`) |

**Build related props from the same components.** A new cabinet, locker or base unit starts from `carcass` and `door`/`drawer`, so detail level, thickness and handles match across the set. Add a component when a second prop needs the same part.

**Variants change shape only.** Use `@family(..., variants=("", "damaged"))`: the generator gets the variant and passes component states (a door hanging, a pane gone, a drawer missing). It registers `name` and `name_damaged`. Colour (`swap`) and wear (`variant`, `wear`) are KitLib options at placement and never need a model.

Write the generator, then:

```powershell
$bl = "<blender 4.5>"   # see the hard-prop-revamp memory for the path
& $bl -b --factory-startup -P tools/kit/blender/build.py -- --only <names> --check   # checks only
& $bl -b --factory-startup -P tools/kit/blender/build.py -- --only <names>           # writes GLB + data/kit.json
godot --headless --path . --import
$env:LH_SUITES='kit,kit_dresser'; godot --headless --path . res://tests/test_runner.tscn
godot --path . --position -4000,-4000 res://tools/realism/review.tscn -- props <out.png>
```

Fix every `CHECK` line (bounds, budget, slots, floating, coplanar). Then **look at the render**: the checks can't judge silhouette, proportion or whether it reads as the object. Look at it beside a 1.8 m figure, and in a room (`rooms:<room>:dressed`) under the `abandoned` wear.

## 4. Adapting a free asset

`tools/kit/fetch_polyhaven.py` downloads outside the repository; `tools/kit/blender/adapt.py` decimates to a triangle target, rescales, repivots, maps to library keys where it can and writes `LICENSE.txt` and the credit. Add the asset to `adapt.py`'s list with its target, run it, then `python tools/kit/texture_imports.py` and `--import`. Downloads are untrusted: their own folder, `--disable-autoexec`, never run their scripts. Credit in `assets/third_party/CREDITS.md`.

## 5. Rematerialing an existing prop

Most existing props (`scripts/art/props*.gd`, `assets/props`) are already low-poly with good silhouettes; their surfaces are named by legacy `Mats` keys. `data/pbr_remat.json` maps each generic legacy key to a library key (`metal_olive` → `pbr_metal_painted_olive`); detail keys (screens, lights, labels, paper, glass) keep their own material.

- In a map: set `remat` on `map_furniture` / `map_container` to the area's wear (`"abandoned"`); generators do this for kit rooms.
- In code: `PbrRemat.apply(node, wear)`, or `MeshKit.add_mesh(mesh, xform, PbrRemat.table(wear))` when baking.
- A legacy key with no sensible family stays unmapped: add a line to the JSON only if a family really fits.
- `godot --headless --path . --script res://tools/realism/prop_keys.gd -- <kind>...` lists a prop's keys.

## 6. Into the game

- **One prop:** `KitLib.instance(name, options)`; many static ones: `KitLib.merge(items)` (one mesh per material per room). In a map scene, a `map_kit` piece holds `[name, Transform3D, options]` items and merges them at raid start.
- **Options:** `wear` (raises clean, aged and dirty to the area's level, keeps chosen states), `variant`, `swap` ({key: key}), `solid` (false for dressing on an existing shell), `lights`, `shadows`.
- **Procedural placement:** add the prop to `KitDresser.RULES` for the room kinds it belongs in, with its placement mode (`wall`, `centre`, `hung` at a height, `on:<prop>`). `test_kit_dresser` checks the rules.
- Keys never change when art changes; collision footprints of replaced props stay.

## 7. Done when

- Build `CHECK` lines clean; `test_kit` and `test_kit_dresser` pass.
- Render reviewed at reach (1.5 m), room distance (5 m) and 15 m, under `abandoned`.
- Reused, rematerialed, adapted or original is stated with its reason; the catalog row or research gap is updated; credits added for third-party files.
- `data/kit.json` and GLBs regenerated by the build, not hand-edited.

## Prompt template (when the user asks for a prompt instead of the model)

```
Write a Blender 4.5 Python generator for tools/kit/blender/props.py that builds a <NAME>
(<CLASS>: small, medium or large) for Last Haul, using kitlib's Asset API and components.py.

LOOK - Stylized Low-Poly Realism
- Real-world proportions: <W x D x H> m. Low-poly shell, smooth shading with sharp edges
  (35 degrees), one-segment chamfers only on edges that catch light.
- Curves 8 sides (small) or 12 (large). Detail only where it reads at 1.5 m.
- Materials are PBR library keys by name, no textures: <KEYS, e.g. pbr_metal_painted_grey,
  pbr_steel_dark, pbr_stainless_brushed>. No baked wear; wear is chosen per area at runtime.
- At most <TRIS> triangles and <SLOTS> materials.

CONSTRUCTION
- Shared parts from components.py where they fit: <carcass / door / drawer / handle / shelf>.
- Parts list with sizes and where each attaches: <PARTS>
- Moving parts with pivots: <MOVING PARTS or none>
- Variants (shape only): <"" and e.g. "damaged": door hanging, glass gone> via @family.
- Collision: a few boxes with a.col(); surface "<metal|wood|concrete>" and penetration value.
- Origin on the floor at the footprint centre, front towards +z.

CHECK
- build.py --check passes (bounds, budget, slots, floating parts, coplanar faces).
- Review render beside a 1.8 m figure: reads as a <NAME> by <3-5 SILHOUETTE FEATURES>.
```

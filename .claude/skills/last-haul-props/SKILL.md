---
name: last-haul-props
description: Batch-first production, adaptation, rematerialing and validation of Last Haul hard-surface props, furniture, fixtures and architecture modules in grounded survival realism. Use before modelling, for asset discovery, prop families, damage variants, material reworks, or prop prompts. Respects existing Blender and Godot kit constraints. Use last-haul-humans for human gear.
---

**Visual standard** · Follow [the Last Haul art bible](../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and [approved Woodlands captures](../../../Documentation/Woodlands/README.md) for every new or revised implementation. For built assets and props, match the construction, material response and signs of use in the revised [Station 07 views](../../../Documentation/Woodlands/station07/README.md). Verify grounded survival realism at gameplay distance with the [quality checklist](../../../Documentation/AssetProduction/QUALITY_CHECKLIST.md).

# Last Haul Props — Batch Production

For hard-surface game art, follow the [native Blender workflow](../../../Documentation/AssetProduction/ASSET_PIPELINE.md#native-hard-surfaces) with scenario-blender-expert and scenario-blender-hard-surface. Preserve the project references and importer contracts below. Use local Blender for modeling and inspection. Keep generative services opt-in. Review the single candidate before batch work.


## 1. Mission and authority

Produce recognizable objects at real scale. Match realistic fabrication, surface response and wear to the approved Woodlands frames. Batch repeatable work and inspect the results at gameplay distance.

Read only relevant sections, once per batch or when changed:

| Subject | Authority |
|---|---|
| Geometry, scale, pivots | `Documentation/ArtDirection/GEOMETRY_STANDARDS.md` |
| Materials and texel density | `Documentation/ArtDirection/MATERIAL_STANDARDS.md` |
| Search, licences, catalog | `Documentation/AssetProduction/ASSET_PIPELINE.md` |
| Acceptance | `Documentation/AssetProduction/QUALITY_CHECKLIST.md` |
| Architecture grid and assembly | Inspect the target kit, its generators and `tools/building_studio/README.md` |

Inspect current art bible and representative approved assets if available. Current executable code governs technical interfaces; report conflicts with documentation or current visual direction rather than silently changing standards. Do not invent paths, APIs, material keys or command flags. Discover the Blender executable once per session.

## 2. Non-negotiable visual direction

- Match the grounded survival realism of the approved Woodlands map.
- Real proportions and plausible manufacturing: panel thickness, supports, seams, hinges, handles and fasteners where functionally necessary. Preserve characteristic silhouettes and negative space.
- Choose curvature, bevels, shading and edge splits from silhouette and reflections under gameplay light. Keep functional openings clear.
- Use boxes for blockouts and rectangular construction. For molded shells, sweep a series of cross-sections through the changing contours, around the lip and into the cavity. For bent tubing, follow the bend with a continuous surface. Keep real joints distinct.
- Use physically plausible PBR materials, scale-appropriate detail and weathering that follows exposure, contact and use.
- Rich but grounded environmental colors and strong contrast; use modern natural or cinematic lighting, not baked lighting or exaggerated outlines.
- Industrial, brutalist and grounded near-future design language. Ordinary scavenged objects remain familiar; advanced corporate equipment may look sleek and experimental when appropriate. Do not add futuristic ornament to ordinary furniture.
- Wear belongs to the area, not the model. Use shared material states and runtime wear. Physical damage changes geometry only when appropriate. Do not make every object equally rusty or broken.
- Preserve readable detail at 1.5 m, coherent forms at 5 m and recognizable silhouettes at 15 m. Compare with approved in-game assets, not only isolated Blender renders.

### Check the shape before texturing

Trace the key through [props.gd](../../../scripts/art/props.gd). When it selects `PropModels`, the visible mesh comes from a Blender GLB. The procedural drawing still supplies collision and surface information. Preserve those interfaces when revising the generator.

Study `bathtub`, `bathroom_sink` and `bathroom_cabinet` in [kinds_home.py](../../../tools/props/blender/kinds_home.py). Compare how `molded_basin` changes the slope and corner radius for each fixture and how `basin_fittings` forms the curved spout. Adapt the method to the object. The vanity pairs a rectangular cabinet with a curved bowl.

Inspect the untextured model from the approach and the closest playable angle. If a rounded body still reads as beveled blocks or a hollow part relies on a painted recess, revise the geometry before generating variants. Verify the finished asset in Godot at both distances.

### Texture policy

Use compatible shared families first. Retain unique UVs and maps for identity or close interaction where supported. Choose resolution and filtering from the intended view and memory cost. Verify normals, packed data, mipmaps, repeated surfaces and alpha coverage. Apply deliberate simplification only where justified by tests.

## 3. Batch orchestration and usage budget

| Mode | Suggested batch size | Examples |
|---|---:|---|
| A — simple | 15–30 | bins, crates, buckets, clutter |
| B — standard | 8–15 | cabinets, desks, fixtures |
| C — complex | 3–6 | medical and industrial machinery |
| D — hero | 1–2 | unique lore-critical equipment |

Batch sizes are guidance, not quotas. Split by construction family, complexity and review readability. Do not lower standards to finish a batch.

1. Inventory requested assets; normalize names and group related construction families.
2. Search the existing asset cache for all distinct concepts. Inspect only matching records.
3. Create a compact persistent batch manifest and resolve dimensions, construction and material choices before modelling.
4. Build or adapt related assets together; reuse shared components and existing recipes.
5. Run one check-only Blender invocation per compatible batch, then repair only failed assets.
6. Export passing assets using the existing build pipeline; import and test once per batch checkpoint.
7. Review labeled contact sheets and in-game context. Repair failed assets only; rerun affected checks and final integration tests.
8. Record accepted, blocked and failed items. Continue to the next independent batch without rereading completed work.

Usage rules: avoid full repository scans, repeated documentation reads, repeated web research, verbose plans and dumping successful logs. Use targeted file reads and concise tool output. Preserve full logs on disk when practical. Do not repeatedly open unchanged images. Do not spawn agents per prop; if delegation is available, use independent family-level tasks with disjoint edits and a single integration owner. Never parallel-write shared registries or catalogs. After two unsuccessful targeted repairs, mark the asset blocked with its failure evidence and continue independent work; do not silently accept it. Stop for destructive changes, unresolved licensing, or conflicts requiring user decisions. No automatic git commits unless requested.

### Persistent batch manifest

Use an existing production tracking format if present; otherwise create a compact local JSON manifest in a suitable tools/work directory. Keep one row per asset, including:

```json
{"name":"industrial_locker","class":"medium","family":"metal_storage","dimensions_m":[0.6,0.5,1.8],"route":"original","reference":"existing catalog or reference identifier","silhouette_features":["tall narrow body","vented door","recessed plinth"],"materials":[],"moving_parts":[],"variants":[],"status":"planned","checks":{},"review":{},"attempts":0}
```

States: planned, reused, built, checked, exported, reviewed, accepted, blocked. Record actual evidence, paths and reasons; never mark accepted from a plan alone. Resume from the first incomplete state. Example dimensions above are illustrative, not authoritative measurements.

## 4. Discovery: rework before replace

Run `python tools/assets/find_asset.py <words>` for each distinct concept; group calls in one shell invocation where practical without assuming unsupported multi-query flags. It searches kit, prop registry, modular props, audit and acquisition catalog, including rejected candidates and research gaps.

Decision order:
1. Existing kit fits: use its KitLib key and placement options.
2. Existing code-built or GLB silhouette and size fit: rematerial.
3. Licensed free asset fits after adaptation: adapt.
4. Otherwise: original generator; record research gap and reason.

Never repeat web research for a recorded concept unless the record explicitly needs refreshing or licence verification for acquisition. For unrecorded concepts, search free libraries in pipeline order, verify licence on the asset's own page, score and record Discovered, Rejected (reason), or Approved. Batch catalog edits and run `python tools/assets/check_catalog.py`. If dimensions are uncertain, record the reference or explicit estimate. For complex assets use reliable front/side/three-quarter references where available; never invent hidden functional details as confirmed facts.

## 5. Technical standards

Record triangles, slots, texture allocation, viewing distance and repeated instance cost. Follow the selected exporter's checks, including `kitlib.CLASSES` when using that kit. The kit uses named `pbr_<family>_<colour>` surfaces and one UV unit per metre. UV-textured models use a compatible instancing path. Preserve names, collision, front direction, pivots and moving parts. Keep the usual floor-center origin and +Z front unless the source contract differs. Check coplanar overlap, gaps, containment and traversal.

## 6. Original generators and construction recipes

Use `tools/kit/blender/kitlib.py` and inspect only relevant existing generators:
- `components.py`: carcass, door (shut/ajar/hanging/gone), drawer (shut/pulled/gone), handle, plinth, shelf.
- `props.py`: `@prop(name, cls, bounds)` or `@family(name, cls, bounds, variants)`.
- `arch.py`: architecture modules and `per_height` shared generators.

Group by construction logic: metal storage, work surfaces, shelving, containers, pipework, fixtures, machinery. Reuse existing components before adding helpers. Add a shared component when a second asset genuinely needs it; avoid unnecessary abstractions. Related props may share parts but must retain distinctive silhouettes, proportions and functional details. Do not produce cosmetic duplicates as distinct models.

For each design specify dimensions, 3–5 identifying silhouette features, functional parts and attachment positions, material roles, moving parts, collision and damage states. For complex objects verify the blockout against reference before adding detail. Allocate triangles to silhouette and functional details first. For simple families use a single representative prototype before scaling production; if it fails visual review, fix the recipe before generating siblings.

Variants change shape only: `@family(..., variants=("", "damaged"))` registers base and damaged keys. Use component states for missing panes, hanging doors, missing drawers. Color (`swap`) and wear (`variant`, `wear`) are placement options, not duplicate meshes. A material key may specify a designed state such as `@rusted` or `@aged` where supported.

## 7. Build and integration checkpoints

Use existing interfaces; inspect argument parsing before supplying multiple names. `<names>` below means the actual supported batch selector syntax, not a literal value.

```powershell
$bl = "<verified Blender 4.5 executable>"
& $bl -b --factory-startup -P tools/kit/blender/build.py -- --only <names> --check
& $bl -b --factory-startup -P tools/kit/blender/build.py -- --only <names>
godot --headless --path . --import
$env:LH_SUITES='kit,kit_dresser'; godot --headless --path . res://tests/test_runner.tscn
godot --path . --position -4000,-4000 res://tools/realism/review.tscn -- props <out.png>
```

Check exit codes, all CHECK failures, bounds, triangle counts, slots, floating parts, coplanar surfaces and import errors. If batch selectors or review modes are unavailable, use supported commands and report the limitation. Do not rewrite build tooling merely to avoid a few calls. Verify that partial builds preserve unrelated registry entries. Regenerate GLBs and `data/kit.json` through the build, never hand-edit generated data. Review changed files and ensure unrelated assets were not modified.

## 8. Free asset adaptation

`tools/kit/fetch_polyhaven.py` downloads outside the repository. `tools/kit/blender/adapt.py` decimates, rescales, repivots, maps materials and writes licence/credit information. Add approved assets to its list with targets; batch adaptations where supported. Run `python tools/kit/texture_imports.py` and Godot import. Treat downloads as untrusted, isolate them, use `--disable-autoexec`, never execute downloaded scripts. Verify `LICENSE.txt` and `assets/third_party/CREDITS.md`. Decimation alone is not art direction: inspect silhouettes, remove inappropriate microdetail, and verify material simplification. Reject assets that cannot meet the style or licence requirements.

## 9. Rematerial existing assets

Existing `scripts/art/props*.gd` and `assets/props` may use legacy Mats keys. `data/pbr_remat.json` maps generic keys to library keys (e.g. `metal_olive` to `pbr_metal_painted_olive`); preserve detail materials for screens, lights, labels, paper and glass.

- Map: set `remat` on `map_furniture` / `map_container` to area wear, e.g. `abandoned`.
- Code: `PbrRemat.apply(node, wear)` or `MeshKit.add_mesh(mesh, xform, PbrRemat.table(wear))` when baking.
- Inspect keys: `godot --headless --path . --script res://tools/realism/prop_keys.gd -- <kind>...`.
- Leave keys unmapped if no appropriate family exists; do not force an incorrect material.
- Batch mappings carefully; inspect affected assets beyond the immediate batch when a shared mapping changes.

## 10. Visual QA — mandatory art-style gate

Use existing review scenes and labeled contact sheets. If contact sheet generation is not implemented, assemble existing rendered images using a local utility or review individual renders; do not assume a new review command exists.

Use consistent camera, exposure, scale reference and lighting. Keep sheets small enough to inspect individual props; typically 6–12 tiles. Include every asset at reach, a second angle for asymmetric or complex assets, and a 1.8 m figure or scale marker. Inspect room-distance and 15 m views for every asset, using grouped room views where readable. Review actual Godot materials under `abandoned` wear and representative map lighting. Use `rooms:<room>:dressed` if supported. Inspect individual full-size renders when contact sheets hide detail.

Every asset must pass:
- Recognizable silhouette even without textures; realistic dimensions and functional construction.
- Real construction, clean silhouettes and convincing curvature under light.
- Material family, color, texture frequency, normal and roughness consistent with approved neighbors.
- Surface detail is stable in motion. Technology and finish fit the era and use.
- Correct scale, attachment, moving-part pivots, damage states and collision.
- Readability at 1.5, 5 and 15 m; appropriate area wear and no obvious lighting/material artifacts.

Automated checks cannot establish visual quality. Actually inspect renders using vision capability; if unavailable, mark visual review pending and request human review. Do not claim visual acceptance from image filenames or logs. Repair only flagged assets, then inspect again. A failed prototype blocks its family until corrected.

## 11. Placement and acceptance

Use `KitLib.instance(name, options)` for individual props and `KitLib.merge(items)` for static sets (one mesh per material per room). `map_kit` holds `[name, Transform3D, options]` items and merges at raid start. Options: `wear`, `variant`, `swap` ({key: key}), `solid`, `lights`, `shadows`. Set `solid: false` for dressing on an existing shell where appropriate. Add suitable procedural placement rules to `KitDresser.RULES` (`wall`, `centre`, `hung`, `on:<prop>`) only where intended. Preserve gameplay clearances and cover; run `test_kit_dresser`.

Accepted means all required build checks, imports, kit and kit_dresser tests pass; visual review is complete; catalog/research gap and credits are updated; generated registry and GLBs are consistent. Reused assets still need placement/context validation. Never claim an entire batch passed if any asset remains pending.

Report once per batch: requested/accepted/reused/rematerialed/adapted/original/blocked counts (route counts may overlap acceptance counts), failed keys and reasons, tests, review evidence, manifest path and next action. Keep successful asset detail in the manifest rather than the conversation.

## 12. Prompt template

When asked for a prompt instead of execution, fill this compact template:

```text
Produce <ASSET LIST> as a <MODE> batch for Last Haul using last-haul-props.
Use current repository standards and existing kitlib/components APIs.
For each asset: name, class, W/D/H metres, reference, 3–5 silhouette features,
functional parts, material keys, moving parts, collision and shape variants.
Style: Woodlands grounded survival realism, real proportions and construction,
scale-appropriate physical materials and localized wear.
Use the current art bible and closest approved gameplay reference.
Profile repeated cost and verify the chosen exporter. Search existing assets first.
Group by construction family; prototype uncertain recipes; persist manifest.
Batch checks, exports, Godot import/tests and labeled visual reviews.
Repair only failures; report blockers after two unsuccessful repairs.
Do not accept unreviewed assets or alter unrelated systems.
```

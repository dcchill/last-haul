---
name: last-haul-props
description: Batch-first production, adaptation, rematerialing and validation of Last Haul hard-surface props, furniture, fixtures and architecture modules in Stylized Low-Poly Realism. Use before modelling, for asset discovery, prop families, damage variants, material reworks, or prop prompts. Preserves version 3 budgets and the Blender/Godot kit pipeline. Supersedes lowpoly-props-godot; use last-haul-humans for human gear.
---

# Last Haul Props — Batch Production

## 1. Mission and authority

Produce recognizable, functional objects at real-world scale with intentional low-poly geometry, simplified low-resolution PBR materials and modern physically believable lighting. Optimize repeated work, not visual quality. Never substitute generic boxes for distinctive objects or accept a technically valid but visually poor asset.

Read only relevant sections, once per batch or when changed:

| Subject | Authority |
|---|---|
| Geometry, scale, pivots | `Documentation/ArtDirection/GEOMETRY_STANDARDS.md` |
| Materials and texel density | `Documentation/ArtDirection/MATERIAL_STANDARDS.md` |
| Search, licences, catalog | `Documentation/AssetProduction/ASSET_PIPELINE.md` |
| Acceptance | `Documentation/AssetProduction/QUALITY_CHECKLIST.md` |
| Architecture grid and assembly | `Documentation/ModularSystems/ARCHITECTURE_KIT.md` |

Inspect current art bible and representative approved assets if available. Current executable code governs technical interfaces; report conflicts with documentation or current visual direction rather than silently changing standards. Do not invent paths, APIs, material keys or command flags. Discover the Blender executable once per session.

## 2. Non-negotiable visual direction

- Modern grounded low-poly realism, not photorealism, cartoon low-poly, voxel art or indiscriminate PSX distortion.
- Real proportions and plausible manufacturing: panel thickness, supports, seams, hinges, handles and fasteners where functionally necessary. Preserve characteristic silhouettes and negative space.
- Clean low-poly shells with controlled faceting; smooth shading split at 35 degrees where supported. One-segment chamfers only on important light-catching edges. Curves: 8 sides for small round parts, 12 for larger parts, 14 only where roundness at reach requires it.
- Simplified realistic PBR: broad color and roughness variation, restrained normal detail, intentionally low-resolution textures. Avoid photographic scratches, noisy grime, excessive microdetail, random greebles and glossy plastic-looking metal.
- Rich but grounded environmental colors and strong contrast; use modern natural or cinematic lighting, not baked lighting or exaggerated outlines.
- Industrial, brutalist and grounded near-future design language. Ordinary scavenged objects remain familiar; advanced corporate equipment may look sleek and experimental when appropriate. Do not add futuristic ornament to ordinary furniture.
- Wear belongs to the area, not the model. Use shared material states and runtime wear. Physical damage changes geometry only when appropriate. Do not make every object equally rusty or broken.
- Preserve readable detail at 1.5 m, coherent forms at 5 m and recognizable silhouettes at 15 m. Compare with approved in-game assets, not only isolated Blender renders.

### Texture policy

Use existing compliant shared material families first. The following are target settings for a supported shared texture simplification pipeline, not Blender or Godot API arguments:

```json
{"detail_reduction":0.65,"color_simplification":0.33,"normal_strength":0.6,"roughness_simplification":0.5,"default_resolution":256}
```

Suggested source texture sizes: small unique details 64–128 px; standard props 128–256; furniture 256; large machinery and hero assets 256–512; tiling architecture 256–512. Maintain world-space texel density; shared tiling textures are not resized per object. Do not create unique textures or modify the global material library merely to finish a batch. If no simplification pipeline exists, use compliant library materials and report the gap. Do not claim these settings were applied unless verified.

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

## 5. Technical standards (version 3)

| Class | Triangle ceiling | Material slots |
|---|---:|---:|
| Architecture | 1000 | 3 |
| Small | 600 | 2 |
| Medium | 2000 | 3 |
| Large | 5000 | 5 |

These are ceilings, not targets; confirm against `kitlib.CLASSES`. No oversized pickups or exaggerated proportions. Use `pbr_<family>_<colour>` surface names verified against the library. GLBs carry no textures. UVs are one unit per metre, written by the build. Avoid coplanar faces of different materials (2 mm separation), floating parts and invalid geometry. Moving parts are separate with correct hinge/slide pivots. Origin on floor at footprint centre, front +z, unless existing kit contract specifies otherwise. Preserve collision footprint and public keys when reworking existing assets. Collision should be simple but preserve meaningful openings and cover.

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
- Deliberate low-poly shape, controlled facets and selective chamfers; no generic box substitution.
- Material family, color, texture frequency, normal and roughness consistent with approved neighbors.
- No photographic microdetail, excessive smoothing, random greebles or inappropriate sci-fi styling.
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
Style: grounded modern low-poly realism; real proportions, controlled facets,
selective chamfers, simplified low-resolution shared PBR, no baked wear,
no photographic microdetail. Match approved in-game assets.
Respect version 3 ceilings. Search cache first; reuse > rematerial > adapt > original.
Group by construction family; prototype uncertain recipes; persist manifest.
Batch checks, exports, Godot import/tests and labeled visual reviews.
Repair only failures; report blockers after two unsuccessful repairs.
Do not accept unreviewed assets or alter unrelated systems.
```

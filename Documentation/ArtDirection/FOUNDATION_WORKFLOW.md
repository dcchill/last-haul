# Eden foundation: authoring and verification

The [v4 art bible](LAST_HAUL_ART_BIBLE.md) and [implementation contract](../../LAST_HAUL_ART_DIRECTION_GOAL.md) govern this workflow. Other maps are frozen. A separate development entry point is deliberate: no source scene, import override, material definition, shared shader, generator geometry or global render default is migrated by this work.

## Review the implementation

`tools/art_direction/benchmark.tscn` loads the existing Eden campus and Everglades terrain context, emits the existing map pieces through `ZoneOutdoor`, and uses the real `Player`. It adds an existing posed scavenger holding the existing AK-47, a microscope on an existing laboratory workbench, a searchable crate on the existing reception counter, and one non-colliding biological growth on a conservatory propagation bench. These specimens belong only to the benchmark. Terrain and MultiMesh materials retain their existing appearance. Geometry and collision resources are fingerprinted before and after the profile is applied; lighting transforms are intentionally excluded.

This is a playable visual stage, not a deployment or extraction mode. Production raids retain their complete existing AI, navigation, loot UI, extraction and thermal systems. The stage can walk, open doors and search its sample crate; it has no raid loot-transfer UI or combat AI. Existing regression suites cover production traversal/extraction separately. The profile uses a disposable save path and does not call `Game.set_setting`.

Controls: WASD and mouse, Shift sprint, E search/open, Escape release mouse, 1–8 jump to review locations, G toggle the local post pass. The main game is unchanged. `material_test.tscn` displays the 16 family candidates with daylight and amber interior captures. Bark and moss reuse wood/soil rather than introducing redundant textures; membrane reuses the glass shader. Display emission stays below a harsh neon treatment. Condition and contamination are independent library arguments.

The material adapter derives a cached sampler variant from the existing PBR shader, preserving its wear, mapping and color/data conventions. It creates 256-pixel mipmapped preview textures in memory. It never writes converted assets. This is an environmental preview setting, not a promise that every existing weapon/character texture meets the new standard. Glass/alpha foliage retain their source handling. Existing MultiMesh batches are deliberately excluded from conversion until dedicated renderer-backed buffer/transform tests justify migration.

## Commands

Use the installed Godot 4.7.2 console executable. From the repository root, in PowerShell:

```powershell
$godot = 'C:/Users/dsmar/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe'
$evidence = 'C:/Users/dsmar/Documents/last-haul-art-evidence'
& $godot --path . res://tools/art_direction/benchmark.tscn
& $godot --path . res://tools/art_direction/material_test.tscn
& $godot --headless --path . res://tools/art_direction/benchmark.tscn -- --smoke-test
& $godot --path . --position=-4000,-4000 --resolution 1280x720 --quit-after 4000 res://tools/art_direction/benchmark.tscn -- --baseline "--capture=$evidence/before"
& $godot --path . --position=-4000,-4000 --resolution 1280x720 --quit-after 4000 res://tools/art_direction/benchmark.tscn -- --quality=high "--capture=$evidence/after"
& $godot --path . --position=-4000,-4000 --resolution 1280x720 --quit-after 4000 res://tools/art_direction/material_test.tscn -- "--capture=$evidence/materials"
$env:LH_SUITES = 'art_direction'
& $godot --headless --path . res://tests/test_runner.tscn
& $godot --path . --position=-4000,-4000 res://tests/test_runner.tscn
$env:LH_SUITES = 'eden,everglades'
& $godot --headless --path . res://tests/test_runner.tscn
python tools/art_direction/validate_assets.py --self-test
python tools/art_direction/validate_assets.py --out Documentation/ArtDirection/ASSET_VALIDATION.json
& $godot --headless --path . --import
& $godot --headless --path . --script res://tests/check_compile.gd
```

Capture the before/after runs sequentially with identical hardware, resolution and cameras. Every view warms 90 frames and samples 180 uncapped frames. JSON includes raw frame times, median, p95, FPS derived from median, draw calls, primitives, static memory and reported video memory. AI count is zero; the idle player remains in the scene with processing disabled for captures. CPU/GPU timestamp breakdowns and combat/multiplayer workloads are not measured. A graphical renderer is mandatory for screenshots. Headless MultiMesh transform reads cannot establish rendered correctness; run the graphical tests as shown.

## Asset and building gates

`tools/art_direction/asset_spec.json` is the filled example and machine-readable budget table. A new asset entry requires purpose, dimensions, triangle category, material families, condition, contamination, UV/texel density, texture cap, collision policy, LOD policy, source/generator and visual-review status. A building also requires architecture family, era, purpose, palette and the approved footprint/layout source. Numeric warnings are not approvals. The validator exits nonzero on failures and records per-check pass/warn/fail reasons. It uses the existing GLB measurement utility rather than duplicating its parser. Godot capture writes a separate `scene_audit.json` for generated/merged scene meshes; per-module budgets must not be applied blindly to a whole baked building.

Every production candidate follows reference → generation or handcrafted mesh → Blender cleanup/retopology → UV/material standardization → optimization → Godot import → in-engine tests and visual review. Generated output remains intermediate until provenance, license, rigging, normals, silhouette, alpha coverage and LOD behavior are reviewed. No decimation or texture conversion is authorized in bulk by passing the numeric gate.

Actual integration points inspected:

| Pipeline | Existing entry point | Required gate |
|---|---|---|
| Eden procedural buildings | `tools/maps/eden/build.gd`, `plan.gd`, `finish.gd` | Preserve plan, footprints, openings and routes; fill building spec; scene audit, Eden traversal and matched renders |
| Architectural blocks | `tools/arch/build_catalog.py`, `data/arch/authored/`, `scripts/arch/` | Keep typed sockets, scale and collision; validate source module category before batching |
| Original Blender kit/props | `tools/kit/blender/build.py --check`, `kitlib.py` | Existing geometry checks plus v4 asset spec; do not globally change legacy class ceilings |
| Prop registry and Blender shells | `tools/props/blender/build_props.py`, `tools/props/build_registry.py` | Source generator owns registry/GLBs; v4 spec and in-engine check before adoption |
| Material/prop reuse | `PbrLib`, `PbrRemat`, `KitLib`, `PropBatch` | Existing geometry and batches first; opt-in adapter only in benchmark |
| ComfyUI/TRELLIS weapon workflow | `tools/weapons/cmodel_weapons.py` | Existing `cmodel` integration uses ComfyUI and TRELLIS.2; do not assume the external runtime is available, licensed or free; generated GLBs need Blender cleanup and the same spec |
| Building Studio | `tools/building_studio/` (separate Godot project) | Validate exported candidates at the Godot integration boundary; no shared generator rewrite during this goal |

ComfyUI/TRELLIS was discovered in source, not invoked. No downloads, paid generation, engine changes, asset rebuilds or bulk rematerialing are part of this batch.

## Performance adoption

Reuse `PropBatch`'s existing spatial MultiMesh cells, merged room surfaces, source mesh LODs, visibility ranges, simplified collisions, occluders and probe caps. The Eden profile scales effects/light distance; it does not rebuild geometry or claim low triangle count alone ensures speed. GI remains off; time-of-day-compatible baking is untested. Run representative AI, physics, foliage and combat workloads on target hardware after visual approval. GTX/RTX targets in the bible remain aspirations, not measurements on the Intel development adapter.

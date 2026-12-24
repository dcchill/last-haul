---
name: last-haul-weapon-art-standard
description: Create or review fictional Last Haul weapon art from concept through Blender MCP and Godot. Use for new weapons, visual revisions and decisions about readiness for gameplay integration.
---

# Last Haul weapon art standard

Keep the artwork a nonfunctional digital exterior. For a new weapon, validate the art in isolation before registering it in gameplay. For a revision, preserve the playable version through the comparison. An art review alone does not authorize gameplay changes.

## Establish the baseline

Read [AGENTS.md](../../../AGENTS.md), the [art bible](../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and the [quality checklist](../../../Documentation/AssetProduction/QUALITY_CHECKLIST.md). Open a [Woodlands player view](../../../Documentation/Woodlands/after/deployment.jpg), the closest [revised Station 07 detail](../../../Documentation/Woodlands/station07/README.md) and the lower [hard goods wear example](../../../Documentation/Loot/wear/goods-pair.jpg). Use the [equipment workflow](../last-haul-realistic-weapons/SKILL.md) for project capture commands, material overrides and regression suites.

1. Compare the supplied concept views at the same scale. Mark the defining silhouette, negative space, panel rhythm, asymmetric details, material boundaries, branding and restrained light cues. Describe what the player sees and touches. Record inferred details. Compare two finish or marking treatments on the same form, then refine the one that best fits its history.
2. Run `python tools/weapons/audit_art.py` from the repository root. Resolve the actual meshes, maps, defaults and companion parts for the comparison. Cache the revision, asset paths, settings and untouched reference frames outside the import tree. Keep source geometry, visible assembly counts and whole viewport costs separate.
3. Judge against the strongest comparable arsenal asset and the owner's [Field 07 Parallax](../../../Documentation/AssetProduction/Equipment/Meshy/README.md). Its 2K maps, legible small graphics and handled surfaces set the finish minimum. Preserve its supplied geometry. The [Checkpoint M4](../../../Documentation/AssetProduction/Equipment/Checkpoint/README.md) measured 29,083 triangles across 25 surfaces with tangents, normal maps and LODs on all 25. This was an earlier build. Remeasure the selected revision. Treat counts as context only.
4. Verify identity in every capture. The [save migration](../../../scripts/inventory/item_stack.gd) maps `rifle_m4_carbine` to `rifle_slr`. For the last playable M4 before retirement, inspect `git show a2c6c003:scripts/art/weapon_models.gd` and the matching factory data. Verify the [Cransh scene](../../../assets/weapons/m4/cransh.scn) and visible companion parts in a disposable preview. The [reconstructed assembly](../../../Documentation/Meridian/Benchmark.md) measured 26,879 triangles, 17 mapped surfaces and a median of 1,899 texels per scene metre. Label any partial reconstruction. Check for missing assets and procedural fallbacks.

## Develop the candidate in Blender MCP

Follow the [asset pipeline](../../../Documentation/AssetProduction/ASSET_PIPELINE.md#licensing). Search the project first. Record original work, input ownership, supplied sources and changes. For each external mesh, map, decal or font verify commercial game use, modification and redistribution rights for the files being shared. Record creator, URL, licence, dates, changes, attribution and local path. Retain the licence and required credits. Keep unclear sources out of the release. For generated inputs record the service, model, terms and input provenance.

Use Blender MCP to inspect the active file and scene before editing. Isolate a working copy, protect unsaved work and keep the original intact. Inspect and refine any supplied Meshy candidate. Follow the [native workflow](../../../Documentation/AssetProduction/ASSET_PIPELINE.md#native-hard-surfaces) for editable geometry. Use the connection for material adjustments, close-up renders and inspection after corrections. Save and reopen a packed Blender source outside the Godot import tree. If a required connection, source or renderer is unavailable, record the blocker and leave the affected check open.

- **Form and shading.** Work in metres against the game rig. Check [edges](../../../Documentation/ArtDirection/GEOMETRY_STANDARDS.md#prop-and-item-edges) in silhouette, clay, wireframe and glancing light. Check top and rear from the player camera. Repair warped planes, faceting, malformed details, floating parts, seams and intersecting surfaces. Preserve cutouts, contact edges and smooth tapers through LOD changes. Check face orientation, weighted normals, tangents and degenerates on the evaluated export.
- **Texture density.** Start hero sheets at 2048 square. Inspect a checker across joins and thin faces. Measure texel density on adjacent visible surfaces, check collapsed UV triangles, padding and mip bleed, and document deliberate overlaps. Keep text readable on each side. Resolve distortion before raising resolution.
- **Finish.** Use [physical materials](../../../Documentation/ArtDirection/MATERIAL_STANDARDS.md#prop-and-item-wear) with sRGB albedo free of directional light, linear OpenGL normals and linear packed red occlusion, green roughness, blue metallic. Separate exposed metal from paint and polymer. Vary roughness with polish, fading and settled grime. Check protected recesses, contact marks, text and indicator brightness under bright and dark lighting. Reject blanket distress, repetitive noise and generated artifacts.
- **Runtime contract.** Preserve [model](../../../scripts/art/weapon_models.gd) groups, pivots, grips, sight and attachment markers, surface keys and moving parts. Inspect [material routing](../../../scripts/art/equipment_surface.gd). Preserve UV2 wear and cavity masks where consumed. Keep emissive and transparent details separate from opaque surfaces that need condition effects. Export GLB with UVs, normals and tangents, excluding studio objects.

## Decide the visual gate

Import a staged copy using the project Godot version. Inspect actual compression, mipmaps, normal flags, ORM channels, LODs and overrides. Use the same importer as production for measurements. A runtime GLB preview can omit editor-generated LODs.

Run the [cached weapon texture audit](../../../tools/weapons/pbr_audit.py) with the installed Godot rendering device. Review source versus decoded texture values, especially low-valued coating color, tangent-space normal XY and packed data. Stage only measured normal-codec or high-quality RGB compression corrections through [the targeted importer](../../../tools/weapons/pbr_imports.py). Match the candidate views and report texture memory before applying them. The [original SLR source manifest](../../../tools/weapons/armory/slr_source_materials.json) documents its explicit specular/glossiness exception to standard ORM. Keep the ordinary ORM convention for new metallic/roughness authored assets.

Capture the reference and candidate side by side in **both profiles, three-quarter, material close-up, first person, third person and inventory**. Match camera transform, lens, lighting, exposure, backdrop, resolution, pose, time and crop within each pair. Keep a fixed scale view when the inventory camera automatically fits each object. Use disposable Godot instances with real player poses for the pre-integration review. Identify any stand-ins. The [pairing script](../../../tools/weapons/compare_benchmark.py) uses Parallax as its reference. Produce separate matched pairs for the M4 or any other requested benchmark.

Open every pair at native resolution. Record the evidence for each score out of 100. Multiply each by its weight and sum.

| Criterion | Weight | Evidence to inspect |
|---|---:|---|
| Concept resemblance | 20% | Silhouette, asymmetry, proportions and identity |
| Geometry and shading | 20% | Continuous highlights, planes, joins and negative space |
| Material realism | 20% | Substrate response, local wear, label sharpness and UV density |
| First-person fidelity | 20% | Nearest surfaces, hands, sight picture and motion stability |
| Arsenal consistency | 15% | Matched scale, detail and finish across equipment views |
| Rendering efficiency | 5% | Warm frame cost, memory, draw calls, surfaces and LOD behavior |

**Pass only at 90/100 or higher overall with every category at least 80/100**, no failed applicable checklist category and no visible shortfall against the reference. Missing required evidence leaves the gate open. A numerical pass cannot excuse an inferior player view. Record the reviewer, date, asset revision, decision and links to the inspected pairs. For each failure identify the view and cause, correct the source, rerender affected pairs under identical conditions and inspect again. Keep previous versions for comparison. Repeat the complete set on the final candidate.

## Verify the playable build

After the visual gate, use the existing item and attachment systems when implementation is in scope. Repeat the matched comparisons using the real equipped stack. Check bright daylight, dark interiors, artificial light, rain, fog and flashlight. Inspect idle, movement, equip transitions, aim, reload and inspection in first and third person. Look for detached hands, duplicate parts, clipping, unstable markings and gaps during transitions.

- Verify loose pickup, inventory rotation and gunsmith previews. Check accepted and rejected fits, conventional optics and supported [AR optics](../../../Documentation/AROptics/README.md), adjustment extremes, alternate finishes and restored builds. Check fouling and repair without changing other instances. Rebuild only affected icons with `godot --path . res://tools/icons/bake_item_icons.tscn -- ID1,ID2`, reimport and check the grid and examine views.
- Run `python tools/weapons/scale/verify.py` and the assembled comparison with `--godot GODOT_EXE --job EMPTY_ABSOLUTE_DIRECTORY --full`. Investigate changed bindings and fit coverage before revising baselines. Run the [material checks](../../../tests/check_finishes.tscn), relevant regression suites and `python tools/assets/check_catalog.py`. Read engine diagnostics alongside assertions.
- Compare matched warmed runs under the [performance standard](../../../Documentation/ArtDirection/PERFORMANCE_STANDARDS.md#measurement). Record hardware, renderer, preset, internal and output resolutions, sample length, mean, p95, p99, worst frame, CPU and GPU cost, calls, primitives, load time and memory. Separate startup and shader compilation. Profile before reducing detail. Repeat the visual checks after optimization.
- Keep the visual decision separate from gameplay acceptance. Document final source, exports, maps, icons, captures, failures, corrections, retests and remaining limits. A preview round trip covers serialization only. Validate real ownership, equipment, acquisition and persistence flows in an isolated profile before claiming a playable release.

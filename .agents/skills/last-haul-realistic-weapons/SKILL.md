---
name: last-haul-realistic-weapons
description: Produce and review nonfunctional Last Haul equipment art, game-only GLB exteriors, PBR finishes, Blender comparison renders and Godot raid captures. Use for fictional weapon skins, mesh revisions, visual attachment checks and first-person asset QA in this repository.
---

# Last Haul equipment art

For new or revised fictional weapons, apply the [weapon art standard](../last-haul-weapon-art-standard/SKILL.md) before authoring. Use its visual gate before gameplay integration and repeat the comparison on the playable build.

For hard-surface game art, follow the [native Blender workflow](../../../Documentation/AssetProduction/ASSET_PIPELINE.md#native-hard-surfaces) with scenario-blender-expert and scenario-blender-hard-surface. Preserve the project references and importer contracts below. Use local Blender for modeling and inspection. Keep generative services opt-in. Review the single candidate before batch work.


Read AGENTS.md, Documentation/README.md, the current art bible, the geometry, materials and performance standards and the asset production checklist. Open the closest revised Station 07 capture and a Woodlands player view. Read Documentation/AssetProduction/Equipment/README.md before expanding the batch. Keep the benchmark gate in force until the recorded evidence supports acceptance.

## Establish a baseline

The owner-selected reference is the textured supplied Parallax in Documentation/AssetProduction/Equipment/Meshy. Preserve its geometry. The earlier procedural revisions are retired. Match the quality of its silhouette, material separation, controlled highlights, legible markings, localized wear and shading at camera distance. Keep each item's own palette and history. A triangle count alone cannot establish parity.

- Work from the repository root. Check git status. Back up changed inputs outside the import tree before editing. HEAD can differ substantially from the working artwork.
- Run python tools/weapons/audit_art.py. Compare data/items.json and data/attachments.json with the source inventory, integrated visuals, companion assets, split meshes and optional HD set. Keep source counts separate from visible assembled counts.
- Record asset provenance and rights under Documentation/AssetProduction/ASSET_PIPELINE.md. Compare approved views under consistent lighting. Record visible asymmetry, silhouette, finish boundaries and uncertain areas. Keep generated imagery out of the evidence set.
- For fiction, compare at least two treatments against the item's story and role. Sketch a manufacturer identity through contrast, seam rhythm and restrained markings. Follow the approved exterior brief. Produce nonfunctional game art only.

## Author and integrate

Work in metres. Preserve node names, pivot transforms, marker metadata, surface keys, animation groups, inventory identifiers and finish overrides. Use the existing loader in scripts/art/weapon_models.gd. Keep map settings, gameplay data and global shader defaults stable. Check the nearest player-facing curves, material breaks and trim shadows first. Remove accidental intersections and excessive smoothing. Check tangents and face direction in clay and wireframe.

Use tools/weapons/finishes.json as starting swatches in sRGB with metallic and roughness factors. Tune them in context. Start hero textures at 2048. Keep illumination out of albedo. Use linear packed occlusion, roughness and metal channels, OpenGL normals and mipmaps. Check scripts/art/equipment_surface.gd before changing slots. The equipment shader reads wear and cavity from UV2. Preserve those masks. Confine polishing to handled edges, keep sheltered paint intact, and inspect opposite sides for mirrored type. Avoid random distress.

Export GLB without studio cameras or lamps. Import with Godot 4.7.2 and verify actual texture compression, LODs and materials. Use the project's current geometry budgets and the task targets. Record visible gains or measured costs for exceptions.

## Review in this order

Use separate absolute output directories for each pass outside the project. Substitute local executable paths. Blender 4.3 with Cycles or its bpy package is required.

    godot --headless --path . --import
    godot --headless --path . res://tools/weapons/review.tscn -- OUTPUT
    blender -b --factory-startup -P tools/weapons/inspect_art.py -- OUTPUT STUDIO
    godot --path . res://tools/weapons/raid_review.tscn -- RAID rifle_parallax
    godot --path . res://tools/weapons/raid_review.tscn -- WET rifle_parallax rain fitted
    godot --path . res://tools/weapons/raid_review.tscn -- VARIANT rifle_parallax variant
    godot --path . res://tools/weapons/raid_review.tscn -- ALTERNATE ITEM_ID alternate rain
    godot --path . res://tools/weapons/raid_review.tscn -- REVERSE ITEM_ID reverse
    godot --headless --path . res://tools/weapons/review.tscn -- OUTPUT --measure
    godot --headless --path . res://tools/weapons/review.tscn -- OUTPUT --parts --measure
    godot --headless --path . res://tools/weapons/review.tscn -- TAN --parts --measure --finish=tan
    godot --path . res://tools/weapons/lod_review.tscn -- SWEEP rifle_parallax ITEM_ID
    python tools/weapons/compare_lods.py SWEEP REPORT

For geometry reductions, keep the original and revised Godot sweeps in separate directories. Run python tools/weapons/compare_contours.py BEFORE AFTER OUTPUT_STEM ITEM_ID with the same renderer and viewport. Review the PNG and CSV together. The sheet uses the nearest pair where neither silhouette touches a viewport edge. The CSV retains every sample and flags the selected pair. Check for near-plane clipping and changed backface visibility separately. Orange shows lost coverage and green shows new coverage. Check both distance columns because changes to the model bounds can alter framing. Inspect surface shading separately. Compare automatic triangle counts across the full sweep since a smaller source can still cost more at middle distances.

Add low to the raid review options for the project Low preset. Check the RENDER scale in the capture log. Add roundtrip to serialize the selected preview to JSON and rebuild it before capture. Check RESTORED in the log. This exercises the item serializer in memory and leaves user saves untouched.

For a matched comparison, run raid_review twice with folders RAID/rifle_parallax and RAID/ITEM_ID and their corresponding IDs. Render both into STUDIO from the same Blender environment. Run python tools/weapons/compare_benchmark.py STUDIO RAID PAIRS ITEM_ID. View the 22 paired frames at native resolution. Review both game and studio images after every correction. Reject unreadable shapes in shade, blocky transitions, repetitive surface noise, stretched markings, mismatched wear or visible gaps. Record differences from the reference and remaining defects before accepting any candidate.

The measure switch records vertex array fingerprints without exporting. The parts switch selects loose catalog entries. Check imported tangents and native packed occlusion maps as well as shader overrides. Inspect the nearest and farthest complete silhouettes in the distance sweep. Confirm that material merging keeps valid lower detail levels for the loose representations.

The alternate and reverse options sample cosmetic builds in opposite catalog orders. Confirm the CAPTURE arguments and PREVIEW changed slot count in each log. Compare the actual images to verify a distinct result. Keep separate output folders per preset. In PowerShell, pass literal options or splat an array of strings. Splatting a single string can split an option into individual characters.

Append item IDs after OUTPUT to select assemblies. The fitted preset is specific to the Parallax. Inspect both profiles, top, front, rear, quarter, perspective, clay, textured and wire views. Blender shows authored surfaces without the runtime shader. Use the player camera for judging scale, readability, motion and finish. Inspect daylight, rain, Station 07 approach, interior, night, flashlight, idle, movement, ADS, reload, chase and side profile. Verify that the intended item and pose actually appeared. Check dropped and inventory models separately.

Compare matched warmed runs on the same hardware. Record assembly triangles, surfaces with LODs, frame time distribution, calls and memory. Distinguish source primitives from draw calls. Run tests/test_runner.tscn headlessly with LH_SUITES set to weapons,weapon_parts,attachments,parallax,inventory,thermal. Read engine diagnostics even after passing assertions. Fix defects, rerender and inspect again. Record captures, decisions, failures, unverified conditions and the next check in the progress document. Hold batch work if the benchmark is still open.

Check all four color overrides with `--finish=black`, `--finish=olive`, `--finish=tan` and `--finish=worn`. Use separate output directories. Compare geometry fingerprints and surface counts against the same color before the change. Shared color materials can merge multiple default surfaces. Verify normal and packed maps survive recoloring and glass stays clear. Render representative customizations in the player view before signing off.

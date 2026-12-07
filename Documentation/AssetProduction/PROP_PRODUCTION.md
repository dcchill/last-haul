# Last Haul prop production

The first review covers ten base families from the [production catalog](../development/last_haul_prop_catalog.md). The [manifest](../../tools/props/production/manifest.json) imports all 150 families and 463 target variants.

## Backlog inventory

The [reuse audit](../../tools/props/production/reuse_audit.csv) records a route and the remaining work for each of the 140 families beyond the pilot.

| Route | Families |
|---|---:|
| Reuse the existing base | 39 |
| Adapt existing parts or geometry | 57 |
| Compose from existing assets | 36 |
| Model a new base | 8 |

The manifest holds ten planned batches of 13–15 families in catalog order. Batch one is the 14 remaining architectural families. Bulk work starts after pilot approval. Confirm fit, collisions and variants as each family enters production.

The Godot probe resolved geometry for all 205 unique sources in the audit. Refresh the manifest and run the probe after editing the audit:

```powershell
py -3.13 -B tools/props/production/production.py
& $godot --headless --path . res://tools/props/production/audit_sources.tscn
```

## Review the pilot

Open the locally generated gallery at `.godot/prop-production/review/index.html`. Full-size images include neutral light, interior practicals or outdoor overcast, flashlight, collision overlays and a three-quarter detail. The left prop is a repository exemplar. The right prop is the candidate at the same world scale. The ruler is 1.75 m.

| ID | Base family | Candidate route |
|---|---|---|
| IND-03 | Electrical distribution cabinet | Reused switchgear with shared PBR materials |
| ARC-15 | Wall ventilation grille | Reused modular louvre |
| IND-01 | Industrial water pump | Reused fixed pump with a three-material palette |
| ENV-01 | Abandoned suitcase | Reused case with consolidated materials and the `quick_bag` loot profile |
| OFF-01 | Commercial photocopier | Reused copier with consolidated plastics |
| MED-02 | Laboratory centrifuge | Standalone Blender kit model based on the existing lab bench detail |
| LOG-03 | Industrial pallet jack | Reused modular pallet jack |
| OUT-04 | Portable water pump | Blender kit model with inlet and outlet markers |
| SUR-01 | Improvised workbench | Reused survivor workbench with a five-material palette |
| CLT-03 | Hand tool assortment | Blender kit group with a hammer, open spanner and screwdriver |

The art bible names the Phase 2 laboratory render as the approved look. The other captures use current repository assets as comparison exemplars. The reference roster spans eight categories. Map context captures live in `.godot/prop-production/maps/`.

Godot imported and measured all ten candidates within their assigned triangle and material budgets. Every declared collision box was found by the physics queries. The wall grille and hand-tool assortment have zero boxes by design. The compile check and the modular prop, kit, kit dresser and architecture suites passed. The broader run reproduced existing failures in the garage door, storefront shutter and window tests, plus the Perimeter scavenger-spawn count. Those failures also occur in a clean checkout of the starting revision.

The variant probe checked 22 pilot states, including the ten bases. All 22 resolved distinct appearances within their families and passed the individual collision-box queries. Eighteen states also met their geometry and material budgets. The manifest keeps the following four damage presets in the validation record for rework during variant production.

| Preset | Triangles | Limit | Material slots |
|---|---:|---:|---|
| Switchgear cabinet, burned and dented | 29,992 | 5,000 | 2 of 5 |
| Industrial water pump, broken and dented | 9,436 | 2,000 | 4 of 3 |
| Suitcase, broken and dented | 18,350 | 2,000 | 4 of 3 |
| Survivor workbench, dented alternate | 5,616 | 5,000 | 5 of 5 |

Record visual feedback before bulk production. The weighted acceptance threshold is 85, with zero critical defects. Scores run from 0 to 100 for `art_style`, `geometry`, `materials`, `scale`, `technical`, `optimization` and `gameplay`. The [art profile](../../tools/props/production/art_profile.json) defines the weights. Supply an object keyed by family ID with a `reviewer` and a `scores` object to `production.py --scores <file>` to calculate the screen. Developer approval is a separate decision.

## Rebuild and capture

Run these commands from the project root after setting `$blender` and `$godot` to the installed Blender and Godot console executables.

```powershell
py -3.13 -B tools/props/production/production.py
& $blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P tools/kit/blender/build.py -- --only laboratory_centrifuge,portable_water_pump,hand_tool_assortment
& $godot --headless --path . --import
$out = Join-Path (Get-Location).Path '.godot/prop-production'
& $godot --path . --position -4000,-4000 res://tools/props/production/review.tscn -- "$out/references" references
& $godot --path . --position -4000,-4000 res://tools/props/production/review.tscn -- "$out/review"
& $godot --headless --path . res://tools/props/production/review.tscn -- "$out/review" variants
py -3.13 -B tools/props/production/production.py
```

Append IDs such as `OUT-04` after the review directory to render a subset. Use a separate directory for a subset or a `--headless` technical check. The report records imported mesh counts, active materials, map resolutions, LOD surfaces, collision queries and per-capture draw calls and primitives. Map context can be recreated with the existing `tests/screenshot.tscn` raid views.

The `variants` probe writes `variants.json` beside the base report and returns a failing exit code when any preset exceeds its budget or fails another technical check. Run the manifest refresh afterward to capture the findings and list the technically eligible options.

The candidate scenes are in `scenes/props/production/`. Use `MapKit` with the new kit keys for batched map dressing. The scene for the suitcase includes its loot profile metadata. Use the existing `MapContainer` with the `suitcase` kind and `quick_bag` table when a placed suitcase should be searchable. The hand-tool group and wall grille are decorative. The listed variations point to existing registry options where available, and variant expansion follows base approval.

## Resume concept and blockout work

The companion `AI_Asset_Pipeline` workspace supplies the local SDXL and TRELLIS.2 graphs and Blender processor. Launch its `Start-Comfy.ps1` directly in a PowerShell session. `stage_ai.py` resumes from saved concept images, the selected image hash, the source GLB and the source-matched Blender candidate. It writes errors and stage attempts to `ai_evidence.json` and appends subprocess logs under `.godot/prop-production/ai/`. A failed stage can be retried by running the command again. Execution failures reach quarantine at the configured retry limit.

```powershell
py -3.13 -B tools/props/production/stage_ai.py OUT-04 --workspace $aiWorkspace --godot $godot
py -3.13 -B tools/props/production/stage_ai.py OUT-04 --workspace $aiWorkspace --godot $godot --image $chosenImage --reviewer $reviewer --note $reviewNote
```

Keep generated images, raw meshes and editable Blender blockouts in the companion workspace. The portable-pump trial produced four SDXL concepts, one reconstructed mesh and a processed blockout that imported in a disposable Godot project. The blockout failed the brief dimensions, and the source report flagged three non-manifold edges. The candidate in the pilot is a procedural kit model. This follows the repository's D7 rule for AI geometry while preserving the prompts, seeds, sources and logs for review.

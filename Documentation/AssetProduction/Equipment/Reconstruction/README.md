# Equipment reconstruction review

The [Field 07 Parallax](../Meshy/README.md) is the fixed benchmark. Use the [current art bible](../../../ArtDirection/LAST_HAUL_ART_BIBLE.md), [Station 07 desk](../../../Woodlands/station07/after-desk.jpg) and [quality checklist](../../QUALITY_CHECKLIST.md) with the comparisons below. This page records the original reconstruction pass. The owner has since approved the AK-47 pilot. The [collection review](../Atelier/Collection/README.md) records the current staging decision for the other eight.

## What to match

| Blender quarter | Godot at the desk |
| --- | --- |
| ![Unchanged benchmark in Cycles](quarter.png) | ![High preset in Station 07](entered.jpg) |

* **Silhouette and density.** The [visible assembly](assemblies.json) has 5,528 triangles across nine surfaces. Five surfaces have imported LODs. Long uninterrupted planes carry very few edges. Geometry clusters around openings, changes in depth and the curves nearest the camera. The [front view](front.png) shows the deliberate facets. Keep the silhouette legible in clay with the textures removed. Judge the width of a bevel by the moving strip of light it catches. Preserve planar faces between bevels.
* **Shading.** All nine surfaces have tangents and mapped normals. Use smooth normals around continuous curves and breaks at changes of plane. Check the highlight in both profiles and the player view for seams, pinches and ripples. Keep recess shadows local. The clay view should still distinguish adjacent layers.
* **Material boundaries.** The warm pale casing separates from graphite trim in the forest. Inside the office the same upper edges take on the lamp color. Keep that separation in each item's own palette. Use broad soft reflections on handled polymer, tighter highlights on exposed metal and directional grain under varnish. Keep paint and wood dielectric. Reserve the distinctive pale casing, gold lines and Eidolon typography for this design.
* **Maps and scale.** Start with one 2048² sRGB color map, a linear OpenGL normal map and linear packed occlusion, roughness and metallic channels in RGB order. Field 07 uses VRAM compression and mipmaps on all three. Across the complete packed image the 10th, 50th and 90th percentile green values are 0, 115 and 165 out of 255. Padding contributes to this distribution. Tune individual finishes in light. Match adjacent UV scales with a checker and allocate the clearest regions to the nearest player-facing surfaces. Preserve secondary UV masks for the material overrides.
* **Wear and small detail.** The short labels read in profile. They recede in first person while the changes of plane remain clear. Give ink, fine grain and rub marks texture space. Use shallow relief for larger seams that cast a shadow. Place short scuffs and lower roughness on exposed contact edges. Keep sheltered paint quiet. Check for reversed lettering and uniform bright outlines. Use marks tied to the item's own history.

## Repeatable review

1. Record the creator, source URL, rights, acquisition date and original file checksum in a per-item reference directory. Keep game renders separate. Resolve source uncertainty before using photographs to establish a real-world exterior. For fiction, compare two silhouettes against the item brief. Preserve a backup of the working files outside the import tree.
2. Start with a blank scene. Record the existing bounds, scene transforms, animation groups, attachment interfaces and runtime dependencies separately. Never import previous visual geometry into the authoring scene. Check clay against the reference framing before surface work. Preserve the game camera, animation parent transforms and public keys.
3. Set a budget from screen coverage and the [existing tests](../../../../tests/test_weapons.gd). The pilot needs 25,000–30,000 triangles in the standalone check and 15,000–30,000 in the default assembled check. Count visible surfaces, LODs and draw calls separately. Compare the actual player image and frame cost before spending extra triangles.
4. Follow the [capture sequence](../../../../.agents/skills/last-haul-realistic-weapons/SKILL.md) into new absolute folders for each revision. Use the same renderer, preset, weather, viewport, pose and build options for each pair. The [studio tool](../../../../tools/weapons/inspect_art.py) takes a Godot export and renders both sides, front, rear, top, quarter, two perspective views, clay and wireframe. Compare the five requested views to the photos independently of the art benchmark. Studio framing fits the subject. Use Godot to check projected size.
5. Run the [comparison tool](../../../../tools/weapons/compare_benchmark.py) for 10 studio and 12 gameplay pairs. Check the actual item in the HUD, animation pose and alternate preview log. Inspect inventory, pickup, third person, the nearest playable view and approach under contrasting light. Check the distance sweep, tests and timing distribution. Record differences and correct defects before repeating the review. An image count establishes coverage only.

### Preserve the game interface

The [baseline](interfaces.json) covers the default pilot and benchmark builds. Before replacing a source, run the [Godot review scene](../../../../tools/weapons/review.gd) with `--interfaces` and the item ID in a fresh external folder. For later items, retain the new entry alongside the original baseline entries. Keep earlier records intact.

```powershell
$folder = Join-Path $env:TEMP ("interfaces-" + [guid]::NewGuid())
.\Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tools/weapons/review.tscn -- $folder --interfaces rifle_ak47 rifle_parallax
```

This mode writes only `interfaces.json`. It records the combined visible bounding box in the model's local coordinates and hashes three inputs separately. These are the catalog weapon definition, the root's mount metadata and the paths and local transforms of non-mesh 3D nodes including hidden animation parents. It skips mesh export and material inspection. Two independent Godot runs returned identical files. A comparison test detected all 18 individual changes to the hashes and bounding coordinates across both records.

The full pass below reports `interface_changes` for each item. An empty object means these checks matched. A null value means the baseline is missing. Bounds deltas are current minus baseline in Godot XYZ order. Review any difference against the working backup, including changes from the importer. These are merged instance boxes and can overestimate the visible extent on rotated meshes. The checks cover the starting pose and default build only. Animation playback, alternate appearances, hidden poses, individual material slots and camera clearance still require separate review.

### Capture a full pass

Run the [capture script](../../../../tools/weapons/capture_review.py) from the repository root after Godot has imported the working assets. It uses the existing item loader and a temporary review profile. The example uses the Blender Python package with Cycles.

```powershell
$folder = Join-Path $env:TEMP ("equipment-" + [guid]::NewGuid())
uv run --python 3.11 --with bpy==4.3.0 --with 'numpy<2' --with 'Pillow>=10.1' python tools/weapons/capture_review.py $folder --godot .\Godot_v4.7.2-stable_win64_console.exe
```

Use a fresh output directory on every run. Add `--low --rain` for a contrasting pass. With Pillow installed, a Python interpreter without bpy can use `--blender` followed by the path to Blender 4.3. Once a replacement is integrated, add `--candidate ITEM_ID` to capture the benchmark and candidate together and generate paired images.

The script verifies [Parallax file hashes](parallax.json) before and after capture. For a photographic brief, store the originals under `references/ITEM_ID` beside a `sources.json` register using the pilot format. The script checks registered images for readability, provenance fields, matching dimensions and unique hashes. Verify subject coverage separately. Review logs and frames in the output directory. A successful run writes `coverage.json` with visual review pending. Missing, blank, duplicate or wrong-size frames and incomplete gameplay logs prevent that report.

## Benchmark run · 14 December 2026

Godot 4.7.2 Forward+, Intel Iris Xe, High at 1920 × 1080, native scale, VSync off, default Woodlands day, JSON round trip. The 150-frame viewport sample averaged 46.82 ms, with p95 79.69 ms, p99 166.92 ms and worst 183.62 ms. 149 frames exceeded 16.67 ms. CPU and GPU counters averaged 2.30 and 45.05 ms. The viewport reported 1,449 calls, 2,451,286 primitives, 493 MiB video and 355 MiB texture memory. This machine missed 60 FPS on High with the unchanged benchmark. These counters include the entire scene.

On the same GPU the [Low rain approach](approach-low-rain.jpg) shows stronger stair-stepping along the edges nearest the player while the broad color separation remains clear. The Low run used 67% internal scale at 1080p. It averaged 15.78 ms over 150 frames with p95 16.84 ms, p99 18.02 ms and worst 18.13 ms. Ten frames exceeded 16.67 ms. CPU and GPU averaged 1.39 and 15.06 ms. The viewport reported 819 calls, 1,164,636 primitives, 430 MiB video and 302 MiB texture memory. Weather and background workloads varied between runs. These samples cannot isolate the cost of any single change.

Each run produced 12 gameplay captures and 10 Blender 4.3 Cycles frames. Both logs recorded the reload pose and a grounded walk into the office. Visual spot checks covered studio profiles, front, rear, quarter, clay, wireframe, forest daylight, approach and the interior. All 12 benchmark files retained their starting hashes. Long sessions, other GPUs, fog, dusk and post-processing off remain unverified in this run.

Godot compiled 389 scripts with zero failures. The weapons, weapon_parts, attachments, parallax, inventory and thermal suites passed 8,491 checks. Navigation precision and synchronization warnings recurred. Shutdown reported 25 leaked objects, five resources in use and allocator pages in use. The asset catalog check reported zero errors and ten warnings. Comparison tests used a temporary duplicate of the benchmark to exercise all 22 paired outputs. Negative tests covered missing pose and write records, missing or duplicate photographs, a checksum mismatch and missing, duplicate, blank or incorrectly sized frames.

## Pilot references

**Blocked before modeling.** The available captions support general art research but do not establish a consistent variant across views. The group display is ambiguous. Treat the three files as research only. No previous mesh was used to fill missing reference coverage. No replacement has been modeled, integrated or accepted. Candidate-specific visual, animation, attachment, inventory and performance checks remain open.

The [source register](references/rifle_ak47/sources.json) records unmodified photographs for art review only. The publishers supply the subject names. The [Mikkeli](https://commons.wikimedia.org/wiki/File:7,62_RK_54_Kalasnikov.JPG) and [Hamina](https://commons.wikimedia.org/wiki/File:7,62_RK_62_ja_AK-47_RUK-museo.JPG) photographs by MKFI show museum displays. The [Haynes image](https://commons.wikimedia.org/wiki/File:AK-47.jpg) uses a white background. Lighting, cropping and exhibition context differ. These are separate sources with no shared accession record. The photographs stay outside the runtime assets.

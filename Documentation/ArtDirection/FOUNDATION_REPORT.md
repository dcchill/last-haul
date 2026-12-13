> Historical reference only. Use the [current art bible](LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Eden art foundation: verification and handoff

2026-12-07. **Foundation candidate implemented; acceptance and human visual approval remain open. No large-scale conversion is authorized.**

The production campus geometry, source map scenes, shared materials/shaders/imports and gameplay code were preserved. The playable development stage and material gallery are separate entry points. The authoritative bible is v4, with v3 retained in an archive and conflicting guides marked superseded. See [workflow and exact commands](FOUNDATION_WORKFLOW.md) and [visual review](FOUNDATION_REVIEW.md).

## Verified

- Godot 4.7.2 Forward+, Vulkan, Intel Iris Xe; Core i7-13700H; 1280?720 native rendering.
- Import completed. Compile: 282 scripts, 0 failures (baseline: 281, 0 failures).
- Existing Eden/Everglades production suites: 509 checks, 0 failures. These ran before the isolated changes; production map/render resources were not subsequently edited by this work.
- Foundation suite: 52 headless checks and 53 graphical checks, 0 failures. The graphical-only extra check verifies actual MultiMesh transform storage.
- Headless and graphical walkthrough smoke: real player moved 3.078 m with zero height drift; 50 doors; one sample container; door interaction and container search passed. Headless smoke intentionally omits graphical specimens/profile resources; the graphical smoke verifies those too.
- Asset/building validator: 16 self-checks passed. Two GLBs and three building specifications have warnings, no failures. [Machine-readable results](ASSET_VALIDATION.json) distinguish measured checks from human review.
- Frozen/shared SHA-256 manifest: 311 files, 0 changed. Includes every non-Everglades map scene/resource present in the manifest, project settings, shared PBR data/shader, ScreenFx, Zone and the Eden plan. The initial dirty worktree was preserved, not reset or committed.
- Eight matched views each for baseline/High/Low, plus daylight/interior family captures and effects-off views. Raw frame samples, scene audits and logs are in `C:/Users/dsmar/Documents/last-haul-art-evidence/`.

## Performance evidence

Each view warms 90 frames, then samples 180 uncapped frames with fixed seed 713 and fixed cameras. The stage has no combat AI or multiplayer, and the idle player's processing is disabled for captures. These are short render comparisons, not target-hardware certifications or stress tests. Other pre-existing editor/game processes were present on the development machine; this was not a controlled hardware lab.

Median / p95 frame time in milliseconds; median recomputed from the raw samples for consistent even-sample statistics:

| View | Baseline ms | High ms | Low ms | High vs baseline median |
|---|---:|---:|---:|---:|
| hq_facade | 7.19 / 7.86 | 9.35 / 9.79 | 6.18 / 6.70 | +29.9% |
| hq_interior | 9.34 / 9.77 | 12.35 / 13.29 | 8.85 / 9.35 | +32.2% |
| botanical_paths | 7.04 / 7.52 | 8.87 / 9.25 | 5.83 / 6.36 | +26.0% |
| visitor | 9.21 / 9.51 | 12.46 / 12.84 | 9.69 / 20.32 | +35.3% |
| contamination | 5.19 / 5.47 | 6.88 / 7.26 | 4.29 / 7.66 | +32.5% |
| surface_close | 9.70 / 10.12 | 12.31 / 12.69 | 8.72 / 10.18 | +26.9% |
| equipment_scale | 9.07 / 9.50 | 11.57 / 12.13 | 8.14 / 9.11 | +27.5% |
| hq_lab | 8.05 / 8.47 | 10.56 / 10.81 | 7.39 / 9.64 | +31.1% |

High sampled 15.30 seconds in total, excluding warmup/loading. High snapshot video-memory counter reached 868.7 MiB; static-memory counter reached 214.9 MiB. These are reported engine counters, not OS-wide peaks.

High adds roughly 2?3 ms per view compared with the legacy baseline. Low recovers most of this cost by disabling AO, bloom and volumetrics and reducing shadow/light distances. The data is consistent with an effects/shadow cost; without GPU timestamps it does not isolate each cause. Changed sunlight direction also changes shadow-pass draw counts. Low's visitor p95 spike remains an observed outlier, not a discarded sample. Rendered primitive/draw-call counters and raw FPS estimates are in each JSON; primitives include rendering passes and must not be called unique visible triangles. CPU/GPU timing breakdowns are unavailable. No GTX 1060 / RTX 3060 / 4070 / 4090, 1080p/1440p/4K, AI combat or multiplayer performance claim is made.

## Visual assessment and open acceptance

Reviewed actual HQ exterior, atrium, lab, visitor interior, botanical paths, character/weapon, contamination, close-range framing, effects-off and material-gallery renders against the Eden HQ/greenhouse references. The candidate keeps the intact weathered HQ, garden paths and public conservatory identity. Warm sun/concrete and cool shadows replace the uniform grey treatment; nearest mipmaps preserve a pixelated environmental response. Legacy vegetation density, character/weapon materials and alpha foliage are not converted. The gallery is a studio family test, not a finished gameplay interior.

The weakest sample is contamination: the reused root model still reads as cut timber despite two material treatments. It is explicitly a stand-in, **not a passing infected growth asset**. The contract's bounded-iteration rule stops further blind rematerialing; the next art step needs a reviewed silhouette/reference and an authored or adapted biological mesh. Membrane is a provisional selective glass-shader variant, not approved tissue. Shimmer during a moving first-person route, dusk/fog target readability and final alpha coverage need further review. No broad asset migration has begun.

Source scale/UV/normal measurements pass for the AK-47 (2928 triangles) and scavenger (5548 triangles). Exceptions remain: scavenger exceeds the 5000 target but fits the 8000 soft maximum; weapon has 31 surfaces and needs draw-call review; character/weapon PBR, LOD deformation and attachments have not been reconverted. Source kit/architecture budgets remain unchanged for frozen content. Scene audits mark merged building meshes for per-source-module review rather than pretending whole buildings fit module ceilings.

## Existing QA findings and engine limitations

Map QA on production Eden found five floating lily-pad reports, no other findings in the scoped report. These source nodes were unchanged. The generator places water at y=0.24 and lily pads at y=0.27; the support checker reports the floor beneath the water. The rendered water-house evidence and source explain why these are likely water-support false positives. **No waivers were added and QA is not reported as clean.** Full details are in `map_qa/report.md` and `report.json` in the evidence folder. Do not move the pads or change the checker just to erase findings.

Baseline and final runs report shutdown ObjectDB/resource leaks (3 resources still in use; the benchmark also reports 7 texture RIDs/32 ObjectDB instances, matching its baseline). A separate production screenshot harness also emitted a RenderingServer shutdown diagnostic. Existing navigation voxel precision and synchronization warnings persist. These are retained as limitations, not hidden by log filtering. No new script/runtime error occurred in the final graphical benchmark runs. Headless dummy-renderer material diagnostics were resolved by separating physics smoke from renderer-backed visual checks.

MultiMesh duplicate/buffer conversion was abandoned after two headless approaches could not establish transform correctness. The original dummy renderer itself returned identity; the unchanged batch passed in graphical Godot. Existing batches retain their resources and transforms. Any later conversion needs its own renderer-backed test.

## Files changed by this batch

- `tools/art_direction/`: benchmark and gallery scenes; benchmark controller; opt-in material library and quality profile; geometry/scene audit; asset/building spec; read-only Python validator; generated Godot script UIDs.
- `tests/test_art_direction.gd` and UID; one suite registration added to the already-modified `tests/run_tests.gd`.
- `Documentation/ArtDirection/`: authoritative bible, v3 archive, supersession banners in geometry/material/lighting/performance standards, workflow/progress/review/report, machine-readable asset report.
- Supersession notes added to the already-modified `CLAUDE.md`, `Documentation/README.md`, legacy `Documentation/art-direction.md` and `Documentation/design/01_ART_DIRECTION_BIBLE.md`. Existing unrelated text retained.

No production map, asset model, source texture/import, shared shader/material definition, project renderer, gameplay implementation or approved floorplan was changed by this batch. No downloads, paid generation, source asset rebuilds, Git cleanup, commits or rollout occurred.

## Required next decision

Review the Eden material/lighting direction in [matched renders](FOUNDATION_REVIEW.md). Approval is the contract's human gate before any large-scale conversion; do not treat numerical tests or this report as approval. The biological stand-in and remaining review warnings prevent claiming complete acceptance. A later rollout requires a separate approved goal, as the contract specifies.

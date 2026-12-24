# Weapon rendering and PBR fidelity overhaul

## Progress, 2026-12-24

M0 inventory, M1 source recovery, M2 shared corrections and M3 catalog rollout are implemented and validated locally. M4 regression and performance verification includes the full default catalog, production captures and matched GPU benchmarks. The original FBX and material maps were supplied during the review. The source renderer's lighting remains unavailable. The request uses the original comparison images under `~/Downloads/Last_Haul_Weapon_Rendering_Goal_and_Reference_Photos/`.

Baseline revision `d77055cd`. Godot 4.7.2 Flatpak, Forward+ Vulkan, RTX 4090, NVIDIA 620.85.02. Uncommitted Woodlands regional work was present throughout. The studio uses the same assembled models and FIELD OS preview as production. Captures and machine-readable reports are in `~/.cache/weapon-overhaul/`.

- `catalog.csv`, `catalog-final.csv` and the repository [catalog review ledger](RENDERING_CATALOG.csv) identify 25 weapons and 145 attachments, 256 GLB/SCN sources, 62 unbound sources and 261 source/variant rows. The ledger separates binding and geometry parity checks, default visual screening, source geometry flags, original-source availability and remaining review. The evidence paths are relative to the local capture directory.
- `catalog-before/` contains the successful baseline of all 170 defaults. The five views per default include both profiles, studio quarter and detail, and FIELD OS. `source/` compares native imported PBR on SLR, its loose magazine, and Parallax to the equipment finish layer under the same camera.
- The SLR matches the supplied comparison silhouette and current catalog identity `rifle_slr`. The old M4 ID migrates to it. The source screenshot's camera, assembly and light rig differ, so the source comparison is qualitative.
- The existing SLR conversion derived metallic response from encoded specular bytes using an arbitrary linear rescale. Its runtime finish also mixed the resulting map with fixed material profiles. Removing runtime response profiles and switching to native PBR made the coated receiver and magazine darker and produced a glossier grip in the studio. Removing only the SLR near-black lift also darkened several markings. Both isolated interventions were rejected.

### Measured import issue

The decoded 2048² source and imported top mip were sampled at the same 4,096 locations per map. Godot's low-quality RGB VRAM codec produced measurable color shifts and scalar errors in the dark SLR sheets. A Godot-imported BC7 copy improved the measurement with the same dimensions and mips.

| Map | BC1 mean RGB absolute error | BC7 mean RGB absolute error |
| --- | --- | --- |
| Upper receiver color | .03293 / .01949 / .03331 | .00226 / .00039 / .00430 |
| Upper receiver packed data | .00276 / .02102 / .02759 | .00301 / .00122 / .00995 |
| Magazine packed data | .00295 / .02650 / .02923 | .00362 / .00226 / .00682 |

The magazine green peak error fell from .263 to .020. The receiver normal is already BC5, with mean XY error .00378 / .00416. The shader reconstructs Z. No normal-map import change is indicated by this test.

The three pilot import settings were promoted from a targeted Godot import in a disposable project using the same relative paths and UIDs. The promoted source texel measurements reproduced the BC7 result exactly. The `promoted/` studio captures match the local BC7 substitution in `bc7-preview/`. The improvement is subtle in the final image. Every texture remains GPU-compressed and mipmapped. The three 2048² images add 8 MiB of resident texture data when all are loaded. No mesh or source pixel changed. The source settings and original import configuration are preserved in the repository and `pilot-import-backup/` respectively.

### Recovered original material workflow

The owner supplied `~/Downloads/ar-15-slr.zip` (SHA-256 `6e055c5a008ab3f77776e1480839c7affd0b172c682e608185a6e6b0880d0144`). The original diffuse, glossiness, specular and DirectX normal files match the installed pre-conversion textures: for the six sampled major sheets the old JPEG decode differed by about one or two 8-bit codes per channel from the documented conversion. The archive contains duplicate bullet and silencer entries. The final silencer entries match the existing converted art and the redundant retired materials were excluded from the live rollout.

The original upper receiver's measured specular F0 median is .027 and p90 is .032. The magazine and pistol grip have typical dielectric F0 around .04, with higher reflectance confined to some magazine areas. The legacy runtime mixed the receiver's approximate metallic fraction with a fixed .67 metal response and .57 weight. This flattened the distinction between coating, exposed substrate and polymer. The new offline conversion decodes source diffuse/specular into linear light, derives roughness from glossiness, estimates metallic fraction and preserves the residual dielectric response. It uses the existing packed map's red channel for Godot's dielectric specular amount. The source lacks AO on these original sheets. Green and blue remain the glTF roughness and metallic bindings. Newer SLR upgrades retain their original native ORM materials. See the [source manifest](armory/slr_source_materials.json), [converter](armory/specgloss.py) and [equipment routing](../../scripts/art/equipment_surface.gd). The source convention follows [Khronos' archived material specification](https://github.com/KhronosGroup/glTF/blob/main/extensions/2.0/Archived/KHR_materials_pbrSpecularGlossiness/README.md) and [Godot's dielectric F0 implementation](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_rd/shaders/scene_forward_lights_inc.glsl).

The candidate's uncompressed source F0 mean absolute error ranges from effectively zero to .00088 on the 16 live sheets. The existing normal maps, geometry, UVs, pivot markers, animation and fit data are retained. The source conversion is reproducible without regenerating geometry. Blender 5.3.1 extracted the original 137 material/object rows, but its triangle-array hash differs from the earlier registered Blender extraction. The live geometry is preserved. The Blender MCP connection was unavailable, so a standalone source material reconstruction was rendered in Blender and its packed file was reopened successfully (112 objects, 48 packed images). This uses the original FBX and source-derived material values under a local studio rig. It cannot establish identical Sketchfab presentation. The `slr-source-blender/` folder contains the stills and packed scene.

`slr-source-candidate2/` contains matched controlled views showing clearer localized highlights and material separation while retaining the original dark coating. `badlands-slr-sunlit-before/` and `badlands-slr-sunlit-source/` compare the actual inspection animation at the same sun angle. The recovered candidate shows stronger controlled fastener and grip highlights and restored dark-black material variation. The full Badlands candidate and baseline contain both world representations, inspection, reload, ADS, movement, night, flashlight and pickup. The candidate was also evaluated in shade and remains appropriately dark. The 32 changed source maps retain the existing dimensions, UIDs, GPU texture formats and mipmaps. Original data and importer outputs are preserved in `slr-production-before/`.

### Other import groups

The cached GPU texture probe covered 340 source dependencies across the complete catalog and first-person hands. No missing or unverified texture paths were reported. Nine Zenit-only normal maps were incorrectly imported as BC1 RGB textures. Staged BC5 normal imports reduced the mean tangent-channel errors from .016–.035 to .003–.007 and visibly cleaned up angled slot highlights and machining marks. The full group adds 6 MiB when all nine maps are resident. The corrected fitted AK capture includes the factory, scoped, Zenit and scoped Zenit variants. A stale review recipe selected a retired side mount, so it was updated to the supported B13 mount and retested with zero capture failures.

Thirteen selected high-error packed textures across the Zenit set, three PMAGs and VZOR-4 were staged and compared. Green roughness error fell from .024–.045 to .001–.005 on the selected maps. The Zenit and VZOR close-ups preserve fine machining and highlights, and the PMAG variants retain their existing visual identities. The combined codec residency cost is 10.67 MiB if all thirteen are loaded. The source SLR maps were reviewed separately. The probe reports zero remaining BC1 normal-only dependencies. The initial gloves color and roughness were already BC7 with low reconstruction errors and the skin was lossless. The source hands have no associated skin normal map. The observed extra brightness is consistent with direct illumination and the authored texture. A source-backed hands material change was not established.

### Regression and existing limitations

- The initial gameplay suite had one failure in the version-6 save test. It reproduced with the pre-change project and traced to Flatpak reusing PID 3 and the same test profile/journal path. The runner now gives each test profile a unique token. The isolated migration test passed all four assertions. The final weapon, attachment, inventory, Parallax, thermal, AR equipment and compile suites passed 94,603 checks. Additional scavenger gear, grips, third-person, AR display/sensor and inventory suites passed 11,272 checks. The source material routing test passed 155 checks.
- Material suite: 26,331 checks, seven existing failures on Redline clothing and Rook ammunition finish bindings. Catalog check: zero errors, 16 existing review warnings. Scale check: 170 items, zero unreviewed changes. Navigation, Linux latency-upscaling and shutdown resource diagnostics also occurred.
- The first Woodlands review encountered district installation errors during concurrent regional development and inherited a third-person preference. Those timings were excluded. The final Woodlands review used the first-person camera explicitly and completed the Station 07 route without district installation errors.
- Original source maps were independently recovered for six live source/binding rows. The remaining 193 live rows have project material assets and checked bindings; independent original-render presentation is unavailable. The 62 unbound source rows are outside the active catalog and have no gameplay view to approve. See the ledger for source geometry, partial LOD and other existing review flags. The original SLR archive did not establish redistribution rights. It and all external reference photographs remain local.

## Catalog and representation results

- The full final studio and FIELD OS run captured all 170 registered defaults with zero failures (850 images). The camera and material rig match the baseline. All 170 runtime geometry fingerprints, triangle counts, surface counts, tangents and LOD counts match. There were zero missing runtime materials. There are 17 existing partial-LOD default assets covering 21 surfaces, and source geometry diagnostics flag 59 live source/variant rows for collapsed UV area, degenerate faces or both. These were present in the original geometry and remain documented in the ledger.
- Of the 850 matched default images, 766 are byte-identical. The differences affect 17 IDs, including the VZOR-equipped GHM9 and QBZ-97. All default models were screened in the nine catalog sheets in `contact-sheets/`. The QBZ-97 source body map is nearly full metallic, including surfaces that should read as polymer. Its existing explicit material fallback remains recorded. Native substitution on 11 representative existing PBR groups did not establish a general visual improvement. See `native-risk-review/`.
- The 145 attachments completed mounted and detached previews with zero failures. The 18 selected higher-risk IDs completed color, condition and fitted-build tests with zero capture failures. The actual Badlands raid rendered all 25 default guns in first person, chase and profile views and verified a save round trip for each. The same weapon loader supplies both player and NPC equipment, and the scavenger gear suite passed.
- The final SLR entered Station 07 in Woodlands with no district installation error after the parallel regional work advanced. Direct daylight, inspection, reload, ADS, walking, night, flashlight and floor pickup are present in the final Badlands and Woodlands capture folders. Whiteout and Everglades rain captures exercised other active regional light profiles. Woodlands Low ran at its 0.67 internal scale. The first-person and third-person hand texture probe covered 343 dependencies with zero missing maps, including the active survivor's body/arm material, shared gloves and first-person skin. Both glove maps are already BC7, the first-person skin is lossless, and the body normal uses BC5. No authored first-person skin normal exists in the project.
- Baked candidate icons for the 16 IDs with changed detail views, checked both sizes, and retained three PMAG icons and the GHM9 icon because their actual grid/examine differences were imperceptible. The 12 visibly affected SLR/Zenit/VZOR IDs received 24 targeted icon updates with identical dimensions, transparent padding and retained original import UIDs. The QBZ-97's default sight changed only as a small fitted detail; its icon is retained. The paired candidate icon sheet is in `contact-sheets/icons-candidate.jpg`.

## Performance evidence

The isolated benchmark projects freeze the same Badlands map snapshot, item, insertion, sun direction, camera and graphics settings. The before copy restores the original SLR import settings and equipment shader. The after copy uses only the reviewed SLR material and texture-import changes. Godot samples three 30-second intervals after deployment and warm-up. The following values are the medians of the three run statistics at 1920 × 1080 output on the RTX 4090.

| Preset / internal scale | Mean frame time before → after | Median frame | p95 frame | Mean CPU | Mean GPU | Calls | Texture memory |
| --- | --- | --- | --- | --- | --- | --- | --- |
| High / 1.0 | 4.645 → 4.467 ms | 3.332 → 3.032 ms | 12.013 → 12.922 ms | 1.046 → 1.073 ms | 2.542 → 2.519 ms | 1422 → 1422 | 1536.95 → 1544.95 MiB |
| Medium / .77 | 3.385 → 3.955 ms | 2.868 → 2.942 ms | 6.016 → 9.816 ms | .825 → .911 ms | 2.038 → 1.999 ms | 1071 → 1071 | 1499.57 → 1507.57 MiB |
| Low / .67 | 2.940 → 2.735 ms | 2.676 → 2.547 ms | 4.405 → 3.940 ms | .601 → .560 ms | 1.246 → 1.223 ms | 657 → 657 | 1465.39 → 1473.39 MiB |

The median visible primitive totals are identical at every tier. The measured texture and video memory increases are exactly 8 MiB, matching the three reviewed SLR BC7 maps. GPU render cost did not increase and CPU render cost changed by less than 0.1 ms. High and Medium wall-clock p95 exceeded the investigation threshold. Run-to-run variation was substantial and other local Godot regional captures were active during parts of the benchmark series. The subsequent controlled repeats below resolve the initial wall-clock variance. Raw samples, camera transforms and startup diagnostics are in `benchmark-before/`, `benchmark-after/` and `benchmark-{low,medium}-{before,after}/`.

The isolated 960 × 512 studio used three warmed 15-second samples with 29,000–33,000 frames per sample. Its median GPU render time was .1464 → .1442 ms, median CPU render time .0595 → .0601 ms, and total calls/primitives exactly 21/94,429 in both cases. Texture residency increased from 498.12 to 506.12 MiB. The studio p95 wall time was .756 → .800 ms. The isolated GPU measurement provides evidence that the new material source branch does not increase sustained render cost. The populated raid comparison is reported below. Raw studio reports are in `benchmark-studio-before/` and `benchmark-studio-after/`.

The repeat High-preset run used the ordinary Badlands low-population raid instead of the empty encounter fixture. Both builds used the same insertion, FOV, camera and climate. The following table gives medians of three 30-second runs. The final sample includes a matching 56 MiB increase in both builds from ordinary raid streaming.

| Metric | Before | After |
| --- | ---: | ---: |
| Mean wall frame time | 4.424 ms | 4.353 ms |
| Median wall frame time | 3.161 ms | 3.467 ms |
| p95 wall frame time | 12.077 ms | 10.448 ms |
| Mean viewport CPU render time | 1.030 ms | 1.026 ms |
| Mean viewport GPU render time | 2.497 ms | 2.597 ms |
| Draw calls / primitives | 1422 / 18,775,009 | 1422 / 18,775,009 |
| Median texture memory | 1645.07 MiB | 1653.07 MiB |
| Peak sampled texture memory | 1701.08 MiB | 1709.08 MiB |

The repeat High wall p95 improved 13.5%. GPU render cost rose .100 ms, within the .3 ms investigation threshold, and CPU render cost was effectively identical. This ordinary AI-enabled raid establishes matching streaming behavior and the expected 8 MiB source texture delta. After timing, the harness equipped a real Scavenger with the same SLR and captured it alongside the player in both builds. Both hands-to-weapon representations and held models were visible. Raw timed samples and NPC screenshots are in `benchmark-live-before/` and `benchmark-live-after/`.

The Medium repeat was run serially with no concurrent Godot regional captures. The revised sampler records viewport CPU/GPU per-frame p95 as well as wall time. Both projects used the same first-person camera and the original .77 render scale.

| Metric | Before | After |
| --- | ---: | ---: |
| Mean wall frame time | 3.648 ms | 3.577 ms |
| Median wall frame time | 3.038 ms | 2.945 ms |
| p95 wall frame time | 6.982 ms | 7.085 ms |
| Mean viewport CPU render time | .864 ms | .855 ms |
| CPU render p95 | 1.596 ms | 1.591 ms |
| Mean viewport GPU render time | 2.115 ms | 2.002 ms |
| GPU render p95 | 2.697 ms | 2.357 ms |
| Draw calls / primitives | 1071 / 16,103,886 | 1071 / 16,103,886 |
| Texture memory | 1499.57 MiB | 1507.57 MiB |

The initial Medium wall-clock p95 increase did not reproduce. The controlled repeat shows +1.5% wall p95, −5.3% mean GPU, −12.6% GPU p95 and effectively unchanged CPU p95, within the stated investigation thresholds. The High ordinary raid repeat and Medium serial repeat resolve the two earlier p95 investigation flags. Taken with the Low and isolated studio runs, these results meet the measured performance budget on the RTX 4090. The 8 MiB pilot increase is below the texture-memory investigation threshold and the entire targeted import group adds at most 24.67 MiB if all changed maps are resident. Lower-tier GPU hardware, the unavailable Linux native latency-upscaling extension and a high-population stress fixture were not measured. Raw samples are in `benchmark-medium-recheck-before/` and `benchmark-medium-recheck-after/`.

The final recovered-source conversion was regenerated in a new directory; all 32 textures reproduced byte for byte. The final cached audit rechecked all 343 texture dependencies after incorporating imported artifact hashes, with zero missing or unverified paths. The dry-run normal import migration plans no further changes. The final material suite repeated the seven pre-existing Redline cap/wrap/glove and Rook ammunition failures exactly, with no additional failure.

## SLR pilot visual scorecard

Reviewer: Codex, 2026-12-24. The source-based local candidate is evaluated against the original comparison, recovered source reconstruction and the current Parallax studio/held model. The [original Field 07 reference](../../Documentation/AssetProduction/Equipment/Meshy/preview.png) and the current Parallax detail comparison are in `contact-sheets/source-benchmark.jpg`. The source recovery retains the existing assembly, with 100,007 visible triangles and 19 normal-mapped surfaces equipped. All 19 have imported tangents and LODs. The original source geometry has seven degenerate faces and 0.002% collapsed UV area, with no newly observed shading defect. The game source geometry is retained.

| Criterion | Score / 100 | Evidence |
| --- | ---: | --- |
| Concept resemblance | 96 | Original SLR silhouette, receiver details, stock and magazine retained; matched sunlit inspection, side/reverse/quarter views. |
| Geometry and shading | 92 | Original assembly fingerprint and tangents/LODs retained; normal relief and slot boundaries visible under directional light. |
| Material realism | 92 | Original specular/gloss recovery, controlled specular response, improved packed texture decode, dark coating and molded surfaces differentiated. Some BC1 source-map quantization remains. |
| First-person fidelity | 92 | Badlands direct and backlit inspection, Woodlands Station 07, nighttime/flashlight, Whiteout and Everglades; hand and weapon pose verified. |
| Arsenal consistency | 93 | Matched Parallax and whole catalog views, all default and mounted models reached production preview. |
| Rendering efficiency | 85 | Identical geometry, calls and passes; 8 MiB increase from selective BC7; steady-state renderer and repeat p95 results meet the investigation thresholds. Lower-tier GPU hardware unavailable. |

Weighted local review result: **92.6/100**. The source improvement is retained. Source redistribution terms and existing catalog source/LOD flags remain open for release review.

## Reproduction

Use the installed Godot command in place of `godot` where needed. The debug scripts are outside the production rendering path.

```sh
python tools/weapons/audit_art.py
python tools/weapons/fidelity_audit.py --output "$HOME/.cache/weapon-overhaul/catalog.csv"
python tools/weapons/pbr_audit.py --output "$HOME/.cache/weapon-overhaul/pbr-maps.json" --godot 'flatpak run org.godotengine.Godot'
godot --path . --resolution 960x540 res://tools/weapons/fidelity.tscn -- "$HOME/.cache/weapon-overhaul/current" rifle_slr rifle_parallax part_mag_slr
godot --path . --resolution 960x540 res://tools/weapons/fidelity.tscn -- "$HOME/.cache/weapon-overhaul/source-current" rifle_slr rifle_parallax part_mag_slr --source-materials
godot --path . --resolution 960x540 res://tools/weapons/fidelity.tscn -- "$HOME/.cache/weapon-overhaul/specular" rifle_slr --pass=specular
godot --path . --resolution 960x540 res://tools/weapons/fidelity.tscn -- "$HOME/.cache/weapon-overhaul/normal-mip2" rifle_slr --pass=normal --mip=2
godot --path . --resolution 960x540 res://tools/weapons/fidelity.tscn -- "$HOME/.cache/weapon-overhaul/direct" rifle_slr --light=direct
godot --path . --script res://tools/weapons/pbr_texture_check.gd -- res://assets/weapons/slr/upper_receiver_orm.jpg
godot --path . res://tools/weapons/raid_review.tscn -- "$HOME/.cache/weapon-overhaul/raid-current" rifle_slr studio roundtrip
```

The texture audit hashes the GLB-resolved texture paths, source files, import settings, imported texture artifacts, project settings, probe and Godot version. It samples only changed inputs on repeat. Keep the per-path RGB or RG measurements, bindings and capture logs with the local review. Compression errors are screening evidence. The studio channel passes show decoded base, metallic, roughness, AO, tangent normal and specular inputs before the procedural finish and lighting. `--light=direct` and `--light=ibl` isolate the studio illumination. `--shadows`, `--ssao`, `--agx` and `--mip=N` provide controlled diagnostic settings. Judge the final material under matched light and the actual assembled game view before applying further import exceptions.

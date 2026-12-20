# Last Haul PBR pilot pipeline 1.1

Apply the mandatory [architecture and environmental loot standard](../../Documentation/ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

This CLI produces reviewable external texture packs. Existing game files remain the authority for geometry, animations, game state and material slot names. Start with the [captured pilots and validation ledger](../../Documentation/AssetProduction/PBR/README.md), [art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md), [wear standard](../../Documentation/ArtDirection/MATERIAL_STANDARDS.md) and [quality gates](../../Documentation/AssetProduction/QUALITY_CHECKLIST.md).

## Setup and first run

Use the repository root and a local Python 3.12 environment with [these dependencies](requirements.txt). The tested Windows installation had Blender 5.3.0, Ucupaint 3.0.2 under the user extension repository, Material Maker 1.8, InstaMAT Studio 3.2.0.0 and the repository's Godot 4.7.2 console binary. The Blender adapter checks the major and minor version. Other version pins document the tested configuration. Overrides are trusted executable paths in LH_BLENDER, LH_GODOT, LH_MATERIAL_MAKER and LH_INSTAMAT. Launch only trusted binaries and extensions. Blender starts without file autorun and imports local GLBs only.

```powershell
$factory = 'tools/asset_pipeline/cli.py'
python $factory doctor
python $factory inventory --dry-run
python $factory materials list --search aluminum
python $factory build-materials --changed
python $factory prepare --asset lamp
python $factory texture --asset lamp
python $factory validate --asset lamp
python $factory preview --asset lamp
python $factory compare --asset lamp
$job = (Get-Content staging/asset_pipeline/latest/lamp.json -Raw | ConvertFrom-Json).job
python $factory report --job $job
python $factory batch --class vehicles --dry-run
python -B -m unittest discover -s tools/asset_pipeline/tests -v
```

Doctor can launch an export and Blender. Its import list reports completed jobs. Validate performs the actual Godot smoke test. For the helmet run the normal project import first if the game class cache is stale. Graphical preview needs a Vulkan desktop session. The small offscreen window is positioned outside the desktop. Review the local images before approving anything.

## Checkpoint M4 wear study

The [Checkpoint study](../../Documentation/AssetProduction/PBR/Checkpoint/README.md) now exercises the shared [atlas generator](atlas.py) through the same CLI as the seven pilots. Its game comparison is review-only. It has no approval or publish path. The [1.1 visual checks](../../Documentation/AssetProduction/PBR/Wear/README.md) include the mixed metal and polymer atlas, a handlamp and a molded case.

```powershell
$factory = 'tools/asset_pipeline/cli.py'
python -B $factory prepare --asset rifle_m4_carbine
python -B $factory texture --asset rifle_m4_carbine
python -B $factory preview --asset rifle_m4_carbine
python -B tools/asset_pipeline/checkpoint.py woodlands
python -B $factory compare --asset rifle_m4_carbine
```

Preview runs the import check when needed. The Checkpoint studio adds the opposite profile, fine detail and inventory to the neutral, grazing and approach frames. Woodlands captures the same player pose before and after applying the overrides. The comparison sheet includes the additional views as they become available. The original `checkpoint.py build --seed 7401 --strength 1.25` and `checkpoint.py studio` commands remain available. Strength now controls edge wear independently of scratch density.

## Reusing the wear pass

Use the [registry entry](pilots.json) as a template for another reviewed, opaque asset. Choose `atlas` for a full three-map bake over existing artwork. Keep the lighter `overlay` route for the audited handlamp. A study can set `review_only` to keep it out of the release flow and the seven-pilot booklet.

1. List exact GLB material names under `slots` and assign each one `metal` or `polymer` in `substrates`. Use one shared set of three RGB PNG files beside the GLB, all at the requested size. The generator reads base color, +Y normal and packed ORM from the glTF material bindings. Reserve `basecolor.png`, `normal.png` and `orm.png` for generated files. Transformed UVs, transparency, separate AO files and incompatible texture sets require another route.
2. Inspect UV0, the original normals and any markings. The default allowances for collapsed UV triangles and negative normal Z pixels are zero. For audited exceptions only, record the observed counts in `collapsed_uv_limit` and `negative_normal_limit`. Collapsed triangles contribute no coverage. The staged copy normalizes the corrected vectors. The same positive-Z and unit-length tests still apply to every output. A source AO mismatch fails validation, including on a manual Studio return. Asset-specific allowances never carry to another brief.
3. Set history, faction and environment for the intended level of handling. The atlas uses dust and moisture. Its substrate and color come from the source artwork and declared slots. Scale and corrosion controls are unavailable on this route. Use `density` for the number of grouped scores, `degrees` for their dominant angle and `edge` for broken edge highlights. Tile recipes use physical `scratch_mm`. An authored atlas has uneven UV density, so the same control is relative to the 0.38 reference at 2048 pixels. Check it against the closest game view.
4. Inspect under more than one light. Intact flats should separate groups of fine scratches. Metal can show isolated bright chips. Polymer should burnish without a metallic reveal. Check letters by eye, especially monochrome artwork. Color-based protection only detects saturated transfers. Compare approach, inventory and player frames wherever available.

```powershell
python -B $factory texture --asset rifle_m4_carbine --force --history service --set density=0.65 --set edge=0.8
python -B $factory preview --asset rifle_m4_carbine
```

Version 1.1 changes the generator cache key. Run `prepare` with the desired seed and overrides for a new build before using 1.0 jobs. Earlier folders and their review evidence stay in staging. The job report records map hashes, corrected atlas counts, actual import format, dimensions, before/after frame measurements and the texture memory delta. Review memory includes the baseline textures still resident alongside the overrides.

## Inputs and routing

[The pilot registry](pilots.json) is the allowlist. Read the briefs and the referenced approved images before adding a variant. The inventory scans scenes and model containers, so a discovery row can be a resource or a scene referencing other rows. A matching name alone supplies no evidence of rights. Keep externally sourced references in the approved catalog, check the original licence and record any required credit before reuse. Only local documentation references and project assets are used in this pilot.

For a future asset, work in metres in an original Blender source, export a reviewed GLB with explicit material slots, preserve its import settings and add a brief. Include embedded resources or sibling PNG/JPEG images. Unsupported external buffers, absolute URIs and external image directories need an adapter review. Run one job per finish. The category selects the budget and typical route, the policy controls actual binding. Select these with the nearest camera, material complexity and UV consumers in mind. A human still sets the brief, references and slot exceptions. The CLI cannot infer safe bindings for arbitrary game shaders.

| Policy | Scope and reason |
|---|---|
| tile | Opaque legacy surfaces with metre or repeated UVs. Original markings on other slots survive. Kestrel uses local projection for paint, derivative curvature and local cavity tone. |
| detail | Reuse the original textured or transparent material. Change roughness and, on suitable UVs, tangent normals. Collapsed rig UVs suppress the normal override. |
| overlay | A reviewed existing atlas with artwork, AO, roughness, metal and normal data. Add one compact mask. The lamp adapter assumes the audited double-sided, opaque ORM convention. |
| atlas | Bake base color, normal and ORM over one reviewed opaque atlas. Keep shared geometry, original AO and material factors. Use explicit metal and polymer assignments. |
| shell | Existing steel helmet only. Keep the current inventory shell mesh, shader and material codes. The GLB is its source companion. |

The working GLB is byte-identical to the original. A separate SHA-256 covers its import sidecar. The geometry report counts primitives, local bounds, normal validity, UV bounds, signed area, estimated density and a conservative overlap test. No runtime unwrap, vertex split or re-export is performed. The signed-edge raster reconnects identical positions within a primitive, ignores open and non-manifold edges, and marks both sides of a UV split. Its contact proxy uses the central region along the longest local axis. Review the geometry mask before accepting any reveal. The grid test cannot certify island padding, coincident surfaces or tangent continuity. Never use it as sole clearance for asymmetric text.

## Recipes and maps

Edit [the recipe table](recipes/library.csv), [shared ranges](config.toml) and [surface generator](materials.py). Family and ID select the substrate, coating, orientation and manufacturing details. The exposure values mean dust, moisture, iron oxidation and frost. Maintenance modifiers and history change wear intensity without adding insignia or changing weather systems. Physical tile sizes are authoring targets. Existing atlas scale and tiling remain subject to the asset's own UV contract.

```powershell
python $factory texture --asset medical_case --force --history neglected --seed 211 --set density=0.75 --set grime=1.1
python $factory preview --asset medical_case
```

The versioned [grain project](recipes/grain.ptex) exports with the [Material Maker CLI](https://rodzill4.github.io/material-maker/doc/command_line.html) and [Blender preset](https://rodzill4.github.io/material-maker/doc/export.html). Only the verified nonconstant PNG drives the generic breakup term. The EXR remains in staging. The deterministic CPU layer generator handles family effects and provides its own fallback pattern. Blender imports the four principal maps using the installed [Ucupaint](https://ucupumar.github.io/ucupaint-wiki/) operators and saves a packed editable working file. A native Principled material remains available and is used when layer import fails. The editable import represents one flattened layer on a representative surface. The source of the individual procedural effects is Python. Rebuild maps after editing source. Changes painted in Blender are not automatically exported.

Each job writes lossless PNGs. Base color is sRGB. Normal uses tangent +Y. Roughness, metallic, AO, height and wear are linear. ORM stores AO, roughness and metal in RGB. Neutral AO is white where the runtime UVs cannot take a valid bake. Wear RGB means chip potential, abrasion and static dirt. Baseline contamination is independent of the runtime condition. Height is offline only. The runtime list selects the small subset actually bound. All review imports use mipmaps. The atlas route verifies desktop GPU compression and the Checkpoint game adapter reads the imported S3TC textures. Other review routes use lossless mode. Validate other renderers separately. Independent channels stay in staging.

Hero and condition jobs create a duplicate of the largest selected Blender object. A temporary UV layer and four-sample CPU Cycles AO bake belong only to BAKE_ONLY. Never feed atlas_ao.png to the source UVs. The duplicate is hidden in the working file. This proof does not generate high-poly geometry or a cage.

## Studio handoff

The installed Studio executable alone cannot establish SDK entitlement. [Vendor licensing](https://instamaterial.com/) distinguishes automation and SDK plans. Confirm the account's current eligibility, contractual automation rights and the [Pioneer credit requirements](https://instamaterial.com/2025/04/10/can-the-pioneer-license-be-used-for-commercial-projects/) with the operator. The pipeline does not assume a revenue threshold, read credentials, activate a licence or invoke private interfaces. No automated SDK backend has been verified.

```powershell
python $factory texture --asset kestrel --studio --force
python $factory resume --asset kestrel
python $factory resume --asset kestrel --fallback
```

The first command stops at AWAITING_STUDIO. The second looks for a completed return. Use the third only to proceed with the automatic alternative. Find the job under staging/asset_pipeline/jobs via latest/kestrel.json. In the [Studio workflow](https://docs.instamat.io/en/Products/InstaMAT_Studio/Creating_a_New_Project), use studio/input/model.glb and the exact slot list from brief.json. Keep reference files internal. Keep a copy of the Studio project alongside the handoff. Export to studio/return at the specified square size with the eight filenames from the contract, including separate grayscale channels and an RGB ORM. Preserve the source UV layout and +Y convention. The AO atlas is a reference for its named working copy only. Include rights.json with confirmed set to true, license naming the verified plan and attribution containing the applicable credit or verified exemption. These are operator attestations. Resume validates maps and imports them into Blender. It does not verify legal terms. Run preview and inspect every channel.

## Runtime condition

[runtime/condition.gd](runtime/condition.gd) is an opt-in event adapter. Use one adapter per mask, pass the model, stack, shared linear mask and enabled flag on equip, spawn, inspect or condition change. An unsupported renderer, absent mask or disabled flag keeps the original material. It reads the armor maximum and instance durability, guards finite values and clamps the ratio. The staged variant appends a small [fragment block](runtime/wear.gdshaderinc) to the known loot shader. Only the float item_condition varies per instance on Forward+. [Godot per-instance uniforms](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/shading_language.html) leave the shared textures unchanged. Recheck the extension whenever the base shader changes. The fixed seed belongs to the authored mask because the transient stack UID cannot provide persistent variation. Repair reduces only the extra wear. No save fields, user settings, per-frame updates or game hooks were introduced.

## Job safety and recovery

* PENDING records a new job. PREPARED has copied inputs. BAKED records the Blender result. TEXTURED contains verified maps, working file and hashes. AWAITING_STUDIO pauses for a return. VALIDATED confirms the isolated [Godot import](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html). NEEDS_REVIEW holds matched renders. FAILED retains diagnostics. APPROVED, PUBLISHED and ROLLED_BACK are explicit operator actions.
* Check latest and the per-tool logs. Resolve E_MISSING with a trusted override. For E_PRESSURE or E_DISK free resources and retry. For E_TOOL check the offending process log, driver and project compile status. Use resume to recheck a checkpoint and validate, then preview. For E_STALE, E_SOURCE or E_HASH investigate before starting a new prepare --force. Use texture --force for a new tool attempt. Previous job directories remain intact. Stop a foreground job with Ctrl+C. A single OS lock serializes expensive CLI work and is released on process exit. Timeouts get one retry. Invalid output never publishes.
* Where nvidia-smi is available, the admission check uses device-wide free memory and estimated cost with a 65% ceiling and at least 4096 MiB free. This is a preflight estimate. It cannot cap allocations inside external applications. Without NVIDIA counters the pipeline uses serial execution, CPU baking and small previews. Check available system RAM before large builds. Reclaim only completed cache directories in ignored staging after archiving working files, licence records and any rollback manifests. No automatic deletion runs.
* The publish command accepts only an approved review token. After a human and art review, the operator runs approve with --asset, --token from compare, --reviewer and --rights recording actual distribution clearance. Then publish with the same --asset and --token. A new version directory under assets/pipeline is renamed into place with selected maps, importer settings and bindings.json. Existing scenes are untouched. Assigning a pack to a live consumer requires separate review. A review token detects drift and provides no authentication. Protect the local workspace accordingly.
* Use rollback --asset ID with optional --job JOB to withdraw that exact pack into its job archive. Remove any later external references in a separate reviewed change first. Unexpected files or edited textures block rollback. No version control commands are issued. Preserve staging for published work.
* Run python tools/asset_pipeline/evidence.py to regenerate the staged review booklet once all seven jobs have matched previews. The --documentation flag refreshes the internal evidence under Documentation. The operator review is separate.

## Future batches

Start with the [discovery summary](../../Documentation/AssetProduction/PBR/discovery.json). Inventory by container can undercount code-built assets and overcount scene references. Cross-check the existing asset audit, loot manifest and material consumers. Begin with one reversible Woodlands kit or prop family. Evaluate a bunker interior and one loot family, then test fitted clothing, character animations and vehicle surfaces. Keep weapon and attachment atlases separate from shared tiles. Check Whiteout snow and Everglades moisture independently. Use each map's own lighting and gameplay paths. Review credits, shader compatibility, icons, LODs and in-raid timings before expanding a class. Batch supports discovery only.

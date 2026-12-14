# Last Haul exterior art studio

Codex operates these tools from the repository root. All modeling, material work and rendering run locally. The [pilot review](../../../Documentation/AssetProduction/Equipment/Atelier/README.md) and [collection review](../../../Documentation/AssetProduction/Equipment/Atelier/Collection/README.md) record the decisions and unresolved checks. The tools produce nonfunctional exterior game artwork. Only an independent project copy receives staged files.

## What drives the work

1. Inspect the local [photo register](../../../Documentation/AssetProduction/Equipment/Reconstruction/references/rifle_ak47/sources.json) and [owner selections](../../../Documentation/AssetProduction/Equipment/Reconstruction/references/rifle_ak47/supplied.json) at full size. [pilot.json](pilot.json) assigns one role per distinct photograph, pins its digest and describes what is unknown. The owner files live in the reference folder or `Design References/gunref`. Use the photographs privately. A missing or changed file requires a new evidence review.
2. Check the [approved Field 07 views](../../../Documentation/AssetProduction/Equipment/Reconstruction/README.md), [Woodlands](../../../Documentation/Woodlands/README.md) and [Station 07 desk](../../../Documentation/Woodlands/station07/after-desk.jpg). [field07.json](field07.json) records what to compare. The measurement step adds the benchmark hashes, triangle counts, texture sizes and channel percentiles to `profile.json`. The benchmark supplies a standard for finish, shading, edge definition and detail density. Each new item keeps its own appearance.
3. Take only the game envelope, node layout, transforms, material keys and routing from the existing item. [package.py](package.py) reads the JSON header of each GLB for this contract. The art scene starts empty. Codex authors the visible contours in [pilot.py](pilot.py) and small relief in [relief.py](relief.py). This is a scripted art workflow that requires visual judgement for each new subject.

## One pass in PowerShell

Use a working checkout with the existing Godot 4.7.2 imports, editor caches, photo files, project textures and test fixtures. Allow room for a disposable project copy. The local environment here has uv, Python 3.11, bpy 4.3.0 with Cycles, NumPy 1.x and Pillow. The graphical capture step needs a GPU and a desktop session. The default engine is the repository's `Godot_v4.7.2-stable_win64_console.exe`. Both sandbox and capture commands accept `--godot` with an alternate executable path.

```powershell
$work = Join-Path (Split-Path -Parent $PWD.Path) 'last-haul-staging/atelier-new'
$tool = 'tools/weapons/atelier'
$py = @('run','--offline','--python','3.11','--with','bpy==4.3.0','--with','numpy<2','--with','Pillow>=10.1','python','-B')
uv @py "$tool/test_atelier.py" -v
uv @py "$tool/sandbox.py" $work prepare
uv @py "$tool/capture.py" $work baseline
uv @py "$tool/build.py" $work clay01
```

Check the exit status of each command. Prepare requires a new external folder. It backs up the working artwork with SHA-256 verification, writes an inventory there, imports the copied project, records the initial assembly and loose versions, and exports the approved benchmark for review. Capture the baseline before changing the copy. Keep `originals/`, `originals.json`, `before/`, `baseline/`, `profile.json` and `sandbox.json` together. Only the disposable `game/` directory receives staged replacements.

### Review the clay first

Open both profiles, both ends, the two obliques, both alpha masks, `reference.png` and `difference.png` in the image viewer. [studio.py](studio.py) uses a fixed AgX exposure and three area lights. [evidence.py](evidence.py) aligns masks by length, preserves aspect ratio, rejects clipped candidates and writes overlap plus lost and added pixels. Orange indicates a photo-only area and green a model-only area. Check background visible through gaps and bright highlights by eye. There is no automatic overlap threshold for artistic approval.

Codex records an observation, decision and actual filenames for each entry under `gates` in that pass's `review.json`. Keep `evidence` untouched. Use `pass`, `fail` or `pending`. Include the files listed by `BLOCK_VIEWS` for each clay decision. For example, a right-side entry can read

```json
{
  "status": "pass",
  "observation": "The side relief appears on this profile and remains offset in the rear view.",
  "views": ["right.png", "rear.png"]
}
```

If any view is unavailable, leave its gate pending. When a defect is visible, record its location and cause, revise the relevant region and build a new pass with a fresh name. The detail command verifies the approved files, the current evidence and envelope, then rebuilds the coarse recipe and compares it to the reviewed Blender vertices. Changes beyond a tenth of a reference pixel require another clay review.

### Finish and validate a reviewed pass

```powershell
uv @py "$tool/build.py" $work finish01 --from-block "$work/clay01"
uv @py "$tool/roundtrip.py" "$work/finish01"
uv @py "$tool/sandbox.py" $work inspect finish01
uv @py "$tool/capture.py" $work finish01 --extra
uv @py "$tool/report.py" "$work/finish01"
```

* [forms.py](forms.py) checks manifold edges, orientation, degeneracy, plane breaks and side membership. Each region records one of symmetric, asymmetric, partially symmetric or unverified. Only explicitly approved symmetric regions may receive symmetric treatment. The checker counts unmatched vertices including multiplicity and makes no automatic correction. Inspect both sides independently.
* [surfaces.py](surfaces.py) bakes the photo-derived wood grain and material response across a shared atlas. Read `maps.json` for coverage, overlaps, grain attribution and per-finish roughness percentiles. Three 2048² PNGs carry sRGB albedo, OpenGL normals and linear occlusion/roughness/metal. UV2 carries wear and cavity. Check chip scale, sheltered planes and highlights at camera distance.
* `study.blend` is the editable scene saved before the temporary light rig. The writer batches by game node and finish and indexes only identical corners. [roundtrip.py](roundtrip.py) reads the four GLBs back, expands indices and compares all triangle corners, positions, normals, tangents, both UVs and region membership with the packed Blender scene. Keep the full `assets/` hierarchy. All four GLBs use relative references to the three PNGs.
* [sandbox.py](sandbox.py) verifies staged paths, imported payloads and import settings, compares interfaces and measures all five color configurations. Inspect `import.log`, any `recheck.log`, `compile.log`, `tests.log`, `measured.json` and `interface_changes.json`. Read shutdown diagnostics even when tests pass. Use `inspect finish01 --resume` only for an interrupted inspection of an unchanged import before captures are sealed.
* [capture.py](capture.py) re-renders the actual Godot assembly in Cycles. It runs the project's [Woodlands player review](../raid_review.gd) with an in-memory serialization round trip, checks the pose and interior location, pairs ten studio and twelve gameplay frames and compares distance sweeps. The tool waits for the tablet to open fully before capturing inventory, then waits for it to close. It checks the active camera and hidden first-person model for both chase and profile. `--extra` adds Low rain, an alternate appearance in rain and the reverse selection order. Repeat the command to collect outstanding extra sets. Interrupted logs need separate inspection. Keep failed output and use a fresh pass for corrections.
* Open the 22 full-resolution pairs, the extra frames, the nearest and farthest complete LOD comparisons and both distance CSVs. Check the HUD, occupied area, finish separation, local wear, motion poses, world drop, inventory and Station 07 approach and interior. The slider in `review.html` compares the saved baseline with the candidate. The pairs compare Parallax with the candidate.
* Fill the detailed gates with inspected observations and relative files from `REQUIRED` in [report.py](report.py). Include further evidence as appropriate. Run `uv @py "$tool/report.py" "$work/finish01" --check` again. It verifies hashes, checks the technical evidence and returns 1 while a gate is open. `status.json` lists the blockers. A successful review means ready for owner review. Keep all results in staging until approved.
* To share an offline copy with the project owner locally, run `uv @py "$tool/report.py" "$work/finish01" --bundle "$work/finish01.zip"`. This writes and verifies a new archive, including the current hold status, packed scene, four GLBs, maps, camera comparisons and review data. Raw reference photos, caches and logs remain in the private workspace. Extract the whole folder before opening the gallery.

## Resume or extend

Reuse a reviewed clay directory for finish-only revisions. Preserve old reviews so that each change has a specific visual reason. [subject.py](subject.py) describes the pilot. [collection.py](collection.py) declares seven further families with eight playable defaults. The two service editions share a scene and texture atlas. To inspect the second in the saved study, hide the first edition and show the second in the viewport and render. The shared regions stay visible. The exporter selects each edition explicitly.

## Review a collection

Start from a fresh external sandbox as above and retain the earlier pilot package. Keep the engine, test fixtures and supported import settings consistent across passes. Record the active field of view in `camera.json` beside `sandbox.json` before the baseline. The station copy uses a separate user directory. The example matches the camera used on 14 December. Run each step after checking the preceding result.

```powershell
Set-Content "$work/camera.json" '{"fov":100.0}' -Encoding Ascii
uv @py "$tool/stage_collection.py" $work baseline
New-Item -ItemType Directory -Path "$work/bounds"
Copy-Item "$work/original-art/metrics/interfaces.json" "$work/bounds/interfaces.json"
uv @py "$tool/collection.py" $work clay01 service
```

Use the supplied image register and check both registered masks for a photo study. A single projected view cannot resolve depth or the opposite face. For a fictional design, compare separate clay treatments with `--alternate` and record the preferred contour. Inspect both profiles, the ends and the perspective view for each item, including both service editions. Record the five visual decisions and evidence in each item's review file. Keep evidence hashes intact.

```powershell
uv @py "$tool/collection.py" $work finish01 service --base clay01
```

Review the packed scene, component report, map coverage, reloaded mesh checks, surface crops and full views. Record the chosen pass for each family in `passes.json`, for instance `"service": "finish01"`. The other keys are `quarry`, `lodge`, `settlement`, `farm`, `harbor` and `pine`. Each key selects its own reviewed folder. The Galil study has a separate atlas so earlier optional variants retain their materials. No prior mesh supplies vertex data to these generators.

```powershell
$pilot = Join-Path (Split-Path -Parent $work) 'atelier-01/candidate'
uv @py "$tool/stage_collection.py" $work pack --pilot $pilot --passes "$work/passes.json"
uv @py "$tool/stage_collection.py" $work install
uv @py "$tool/stage_collection.py" $work audit
uv @py "$tool/stage_collection.py" $work preview
uv @py "$tool/stage_collection.py" $work studio
uv @py "$tool/stage_collection.py" $work capture
uv @py "$tool/stage_collection.py" $work sweep
uv @py "$tool/gallery.py" $work
```

The packer checks the active catalog, reference and scene digests, UV coverage and readback of each GLB. Installation imports textures before geometry, checks the actual editor cache and regenerates both icon sizes. Review the import logs for dependency warnings. After a changed texture UID, rebuild affected scene caches in the sandbox and check again. A completed import can resume with `bake`. To replace a previous package, retain it beside the new collection and specify its absolute folder with `install --previous`. Keep old logs and captures separate whenever the artwork, camera or renderer changes.

Open `review.html` locally. Compare the studio, two sides, Station 07, motion, inventory and distance views. Use the wipe to check a fixed player camera. The paired plates place Parallax on the left. Inspect performance samples alongside the unchanged reference. Keep coverage, material, framing and frame-time judgements separate in the review notes. The gallery and launchers make no release decisions. Backups, working studies, raw photographs and the playable copy stay outside the game tree.

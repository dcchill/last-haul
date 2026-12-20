# Environmental Detail Generator

Apply the mandatory [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

[Compare the four raids](compare.html) · [Measurements and visual checks](results.md) · [Decision coverage](coverage.md)

The project ships a small **opt-in** set of reversible building finishes. In Graphics choose **Building weathering → Low or High** before deploying. Off is the default. The enabled pilots cover Meadow Cabin in Woodlands, Family Cabin in Everglades and B04 in Whiteout. The fourth comparison applies the western airbase profile to Warehouse A in a separate Terminal review. It has no published raid override.

## Artist workflow

1. Open the Godot project and the **Environmental detail** bottom panel. Choose a map, or open a saved scene and choose **edited scene**. Discovery lists eligible roots. Use **Selection** on a building or enter a name or path wildcard such as `Settlements/*Cabin`. An empty filter includes all eligible shells. A batch replaces the destination bundle. Stage changes under a separate name if retaining a previous selection.
2. Choose the climate, usage, occupation, seed and condition. Presets reset the five sliders to their approved weights. These are relative intensities from 0 to 100. They do not describe structural integrity. Recent abandonment is the default. Select a layer and set gain to 0 to disable it, 1 for the profile value, or up to 2 for emphasis.
3. **Bake preview** runs the compiler. For saved static scenes, **Before** and **After** toggle temporary, unowned preview meshes. The scene retains its source geometry and materials. Mask views isolate convexity, recesses, sky, moisture, reach, cavity and coating loss. With a 3D node selected and the panel visible, choose a brush and click an exposed face to add a local volume. Review the JSON, set the brush back to off and bake again. Radius is the half-width of a box in metres. Mask strength takes the gain control clamped to 1.
4. For procedural maps, the plugin runs a separate headless build synchronously. **Compare raid** starts an off-screen game process. Inspect the JPGs and timing JSON under `temp/peds/editor/<map>/` when it finishes. Runtime-only buildings accept the same masks through JSON. The first building is used for comparisons. The pilot views are fixed. Other shells get an approximate camera from their bounds, overridable with a route. For streamed interiors, first arrange a loaded sector in a dedicated review scene.
5. Use **Lock / unlock** and bake to retain selected contributions from the previous result. A locked building retains its whole previous record. **Regenerate layer** starts from the last recipe and adjusts only the chosen gain. Other changes need a regular bake. Locked contributions require a compatible source. Revalidate and unlock after a geometry change.
6. **Copy recipe** exports the input JSON. **Publish** writes the zone resource and paired manifest into `addons/peds/published/`. **Rollback** disables the pair. The editor registers brush, preview and publication changes in its undo history. Stop a running raid and start a new one to pick up a different publication. Keep published results in version control for long-term history.

## Unattended use

Run from the repository root with an imported project. The included Windows console build or a matching Godot 4.7 executable works. The Python driver auto-detects the console build. Its asset step also needs Blender with Python and the existing [asset pipeline](../../tools/asset_pipeline/) dependencies.

```powershell
python -B tools/peds/pipeline.py assets --blender "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
python -B tools/peds/pipeline.py build
python -B tools/peds/pipeline.py capture
python -B tools/peds/pipeline.py report --strict
python -B tools/peds/pipeline.py audit
```

Use `audit` to check retained pilot receipts, dependencies and regression data without running Godot. Use `all` to run the asset, build and capture sequence or `--maps woodlands whiteout` to limit it. Asset builds use deterministic project-authored data. Generated textures, geometric templates and the shared detail resource are included. Building generation and validation work headlessly. Actual timing, screenshots and shader compilation require a rendering device. The strict report exits nonzero for an incremental budget overrun. A hardware target miss is counted separately. Run on an otherwise idle machine before release.

```powershell
$engine = ".\Godot_v4.7.2-stable_win64_console.exe"
& $engine --headless --path . res://tools/peds/generate.tscn -- res://tools/peds/examples/woodlands.json res://tools/peds/examples/station.json res://tools/peds/examples/sector.json
& $engine --headless --path . res://tools/peds/verify.tscn -- res://temp/peds/cabins.res res://temp/peds/station.res res://temp/peds/sector.res
& $engine --headless --path . --editor --quit-after 120 -- --peds-editor-test
```

The generator also accepts pilot IDs `woodlands`, `everglades`, `whiteout` and the test-only `terminal` warehouse. Each writes `temp/peds/<id>.res`. An explicit JSON recipe can select any eligible building, POI or entire map. Use one argument per job. Read the per-job completion lines and check the process exit code. See [the example recipes](../../tools/peds/examples/).

| Recipe field | Meaning |
|---|---|
| map, scene, select | Zone ID, optional res:// path to a static scene or imported GLB, and case-insensitive name/path wildcard. Use a custom ID for standalone scenes. |
| output | A .res under res://temp/peds/, res://addons/peds/examples/ or res://addons/peds/published/. Only published zone filenames are loaded in raids. |
| action | bake by default. discover lists paths. validate reads the resource and checks its manifest. rollback and redo rename the resource and manifest together. layer requires an existing output plus layer and value. Restore a disabled bundle before replacing it. |
| seed, condition, channels | Integer seed, pristine / maintained / occupied / neglected / abandoned / derelict / war-damaged, optional wear, damage, growth, dirt and debris overrides. |
| climate, environment, wind | woodlands / everglades / whiteout / western_airbase. Override dust, moisture, iron and frost within 0–1. Wind is the horizontal bearing in radians from +X towards +Z. |
| usage, rooms | auto or residential, commercial, industrial, medical, military, research, flooded, fire-damaged, helix-contaminated. Map room paths relative to their building to usage values. Commercial floors receive stronger traffic polishing. Industrial surfaces can collect oil. |
| faction | neutral, survivors, jcc, redline, eidolon. Maintenance affects dirt, debris, repairs and markings. Structural damage stays independent. |
| layers, layer_seeds, locked_layers | Gain by layer, optional salts for physical distribution or corner choice, and a list of locked effects. See the [ordered layer list](../../addons/peds/profiles.gd). |
| masks, exclude | Ordered boxes in building metres [minimum X, Y, Z, width, height, depth]. Each mask has box, type and value from 0 to 1. Use weight, add, subtract, protect, damage, fire, repair, helix or flood. Exclusions take bare boxes. Protection wins. |
| overrides | Exact building path to replacement fields. A building can set locked to true. Nested maps replace the parent field. |
| materials | Slot name or unnamed mesh path to concrete, brick, metal, wood, plaster, marking or preserve. Check the manifest for inferred families, scores and skipped shells. |
| grade, vegetation | Optional local ground height override and an array of local XYZ plant anchors. Defaults use the map survey and available regrowth data. |
| importance, budget, refresh | Relative importance 0.25–2, maximum physical candidates per building up to 128, and forced analysis refresh. |
| route | Array containing the title and two or three arrays of local camera XYZ followed by aim XYZ. |

For a one-layer change, save the following as a new job and pass its path to the generator. Use the same output with action validate, rollback or redo for lifecycle operations.

```json
{"map":"woodlands","output":"res://temp/peds/cabins.res","action":"layer","layer":"water","value":0.7}
```

## Authoring and runtime boundaries

* [Compiler](../../addons/peds/compiler.gd) finds MapBuilding, Cove lots, Station 07, tagged Node3D roots and standalone static scenes. Tag additional roots with `peds_building` and architectural MeshInstance3D children of MapBuilding with `peds_shell`. Attach a local AABB named `peds_exclude` to protect a child. The Woodlands and Whiteout builders reconstruct visual batches off-tree.
* [Geometry](../../addons/peds/geometry.gd) welds positions at millimetre precision across slots. It filters angular changes, follows planar neighbors, and samples floors, terrain, roofs, lateral enclosure, handles, glazing and drainage. Four float vertex channels carry signed distances, clearance, exposure, contact, cavity, local position, usage, runoff and room/surface variation. Coverage follows source topology. Four supporting lines fit per triangle. Very large, irregular panels and unmatched T-junctions need inspection. Brush and history volumes use two float texels per box with a limit of 16,384 rows per bundle.
* Geometry, context and tool revisions key a SHA-256 cache under `.godot/peds/`. The compiler reuses unmodified buildings and reapplies profiles. Manifests record sources, classifications, weights, statistics, dependencies and a file digest. Godot subresource identifiers can differ across saves. Compare seeds, arrays, placements and per-building hashes for repeatability. The file digest verifies one saved pair. Regenerate after source edits, including same-bounds geometry changes that cheap runtime checks cannot detect.
* [Blender](../../tools/peds/fracture.py) builds four clipped corner templates and bevels rubble, paint, glass, spalls and splinters. [Corner substitution](../../addons/peds/corners.gd) only fits verified UV-free, solid, flat-shaded rectangular modules. Other surfaces retain their silhouettes. For a separate solid module, pass `-- source.glb new.glb` after the script in Blender background mode. This exports a duplicate of the largest mesh with a localized cut, bevel and edge sidecar. Inspect it as a visual variant before use. It never replaces collision.
* [Placement](../../addons/peds/placement.gd) checks candidate normals, swept contact at nine points, protection, surroundings and local clearance. Splinters, vines, roots, rebar, leaf litter and ice use shared geometry from [the library builder](../../tools/peds/library.gd). Per-kind limits, physical footprints, a half-metre separation and 12 m cells bound density. Rebar requires deep damage and a corresponding substrate pocket. Terrain that lacks plant data needs explicit anchors for roots.
* [Material processing](../../addons/peds/weather.gdshaderinc) uses shared [packed masks](../../tools/asset_pipeline/peds.py). It adds a finish to supported project shaders or adapts opaque StandardMaterial3D shell finishes. The adapter uses UVs or the dominant planar projection for the box-built Cove surfaces. Existing custom PBR shaders retain their projection. Transparent, emissive, animated and incompatible slots stay outside automatic finishing. The standard adapter targets the project's ORM layout. Inspect unusual channel mappings or multi-pass imports separately.
* Distance reduction starts with near parallax below 7 m and relief normals fading over 6–16 m. Decals fade from 13 m on Low or 26 m on High. High detail batches fade around 29 m. The shader transitions to macro color over 40–90 m and fades that out over 120–350 m. Existing host visibility ranges still apply. Low uses two weather texture reads, a smaller decal allotment and no small mesh batches. The same baked corner silhouettes survive on both tiers.
* [Runtime](../../addons/peds/runtime.gd) installs after raid insertion and listens for Whiteout sector events, thermal ticks and cosmetic impacts. It stores originals for rollback. It creates no collision bodies, navigation changes, inventory, saves or simulation updates. Snow on authored ledges remains controlled by Whiteout. The latest static impact is a transient shader parameter. HELIX masks carry no infection, damage or hazard logic. No environmental detail data is sent over the network.

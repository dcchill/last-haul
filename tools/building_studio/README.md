# Last Haul Building Studio

Apply the mandatory [architecture and environmental loot standard](../../Documentation/ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

> Use the Woodlands checkpoint for structural scale, trim, thresholds, lighting, wear and gameplay review of new building exports. See the [current art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md).

Standalone Windows application, using the repository's Godot 4.7.2. Authority: [master specification](../../Documentation/development/LAST_HAUL_BUILDING_STUDIO.md). Resume development from [implementation progress](../../Documentation/development/Building%20Studio/IMPLEMENTATION_PROGRESS.md); consult the [repository audit](../../Documentation/development/Building%20Studio/REPOSITORY_AUDIT.md) before integrating game code.

Phase 03's geometry and material baseline is user approved. Phase 04 is in progress: independent levels, stairs, ladders, linked shaft openings, six roof families and intersecting sections, architectural members and five foundation kinds. Remaining advanced architecture and Phases 05-10 remain in scope; no production asset is self-approved.

From the Last Haul root:

```powershell
# Run independently of the game or Godot editor.
./Godot_v4.7.2-stable_win64_console.exe --path tools/building_studio

# Independent headless tests, including the actual game's source catalog contract.
./Godot_v4.7.2-stable_win64_console.exe --headless --path tools/building_studio --script res://tests/run_tests.gd -- "--game-root=$((Get-Location).Path)"

# Graphical launch/capture; use an existing absolute output directory.
./Godot_v4.7.2-stable_win64_console.exe --path tools/building_studio -- --capture=C:/absolute/path/phase01.png
```

Tests emit a machine-readable `RESULT` and a nonzero exit code on assertion or incomplete-test failure. Also inspect the output for `SCRIPT ERROR` / `Parse Error`; Godot can log runtime errors without a failing process status. Pass `--report=C:/absolute/path/results.json` after `--` to persist the report. This is a test interface, not the production CLI from Phase 09. No Python packages or network are required to operate Studio.

The `.gdignore` at this project's boundary prevents the main game scanning its scripts/resources. The standalone project uses explicit preloads, not game `class_name` registrations. Its own root still loads and runs normally. Source code and generated outputs are separate; `.godot/`, `builds/` and temporary files are ignored.

## Blueprint contract

`core/blueprint.schema.json` is JSON Schema 2020-12. The GDScript validator implements exactly the keywords present in that bundled schema; the keyword-coverage test rejects additions without runtime support. `x-reference` is a Studio annotation enforcing typed ID references in addition to standard JSON Schema constraints. The current format is v2, adding optional typed `room_id` links on slabs/ceilings. The explicit v1-to-v2 migration changes only the version and retains IDs/source values; a historical fixture tests this. Loading accepts v1/v2 and rejects unregistered versions without mutating source. The GUI protects a migrated original and requires saving a new copy. Raw validation/saving expects current v2 data. Future schema changes require explicit fixture-tested migrations; LDLayout/ArchAssembly JSON is not silently imported.

Global IDs remain stable across save/load and must be unique across the building and all source collections. Units are `meters`; coordinate convention is `x_east_y_up_negative_z_north`. Floorplan coordinates are `[x,z]`; elevations use +Y. Seed is an exactly representable JSON integer (±9,007,199,254,740,991). The current architectural slice is deterministic and uses no random variation. Repeated generation compares semantic geometry/normal/UV arrays. Later procedural variation must consume the stored seed with an owned RNG.

`levels`, `vertices` and `walls` establish the shared graph. Walls reference two same-level vertices. Rooms reference ordered, oriented wall loops, deriving their room polygons from the same graph. The adjacent-room regression stores two rectangles using seven walls. The Phase 02 editor resolves coincident points, shared spans, partial collinear overlaps, T-junctions and angled crossings. Room boundaries follow graph splits. Source validation alone does not prove manifold or playable geometry.

Source collections also cover openings, slab/ceiling polygons with holes, foundations, vertical circulation, roofs, structure, material profiles, conditions, furnishing, element locks and anchors. Typed fields establish identities, units and links; feature-specific `parameters` and manual `overrides` remain JSON data and gain detailed constraints as each subsystem is implemented. Profiles in documents are source descriptions, not implicit material approval. No generated meshes or validation/approval claims are embedded in the source model.

Loading returns a result and replaces the UI document only after successful validation. Saving validates first, writes and flushes a same-directory `.tmp`, then commits with rename. A failed write/rename retains the original; a failed rename retains the temporary for recovery. There is no delete-before-rename fallback. Tested on the local Windows filesystem; crash/power-loss durability on every filesystem is not established. Phase 02 adds timed autosave and explicit recovery, described below. Save copies outside bundled app resources; the app file dialog confirms replacement of an existing file.

## Asset integration contract

`integration/last_haul/contract.json` lists required game catalogs and resources. `game_assets.gd::inspect(absolute_game_root)` checks project identity, engine version, catalog shape, kit model paths, material physical repeat values and albedo/normal/ORM source files, including shared wear and rust dependencies. It returns counts and actionable missing-path errors. Only the generated base architecture count is reported; authored drop-ins are discovered/merged by ArchCatalog in the game, and are not claimed by this source inspector.

Target `res://` paths resolve inside the selected **game** root, never the Studio resource root. Source paths cannot traverse outside that root. Catalog inspection executes no game scripts and changes no assets. The separate export action below intentionally starts the target engine and builds a generated preview-resource cache. Catalog existence alone is not evidence of shader appearance or approval.

In Phase 03, reuse appropriate Arch geometry/component machinery in the target game's resource context, or implement a tested explicit bridge; do not transplant scripts with unresolved `res://`, autoload or global-class dependencies. The prototype export must load in an isolated real-game scene. It must preserve material keys/channels/repeat scale, static collision metadata, game-compatible doors and relevant anchors. No runtime Studio dependency. Phase 09 completes dependency closure, transactional packaging, catalog and developer approval/invalidation. No packaged Windows executable or export preset is claimed in Phase 01; the standalone project runs directly with the verified Windows Godot executable.

## Layout editor (Phase 02)

Run the standalone project with the command above. Choose New for an empty layout, or Open for a Studio blueprint. Choose Room and drag a rectangle, or Wall and drag any segment. Both tools edit the same graph; adjacent rooms reuse their shared wall. Rectangle drawing is the initial GUI room tool; arbitrary angled walls and saved concave room loops are supported by the model. Polygon room drawing remains a later authoring tool; the core model already retains concave loops.

Select by clicking a vertex, wall or room interior. Shift-click adds/removes selections. Drag to move; edit coordinates, wall height/thickness or room purpose in the inspector. Apply transform moves or rotates the selected graph around its shared vertex centroid. Duplicate copies selected rooms/walls and their openings with a +1 m X/Z offset. Delete removes selected source records; referenced elements refuse deletion rather than deleting their dependents. Shared vertices move all connected walls. V2 room-linked slabs/ceilings follow graph edits and are removed with their room. Explicit unlinked plates, envelope footprints, furniture and anchors remain independent source. Room deletion keeps the shared graph.

Snap defaults to 0.25 m, accepts another spacing and can be disabled. Middle mouse pans and the wheel zooms either view; right mouse orbits the 3D view. Fit views resets framing. Perspective / ortho switches the preview camera. The floor selector edits/isolate existing levels, including negative elevations; creating and linking levels remains Phase 04. The preview now generates architectural surfaces at source elevations/heights. Roof and ceiling visibility toggles allow an interior cutaway. Materials connect through the prototype export action; before that, the geometry preview is untextured and carries no visual approval.

Ctrl+Z / Ctrl+Y undo/redo; Shift+Ctrl+Z also redoes. Ctrl+D duplicates; Delete removes; Escape/right-click cancels a plan gesture. Ctrl+S saves, Shift+Ctrl+S saves as. Text inputs retain their native editing shortcuts. Changes enter history only after validation; failed changes leave the current source and history intact. History holds the last 100 edits and resets on open/recovery. A new edit clears redo.

Save as writes a JSON copy outside bundled application resources, using the validated atomic storage from Phase 01. Save writes the current external file; the file dialog confirms replacements on Save as. New/Open/close prompt before discarding dirty work. Failed open/save retains current work. Authored wall IDs survive on the first segment when a junction splits a wall; new segments get new global IDs. Openings are rebound with local offsets. A split through an opening or a wall with manual parameters/overrides, locks, condition or anchor references is refused. Conflicting overlapping wall properties are refused. Locks conservatively protect the whole referenced element, including indirect graph movement; finer aspect-specific editing belongs with those authoring subsystems.

Dirty work autosaves every 30 seconds to `user://layout_recovery.json`. Recover autosave explicitly opens that snapshot as unsaved work; use Save as to preserve it separately. A successful manual save retires the recovery snapshot owned by that session. An existing snapshot from another session is retained and pauses new autosaves until recovered; no silent recovery or overwrite occurs. The source file path is not stored in the snapshot. Atomic `.tmp` commit failures retain their temporary for manual recovery; that remains separate from the autosave button. No OS power-loss durability guarantee is made.

Repeatable edited-view evidence (absolute output path required):

```powershell
./Godot_v4.7.2-stable_win64_console.exe --path tools/building_studio --script res://tests/capture_editor.gd -- C:/absolute/path/edited.png
```

The architectural slice below is implemented; advanced architecture, full profiles, condition, furnishings, production export/catalog and map integration remain later phases. No production approval is implied.

## Architectural vertical slice (Phase 03)

Draw rooms, select each room, and use Room floor / Room ceiling to author linked plates. Door, Window and Opening tools place on clicked walls; Select element also exposes plates, roofs, foundations and openings to the inspector. Opening dimensions/offset/sill, wall dimensions, plate thickness and roof pitch/overhang are editable. Existing source dimensions are retained. Newly drawn doors use 1.4 m: testing found that 1.15 m openings with frames failed the actual game navigation bake after 0.3 m agent-radius erosion quantized to 0.4 m on 0.2 m cells. Export derives its clearance check from the current `Raid._nav_template()` and `DPMConfig`, rather than changing those systems to make a test pass.

For an independent floor or ceiling opening, select the plate in Select element, choose Plate opening, and drag a rectangle on the plan. The opening must lie within the plate. Select the plate to see its manual openings and remove the last one in the inspector; edits support undo/redo. Openings are authored per plate and stay at their world coordinates when a linked room moves, so adjust them after changing the footprint.

Foundation builds under the connected room footprint, expanded by the level's largest wall half-thickness. Its inspector selects slab, raised slab, pier, stilt or basement and edits depth/support dimensions. Terrain-support markers export with the scene; basement foundations use the selected level elevation and require separate map excavation. Roof selection offers gable, hip, flat, shed, gambrel and butterfly; Roof on/off and Ceiling on/off expose the interior. Roofs/foundations are independent source footprints: edit them when the building footprint changes. The initial Florida material baseline is user approved; palette expansion and production approval are separate gates.

The pure geometry core builds ArrayMesh surfaces with metre UVs and tangents. Wall cells follow every source opening, so mesh and collision have actual cutouts; exposed cell faces omit hidden junction/internal surfaces. Concave plates and their holes decompose into collision prisms. Frames are generated architectural detail; glazed windows retain glass collision. Static bodies carry source IDs and physical metadata. Roof collision uses thin triangular prisms, leaving the attic open; intersecting same-level sections trim to their upper envelope. Manual roof overrides accept world-space `vertices` and indexed planar `faces`, preserving explicit ridges/valleys. Nonrectangular automatic footprints and malformed manual faces are diagnosed.

Add level creates independent plans with absolute elevations; negative values allow basements. Level properties edits an existing level and follows attached architecture while preserving custom wall heights. Add stairs links straight/L/U stairs or a ladder from the current level to a higher level's existing floor slabs. Treads, landings and slab/lower-ceiling cuts derive together from source references. Inspectors edit position/yaw/dimensions; plan drawing shows the derived treads. Choose floor-to-ceiling heights with room for the next story's slab. Split levels need an open standing approach; arbitrary low overhead slabs are not traversable. Ladders export the game `building_ladder.gd` interaction and use collision-checked DPM climbing in both directions; AI ladder use is not integrated.

Choose **Add shaft** on the lowest level and select a higher level with a floor slab. Enter the footprint centre and yaw, then use the inspector to edit its width and depth. One source element cuts through the floors and ceilings its footprint crosses up to the destination floor. The bottom floor supports the base. Pick the outlined footprint on any spanned plan to edit it. Use the wall and structure tools to enclose or guard the opening. Elevator machinery and traversable links require separate authoring.

Add structure creates columns, beams, trusses, decks/porches/balconies, standalone landings, railings, trim, sills, fascia/soffits, gutters, downspouts, vents, pipes and conduits. Dimensions and all three rotation angles are editable in the inspector. Landings are independent platforms; their connection and clearance must be checked in the game. This is explicit architectural member authoring; automatic construction-profile detail rules remain later work.

Export prototype starts the repository's Godot executable headlessly with the Last Haul project root. It validates source/controller/nav clearance and writes a **new** directory under `tools/building_studio/builds/`: `building.tscn`, `blueprint.json`, `metadata.json`, `validation.json`, and `preview_materials.pck`. It writes to a `.pending` directory, commits by rename, and refuses existing destinations. Generated source hashes and approval=`pending_developer_review` are recorded. This is the early proof, not Phase 09's full production package/catalog CLI.

The native scene embeds generated meshes/collision, references game shaders/textures, and uses game door/ladder components for interaction. There is no runtime Studio dependency. The preview PCK is a generated cache of the actual `Mats.still` resources and required shaders/texture imports, not a new art library or replacement material implementation. The standalone project disables the three legacy PSX shader globals and mounts that cache; albedo, OpenGL normal, ORM, wear, repeat and tint parameters remain those of the game library.

From the game root:

```powershell
# Pure geometry tests, plus current house fixture if evidence exists.
./Godot_v4.7.2-stable_win64_console.exe --headless --path tools/building_studio --script res://tests/test_geometry.gd

# Build the four-room house through actual GUI handlers, save/reopen, export and capture.
./Godot_v4.7.2-stable_win64_console.exe --path tools/building_studio --script res://tests/build_house.gd -- "C:/absolute/evidence_directory"

# Load the latest recorded candidate with real Last Haul movement and interaction.
./Godot_v4.7.2-stable_win64_console.exe --path . res://scenes/tools/building_studio_review.tscn

# Automated real-controller traversal, collision rays and actual-game nav bake.
./Godot_v4.7.2-stable_win64_console.exe --headless --path . res://scenes/tools/building_studio_review.tscn -- --test "--evidence=C:/absolute/evidence_directory"
```

The review scene uses a disposable profile and does not enter a raid or change maps/settings files. `--package=C:/absolute/package` selects another export; `--shots` captures only exterior/interior/cutaway images in a graphical run. `--test` uses the specific bungalow's acceptance waypoints; it is not a generic gameplay validator for arbitrary buildings. Default package discovery reads the GUI evidence in `Documentation/development/Building Studio/evidence/phase03_gui.json`. Keep that report with the generated package, or pass the package explicitly. Production exports, CLI catalog/placement, packaged Windows builds and performance budgets remain later gates.

## Performance checks

From the game root, pass absolute paths after `--`. Each result is a JSON line. The generation benchmark uses one warmup build and the median of three builds, excluding source loading and disk writes. The graphical benchmark uses the game's renderer with a fixed camera and a simple light. It compares zero, one and nine visible buildings at the same camera position, reporting median and p95 frame intervals plus renderer counters. Its empty view keeps one hidden instance loaded. Timings depend on the machine and describe an isolated scene.

```powershell
./Godot_v4.7.2-stable_win64_console.exe --headless --path tools/building_studio --script res://tests/benchmark_geometry.gd -- "C:/absolute/package/blueprint.json"
./Godot_v4.7.2-stable_win64_console.exe --path . --resolution 1280x720 --script res://tools/building_studio/integration/last_haul/benchmark_render.gd -- "C:/absolute/package"
```

## Site survey

New exports include placement data in `metadata.json` schema v2. Coordinates are local metres with the authored ground datum at `y = 0`. The manifest records the rendered envelope, room and foundation polygons, every footing, basement excavation areas, exterior thresholds and authored anchors. Entrance `Marker3D` nodes under `PlacementAnchors` sit at their threshold centres and face out along local −Z. Doors still use their hinge transforms. Re-export older packages to obtain the manifest.

From the game root, pass the absolute package path, the map scene and a proposed `x,y,z,yaw` transform. Yaw is in Godot degrees. The survey reads the authored map, reports transformed entrances, samples the terrain and checks the proposed envelope against authored building footprints. It also reports missing terrain, unsupported foundations and excavation that remains above the cellar floor. The `BUILDING_SITE` JSON result has a nonzero process exit status when issues are found.

```powershell
./Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tools/building_studio/integration/last_haul/survey_site.tscn -- "C:/absolute/package" res://scenes/maps/everglades/everglades.tscn "0,0,100,90"
```

The survey is read-only. Its samples cover footings, ground-level room interiors, foundation interiors and points one metre outward from grade entrances. The building collision check uses the envelope projected onto the ground. Separately, the survey checks ground-level room outlines against authored road and trail widths. Each entrance lists the nearest authored path centreline and its distance. That is a map distance. Walkability between the path and the entrance still needs a gameplay check.

### In-context trial

The trial loads a disposable copy of the Everglades zone through its normal build code. It uses the game player controller and the raid navigation template to check the outdoor approaches, the adjacent rooms, and the package's doors and vertical circulation. The `BUILDING_SITE_TRIAL` JSON report names passing approaches and unresolved routes. The trial uses a local navigation bake and skips raid AI, matchmaking, loot progression and map writes. Survey the intended location first. Omit `--headless` and add `--artifacts=C:/absolute/evidence-folder` to capture exterior views with the zone's own lighting.

```powershell
./Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tools/building_studio/integration/last_haul/site_trial.tscn -- "--package=C:/absolute/package" "--site=12,0.08,112,90"
```

### Automatic furnishing and architectural detail

Preview and export share the window dividers, projecting sills, headers, interior baseboards and exterior boards. These are visual details batched with each wall. Existing openings and collision widths are unchanged.

Game export fits catalog props using each room's purpose, boundary and seed. Supported purposes include shop, storeroom, office, hall, landing, kitchen, living room, bedroom, bathroom, cellar, clinic and workshop. Unrecognized purposes and intentionally inaccessible rooms remain empty. Use `unassigned` to leave a room bare. Change the building seed for a repeatable variation.

The planner checks mesh and collision bounds, door swings, windows, holes, structures, circulation and access space. It skips items that do not fit. Store shelves can occupy an island with 1.4 m aisles. Ceiling fixtures need a linked, unobstructed ceiling and emit no light. Inspect `Furnishings` in the exported scene or `furnishings` in the package metadata for local transforms. Run the normal gameplay check for final route validation.

Run the placement regression test from the game root with `& $env:GODOT --headless --script res://tools/building_studio/integration/last_haul/test_furnishings.gd`.

### Generate and test a prepared site

Set `GODOT` to the 4.7.2 console executable if it is outside the repository. Run these from the game root. Omit `--no-renders` for isolated renders and two site views.

```powershell
py -B .claude/skills/last-haul-buildings/scripts/build.py tools/building_studio/library/specs/bait_shop.json --site=12,0.08,112,90 --connect door_4 --no-renders
py -B .claude/skills/last-haul-buildings/scripts/build.py tools/building_studio/library/specs/ranger_house.json --site=32,0.08,104,180 --connect door_1 --no-renders
```

With `--site`, the generator runs the isolated checks, surveys the proposed Everglades transform, then prepares a disposable zone for the gameplay trial. A survey can proceed with outstanding basement excavation only when every sample has terrain. Other survey issues stop publication. Inspect `site_survey` and `site_trial` in `validation.json` for the original terrain and the prepared result. Failed builds stay in `builds/.staging/`. Passing builds remain pending developer review. The exported building stays in local coordinates and the map is unchanged.

For an existing package add `--prepare-site` to the direct trial command above. Preparation removes authored vegetation scatter within one metre of the rotated building envelope and cuts basement outlines from the rendered ground and collision. Basement walls and floors must already exist in the package. Real wet channels retain their water. The height sampler used by the survey describes the original ground.

Optional `--connect=door_4` on the direct trial implies preparation. The selected grade entrance must face a mapped path 1.5–30 metres away across clear, level ground. The trial clears the corridor, draws a 1.6 m dirt walk over the existing collision, walks the player from the path centreline to the threshold and back, and checks navigation from the path into the room. Other entrances retain their short approach checks. Inspect the captures for scenery conflicts outside the survey's coverage, including props and tents.

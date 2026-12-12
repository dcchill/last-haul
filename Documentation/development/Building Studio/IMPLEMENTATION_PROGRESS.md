# Building Studio implementation progress

Authority: [master specification](../LAST_HAUL_BUILDING_STUDIO.md). Last updated 2026-12-12 (America/New_York).

## Current gate

Phase 02 approved by the user on 2026-12-07 ("looks good lets complete the rest of the phases"). Remaining phases are authorized in dependency order. The user approved the Phase 03 geometry and baseline materials on 2026-12-07 ("Approve baseline and continue Phase 04"). Phase 04 is in progress. The user separately approved the shared Door.toggle fix; it is applied and controller entry succeeds. Production-map integration remains separately gated. Phases 04-10 are not complete or self-approved.

## Roadmap (full scope retained)

| Phase | State | Exit gate |
|---|---|---|
| 01 Audit and foundation | Advancement authorized by user | Audit, standalone app launch, versioned schema, round-trip, integration contract, independent tests |
| 02 Core editor | Developer approved | 2D/3D, shared graph edits, selection/snapping/inspector/history, save/reopen |
| 03 Geometry vertical slice | Developer approved | GUI-authored accessible Florida house, coherent initial PBR, prototype native export, real-game isolated load |
| 04 Advanced architecture | In progress: levels, stairs and linked openings | Multistory, underground, split levels, stairs/holes, balconies, complex roofs/structure |
| 05 Materials/profiles | Pending | All curated profiles, world scale/alignment, PBR preservation, reviewed comparisons |
| 06 Condition | Pending | Nondestructive manual/procedural damage, collision/metadata regeneration |
| 07 Furnishing | Pending | Manual/procedural/Codex, locks, support metadata and clearance |
| 08 Validation/optimization | Pending | Actionable diagnostics, real controller/AI/interaction checks, measured culling/LOD/performance |
| 09 Export/CLI | Pending | Transactional native packages, catalog, approval invalidation, deterministic commands |
| 10 Everglades test | Pending | Eight representative building categories, isolated placement, developer review, separately authorized map integration |

All six roof families, seven construction profiles, advanced building categories and the eight acceptance buildings in sections 7/8/18 remain mandatory. First major goal remains Phases 01–03; stop at intermediate gates.

## Inspection completed before implementation

- Read the entire master specification, all 21 sections, and repository guidance.
- Inspected engine/project settings, Arch system and generator interfaces, level designer, PBR shaders/data, kit/props, art standards, player/DPM, collision, doors, navigation, loot, map lifecycle and tests.
- Recorded paths, interfaces, reuse decisions and conflicts in [REPOSITORY_AUDIT.md](REPOSITORY_AUDIT.md).
- Located and verified repository Godot 4.7.2 console binary. Graphify cannot classify this repository's GDScript; used direct source inspection.
- Recorded pre-existing working-tree/map hashes externally; preserve existing changes.

## Bounded Phase 01 tasks

- [x] Repository audit and implementation boundary.
- [x] Separate application project and launchable foundation UI.
- [x] Schema v1, stable IDs, references, future-version rejection, safe persistence and fixture.
- [x] Read-only game asset integration contract and verification.
- [x] Independent headless regression harness, game compatibility baseline, UI launch/capture.
- [x] Review evidence and record commands/results/limitations; phase approval pending.

## Phase 01 implementation

New files only, under these boundaries:

| Files | Purpose |
|---|---|
| `tools/building_studio/project.godot`, `.gdignore`, `.gitignore`, `README.md` | Independent Godot 4.7.2 project, game-scan boundary, usage and integration notes |
| `tools/building_studio/app/main.gd`, `main.tscn` | Launchable document foundation UI: open, validate, save copy, read-only source preview and game catalog inspection |
| `tools/building_studio/core/blueprint.gd`, `blueprint.schema.json` | Versioned document, exact JSON seed range, finite numbers, global IDs, typed references, same-level wall endpoints, unique graph edges, ordered room loops and safe persistence |
| `tools/building_studio/library/blueprints/foundation_example.json` | Source graph fixture; explicitly not an approved building |
| `tools/building_studio/integration/last_haul/contract.json`, `game_assets.gd` | Read-only target-resource contract, root-bound path resolution, catalog/PBR channel verification |
| `tools/building_studio/tests/run_tests.gd` | Independent headless harness; reports incomplete test execution as failure, JSON results, temporary file cleanup |
| Four adjacent `.gd.uid` files | Godot-generated script identities |
| This directory's audit, progress and `evidence/` files | Decisions, resume state, results and screenshot |

The schema represents every source collection needed for the finalized scope. Feature-specific `parameters`/`overrides` remain extensible JSON pending their subsystem phases; this is not a claim that advanced generation or validation exists. Room polygons derive from the authoritative oriented wall boundary. The adjacent-room source regression uses seven walls for two rooms. Final T-junction splitting and geometric intersection rules are still Phase 02/03 work.

No older Studio schema has shipped. Version dispatch accepts v1 and rejects unregistered versions, preserving source. On the first schema revision, add and test explicit migrations with historical fixtures; do not silently reinterpret old plugin/assembly JSON. The app saves copies outside its bundled resources. Same-directory temporary-write/flush/rename replacement was tested on Windows, including a sharing violation with the original file held open: original bytes survived and the temporary remained recoverable.

## Phase 01 validation evidence

Commands below run from the game root; `godot` abbreviates `./Godot_v4.7.2-stable_win64_console.exe` only in this table. Logs and machine-readable output are retained locally.

| Command / check | Result | Evidence |
|---|---|---|
| `godot --version` | `4.7.2.stable.official.ed1daf0bf` | Audit; all engine logs |
| `$env:LH_SUITES='arch,arch_pro,kit,kit_dresser,level_designer,dpm'; godot --headless --path . res://tests/test_runner.tscn` | Exit 0; **6,640 checks, 0 failures**; no SCRIPT ERROR/Parse Error | [game_baseline.txt](evidence/game_baseline.txt) |
| `godot --headless --path . --script res://tests/check_compile.gd` | Exit 0; **278 scripts compiled, 0 failures**; no SCRIPT ERROR/Parse Error | [game_compile.txt](evidence/game_compile.txt) |
| `godot --headless --path tools/building_studio --editor --import --quit` | Exit 0; clean standalone editor initialization/import and four scripts scanned | Console run; no game assets imported into Studio |
| `godot --headless --path tools/building_studio --script res://tests/run_tests.gd -- --game-root=C:/Users/dsmar/Documents/last-haul --report=<absolute evidence/phase01_tests.json>` | Exit 0; **7 test cases, 588 checks, 0 failures**, no script/engine errors | [phase01_tests.json](evidence/phase01_tests.json), [studio_tests.txt](evidence/studio_tests.txt) |
| Installed Python `jsonschema.Draft202012Validator.check_schema(schema)` and `.validate(fixture)` | Schema and bundled fixture valid; no runtime dependency added | [foundation_checks.json](evidence/foundation_checks.json) |
| `godot --path tools/building_studio --position -4000,-4000 -- --capture=<absolute evidence/phase01_app.png>` | Exit 0; Vulkan Forward+ on Intel Iris Xe; PNG opened and visually inspected | [Screenshot](evidence/phase01_app.png), [studio_launch.txt](evidence/studio_launch.txt) |

The 588 checks include 476 schema-keyword coverage assertions and seven test-completion checks; the remaining checks exercise document/storage/integration/UI behaviour. They do not represent hundreds of geometry or gameplay scenarios. Covered: semantic round-trip, replacing an existing save, failed commit retention, invalid save retention, bad JSON/types/IDs/references/versions/coordinates/seeds, adjacent rooms, source preservation across every scope collection, locks/overrides/holes/negative elevations, real catalog dependencies, unsafe resource paths, UI open/save/reopen and failed-open preservation. UI handler tests execute the actual standalone scene; OS file-dialog interaction and full keyboard/screen-reader accessibility were not manually exercised.

Read-only inspection resolved **81 base architecture definitions, 112 kit entries and 17 material families**. This checks source dependencies, not rendered material quality, shader import in Studio, authored drop-in totals, gameplay or export closure.

### Existing game diagnostics and concurrent work

The game baseline logs navigation voxel-quantization warnings, an intentional unknown-component error from `test_parameter_validation`, and shutdown warnings (700 leaked ObjectDB instances / three resources). Compile validation reports 18 leaked instances / three resources at shutdown. These are retained as observed pre-existing/shared-game diagnostics; no attempt was made to change unrelated systems. Studio's final run has none of those errors or warnings.

The preservation snapshot contained 460 path entries, **417 unique existing files** after normalizing slash direction. Final comparison observed **21 files changing elsewhere during the session**, including Everglades scenes/generator sources and `scripts/world/zone.gd` (geometry version 16 at initial audit, 17 later). No assistant edit or command in this task writes those sources; selected tests only persist their own temporary resources. Those external changes were retained. A workspace-wide unchanged-hash claim is therefore unavailable. The game baseline above is a point-in-time observation, not validation of subsequent concurrent map edits. Details: [foundation_checks.json](evidence/foundation_checks.json).

## Remaining limitations and next phase

- Phase 01's schema/version dispatcher exists; no historical migration can be demonstrated until there is a published older format. Never discard unknown-version work.
- No generated architecture, roofs, furnishings, material palette expansion, exported building, standalone packaged executable or production map integration in this phase. No game shader/material changed by this task.
- No actual-player, interactive-door, infected pathing, material comparison or building performance acceptance is claimed. Crash/power-loss durability across filesystems is unproven; tested local Windows replacement failure is covered.
- No blocking issue remains within Phase 01's implementation checks. Developer approval is still required before advancement.

Historical Phase 01 handoff (superseded by Phase 02 below): after approval, begin Phase 02 by reviewing `ld_floor_plan_canvas.gd`, `ld_3d_viewport.gd`, `ld_history.gd` and ArchEditorModel interaction patterns. Build the 2D/3D workspace against the shared source graph, with selection, snapping, inspector, undo/redo, save/reopen, autosave/recovery and regression tests. Keep generation independent from UI. Phase 03 then proves a textured, accessible Florida house authored through the GUI and loaded as a prototype native export in an isolated Last Haul scene. Preserve all later requirements and their separate approval gates.

## Resume protocol

Read this file, the master specification, audit and Studio README before editing. Inspect git status and retain existing user work. Update this record during each phase with changed files, exact commands, results, evidence and unresolved issues. Three unsuccessful attempts on the same blocker require documenting it and asking for guidance. Never mark material/gameplay/performance success from schema or geometry tests alone.

## Phase 02 - core editor

The full master specification was reread before work. The user's instruction to begin Phase 02 supplied authorization to cross the previous gate. Scope stayed within the standalone Studio project and this documentation directory. Existing game/maps/assets and their concurrent working-tree changes were left alone. No dependency, production export or material was added. Graphify?s prior audit reports GDScript unsupported; direct source inspection covered the existing floorplan canvas, 3D viewport, LDHistory and ArchEditorModel patterns.

### Completed work and affected files

- `tools/building_studio/core/editor_model.gd`: UI-independent, transactional graph editing; stable global IDs; room/wall drawing; shared edges, coincident vertices, collinear overlaps, T-junctions and arbitrary crossings; oriented room-boundary rewrites; safe opening offset rebinding; selection transforms/duplication/deletion; validation, locks and snapshot undo/redo.
- `tools/building_studio/app/plan_view.gd`: interactive plan, room/wall drag tools, vertex/wall/room picking, Shift multiselect, move gestures, configurable/free snapping, dimensions, selection feedback, pan/zoom and cancellation.
- `tools/building_studio/app/preview_view.gd`: independent SubViewport with source wireframes, wall heights/elevations, linked selection, wall picking, orbit/pan/zoom and perspective/orthographic cameras.
- `tools/building_studio/app/main.gd`: resizable views/inspector, existing-level selector/isolation, properties/transforms, history and shortcuts, new/open/save/save-as, dirty-work prompts, 30-second atomic autosave and explicit recovery.
- `tools/building_studio/project.godot`, `README.md`: Phase 02 description, usage and limitations. Main scene, v1 schema, fixture and read-only integration contract remain compatible; no other callers or exports require changes.
- `tools/building_studio/tests/run_tests.gd`: four editor regression cases added to the independent discovery-based harness. Existing Phase 01 checks retained.
- `tools/building_studio/tests/capture_editor.gd`: rendered two-room GUI-handler smoke/capture, including shared-wall selection.
- Godot-generated `.gd.uid` identities for the new scripts, plus `evidence/phase02_*` logs, JSON and PNGs.

### Validation and evidence

Commands run from the Last Haul root using `./Godot_v4.7.2-stable_win64_console.exe` (abbreviated `godot` here):

| Command | Result / evidence |
|---|---|
| `godot --headless --path tools/building_studio --editor --import --quit` | Exit 0; clean final standalone scan/import; [log](evidence/phase02_import.txt) |
| `godot --headless --path tools/building_studio --script res://tests/run_tests.gd -- --game-root=C:/Users/dsmar/Documents/last-haul "--report=C:/Users/dsmar/Documents/last-haul/Documentation/development/Building Studio/evidence/phase02_tests.json"` | 11 cases, 666 checks, 0 failures; [JSON](evidence/phase02_tests.json), [log](evidence/phase02_tests.txt) |
| `godot --path tools/building_studio --position -4000,-4000 -- "--capture=C:/Users/dsmar/Documents/last-haul/Documentation/development/Building Studio/evidence/phase02_app.png"` | Graphical standalone launch, Vulkan Forward+ / Intel Iris Xe; [screenshot](evidence/phase02_app.png), [log](evidence/phase02_launch.txt) |
| `godot --path tools/building_studio --position -4000,-4000 --script res://tests/capture_editor.gd -- "C:/Users/dsmar/Documents/last-haul/Documentation/development/Building Studio/evidence/phase02_edited.png"` | Two rooms drawn through plan handlers, seven walls, linked selection; [screenshot](evidence/phase02_edited.png), [log](evidence/phase02_edited.txt) |

Screenshots opened and visually inspected. Final logs have no SCRIPT ERROR, Parse Error or engine ERROR. The 666 checks include the prior 476 schema-keyword assertions; this is not a count of gameplay scenarios. New checks cover adjacent shared rooms, partial overlaps, perpendicular/angled crossings, T-junction boundary updates, concave source rooms, opening remapping and refusal to split through doors, manual override preservation, indirect locked-wall movement, invalid inspector values, referenced deletion, transforms, duplication, undo/redo branching, negative-level editing, snap/free placement, actual plan drag handlers, focused-canvas keyboard dispatch, linked 3D selection, save/reopen and autosave/recovery. A lock regression caught an indirect vertex edit; it was corrected and the whole harness rerun.

A final UI check corrected snap control quantization (the control initially displayed 0.26 m while the model used 0.25 m). An intermediate Windows encoding error from a file-writing command was corrected to explicit UTF-8. Final evidence supersedes these intermediate failed runs.

### Boundaries, limitations and gate

- Phase 02 exit gate is implemented: a user can draw/edit a layout through the GUI, inspect it in 2D/3D, undo/redo and save/reopen. Developer review is pending; no self-approval is claimed.
- Preview is a wireframe source graph, not architectural meshes, materials, openings cut in geometry, collision or gameplay. Room drawing currently creates rectangles; the model retains concave loops and supports arbitrary wall angles. Room overlap/clearance diagnostics and architectural tools remain Phase 03 onward.
- Graph transforms move shared vertices. Independent slabs, ceilings, furnishings, anchors and other future source collections remain unchanged; integrated architectural regeneration/attachment editing is not claimed. Deleting a room retains its graph; deleting referenced graph elements refuses the edit rather than cascading.
- Existing levels can be selected and isolated, including basements. Creating/linking levels, advanced floor isolation/cutaway and walkthrough remain their roadmap phases. No asset-browser/furnishing or later workspace implementation is claimed.
- Existing locks conservatively protect whole referenced elements. Unsafe splits of wall overrides or externally referenced walls refuse the operation. Openings stay valid/rebound; no opening-placement tool is claimed yet.
- Autosave snapshots are explicit, source-only recovery documents. Existing unclaimed snapshots pause autosave until recovered; failed atomic-write temporaries remain available for manual inspection. Full process-crash/power-loss and OS file-dialog/screen-reader/manual input coverage is untested.
- Main-game suites were not rerun for isolated Studio UI/model changes. The unchanged read-only game integration check passed. No production-map, material, actual-controller, navigation, exported-scene or performance claim is made.

The notes above describe the Phase 02 checkpoint. Subsequent implementation and approvals follow.

## Phase 03: approved geometry vertical slice

The user approved the house geometry and baseline materials on 2026-12-07: "Approve baseline and continue Phase 04". This approves the initial baseline, not future profile expansion or production placement.

- Added pure architectural geometry shared by preview/export: opening cutouts, frames and glazing, joined wall cells, concave floors/ceilings, slab foundation and initial gable/flat roof. Meshes carry metre UVs, tangents and actual game PBR resources. Collision carries source IDs and physical metadata.
- Added GUI opening/plate/envelope tools, linked room plates, initial Florida profile, roof/ceiling visibility, and transactional prototype export. Source-only schema v2 adds optional plate `room_id`; explicit v1 migration retains the original file and requires Save As before replacing source.
- Native packages embed meshes/collision and use game Door/PBR resources; they have no Studio runtime dependency. Material preview mounts a generated cache of the actual game materials, shader and textures. Existing destinations are refused, staging is retained on failure, and source hashes/approval state are recorded.
- Added the isolated `building_studio_review.tscn` game harness, GUI house builder and source/geometry regressions. New `building_door.gd` configures the existing Door behavior at scene startup.
- An actual-controller entry failure exposed the shared Door swing sign error. The user explicitly approved the one-line shared fix and regression test. Both approach directions pass and the house entrance works. See [DOOR_SWING_FINDING.md](DOOR_SWING_FINDING.md).
- New editor doors use 1.4 m clearance because the current game's navigation voxel erosion and frames rejected the narrower aperture. Existing source door dimensions are preserved.

Evidence in `evidence/`:

| Check | Result | Artifact |
|---|---|---|
| Independent document/editor regression | 12 tests, 679 checks, zero failures | `phase03_studio_tests.json` |
| Geometry, source preservation and deterministic regeneration | 483 checks, zero failures at Phase 03 checkpoint | `phase03_geometry.txt` |
| Main game compilation | 279 scripts, zero failures | `phase03_compile.txt` |
| Shared door approach regression | Three checks, zero failures | `phase03_door_regression.txt` |
| Real game controller, doors, collision, floor support and navigation | 38 checks, zero failures in rendered run | `phase03_game.json`, `phase03_game_rendered.txt` |
| Existing-output overwrite refusal | Scene hash unchanged after refused export | `phase03_export_safety.json` |
| GUI authored/saved/reopened/exported bungalow | Source and material-connected export recorded | `phase03_house.json`, `phase03_gui.json`, `phase03_studio.png` |
| Visual baseline | Exterior, interior and cutaway inspected and user approved | `phase03_exterior.png`, `phase03_interior.png`, `phase03_cutaway.png` |

The broad `collector,ai,map_scene,layouts,raid` game run completed 9,707 checks with nine failures (`phase03_shared_full.txt`). Two failures assert ten scavenger spawns where the current map has thirteen; one brute charge behavior failed; six layout checks report missing Everglades bathroom cabinet/tub/toilet, nightstand, stove and privacy curtain props. These checks do not pass and were not edited to hide the failures. Dedicated shared-door and isolated-building checks pass. Broad map/nav warnings and game shutdown resource warnings remain visible in the logs; the isolated game runs also report shutdown leaks. No production-map changes were made for Building Studio.

## Phase 04: advanced architecture in progress

Implemented so far:

- Level creation and existing-level property editing with independent absolute elevation/height, including negative basements; undo repairs a removed active-level selection. Level edits translate attached stair bases/structural members/manual roofs, update walls still using the former default height, and regenerate plates/automatic roofs. Custom wall heights remain explicit. Source with furniture, anchors or conditions conservatively refuses level movement until those attachment workflows are implemented.
- Straight/L/U stair source editing, transformed treads and landings, exact riser distribution, destination slab references, derived slab/ceiling cuts, plan drawing and preview visibility. Manual plate holes triangulate into convex subtraction masks and remain empty in mesh/collision. Neither generated cuts nor geometry mutate the source.
- Level/stair dialogs and stair inspector controls, preserving millimetre-scale values instead of silently rounding 0.18 m risers to 0.20 m. Source reachability now connects rooms through valid stair anchors; export checks controller/nav passage width.
- Six roof families, rotated rectangular footprints, editable ridge fraction/pitches/overhangs, and explicit world-space manual vertex/face overrides for ridges and valleys. Invalid numeric parameters, nonplanar faces and unsupported automatic footprints produce diagnostics.
- Thin roof collision leaves the attic volume open. Crossing same-level roof sections clip to the higher surface and trim boundary closures; coincident surfaces have deterministic ownership. Automated crossing-gable projected area matches the union footprint rather than covering the overlap twice.
- Added explicit structural member authoring with transformed box/cylinder mesh and collision: columns, supports, beams, trusses, decks/porches/balconies/awnings, railings, parapets, trim/baseboards/sills/fascia/soffits/gutters, downspouts, vents, pipes and conduits. Source IDs survive every generated part. Dimensions and transforms remain editable; automatic profile detail placement is not yet implemented.
- Added slab/raised slab/pier/stilt/basement foundation generation and inspector controls. Raised slabs generate stem supports; piers/stilts generate bounded support grids. Native terrain contact markers include explicit basement excavation metadata. Basement walls remain authored in the shared wall graph so openings are not blocked by hidden duplicate foundation walls.
- Geometry generation now rejects overlapping floor and ceiling volumes with a diagnostic naming both source plates. The check uses the generated solid cells after manual and circulation openings are cut; touching faces remain valid. This catches plate conflicts but is not a general headroom or traversal check.
- The plan editor can draw rectangular manual openings in a selected floor or ceiling and remove the most recent opening, with containment checks and undo/redo. These are per-plate cuts, not a linked multilevel shaft workflow; room movement does not move the openings.
- Standalone landing platforms can be authored through Add structure using the existing transformed platform geometry and collision. Connections and gameplay clearance still require validation.
- Added a game `building_ladder.gd` interaction and a small explicit-route API in the existing DPM controller. It reuses the climbing action, body/weapon presentation and real collision movement, rejects invalid/blocked routes and respects stamina. Climbing does not teleport or disable Player physics. Native ladder exports carry game runtime dependencies only. AI ladder traversal is not integrated.

Current evidence:

| Check | Result | Artifact |
|---|---|---|
| Document/editor regression | 679 checks, zero failures | `phase04_studio_tests.json` |
| Stair/ladder plans, rotated openings, basements, level edits, linked manual geometry, undo and invalid input | 383 checks, zero failures | `phase04_circulation.txt` |
| Real Player/DPM stair/ladder ascent/descent, blocked ladder, split level, real stair nav bake and native exported fixtures | 58 checks, zero failures | `phase04_stairs_game.txt` |
| Multilevel source, GUI handlers and native export | Ten checks, zero failures | `phase04_gui.json`, `phase04_stairs_house.json`, `phase04_studio.png` |
| Roof families, rotation, thin collision, manual ridge data, invalid inputs and intersections | 164 checks, zero failures | `phase04_roof_tests.txt` |
| Latest adjacent geometry regression | 494 checks, zero failures | `phase04_geometry.txt` |
| Structural kinds, transforms, collision, triangles and malformed parameters | 1,123 checks, zero failures | `phase04_structures.txt` |
| Five foundation kinds, support elevations, terrain anchors and allocation bounds | 99 checks, zero failures | `phase04_foundations.txt` |
| Existing shared DPM movement suite | 209 checks, zero failures | `phase04_dpm_regression.txt` |
| Added explicit DPM ladder route regression | Eight assertions plus completion, zero failures | `phase04_ladder_regression.txt`, `tests/test_dpm.gd` |
| Main game compilation | 281 scripts, zero failures | `phase04_compile.txt` |
| Native structural/terrain-support and ladder export | Successful exports and actual material connection | `phase04_structure_export.json`, `phase04_ladder_gui.json` |
| Visual inspection | Six roof shapes and crossing-gable surface inspected | `phase04_roofs.png`, `phase04_roof_intersection.png` |
| Structural visual inspection | Raised porch, railings, piers and supported truss inspected | `phase04_structures.png` |

The initial split-level test fixture incorrectly put a 1.4 m low slab over the standing approach and failed controller entry. A valid partial upper footprint with open approach passes; this is not evidence that arbitrary low overhead slabs are traversable. Full headroom diagnostics remain required. The navigation tests bake the actual Raid template and reach upper landings without bypass links.

The ladder test initially exposed that a lower ceiling extended above the upper floor when the fixture used wall height equal to story rise. The fixture now reserves slab thickness between stories. Explicit source heights remain unchanged by generation; broad plate/headroom conflict diagnostics are still required. Game harness and compile logs retain the game subsystem shutdown resource warnings; passing assertions do not claim leak-free shutdown.

### Linked shaft openings

The **Add shaft** dialog creates one editable footprint with lower and upper level links. `editor_model.gd` stores the element, `circulation.gd` derives the rotated footprint and elevation span, and `geometry.gd` cuts the matching floor and ceiling meshes and collision. The plan and element selector expose the same shaft on each spanned level. Shaft cuts use the existing v2 source format and coexist with authored plate holes. An opening outside the destination slab produces a source-ID diagnostic. Enclosure walls and railings use the existing explicit tools. The shaft creates no elevator or navigation link.

- `godot --headless --path tools/building_studio --script res://tests/test_circulation.gd` passed 400 checks. The three-level fixture exercises GUI authoring, selection on every spanned level, history, JSON regeneration, and physics rays through the openings and against retained plates.
- `godot --path tools/building_studio --position -4000,-4000 --script res://tests/test_circulation.gd -- <absolute PNG path>` passed 402 checks. The rendered upper plan and preview were visually inspected, and a matching blueprint was saved beside the capture.
- The standalone document/editor suite passed 685 checks and the architectural geometry suite passed 497. The shaft fixture exported successfully using the game's `res://tools/building_studio/integration/last_haul/export_building.gd` script. The generated `building.tscn` loaded headlessly in the game project with `--quit-after 3` and exited successfully. Both game runs emitted Unicode parsing and shutdown resource diagnostics.

Phase 04 still requires partial/sloped/segmented wall workflows, attic/rooftop walkthrough and headroom validation, broader manual-geometry UX, and visual acceptance of the completed advanced architecture. Basement excavation and production-map placement remain separate integration work.

### Spec generator export and reachability

The JSON spec CLI validates its input before authoring, stages native exports under `tools/building_studio/builds/.staging/`, and publishes to a new package name after isolated checks pass. Existing packages are refused. `validation.json` records each room's route and points to the render files relative to the package. Both example packages await developer review. The CLI and its regression tests live under `.claude/skills/last-haul-buildings/scripts/`.

- The bait shop passed for all three rooms. The ranger house passed for all five rooms, including the cellar via the native ladder in both directions with the game's player controller. The ranger fixture moves the ladder away from the kitchen wall and leaves the kitchen above the cellar free of the ground foundation that blocked the climb.
- Both examples were exported and rendered using Godot 4.7.2. Their 16 exterior, plan and interior views were inspected, including the open shaft from above and below. The game controller also passed each of the eight doors and the ranger house's U-stair in both directions. The published ranger package passed a second headless check from its final location.
- The standalone document/editor suite passed 685 checks, the geometry suite passed 434, the circulation suite passed 412, and the shared player movement suite passed 217. CLI regressions verify invalid level indices, retained failure reports and refusal to replace a package. Restoring the obstructing foundation failed in Godot and left a staged report identifying the blocked ladder and unreachable cellar.
- The pre-existing `map_scene`, `layouts` and `raid` suites reported 53 failures over 9,241 checks. The map look checker reported two errors for the bunker environment node and the decal count. No map scenes were edited during these checks.
- The spec workflow still needs developer playtesting and art approval, terrain integration and live-raid performance measurements. The generator produces unfurnished shells.

### Mesh generation and isolated rendering performance

Face generation now uses cell and edge bounds to limit occlusion and tessellation to nearby geometry. Floor and ceiling overlap checks skip disjoint footprints. The polygon clipper retains each vertex that lies on a cut line exactly once. A perforated floor regression verifies the emitted surface area, and adding a distant wall leaves nearby mesh arrays stable.

| Geometry workload | Median build before | Median build after | Triangles before | Triangles after |
|---|---:|---:|---:|---:|
| Bait shop | 1.67 s | 0.39 s | 3,790 | 2,323 |
| Ranger house | 13.58 s | 0.91 s | 24,100 | 5,858 |
| Synthetic 20-room grid | 41.32 s | 1.80 s | 14,509 | 5,440 |

The geometry runs used Godot 4.7.2 and an Intel i7-13700H. The synthetic grid repeats `foundation_example.json` in five columns at 9 by 7 m spacing and increments wall height by 0.037 m per copy. The standalone benchmark excludes process startup, blueprint loading and export. The representative packages kept their collision shape counts and matched convex hull point sets at 0.01 mm precision. The 16 before-and-after renders were compared, and both rebuilt packages passed all room, door, stair and ladder checks. Geometry, circulation and roof suites passed 413, 412 and 108 checks respectively.

With nine visible building instances, the ranger house's median frame interval fell from 3.25 to 1.92 ms and submitted primitives from 433,802 to 105,446. The bait shop changed from 1.65 to 1.59 ms and from 68,222 to 41,816 primitives. These were fixed-camera Forward+ measurements on Iris Xe at 1280 × 720. Draw calls stayed at 200 for the bait shop and went from 394 to 390 for the ranger house. The render benchmark excludes live terrain, AI and raid effects, so live performance and budgets remain open. Both runnable benchmark commands are in the Building Studio README.

### Placement metadata and site survey

Native exports include placement data in metadata schema v2. It records the rendered envelope, room polygons and levels, outward-facing exterior entrances, authored anchors, foundation polygons and footings. The package includes a native scene hash. The isolated gameplay check verifies the exported markers and starts its navigation checks from the same exterior entrances. Foundation marker names are unique so every footing appears in the manifest.

The read-only `survey_site.tscn` command loads the authored map, transforms the manifest to the proposed location and samples actual terrain. It reports building footprint overlap, unsupported foundations, entrance step differences and terrain that still needs excavation. The command and its limitations are documented in the Building Studio README.

The rebuilt bait shop verified two exterior markers and four footings. The ranger house verified two exterior markers and eight footings. All eight rooms and eight doors passed the isolated checks, along with the ranger house stair and ladder. All 16 renders were reviewed. The standalone foundation and placement suite passed 120 checks, and the geometry suite passed 413.

Read-only Everglades survey tests used the bait shop at `0,0,100,90` as a terrain and building-footprint control, `0,0,0,90` to expose a footing and slab over a terrain cut, `16.125,0,-59.75,0` to hit the Family Cabin footprint, and `0,1.5,100,90` to expose footings and entrance height. The ranger house at `0,0,100,90` reported that the root cellar still needs excavation. These coordinates are test inputs. Production placement still needs a site decision, full in-context checks and developer approval. The survey left the map files untouched.

### In-context Everglades trial

The trial uses the actual Everglades zone build in a disposable scene. It drives the player controller between terrain and exterior thresholds, exercises the exported doors and circulation, and checks a local bake using the raid navigation template and water exclusions. It captures exterior views with the zone's own lighting. This is a reproducible site trial without live raid AI, progression or map edits.

The first bait shop placement at `0,0.08,100,90` passed traversal. The renders showed a dirt track under its footprint. The site survey now checks authored road and trail corridors against ground-level rooms and reports the nearest path centreline at each entrance. It rejected the original placement with `Track15` crossing two rooms and found no issues at `12,0.08,112,90`.

The relocated bait shop passed both outdoor approaches, both individual approach-to-room navigation checks, all four doors and room reachability for all three rooms. Its two exterior captures show the track clear of the building and vegetation clipping through the porch. The eight-centimetre elevation avoids placing the slab's finished floor on the same plane as terrain. The standard isolated bait shop check also passed after the checker changes.

The ranger house at `0,0.08,100,90` passed both surface approaches, its doors, its stair and four room routes. The unexcavated cellar failed the ladder and reachability checks as expected. It still needs prepared terrain before an in-context acceptance run. The bait shop still needs vegetation clearance, a finished path connection, dressing and approval before production placement.

### Prepared Everglades site trials, 2026-12-12

The [generator commands](../../../tools/building_studio/README.md#generate-and-test-a-prepared-site) now run the survey and gameplay trial before publishing a package. The survey records the authored terrain. The trial changes only the in-memory zone. The CLI retains both reports, including a survey that flags a fully sampled basement for excavation. A control survey rejected the bait shop at `0,0.08,100,90` because Track15 crossed rooms 1 and 3.

| Building | Trial transform | Site result |
|---|---|---|
| Bait shop | `12,0.08,112,90` | Cleared ten plants and connected door 4 to Track15 across 9.58 m. Three room routes, four doors and both approaches passed. |
| Ranger house | `32,0.08,104,180` | Cleared seven plants and connected door 1 to Track15 across 11.39 m. Cut foundation 2 from the terrain. Four navigation routes, the cellar ladder route, both approaches, four doors and the U-stair passed. |

`site_trial.gd` clears authored vegetation scatter and tests the selected route from the mapped path centreline. `map_river_terrain.gd` clips the same triangles for rendering and collision and uses the wet-channel mask around dry excavations. The Studio tests passed 685 document/editor, 413 geometry, 412 circulation, 108 roof, 120 foundation and 1,139 structure checks with Godot 4.7.2. The game water suite passed 63 checks including both polygon windings, physics rays and dry ground next to a river. Its fixture now defers raid deletion until agents stop using it. The Python generator tests passed all three cases.

The local review packages under `tools/building_studio/builds/` are `bait_shop_1797102849208095` and `ranger_house_1797102917391724`. The native scene hashes matched their manifests. All 20 package-relative captures under `renders/` and `site/` were checked. Rebuilding produces new package names. The direct game runs still logged Unicode parsing and shutdown resource warnings.

The trial covers each building separately. Walks require level ground. The survey omits some scenery such as tents, so visual review remains necessary. Infected cannot use the cellar ladder. The buildings still need dressing and developer approval before production placement. No production map was edited.

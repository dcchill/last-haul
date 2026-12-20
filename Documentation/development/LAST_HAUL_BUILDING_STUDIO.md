# Last Haul — Building Studio

Apply the mandatory [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.
## Master implementation specification for Codex

## 1. Mission
Build a standalone Windows desktop application for authoring, generating, furnishing, validating and exporting game-ready architecture for Last Haul (Godot 4). The developer controls architecture and visual approval; procedural systems handle construction; Codex places approved buildings into maps. Normal operation must not require AI or internet services.

This is a permanent production tool, not a one-off map generator. Apply [the Woodlands art standard](../ArtDirection/LAST_HAUL_ART_BIBLE.md) to construction, real dimensions, materials, lighting, wear and restrained near-future styling. Prioritize the Everglades as the first production test map, but do not hardcode the tool to it.

## 2. Finalized requirements
- Standalone desktop application, not a Godot editor plugin or in-game editor.
- Hybrid room drawing and individual wall drawing, sharing one authoritative geometry model.
- Fully accessible, playable interiors.
- Automatic roof generation with manual overrides.
- Manual, procedural and Codex-assisted furnishing.
- Full initial product scope: residential, commercial, industrial, military, corporate, multistory, underground and damaged structures. Implement in dependency order; do not silently reduce scope to single-story buildings.
- Deterministic generation, editable blueprints and native Godot scene exports.
- Windows-first, offline operation.

## 3. Repository audit and implementation constraints
Before writing production code, inspect the actual repository, including project.godot, existing architectural block system, materials, asset conventions, art bible, player controller, collision layers, doors, vaulting, AI navigation, loot and interaction systems. Locate existing compatible code and assets; reuse rather than duplicate them. Record paths, interfaces, dependencies and conflicts in an audit document. Do not assume proposed paths or numeric dimensions are authoritative.

Use the repository's actual Godot version. Recommend a separate Godot 4 project for the standalone application, GDScript for UI and core logic, ArrayMesh/SurfaceTool for geometry, Geometry2D for polygon operations, JSON for blueprints, Resources for presets, PackedScene for exports, and optional GLTFDocument for interchange. Use GDExtension only if profiling justifies it. Keep UI independent from generation so the same core can run headlessly. Avoid CSG as the final exported geometry pipeline.

## 4. Application UX
Provide a desktop workspace with toolbar, top-down floorplan editor, live 3D preview, property inspector, floor selector, asset browser and validation status. Support resizable panels, camera pan/orbit/zoom, orthographic views, roof/floor isolation, cutaway views and first-person walkthrough.

Workspaces: Architecture (layout), Exterior (roof/foundation/details), Interior (finishes/furniture), Condition (wear/damage), Validation (checks/export).

Tools: select/move/rotate, draw room, draw wall, door, window, custom opening, floor, ceiling, stairs, ladder, foundation, column, beam, roof, porch, balcony, railing, damage and furnishing. Include undo/redo, multiselect, duplication, keyboard shortcuts, autosave, recovery, save/open and configurable snapping (proposed default 0.25 m, with free placement). Show dimensions and immediate errors. Manual editing must not require code.

## 5. Authoritative building document
Use a versioned JSON schema with stable IDs, explicit units (meters), coordinate conventions, deterministic seed and migration support. Store levels, elevations, room polygons and purposes, wall graph, openings, slab/ceiling polygons, foundations, vertical circulation, roof sections, structural components, material profiles and overrides, condition layers, furniture, locks and anchors. Separate source data from derived meshes. Room and wall tools must edit the same graph; resolve shared walls and T-junctions without duplicate geometry. Validate references and reject malformed documents without losing work. Save atomically and support round-trip regeneration. Keep user-authored overrides across regeneration.

## 6. Architectural geometry
Generate actual architectural primitives with arbitrary lengths and angles, rather than stretching fixed-size modules. Reuse existing components for appropriate details.

- Walls: adjustable thickness and height, interior/exterior/edge finishes, corner joins, T-junctions, multiple openings, partial/sloped walls and segmented curves. Cut actual openings in mesh and collision; do not overlay windows on solid walls.
- Floors and ceilings: polygonal surfaces, holes for stairs/shafts, slab thickness, suspended ceilings and exposed structures. Correct normals and triangulation, including concave footprints.
- Foundations: slabs, raised slabs, piers, stilts and basements. Provide terrain interface and support anchors; basement excavation is a map integration task.
- Structural elements: columns, beams, trusses, supports, trim, baseboards, sills, frames, gutters, downspouts, fascia, soffits, vents, pipes and conduits. Generate details according to construction profile.
- Exterior features: decks, porches, awnings, balconies, railings and parapets.
- Multistory: independent level plans/elevations/heights; basements, mezzanines, split levels, double-height rooms, accessible rooftops and elevator shafts. Link spanning elements across levels.
- Vertical access: straight, L-shaped and U-shaped stairs, ladders, landings and linked slab openings. Derive clearance and traversability from actual game movement constraints. Do not claim elevators function unless integrated with an existing or explicitly implemented interaction system.

## 7. Roof subsystem
Support gable, hip, flat, shed, gambrel and butterfly roofs. Provide pitch, overhang, ridge position, material orientation, fascia, soffits, gutters and optional attic access. Generate roof sections from footprints; support manual vertex/ridge/valley editing and multiple intersecting volumes. Preserve manual overrides. Detect unsupported intersections, gaps and invalid slopes rather than silently emitting broken meshes. Generate roof collision and consistent UVs.

## 8. Construction profiles and art direction
Profiles describe physically coherent construction, not random texture collections. Provide editable profiles with structural material, interior/exterior finish, compatible roof/foundation types, door/window/trim families, detail rules, weathering behavior and approved material IDs.

Initial profiles:
| Profile | Construction language |
|---|---|
| Florida residential | Concrete masonry, stucco, plaster, shallow roofs, screened porches |
| Timber vernacular | Timber framing/siding, exposed beams, elevated foundations, metal roofs |
| Manufactured housing | Lightweight framing, aluminum siding, narrow interiors, raised supports |
| Commercial | Masonry, storefront glazing, flat roofs, commercial finishes |
| Industrial | Steel frames, corrugated panels, concrete slabs, exposed utilities |
| Military/infrastructure | Reinforced concrete, heavy doors, industrial finishes |
| Corporate/near-future | Glass, composite panels, precise construction, restrained technology |

Use existing art bible and approved assets as authority. No unrestricted random material selection, arbitrary texture replacement or unrelated architectural details. Overrides must be explicit and warn about incompatible choices. Support profile editing and preview under daylight, overcast, night and artificial lighting.

## 9. Material engine — mandatory quality gate
The previous blueprint approach produced mismatched textures. Prevent this at the architectural level.

- Reuse approved PBR materials and shared resources; preserve normal, roughness and other supported channels.
- Define physical repeat size per material and generate world-scale UVs; do not stretch textures to fit walls.
- Maintain consistent texel density, orientation, alignment and appropriate seams across connected surfaces.
- Separate interior, exterior, edges, trim, floor and roof material roles.
- Keep material variation deterministic and restricted to compatible palettes.
- Apply weathering independently of construction material selection.
- Validate missing resources, incompatible profiles, incorrect scale and unresolved material slots.
- Test the same brick, siding and tile materials on different wall dimensions and adjacent surfaces. Capture comparison screenshots in representative lighting. Require visual approval before expanding the palette.

## 10. Condition and destruction
Nondestructive condition layers: maintained, worn, abandoned and structurally damaged. Support moisture, dirt, rust, peeling paint, mold, broken glass, boarded openings, missing siding, damaged roofs, collapsed walls and debris. Provide manual selection/painting of damage and deterministic procedural variation. Preserve original architecture and locked edits. Structural changes must regenerate affected geometry, collision and navigation metadata; do not block required routes without explicit approval. Vegetation attachment points are optional environmental integration anchors.

## 11. Furnishing
Manual placement: asset browser, search/filter, snapping, transform controls, duplication and lock/unlock. Procedural placement: room-purpose templates, furniture groups, deterministic seed, wall/floor/support-surface anchors, protected traversal corridors and collision/clearance checks. Codex mode: inspect and edit furnishing through validated blueprint commands.

Asset registry metadata should include dimensions, footprint, room compatibility, placement type, orientation, support surfaces, interaction clearance, collision and loot sockets. Use existing game assets; do not duplicate or invent missing resources. Support bedroom, kitchen, living room, bathroom, office, workshop, warehouse and other appropriate templates. Preserve locked objects on regeneration. Do not scatter random clutter or obstruct doors, stairs and traversal. Distinguish functional furniture from decorative props and actual loot systems.

## 12. Gameplay validation
Derive dimensions and collision rules from the repository rather than guessing. Validate geometry integrity, degenerate faces, normals, openings, intersections, missing resources, collision coverage, player clearance, door swings, stair traversal, ceiling clearance, room connectivity, furniture clearance, potential AI traversal, vaultable openings, cover and sightlines. Distinguish blocking errors from design warnings; intentionally inaccessible damaged spaces must be explicitly tagged.

Provide visual overlays and actionable diagnostics referencing element IDs. First-person preview should approximate actual player dimensions; final acceptance must test the real Last Haul controller, interactions and navigation in an isolated test scene. Do not claim gameplay validation based solely on geometry checks.

## 13. Export contract
Export reusable native Godot scenes with meshes, static collision, shared materials, interactive component instances where compatible, and marker nodes for entrances, placement, loot and other relevant anchors. No runtime dependency on Building Studio. Use stable resource paths and resolve dependencies in the target game project. Test exported scenes by loading them in the actual game project. Keep exports transactional; never overwrite approved assets silently.

Proposed package:
```text
buildings/<building_id>/
  building.tscn
  blueprint.json
  metadata.json
  validation.json
  preview.png
  floorplans/floor_01.png
  meshes/*.res
```
Metadata: schema version, stable ID, name, category, construction profile, footprint polygon and bounds, height, floor count/elevations, condition, room polygons/purposes, entrance transforms, terrain/foundation constraints, road access, placement anchors, loot sockets, cover markers, tags, dependencies, validation status and explicit user approval. Approval must be invalidated when relevant source or generated output changes. Codex must not self-approve production assets.

## 14. Codex integration
Implement a documented headless CLI with machine-readable output, meaningful exit codes, deterministic generation and explicit output paths. Proposed commands (not existing interfaces):
```powershell
building-studio.exe catalog list
building-studio.exe catalog inspect --id everglades_house_001
building-studio.exe validate --blueprint house.json
building-studio.exe generate --blueprint house.json
building-studio.exe export --blueprint house.json --target last-haul
```
Support catalog filters, blueprint inspection, approved variant generation, validation and safe export. Provide a catalog index and a concise Codex placement guide. Codex selects approved buildings, aligns entrances with roads/paths, respects footprint and terrain constraints, avoids overlap, integrates foundations/terrain/vegetation, furnishes as requested, populates loot through existing systems and updates map navigation. Preserve approved architecture and materials; do not redesign without permission. Test placement in isolated scenes first. Production map edits require explicit authorization.

## 15. Performance
Merge static surfaces by material and spatial region, not entire buildings into one mesh. Keep floors, roofs and interiors independently cullable. Reuse meshes/materials, instance repeated details, simplify static collision, generate suitable distant LODs and visibility ranges, and optionally generate occluders and lightmap UVs where supported. Profile representative buildings and multiple instances using the game's target settings. Establish budgets from repository baselines; document draw calls, triangles, memory and frame-time impact. Avoid speculative optimization and unsupported performance claims.

## 16. Proposed project layout
```text
last-haul-building-studio/
  project.godot
  app/{interface,workspaces,tools,commands}/
  core/{blueprint,geometry,walls,floors,roofs,stairs,foundations,materials,condition,furnishing}/
  integration/{last_haul,asset_registry,export,cli}/
  library/{components,profiles,blueprints}/
  validation/
  tests/
  docs/
  builds/
```
Adapt paths after the repository audit. Keep generated outputs separate from source and avoid duplicating the game asset library.

## 17. Implementation roadmap
| Phase | Deliverable and exit gate |
|---|---|
| 01 Audit and foundation | Repository audit, standalone project, schema, asset integration contract, test harness; application launches and blueprint round-trips |
| 02 Core editor | 2D/3D views, selection, snapping, inspector, undo/redo, save/reopen; user can edit a layout |
| 03 Geometry vertical slice | Rooms, walls, openings, floors, ceilings, basic foundations and roof, baseline materials, collision and prototype export; one accessible house loads in game test scene |
| 04 Advanced architecture | Multistory, basements, split levels, stairs, balconies, complex roofs and structural details; linked openings and representative layouts pass tests |
| 05 Materials and profiles | Full curated profile system, UVs, PBR reuse, detail rules, visual consistency checks; material comparison review passes |
| 06 Condition | Editable nondestructive wear/damage, regenerated collision and metadata; intact/damaged variants validated |
| 07 Furnishing | Asset browser, manual/procedural/Codex furnishing, locks and clearance checks; furnished rooms remain traversable |
| 08 Validation and optimization | Diagnostics, walkthrough, gameplay integration tests, profiling, LOD/culling; documented baseline results |
| 09 Export and CLI | Production-quality native exports, catalog, headless CLI, metadata and approval workflow; clean import and deterministic regeneration |
| 10 Everglades production test | Representative building library, isolated placement tests, developer visual review and authorized map integration |

Phase 01–03 form the first major implementation goal. Include minimal material and export functionality early to prove the end-to-end pipeline; phases 05 and 09 complete those subsystems. Full scope remains required. Do not attempt every phase in one uncontrolled generation pass.

## 18. Representative acceptance buildings
1. Florida bungalow: shared walls, openings, coherent finishes and residential layout.
2. Elevated swamp cabin: stilts, porch, stairs and terrain clearance.
3. Roadside store: commercial layout, storefront glazing and flat roof.
4. Industrial warehouse: large spans, columns/trusses and exposed utilities.
5. Two-story residence: linked stairs, openings, balcony and floor isolation.
6. Damaged facility: missing structure, exposed interiors and valid collision.
7. Underground bunker: basement geometry, access and terrain integration metadata.
8. Corporate facility: complex multistory layout and coherent modern finishes.

Each must save/reopen, regenerate, export, load in Godot, pass applicable geometry and gameplay checks and receive visual review. Test additional roof types and edge cases independently; eight examples alone do not prove all geometry support.

## 19. Testing and execution protocol
For each phase: inspect existing implementation; define bounded tasks; implement; run automated tests and headless checks; launch the application for UI/visual tests where available; inspect output; fix defects; rerun tests; document results and remaining blockers. Include regression tests for adjacent rooms, T-junctions, angled walls, multiple openings, concave polygons, stair holes, roof intersections, material scale, locked furnishing, save/load, deterministic seeds, invalid inputs and target-project scene loading. Compare deterministic semantic outputs, not necessarily raw serialized bytes. Use screenshots for visual evidence. If the environment cannot run Godot or graphical tests, report that limitation and do not claim success.

Maintain a phase status document with completed work, changed files, commands, test results, screenshots, unresolved issues and next steps. Avoid repetitive autonomous loops: after three unsuccessful attempts at the same blocker, document the failure and seek guidance. Pause for developer approval at phase gates, particularly visual/material approval and production map integration. Do not delete unrelated assets, rewrite unrelated systems or modify frozen maps.

## 20. Definition of done
- [ ] Standalone Windows application launches independently.
- [ ] Buildings can be authored without code.
- [ ] Room and wall tools share a coherent editable model.
- [ ] Multistory, underground and advanced architectural features work.
- [ ] Automatic and manual roofs work.
- [ ] Material consistency and real-world UV scaling pass visual review.
- [ ] Manual and procedural furnishing coexist with locked edits.
- [ ] Condition and structural damage are editable and nondestructive.
- [ ] Collision and accessible interiors pass actual game tests.
- [ ] Blueprints save, reopen, migrate and regenerate deterministically.
- [ ] Native Godot exports load without editor runtime dependencies.
- [ ] Codex can inspect the catalog and safely use approved assets.
- [ ] All eight representative buildings pass applicable tests.
- [ ] Performance is measured and documented.
- [ ] Authorized Everglades integration succeeds.
- [ ] User documentation and CLI reference are complete.

## 21. Start instruction for Codex
Treat this document as the master specification. Begin with Phase 01, inspect the actual Last Haul repository and identify the existing architectural block system. Establish the standalone project, schema and integration contract. Then implement the core editor and architectural vertical slice in dependency order, subject to phase gates. The first practical deliverable is a textured, fully accessible Florida house authored through the GUI, saved and reopened, exported as a native scene and loaded in an isolated Last Haul test scene. Report evidence and request review before expanding advanced architecture. Do not reduce the final scope, change the established art direction, or modify existing production maps without permission.

All proposed paths, technology choices, commands and example dimensions are design proposals until verified against the repository. Record any necessary deviations and their rationale.

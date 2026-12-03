# EIDOLON — Research & Project Audit (Milestone 1)

Orchestrator: ERNIE 5.5 Flash Preview (acting as Lead Orchestrator + primary coder).
Date started: 2026-12-03.

## 1. What Eidolon is (from EIDOLON_LORE.MD)

Eidolon Systems = multinational AI / autonomous-robotics / surveillance / defense
contractor, "Human error is the greatest weakness in any system." Regional HQ is a
large, mostly self-sufficient corporate campus **outside** the main metro, with:

Surface buildings
- Corporate Headquarters (executive offices, boardrooms, finance, archives — upper floors)
- Robotics Manufacturing (large industrial plant, partially destroyed now)
- Security Operations Center (private security + automated surveillance coordination)
- Data Center (heavily secured regional data + research archives)
- Research & Development (autonomous systems / robotics testing)
- Employee Facilities (cafeterias, medical, recreation)

Underground "Eidolon Substructure" (three levels)
- B1 Infrastructure Division — power, generators, ventilation/cooling, maintenance
  corridors, underground logistics, security checkpoint to restricted levels.
- B2 Autonomous Systems Division — robotics/AI dev, server infra, workshops, drone
  storage, testing chambers, security control.
- B3 Classified Development Division — experimental autonomous weapons, prototypes,
  threat-prediction, central AI. Restricted. Final status unknown.

Collapse: automated lockdown trapped personnel; infected + automated security both
hostile now. Surface deteriorated; underground has power failures, flooding, bio
contamination. Some systems STILL run autonomously (cameras track, doors lock,
dormant platforms move). Rumors B3 still fully powered.

Identity: Corporate tech/research campus. Difficulty EXTREME. Threats: infected,
autonomous security, armed survivors. Loot: advanced electronics, robotics
components, military tech, classified research. Theme: consequences of removing
human judgment from protective systems.

## 2. Lore hooks for environmental storytelling (must reuse, not reinvent)
- Executive boardroom: abandoned MedTac partnership presentation, slides deleted.
- Employee offices: belongings, evacuation notices, unanswered messages.
- Security control: recordings of automated defenses engaging employees.
- Prototype testing: destroyed platforms, damaged observation glass, something escaped.
- AI operations: still-running systems, terminals with conflicting reports.

## 3. Reference images present (NOT visually inspected — see limitation)
Directory: docs/development/Eidolon Headquarters Map/
- Floor plans: headquarters_plan.png, headquarters_underground_plan.png, (headquarters_plan.pdn = Paint.NET source)
- Exterior/aesthetic: eidolon_hq_realistic.png, outside_building.jpg, overgrown_aesthetic.jpg, overgrown_aesthetic_2.jpg
- Interiors: boardroom.jpg, offices.jpg, offices_2.jpg, moldy_offices.jpg, crumbed_office.jpg, data_library.jpg, datacenter.jpg, servers.jpg, security_room.jpg, infrastructure.jpg, underground.jpg, underground_road_entrance.jpg, buildings.jpg
- Logo: eidolon_logo*.png/svg

**LIMITATION:** The orchestrator model (baidu/ernie-5.5-flash-preview:free) cannot
read images. Visual inspection of these references and of rendered screenshots
requires a vision-capable agent (goal specifies Nemotron 3.5 Super VL) or the user.
This is logged as a blocker for the visual-QA portions of M1/M3.

## 4. Existing project systems (audited in code — authoritative)

Flow: scenes/main.tscn (scripts/core/main.gd) swaps menu → hub → raid → results.
Almost everything built in code. Autoloads: ItemDB, Profile, Sfx, Game, ScreenFx.

Zone framework (scripts/world/):
- Zone (base) → ZoneOutdoor (sky/fog/sun/ZoneGrade) → ZonePerimeter / ZoneEverglades / ZoneTerminal.
- Zone exposes: bounds, nav_height, player_spawn, insertions[], extractions[],
  enemy_spawns[], containers[], landmarks{}, map_data{buildings,roads,shapes,pois,
  extracts,areas}, thermal_rooms[], machine_sites[], interior_rooms[], powered_extracts[].
- Helpers: prop_at/place, container/catalog_prop/loose, record_at, extraction,
  spawn, poi/bld/area, fence_at, mark_at, add_thermal_room.
- GEOMETRY_VERSION (currently 8) must be bumped on geometry change to rebake nav.

Raid (scripts/raid/raid.gd):
- ZONE_IDS = ["perimeter","everglades","terminal"]; dispatch via match in
  zone_scene_path / zone_title / zone_short_name / zone_brief / zone_exit_lines /
  zone_insertion_ids / make_zone. Bakes tiled navmesh per zone (cached per session).
- roll_conditions(raid_no, discoveries, zone_id).

Hub (scripts/ui/hub.gd): picked_zone default "perimeter"; lists Raid.ZONE_IDS;
deploy uses zone_short_name. Adding a zone = add to ZONE_IDS + dispatch + a Zone subclass + scene.

Map pieces (scripts/world/map/, @tool MapPiece): MapBuilding, MapRoom, MapProp,
MapScatter, MapFurniture, MapContainer/MapCatalogContainer/MapLoose, MapRecord,
MapDoor/MapSign/MapFence/MapMark, MapWater, MapPath, MapRiverTerrain/RiverChannel,
MapSpawn, MapInsertion, MapExtraction, MapPoi/MapRegion/MapLandmark, MapSwitchgear,
MapMachineSite, MapMesh. At raid start zone.emit()s each piece then drops it.

Generated maps: terminal (tools/maps/terminal) and everglades (tools/maps/everglades)
build scenes from layout.gd/specs.gd/dressing.gd via shells.gd (Shell/Gen helpers).
Perimeter is hand-edited scenes. **The terminal generator + shells.gd are the best
template for a generated multi-building campus like Eidolon.**

Assets/art: MeshKit (scripts/art) + Mats.get_mat(key) only material source;
data/props.json generated (don't hand-edit); GLB characters/weapons from tools/.
Items/loot/thermal/helix all data-driven (data/).

Tests: custom framework, tests/run_tests.gd explicit suite list; LH_SUITES filter.
Map QA: res://.claude/skills/last-haul-maps/scripts/map_qa.tscn + check_look.py.
Screenshot harness: tests/screenshot.tscn (LH_ZONE, LH_PARTS; raid:x,y,z,yaw,pitch,FLAGS).

## 5. Environment facts
- Godot 4.7.2 console at C:\Users\dsmar\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe (NOT on PATH; use full path).
- No OPENROUTER_API_KEY / ANTHROPIC_API_KEY in env; no opencode.json config present.
  => Cannot actually route to Flint/Nemotron/Gemma/Sonnet from this session. Orchestrator
  performs the work directly and flags steps that require those models/vision.
- Git worktrees supported (one existing scratchpad worktree).

## 6. Reusable vs new (recommendation)
Reuse: Zone/ZoneOutdoor framework, MapPiece kit, MeshKit/Mats, terminal generator
pattern (layout/specs/dressing/shells), loot/thermal/spawn/extraction systems,
map QA + screenshot harness, UITheme.
New: ZoneEidolon (+ scene), eidolon generator tools, a substructure/underground
handling approach (ZoneOutdoor assumes open sky — Eidolon needs interior/underground
mood; likely a Zone subclass that reuses ZoneGrade but dampens sky, plus below-grade
floors at negative Y with their own lighting).

## 7. Open questions / missing info
- Exact scale of campus (no dimensions in refs). Propose ~520 x 420 m surface footprint.
- Underground = ONE playable level (user decision 2026-12-03, per
  headquarters_underground_plan.png). Lore's B1/B2/B3 collapse into one substructure
  floor. Linked to surface by the underground road ramp + service stairs/elevator.
- Whether armed-survivor NPCs exist as a faction in code yet (scav AI exists; boss
  Collector is terminal-specific). Eidolon "armed survivors" may reuse scav AI.
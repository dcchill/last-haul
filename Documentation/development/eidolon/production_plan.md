# EIDOLON — Production Plan (Milestone 1 output)

> **Frozen 2026-12-07.** All unfinished Eidolon-specific milestones below are deferred. Preserve surface, substructure, assets, lore and boss concepts; internal tests and shared compatibility fixes remain allowed. See [current policy/roadmap](../../MAP_DEVELOPMENT_STATUS.md).


## Approach
Build Eidolon as a 4th zone reusing the existing Zone/ZoneOutdoor + MapPiece +
terminal-style generator pipeline. Surface = corporate campus (overcast, like other
outdoor zones). Underground = B1/B2/B3 at negative Y with their own practical/cyan
lighting and a vehicle ramp entrance. Geography fixed; raids vary conditions/loot/spawns.

## Proposed scale & structure (to confirm against plans via vision)
- Surface footprint ~520 x 420 m, ground y = 0.
- Surface POIs: Corporate HQ (tall, boardroom top floor), Robotics Manufacturing
  (large shed, partially ruined), Security Operations Center, Data Center, R&D,
  Employee Facilities (cafeteria/medical), central plaza + parking, service roads.
- Substructure (negative Y):
  - B1 (~ -6 m): infrastructure plant, generators, security checkpoint, road entrance.
  - B2 (~ -14 m): server halls, robotics workshops, drone storage, testing chambers.
  - B3 (~ -22 m): classified labs, central AI core, prototype bays. Heaviest loot.
  - Linked by service stairs + a freight elevator + the underground road ramp.
- Insertions: surface (perimeter treeline / parking), underground road entrance.
- Extractions: surface gate(s) + a powered/conditional underground lift (needs power).

## Build method
- New `tools/maps/eidolon/` generator (layout.gd, specs.gd, dressing.gd, build.gd,
  check.tscn) modeled on tools/maps/terminal, reusing everglades/gen.gd + shells.gd.
- New `scripts/world/zone_eidolon.gd` (extends Zone; custom underground mood).
- Register in Raid.ZONE_IDS + dispatch matches + hub (automatic via ZONE_IDS).
- Bump Zone.GEOMETRY_VERSION.

## Milestones (goal §13) → concrete tasks
M1 Research/Audit — DONE (this doc set) [vision confirmation pending].
M2 Master design — map_design.md + top-down layout; scale/distances.
M3 Greybox — generate surface+underground greybox, collision, nav, insertions/extracts;
   render top-down + POV screenshots; traversal test; independent review; ERNIE approval
   recorded in progress.md. GATE: no Sonnet before approval.
M4 Architecture — detailed shells/interiors via generator; collision; nav; landmarks.
M5 Environment — vegetation, props, infrastructure, debris, background, lighting/atmo.
M6 Gameplay — loot tables, spawns (infected + scavs), extraction logic, power puzzle.
M7 Optimization/QA — perf, draw calls, z-fighting, collision/nav, map_qa + check_look.
M8 Polish — fix findings, final QA, final report.

## Parallelization (when models available)
- Worktree A: generator/layout (Flint). Worktree B: zone script + dispatch (Flint).
- Worktree C: dressing/props (Gemma). Planning reviews (Nemotron Ultra). Vision (Super VL).
- Serialize anything touching raid.gd / zone.gd / GEOMETRY_VERSION to avoid conflicts.
- This session: serialized by ERNIE (single worker).

## Acceptance
Per goal §15: implementation + review + tests + visual verification + documented
issues + explicit ERNIE approval. Never fabricate results/screenshots/approvals.
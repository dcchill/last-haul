# EIDOLON — Progress

> **Frozen 2026-12-07.** Progress below is retained history; further Eidolon production is deferred in favour of Everglades. See [current policy/roadmap](../../MAP_DEVELOPMENT_STATUS.md).


## Current milestone: interiors laid out, awaiting playtest (2026-12-03)

Every room in HQ (3 floors), R&D, Security Operations and the substructure was
re-laid in `tools/maps/eidolon/specs.gd`: oversized halls split into rooms with a
job, and cover built into the shells (`w:` low walls, counters, glazed screens and
blast barriers; `p:` columns; see the `shells.gd` header). Footprints, stairs,
keys, extracts and the three AI core entrances are unchanged.

State: build has 0 placement warnings; map QA (all checks) 0 findings; look check
on `scenes/maps/eidolon` 0 errors (104 warnings, as before); compile check 0
failures; `layouts` and `eidolon_traverse` pass. `raid` and `map_scene` each have
one failure about perimeter scavenger spawn counts (13, expected 10).

Open: playtest cover and pacing; underground lighting is unchanged and the depot
and south hall are very dark; draw calls not measured against the blockout.

---

## Previous milestone: rebuilt blockout (2026-12-03)

The M3 greybox described below was rejected and its generator rewritten. See
[brief.md](brief.md). Blockout state: builds with one placement warning (security
monitor floor locker), map QA `nav,approaches` reports no findings, the strict
traversal test passes 51/51. Not yet done: district dressing, full QA loop, renders
review, full test suite.

---

## Previous attempt (history)

## Milestone then: M3 greybox

## Completed
- Read goal.md, EIDOLON_LORE.MD (revised production-goal version; original lore
  dossier preserved in git HEAD), next steps.txt.
- Audited zone/raid/hub/map-piece framework and terminal generator in code.
- Located Godot 4.7.2 console; confirmed it runs.
- Wrote research.md, reference_catalog.md, model_usage.md, production_plan.md.
- 2026-12-03 (later session): **ALL 18 reference images visually inspected** by
  the orchestrator (direct image reading — prior session's vision blocker does
  not apply). reference_catalog.md rewritten with confirmed descriptions.
- Extracted authoritative layout data from headquarters_plan.png and
  headquarters_underground_plan.png (POIs, loot tiers, key flow, extracts,
  power zones, circulation, annotations). Recorded in reference_catalog.md.

## Decisions (user, 2026-12-03)
- Underground = ONE level only (per headquarters_underground_plan.png), not B1/B2/B3.
  The three B-levels in lore collapse into a single playable substructure floor.
- The revised EIDOLON_LORE.MD (now a production-goal doc naming the two plan
  images as authoritative) is treated as intentional; original lore in git HEAD.
- Do NOT proceed to M2/M3 greybox until reference images are visually confirmed by
  the user or a vision agent → **SATISFIED 2026-12-03: orchestrator inspected all
  images directly.** M2/M3 are UNBLOCKED.

## Active / next
- M3 remaining: capture full screenshot set (all goal §12.1 views), independent
  review pass, fix findings, then record the formal approval decision here.

## M3 status
- Generator: tools/maps/eidolon/{layout,specs,dressing,build}.tscn+gd, builds clean
  (0 warnings), OVERWRITES scenes/maps/eidolon.
- Zone: scripts/world/zone_eidolon.gd (ZoneOutdoor; nav_aabb() overridden down to
  -9.0; registered as 4th zone in raid.gd, hub is automatic via ZONE_IDS).
- Greybox contents: 4 surface buildings (HQ U-block w/ boardroom, garage, R&D
  prototype hall, security ops), skybridge (traversable slab) + 2 roof-stair
  towers, tree barrier ring, roads, 3 ponds, depot vehicle ramp into the
  underground, garage stair pit down to the shaft tunnel, and the single-level
  substructure (AI core w/ 3 entrances, cooling, depot, west lane, crawlway, nook,
  bottom lane, security room, cache, prototype room, east run, stair run/entry,
  shaft tunnel, north run, south hall).
- Keys: key_eidolon_cache (boardroom), key_eidolon_security (ramp bay ops),
  key_eidolon_proto (R&D) added to data/items.json with baked icons; doors wired
  in specs (cache single exit off the bottom lane; security room off the lane;
  proto room off the lane).
- Power: sub switchgear in the cooling room; sub_lift extract needs_power (unlocks
  with the relay fuse, per the existing switchgear system).
- Records: eidolon_evac (HQ offices board), eidolon_lockdown (ramp bay terminal).
- Registered: raid.gd dispatchers, map_insertion ids/titles, test_layouts ZONES,
  run_tests.gd suites, GEOMETRY_VERSION untouched (new zone, own nav key).
- Verified: build 0 warnings; layouts audit (room furniture, loot reach) passes;
  eidolon_nav spike passes (nav bakes at y=-7, ramps+stairs pathable);
  eidolon_traverse passes (19 key places reachable from spawn on real navmesh);
  check_compile 226 scripts 0 failures; full suite = baseline (23 pre-existing
  failures unrelated to eidolon, verified against stashed baseline) + 0 new.
- Screenshots captured: overview, HQ forecourt, garage, R&D, security ops, AI core
  server hall (lit, racks visible), sub-lift extract (dark mood, beacon prompt).
  Full view set + independent review still pending before the approval gate.

## Blocked
- Custom 3D asset production (Sonnet) — still gated behind greybox approval per
  goal §8 (correctly blocked; not a problem yet).

## Greybox approval status: PENDING REVIEW (built + tested, not yet approved)
## Asset production authorization: DENIED (greybox not yet approved)

## Outstanding issues
- Model routing (Flint/Nemotron/Gemma/Sonnet) unavailable this session; orchestrator
  doing all work directly. Logged in model_usage.md. Visual QA also handled by
  orchestrator (image-capable).
- scavenger.gd has an uncommitted tweak (RUSH→HOLD when hurt/under fire) unrelated
  to Eidolon — left untouched.

## Log
- 2026-12-03: M1 audit + docs created.
- 2026-12-03: Vision blocker cleared; all references inspected; catalog confirmed;
  M1 closed; M2 started.
- 2026-12-03: Code API audit (zone helpers, raid dispatch, nav bake limits,
  doors/keys, power, water, extracts, screenshots). Key finding: nav bake column
  starts at y=-2 → zone_eidolon must override nav_aabb(); no turret/drone
  systems exist (new code needed in M6).
- 2026-12-03: M2 COMPLETE — headquarters_layout.md (plan→world coordinates, key/
  power flow) + map_design.md (identity, traversal, loot tiers, threats, moods,
  tech approach). M3 started.
- 2026-12-03: M3 SPIKE PASSED — tests/test_eidolon_nav.gd (added to run_tests.gd):
  the raid nav template bakes walkable nav at y=-7 and paths surface→underground
  across a 30° ramp and a stair flight when the bake AABB is extended down.
  zone_eidolon.gd will override nav_aabb() (down to -8.5). Negative-Y risk cleared.
- 2026-12-03: M3 GREYBOX BUILT — tools/maps/eidolon generator + zone_eidolon.gd +
  registration + keys/records/icons. Build clean; layouts/nav/traverse tests pass;
  compile check passes; full suite matches baseline (no new failures); 7 screenshots
  captured and inspected (surface POIs + underground AI core + sub-lift all render
  and play). Documented deviations: depot ramp moved to the west service track
  (the ramp bay keeps the road + road-end extract + turret approach story); the
  prototype room's stair-run door has no shared wall in the greybox — the keyed
  door is off the bottom lane only; HQ tower re-shaped into a U-block courtyard.
  Next: full screenshot set + independent review → approval gate.
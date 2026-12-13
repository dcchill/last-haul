# Everglades roadmap

> This roadmap sets Everglades priorities. Woodlands sets the visual standard for new work across the project. See the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md).

Effective 2026-12-07. This ordering supersedes unfinished multi-map work in older
plans. Their designs and completed reports remain historical/reference material.

| Milestone | Scope and acceptance | Status |
|---|---|---|
| E0: Consolidation | Registry states; Everglades-only normal deployment; frozen maps retained; source/runtime audit; benchmark selection; actual test evidence | This delivery; see audit for validation limits |
| E1: Marina benchmark | Polish only the bounded [gold-standard zone](GOLD_STANDARD_ZONE.md), retaining its footprint and routes. Capture approach, interior, dock and combat/loot loop in daylight, dusk and fog. Compare materials and lighting with the [approved Woodlands captures](Woodlands/README.md) | Next goal; production not started |
| E2: Extraction vertical slice | Walk insertion → marina → crossing → available extraction with meaningful loot decisions, infected and scav contact; verify extraction/death/MIA and hub persistence. Fix measured gameplay gaps, not speculative features | After E1 quality review |
| E3: Performance and repeatability | Profile the same route on target hardware, including minimum-tier settings, nav load and repeated raids; meet performance standards or record and resolve the measured bottleneck | After route stabilizes; collect baseline in E1 |
| E4: Scale inside Everglades | Extend the proven workflow to cold storage, camp/lodge, ranger station and wetland transitions in small reviewed slices; preserve geography | Gated on benchmark approval and E2/E3 evidence |

## Active priorities

Everglades; core extraction gameplay; shared survival/combat/inventory/progression
systems; art standardization; a small set of required environmental assets;
modular architecture only for a demonstrated building need; performance,
stability and tools that directly shorten Everglades production. Environmental
audio and weather/thermal integration are part of the playable route, not a
separate speculative overhaul.

## Deferred, preserved work

| Existing plan | Treatment |
|---|---|
| `development/PROTOTYPE_IMPLEMENTATION_PLAN.md`, `PROTOTYPE_STATUS.md` | Historical Perimeter prototype; retain tests and evidence, do not extend that map |
| `development/Terminal Map/MAP_PLAN.md`, `MAP_PLAN_PROGRESS.md` | Frozen, including Collector content and remaining port work |
| `development/eidolon/production_plan.md`, `progress.md`, headquarters references | Frozen, including underground enrichment and additional bosses |
| `../ENRICHMENT_PLAN.md`, `../MEDTAC_MAP.md`, `../basement_design/` | Preserve as deferred map-specific design material |
| `ART_DIRECTION_MIGRATION_PLAN.md`, `art transition goals/` at repository root | Keep completed evidence; redirect unfinished environment migration to E1, defer project-wide batches |
| Architecture block/editor and large procedural expansion | Keep current tools and tests; no expansion until a concrete Everglades bottleneck requires it |
| `DPM/DPM_ROADMAP.md`, shared AI/progression plans | Only work required for a playable, stable Everglades route is active; other expansion is deferred |

Do not regenerate catalogs or maps to demonstrate progress. Use existing assets
and house tools first. Preserve frozen-map compatibility when editing shared
generators and libraries. Do not reactivate other extraction maps merely because
their code or art looks more complete.

## E1 completion evidence

- Match [Woodlands quality](ArtDirection/LAST_HAUL_ART_BIBLE.md) in scale, material response, wet and dry transitions, motivated light and readable silhouettes.
- Doors and interior/exterior paths remain navigable; loot is accessible and
  cover produces choices without blocking traversal or hiding pickups.
- A coherent failed-evacuation story visible on a player route; reuse does not
  make adjacent rooms feel identical.
- Real-raid captures, relevant automated suites and measured frame/load evidence;
  no claim of hardware compliance from headless execution.
- Review the benchmark against the art bible before expanding production.

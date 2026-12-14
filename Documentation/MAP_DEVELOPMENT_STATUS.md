# Map development status

> Woodlands is now also deployable for exploration. Check Raid.ZONE_STATES for current availability. The consolidation audit below predates that addition. See the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md).

Effective 2026-12-07. See [Everglades First](EVERGLADES_FIRST.md) for production policy.

## Repository audit before consolidation

Before this change, `Raid.ZONE_IDS` listed perimeter, everglades, terminal and
eidolon. The hub iterated that list directly and defaulted to Perimeter;
`Game.deploy` forwarded any conditions to the main screen. There was no
availability policy. All four maps have authored scenes and runtime zone classes.

| Map / runtime id | Development state | Preserved scene root | Specific systems and plans |
|---|---|---|---|
| Blackwater Everglades / `everglades` | **Active**, flagship | `scenes/maps/everglades/everglades.tscn` | `scripts/world/zone_everglades.gd`; `tools/maps/everglades/`; `development/Everglades/brief.md`; rivers, swimming, fords, conditional airboat and highway exits |
| MedTac Outbreak Perimeter / `perimeter` | **Frozen** | `scenes/maps/outbreak_perimeter/outbreak_perimeter.tscn` | `scripts/world/zone_perimeter.gd`; hand-edited scenes; `development/PROTOTYPE_IMPLEMENTATION_PLAN.md`; power, drain and discovery systems |
| Shipping Terminal / `terminal` | **Frozen** | `scenes/maps/shipping_terminal/shipping_terminal.tscn` | `scripts/world/zone_terminal.gd`; `tools/maps/terminal/`; `development/Terminal Map/`; Collector and crew, industrial/coastal encounters |
| Eidolon Headquarters / `eidolon` | **Frozen** | `scenes/maps/eidolon/eidolon.tscn` | `scripts/world/zone_eidolon.gd`; `tools/maps/eidolon/`; `development/eidolon/`, `development/Eidolon Headquarters Map/`; surface/substructure, migrated kit interiors, power/extraction progression |

`scenes/tools/`, architecture demos, realism review scenes, test arenas and addon
demos are development environments, not extraction maps. Bunker Base and other
design-only concepts remain deferred; they are not registered runtime maps.

## Shared dependencies: retain together

- `Zone`, `ZoneOutdoor`, `ZoneGrade`, `scripts/world/map/MapPiece` builders,
  `Mats`, `MeshKit`, water, terrain and vegetation are shared. Scene pieces emit
  runtime geometry and are consumed; scripts must not retain piece references.
- Terminal and Eidolon generators reuse Everglades `gen.gd` and `shells.gd`.
  A frozen-map generator is not a safe deletion target. Do not regenerate maps
  during consolidation: generators overwrite existing scenes and meshes.
- Raid navigation, combat, infected, scavengers, loot, doors, extraction, thermal,
  weather, audio, HELIX, inventory and profile progression remain shared code.
  Keep shared compatibility tests, including tests that build frozen maps.
- Materials/textures, prop registries, GLBs, PBR and kit libraries and their
  licences remain shared assets regardless of their first map of use.
- `scripts/arch/` and `tools/arch/` are experimental authoring tools; the current
  maps do not use the block editor. Do not integrate or expand it without a
  demonstrated Everglades requirement. Existing architecture work is preserved.

## Availability contract

`scripts/raid/raid.gd` is the centralized configuration: `MapState` and
`ZONE_STATES`. Active permits normal deployment; Frozen preserves internal
testing only; Experimental permits development tools only. No current extraction
map is Experimental. `ZONE_IDS` derives all registered ids, including frozen maps.
`active_zone_ids()` drives the hub; `is_zone_active()` guards selection and
`Game.deploy`. Unknown ids are unavailable. `PRIMARY_ZONE` is Everglades.

Internal tools can explicitly instantiate `Raid.make_zone(id)` or set up a
`Raid` with `Raid.roll_conditions(n, discoveries, id)`. For screenshots set
`LH_ZONE=terminal`, `perimeter` or `eidolon`. These are deliberate development
entry points; they do not change availability. The low-level helpers retain
their historical Perimeter defaults for fixture compatibility. Player deployment
always uses an explicit active id. No save schema or profile data is migrated.

## Freeze and recovery rules

Preserve scenes, meshes, scripts, layouts, generators, lore, bosses, references and
plans. Frozen work receives only shared-system compatibility fixes. Resume map
production only after Everglades establishes the quality standard and the owner
explicitly changes priorities. Reactivation requires changing `ZONE_STATES`,
reviewing the roadmap, and running that map's load/traversal/encounter tests.
No map removal or asset cleanup is part of this milestone.

Existing art transition reports are historical evidence. Plans for additional
maps, bosses, speculative procedural systems and broad asset expansion are
deferred by this policy even if an old checklist is still open. See
[roadmap](EVERGLADES_ROADMAP.md) for the active order.

## Audit limitations and pre-existing state

There is no `graphify-out/graph.json`; this inventory comes from source, scenes,
existing plans and runtime checks, not a generated graph. Several old documents
link to nonexistent `docs/` paths; actual current documentation is under
`Documentation/`. The working tree already contained a move from
`Documentation/ModularSystems/` to `Documentation/DONOTUSEModularSystems/` before
this task; that user work is left untouched. The River Map documentation was
renamed to `Documentation/development/Everglades/` during this session; that
external move is also preserved.

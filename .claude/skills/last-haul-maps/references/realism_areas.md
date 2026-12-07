# Realism areas (art transition)

The game is migrating, area by area, from the PS2 look this skill was written for to
**Stylized Low-Poly Realism** (`Documentation/`, start at its README). An area is either
wholly migrated or not: never scatter new-look pieces into an old room. The first migrated
area was the Eidolon R&D ground floor (wet lab, locker corridor, review room, loading dock),
built by the Eidolon generator's realism pass, `tools/maps/eidolon/realism.gd`. In Phase 6 the
whole of R&D, HQ, Security Operations and the stair head followed. The substructure (flooded,
nest and core rooms) stays legacy until it has a contaminated finish; the other three zones are
legacy. Status of everything: `Documentation/MIGRATION_TRACKER.csv`.

## Migrating a whole building: `"realism": "auto"`

A building spec with `"realism": "auto"` finishes every room by its recipe (`Realism.AUTO`:
office, meeting, cubicles, living, break to office; hall, stairwell to hall; lab, er, kitchen to
lab; workshop, warehouse, supply, storage, service, dock, armory, airlock, cooling, server to
utility). A room's own `"kit"` option wins, `"kit": false` opts it out, and a recipe not in AUTO
(flooded, nest, core, crawlway) is left alone. Auto rooms get half the placed grime of hand-picked
ones (`AUTO_GRIME`). Open-top rooms get no ceiling, services or fittings (nothing to hang them from).
Then rebuild the generator (about 5 seconds), bump `Zone.GEOMETRY_VERSION`, and validate below.

## How a migrated room is made

Generated maps get it from their generator; the floor plan, cover, loot, doors and spawns
don't move. In the Eidolon specs a room opts in with one option:

```gdscript
"labs": _room([250, 191, 279, 218], "lab", {"kit": {"finish": "lab"}, ...})
```

The finish (`realism.gd` `FINISHES`: lab, hall, office, utility) gives the room:

| Layer | What | From |
|---|---|---|
| Walls | 12 mm lining on every face inside the room, cut round openings, two materials split at a dado | `Realism.linings`, PBR keys |
| Floor, slab | PBR families | `floor_key`, `slab_key` |
| Ceiling | Suspended grid with dropped tiles, or exposed services (pipes on hangers, cable tray, duct) | kit modules in a `map_kit` piece |
| Lights | Kit panels or battens where the room's light grid puts them; dead ones stay dead. Colour, strength, falloff and the fitting's glow come from the finish (`LIGHTING`); amber lamps at door fittings in halls; caged wall lamps light; one reflection probe per large room; labs grade `clinical` (`MapRoom.mood`). Lights and probes are plain nodes under `Lights`, not map pieces | `kit_fixtures`, `Realism.lamp`, `Realism.practicals` |
| Trims | Skirting, crash rail or chair rail on full-height runs | kit modules |
| Fittings | Switch and socket by each door, emergency light over some | kit modules |
| Props | KitDresser in the free space (room rules plus the abandoned "story" rules) | `KitDresser.dress` |
| Existing furniture | Rematerialed, same model and collision | `remat` on map pieces, `data/pbr_remat.json` |
| Doors | Kit leaves (glazed, solid, security) on the existing hinge and collision | `kit_leaf` on `map_door` |
| Grime | Wall-foot and corner dirt, ceiling leaks, splash, a few floor stains | `KitGrunge` |
| Debris | Fallen ceiling tiles under dropped grid cells | `Realism.debris` |

The building's `wear` (default `"abandoned"`) is the one wear level for every kit room.

A hand-edited scene can use the same parts directly: a `map_kit` piece (items
`[module, Transform3D, options]`), `remat` on furniture and containers, `kit_leaf` on doors.

## Architectural standards a migrated room keeps

Numbers from `Documentation/ArtDirection/GEOMETRY_STANDARDS.md` and the kit; check there first.

- **Heights.** Storeys 3.34 or 4.24 m (the kit's two heights). A suspended ceiling sits at
  about 3.0 m in a 4.24 m storey, leaving a service void; corridors and plant rooms show
  their services instead. Nothing a player must see (windows, door heads) above the grid.
- **Openings.** Doors 1.55 x 2.12 m in the shell; kit leaves stretch to the opening. Docks
  and wide openings keep their heads clear of grid and services.
- **Transitions.** Material changes happen at a door or a structural line, never mid-wall.
  A shared wall carries each room's finish on its own side (linings), so neighbours can differ.
- **Infrastructure.** Services run along the long axis of corridors and plant rooms, on
  hangers at regular spacing; switches and sockets sit by doors at 1.15 and 0.35 m.
- **Furniture.** Deep props only against walls in rooms wide enough; floor props keep a 0.6 m
  aisle and 1.3 m from doorways (KitDresser). Gameplay cover stays the built cover (`w:`, `p:`).
- **Storytelling.** Each room answers: what was it for, who used it, what happened, what is
  left (art bible section 11). The abandoned story rules (carts and crates pushed about,
  damaged variants, dropped ceiling tiles, leaks) carry "what happened"; the room's own
  furniture carries "what was it for".
- **Clearance.** Map QA must stay clean: kit props add collision, and KitDresser keeps doors
  and stairs (`_keep_clear`) free, but check navmesh with QA after every change.

## Budgets

- Decals: Forward+ clusters at most 512 lights, decals and probes in view; `check_look.py`
  has a decal budget across all maps (it was already over before the pilot). KitGrunge gives a
  29 x 27 m lab about 40 decals; keep new grime from materials, not more decals.
- Per view the four pilot rooms added 44-171 draw calls and 0.08-0.28 M primitives (budget
  2,500 and 3.5 M). A whole building costs more: the HQ cafeteria's long view went from 1,829 to
  2,612 draw calls and 3.2 M to 4.7 M primitives (Phase 6 report). Merging a room's kit into
  smaller chunks was tried and was worse (more draw calls, no fewer primitives). Kit pieces inside buildings don't cast sun shadows (`map_kit` turns it off).

## Validating a migrated area

1. Captures before and after from fixed `raid:` views, with `X` (treatment off), plus `DfX`
   (dusk and flashlight). `LH_ZONE=<zone>`.
2. `p` flag on the same views for draw calls and primitives, before and after.
3. Map QA on the area (`--area`), `LH_SUITES='kit,kit_dresser,layouts,eidolon_traverse,map_scene'`.
4. `check_look.py` on the zone: new warnings only where the new look intends them.
5. `Zone.GEOMETRY_VERSION` bumped.

## What `check_look.py` still assumes

It encodes the old look: decal alpha 0.7-0.95, established practical light colours (the
kit finishes' identity colours are registered in `LIGHT_COLORS`; add a new one there), the
decal budget. KitGrunge follows the alpha rule. Its palette and light rules don't know PBR
families yet; a warning about them in a migrated room is a question for the art bible, not
automatically a fault.

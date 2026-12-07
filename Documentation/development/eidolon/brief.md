# Eidolon Headquarters: map brief

Authority for layout: `../Eidolon Headquarters Map/headquarters_plan.png` and
`headquarters_underground_plan.png`. Story: `lore_dossier.md`. Look: the reference
photos in the same folder, translated through `docs/art-direction.md`.

## Geography

The campus sits on a low dry shelf in swamp forest. Drainage runs south-west into a
wetland and river, which close that side; dense forest closes the north and east. The
company came for the isolation and reached it by one road, which runs from the parking
deck south between the headquarters and the research block, under their skybridge, past
the security compound and out. Everything that mattered was put one level down. When
the evacuation stopped on that road, the cars stayed where they were, and the core
below kept running.

## Scale and conventions

Both plans are 1200 px drawings of the same ground: **world = px x 0.30**, giving a
360 x 360 m map. x east, +z south, surface y = 0, one underground level at y = -8.

## Surface

| Place | x / z | Floors | Notes |
|---|---|---|---|
| Corporate HQ | 79-199 / 51-171 | 3 (0, 4.5, 8.1) | Quad round a courtyard. Boardroom on the top floor holds `key_eidolon_cache`; evacuation record |
| Parking garage | 233-333 / 27-68 | ground, 3.4, roof 6.8 | Open deck, two vehicle ramps |
| Substructure access | 291-312 / 98-111 | - | Stair house over a switchback to -8 |
| R&D | 234-327 / 125-218 | 2 (0, 4.5) | Courtyard, double-height prototype hall; `key_eidolon_proto` on a bench there |
| Skybridge | 199-234 / 160.5-166.5 | 4.5 | Glazed, walkable, sniper nest |
| Security Operations | 205-246 / 300-340 | 2 (0, 4.2) | Duty desk holds `key_eidolon_security`; lockdown record |
| Vehicle ramp trench | 209.7-255.7 / 281-293 | -8 to 0 | Inside the fenced compound |
| Wetland | south-west | - | `MapRiverTerrain`, water at -0.35 |

Insertions: West Treeline (26, 122), North Vehicle Gate (346, 90), South Road (168, 336).
Extracts: Quiet Pocket (7, 56), East of R&D (352, 174), Road End (279, 354),
Substructure Lift (222, -8, 203.5; needs power).

## Substructure (floor -8)

| Place | x / z | State |
|---|---|---|
| Cooling room, with the switchgear | 54-182 / 59-104 | flickering |
| West corridor, junction, loot nook | 54-123 / 104-173 | dark, flooded |
| Crawlway (1.5 m wide, 1.9 m high) | 87.4-89.2 / 173-199 | dark |
| Depot | 32-112 / 199-257 | dark, flooded, infected nest |
| Vehicle ramp lane | 67-210 / 256-295 | dark |
| AI core | 123-272 / 118-197, 6.2 m high | live. Exactly three entrances: west, east, wide south |
| North and east service runs, stair run | 182-312 / 79-257 | flickering |
| South hall | 181-229 / 197-239 | flickering |
| Security room (`key_eidolon_security`) | 137-159 / 197-230 | one door off the bottom lane |
| Security cache (`key_eidolon_cache`) | 159-181 / 197-230 | one door off the bottom lane |
| Prototype room and observation room (`key_eidolon_proto`) | 229-294 / 173-239 | doors off the stair run and bottom lane |
| Bottom lane | 112-294 / 239-257 | long straight sight line with cover |

## Decisions

- One underground level (the plan), although the lore names three.
- The pink block on the underground plan is two rooms: the security room and a
  single-exit security cache.
- Turrets, drones, electrified floor and steam are scenery. Threat comes from the
  existing infected and scavengers.
- Power is the existing switchgear: restoring it in the cooling room opens the
  substructure lift.

## Generator

`tools/maps/eidolon` (`layout.gd`, `specs.gd`, `shells.gd`, `landscape.gd`,
`structures.gd`, `dressing.gd`, `build.gd`). Rebuilding overwrites `scenes/maps/eidolon`:

    godot --headless --path . res://tools/maps/eidolon/build.tscn

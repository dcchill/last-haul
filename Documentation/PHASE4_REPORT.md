> Historical reference only. Use the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Phase 4 report: Eidolon environment visual pilot

Direction: Stylized Low-Poly Realism (version 3) with the owner's grunge level, **abandoned facility**. Plan: [migration plan](ART_DIRECTION_MIGRATION_PLAN.md#phase-4--environment-visual-pilot-eidolon-headquarters). Branch `art/enhanced-realism`, 2026-12-06.

## Result

| Requirement | Status |
|---|---|
| Pilot area: a lab, a corridor, an office and a utility space next to each other | Done: Eidolon R&D ground floor, wet lab (`labs`), locker corridor (`stair_s`), review room (`review`), loading dock (`loading`) |
| Floor plan, cover, loot, navigation kept | Kept. Shells, doors, cover, containers and spawns don't move; map QA 0 errors, 0 warnings |
| Materials and lighting upgraded | PBR families on floors, slabs, wall linings, columns and cover; kit light panels and battens on the existing light grid |
| Architectural detail | Suspended ceilings or exposed services, skirting, dado and crash rails, switches, sockets, emergency lights, kit door leaves |
| Purposeful prop density and storytelling | KitDresser by room type plus abandoned "story" rules; existing furniture rematerialed |
| Change the generator, not the scenes | Done (`tools/maps/eidolon/realism.gd`, `shells.gd`, `specs.gd`); scenes rebuilt, 0 placement warnings |
| Rendering switch (D8) | Done after the owner's decision (below) |
| Validation | Captures, performance, map QA, tests below; `Zone.GEOMETRY_VERSION` 11 → 12 |
| Exit gate V9 and V10 | V9 accepted; V10 measured on the RTX 4090 only, the GTX 1660 minimum still to measure |

## The grunge level

The owner found the Phase 2 lab "not grungey enough". The chosen level is an abandoned facility: grime in corners and along skirting, water stains, dust, scuffed floors, chipped paint, rust on steel, some stains and debris, with clean, real-scale shapes. It comes from three places, none of them baked into models:

| Layer | What | Where |
|---|---|---|
| Material variant `abandoned` | Desaturated, darker, rougher; dust, grime, foot wear, streaks, chips, a little rust staining | `data/pbr_materials.json` |
| `wear` option | Raises every clean, aged or dirty key on a kit item to the area's level; keeps chosen states (`@rusted`, `@contaminated`) | `KitLib.worn`, `wear` on KitLib items, MapKit, doors |
| Placed grime | Wall-foot and corner dirt, ceiling leaks with streaks and drips, splash, a few floor stains; seeded per room | `KitGrunge` |
| Story | Dropped ceiling tiles with debris below, dead light fittings, damaged prop variants, carts and crates pushed about | `realism.gd`, `KitDresser.STORY` |

A first pass used orange rust on every steel edge and blotchy tan walls; rust was removed from the variant and grime and streaks reduced. Kit test rooms also show it: `review.tscn -- rooms:lab:dressed` (`:clean` for the Phase 2 look). Render: [kit lab](Phase4/kit_lab_abandoned.jpg).

## V9: before and after

[Before (left) and after (right)](Phase4/pilot_before_after.jpg): wet lab from two sides, wet lab at dusk with the flashlight, corridor, review room, loading dock. The same fixed `raid:` views, screen treatment off.

Storytelling (art bible section 11):

| Room | What was it for | Who used it | What happened | What is left |
|---|---|---|---|---|
| Wet lab | Bench chemistry: island benches, fume hood, tiled walls, grid ceiling | Researchers | Evacuated in a hurry: carts and crates left mid-floor, ceiling tiles down, leaks and stains, a damaged hood | Bench loot and containers where they were |
| Locker corridor | Staff route to the labs: lockers, crash rail, exposed services | Staff changing in and out | Pipes leak; foot-traffic grime along the walls; a cart left in the way | Lockers to search |
| Review room | Meetings and records: office floor, chair rail, grid ceiling | Managers | Cleared out in a hurry: a steel locker forced open, crates left on the floor, a stained ceiling | Desks and cabinets |
| Loading dock | Goods in: concrete, exposed services, duct, battens | Logistics | Grime and rust; crates abandoned by the dock | Pallets, crates and the forklift |

## V10: performance

Pilot views at 1920 x 1080, RTX 4090 machine (recommended tier at most; **no minimum-tier machine measured**, D5 open). Budget per view: 2,500 draw calls, 3.5 M primitives.

| View | Draw calls before → after | Primitives before → after |
|---|---|---|
| Wet lab | 1,619 → 1,795 | 2.05 M → 2.35 M |
| Wet lab, other side | 1,954 → 2,058 | 1.91 M → 2.20 M |
| Corridor | 1,766 → 1,903 | 2.49 M → 2.71 M |
| Review room | 1,522 → 1,652 | 2.39 M → 2.62 M |
| Loading dock | 1,771 → 1,815 | 1.60 M → 1.69 M |

The first build added 250–350 draw calls per view; kit pieces inside buildings now skip sun shadows (they are lit by the room's lights), which cut it to the figures above. Frame rates are not compared: the before run shared the machine with a test run. Decals in the R&D building: 246 before, 323 after (a first build had 545). `check_look.py`'s project decal budget (2,600) was already exceeded before the pilot (about 3,711; now 3,788).

## How it is built

The Eidolon specs opt a room in with `"kit": {"finish": "lab" | "hall" | "office" | "utility"}`. The finish picks floor, wall (lower and upper, split at a dado), ceiling, light fittings, door leaves and dressing. `realism.gd` then adds, from the room's own data:

- 12 mm wall linings inside the room, cut round openings, so each room shows its own finish on a shared wall.
- A suspended grid at 3.0 m with dropped cells, or exposed services (pipes on hangers, cable tray, duct) along the long axis.
- Kit fittings where the existing light grid puts them; dead ones stay dead.
- Trims on full-height runs, a switch and socket by each door, emergency lights over some doors.
- KitDresser props in the space left free by the built cover and doorways.
- `remat` on existing furniture and containers (`data/pbr_remat.json`), and `kit_leaf` on doors.

New engine pieces: `MapKit` (merged kit items in a map scene), `PbrRemat`, `KitGrunge`, `KitLib.worn`, `remat` on `map_furniture` and `map_container`, `kit_leaf` and `wear` on `map_door`. How to migrate another area: `.claude/skills/last-haul-maps/references/realism_areas.md`.

## Tests

- Map QA on the pilot area (`--area 230,170,330,222`): 0 errors, 0 warnings.
- `kit, kit_dresser, layouts, eidolon_traverse, map_scene`: 12,151 checks, 1 failure (the perimeter's 13 authored scav spawns against 10, which predates the pilot).
- Full suite: 76,695 checks, 23 failures, all in groups that failed before the pilot (scav spawn count, progression and traits, prop moving parts and variants, weapon profiles, brute AI, one raid navigation check). None in the kit or Eidolon suites.
- New tests: wear raising, remat table, deterministic grime, and `test_pilot_rooms_are_kit_finished` (four kit rooms, ceilings or services, props, abandoned wear, remat, kit leaves; an unmigrated room stays untouched).

## Owner decisions (2026-12-06)

| Item | Decision | Applied |
|---|---|---|
| V9 | Accepted ("perfection") | Phase 4 closed |
| D8 rendering switch | Turn off | Native resolution, grain 0.15, no dither, sharpen or PSX effects by default; Low and Medium presets render at 0.67 and 0.77 with FSR; contrast 0.2, crush 0.006. Saved settings from before are migrated (screen values reset, other choices kept). The PSX effects stay as player settings until D13 |
| D5 target hardware | Minimum: a GTX 1660 build. High to Ultra: RTX 4080/4090 | Performance standards updated |

In play after D8: [captures](Phase4/d8_screen_treatment.jpg), the lab with the old treatment (top left) and the new default (top right), the corridor, and the unmigrated Perimeter.

## Open

| Item | Needs |
|---|---|
| V10 on the minimum tier | Run `raid:` views with the `p` flag on the GTX 1660 build at the Low preset (target 1080p, 60 fps) |
| D9 anti-aliasing | At native scale with AA off, thin edges alias more than at half resolution; compare the existing options (FXAA, SMAA, MSAA, FSR) |
| D13 retro option | Keep the PSX settings as an option, or remove them |
| Lighting identities and reflection probes | Not changed: room lights keep their existing colours and positions |
| Unmigrated areas under the new treatment | Every map now renders without the PSX treatment; unmigrated areas keep their old materials until their batch (plan Phase 6) |

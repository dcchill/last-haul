> Historical reference only. Use the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Phase 6 report: project-wide visual migration

Direction: Stylized Low-Poly Realism (version 3), grunge level abandoned facility. Brief: `art transition goals/phase5.md` (this plan's Phase 6). Plan: [migration plan](ART_DIRECTION_MIGRATION_PLAN.md#phase-6--project-wide-rework). Branch `art/enhanced-realism`, 2026-12-06. Tracker: [MIGRATION_TRACKER.csv](MIGRATION_TRACKER.csv).

**This is the first batch of Phase 6, not the whole phase.** The brief says to work in manageable batches and not to migrate everything at once. This report records the project-wide audit and tracker, the batch that landed (all Eidolon interiors except the contaminated substructure), and what is planned for the rest. The completion criterion ("the project consistently follows the new direction") is **not met yet**: three zones, the weapons, the infected and the humans are still in the old look.

## Result

| Brief item | Status |
|---|---|
| 1. Project-wide asset audit | Done: [below](#audit); `EXISTING_ASSET_AUDIT.csv` re-measured |
| 2. Environment migration | Batch 6.2 for Eidolon: R&D (both storeys), HQ, Security Operations, substructure stair head. Layouts, cover, loot, doors, spawns unchanged. Substructure (flooded, nest, core), skybridge, garage and the other three zones not yet |
| 3. Prop and furniture migration | Follows the environment: furniture and loot containers in migrated rooms are rematerialed, kit props dress the free space. No new third-party assets this batch, so the acquisition catalog is unchanged. Rematerial outside migrated areas not started |
| 4. Weapon and equipment migration | **Not started.** Planned as batch 6.4 ([plan](#what-is-left)) |
| 5. Character and infected migration | **Not started.** Batches 6.6 and 6.7 |
| 6. World and environmental detailing | Eidolon interiors only. Exteriors, roads, vegetation, vehicles not started |
| 7. Technical and performance validation | [Below](#performance); GTX 1660 not measured (no such machine here) |
| 8. Migration tracker | `tools/assets/migration_tracker.py` and `MIGRATION_TRACKER.csv` (467 rows) |
| 9. Final visual consistency review | Done for what is migrated, [below](#consistency-review); a project-wide review needs the remaining batches |

## Audit

From `tools/assets/audit_models.py` (446 models) and inspection. Classes are provisional, as in the plan: no model was reviewed one by one.

| Finding | Count or fact | Action |
|---|---|---|
| Models with no normal map | 335 of 446 (all legacy; the kit and third-party sets have them) | Rematerial by use count |
| Models with incomplete UVs | 225 (213 of the 262 `assets/props`) | Triplanar families first, unwrap by priority |
| Over the material-slot budget | 143 | Slot merging when a prop is rematerialed (draw calls) |
| Over the triangle budget | 30 (14 also over slots) | Review with the prop's batch |
| Duplicates | None found. Same-size groups are variants on purpose: six car colours, lights on and off, worn rigs | None |
| Missing categories | Server and data-centre equipment, exterior infrastructure (substations, fences, signage), biological contamination props, a contaminated room finish | Added to the batch plan; the catalog's research gaps cover the first two |
| Inconsistent materials | Legacy `Mats` flat colours beside PBR families wherever a migrated room meets legacy props (loot containers outside migrated rooms, vehicles, weapons) | Remat table (`data/pbr_remat.json`) extends by use count |
| Poor textures | `assets/textures` (7.6 MB) are small colour-only sets; the same CC0 sets exist with full maps | Superseded area by area by `data/pbr_materials.json` |
| Performance | Decal budget (2,600) was exceeded before the transition; the largest single cost of a migrated room was the ceiling grid (fixed below) | [Performance](#performance) |
| Conflicts with the direction | PSX settings (kept as player options, D13), `addons/psx` without a licence file, HD AK-47 (40k triangles, licence review), AI-pipeline characters with unrecorded sources | Owner decisions D6, D7, D13 |

Licence check: `check_catalog.py` 0 errors, 2 warnings (PSX Visuals and the HD AK-47, both still "Under Review", as before).

## Batch 6.2: Eidolon interiors

Method, from [Phase 4](PHASE4_REPORT.md): the generator, not the scenes. A building spec with `"realism": "auto"` finishes every room by its recipe (`Realism.AUTO`); a room's own `"kit"` option still wins and `"kit": false` opts out. Room recipes not in the table (flooded, nest, core, crawlway) stay legacy until the contaminated-finish batch, so no room is half-migrated by accident.

| Building | Kit rooms | Notes |
|---|---|---|
| R&D | 16 (9 ground, 7 first floor) | The four Phase 4 rooms keep their explicit options and full grime. The open-top prototype hall gets no ceiling, services or fittings: nothing to hang them from |
| HQ | 69 pieces | Archive, cafeteria, offices, kitchen, ER |
| Security Operations | 5 | Ops, bay, records, armory, watch floor |
| Stair head | 1 | Hall finish |
| Substructure | 0, deferred | Needs the contaminated finish (biological and wet variants) |

Before and after, the same fixed views, screen treatment off: [HQ cafeteria](Phase6/hq_cafeteria_before.png) → [after](Phase6/hq_cafeteria_after.png); [R&D lobby](Phase6/rd_lobby_before.png) → [after](Phase6/rd_lobby_after.png); [security ops](Phase6/security_ops_before.png) → [after](Phase6/security_ops_after.png).

Two changes to shared assets came out of measuring it:

| Change | Why | Effect |
|---|---|---|
| `kit_inst_ceiling_grid_240`: one tile slab and ten continuous rails instead of 16 tiles and 25 rail pieces; the broken variant keeps its tile gaps on continuous rails | A migrated building holds 1,000 to 3,000 ceiling cells; the grid was the largest single cost | 492 → 132 triangles (full), 500 → 320 (broken); kit checks pass, same look from below |
| `KitDresser` office desks 1–2 → 0–1 per room; `KitGrunge` skips patches on walls under 4 m and keeps two corners in rooms narrower than 4 m; rooms finished by recipe get half the placed grime | The HQ doubled its decals and added 88 desks of 4,899 triangles | HQ decals 1,791 → 1,027 |

A third idea, merging each room's kit mesh in 10 m chunks to improve culling, was built and measured, and **reverted**: draw calls rose from 2,619 to 3,905 and primitives fell by 3%.

## Performance

Views at 1920 x 1080 on an RTX 4090 (`raid:` views with `Xp`). Budget per view: 2,500 draw calls, 3.5 M primitives ([performance standards](ArtDirection/PERFORMANCE_STANDARDS.md#2-frame-budgets)). "Before" is the same build with the building's realism switched off.

| View | Draw calls before → after | Primitives before → after |
|---|---|---|
| HQ cafeteria, long view | 1,829 → 2,612 | 3.18 M → 4.67 M |
| HQ corner | 1,075 → 1,388 | 2.21 M → 3.02 M |
| Security ops | 1,265 → 1,275 | 1.72 M → 1.77 M |
| R&D workshop, long view across the hall | 2,724 → 2,935 | 2.84 M → 3.43 M |
| R&D lobby | 1,519 → 1,658 | 1.93 M → 2.42 M |
| R&D prototype hall | 1,709 → 1,734 | 1.89 M → 2.17 M |
| R&D chamber | 1,887 → 2,053 | 1.85 M → 2.18 M |

**Over budget:** the HQ cafeteria long view (primitives 4.7 M against 3.5 M, draw calls 2,612 against 2,500). The legacy build already ran 3.2 M there and 3.8 M at dusk with the flashlight. The R&D workshop view was over on draw calls before (2,724). Nothing was measured on the GTX 1660 minimum tier (D5), so **V10 is still open** and the HQ is the first thing to measure there. If it misses, the cheapest levers are the services ceiling in very large rooms, fewer story props, and the HQ's 4,899-triangle office desks (the desk and shelving targets were set in Phase 3).

Frame rates were 130 to 172 fps in these views on the 4090 (one run, nothing else running); on that card they say little about the 1660. Decals: project total 3,788 before this batch, 4,223 after (budget 2,600, already exceeded). Load time and texture memory were not measured separately; the batch adds no textures.

## Batch 6.1: lighting identities (HQ and R&D)

Written for the owner. Light positions, counts and the dead-fitting shares are unchanged; what changed is what each room's light is like. Values are in `tools/maps/eidolon/realism.gd` (`LIGHTING`, `EMERGENCY`, `CAGED`) and follow [section 4 of the lighting standards](ArtDirection/LIGHTING_STANDARDS.md#4-colour-and-identities).

| Finish | Lamp colour | Strength and pool | Glow of a live fitting | Also |
|---|---|---|---|---|
| Lab | (0.86, 0.97, 0.92), about 5,000 K, slightly green | even: range �1.15, soft falloff | `light_cool` | graded `clinical` (it was `contaminated`, red-black, by recipe) |
| Office | (1.0, 0.93, 0.82), about 4,000 K | uneven: each fitting �30% | `light_office` | rooms styled `warm` keep their 2,700 K lamp and glow |
| Hall | (0.96, 0.95, 0.88), about 4,000 K | �0.9, range �0.9, falling off faster: the rhythm of fittings reads | `light_panel` | amber emergency lamp (range 3.5, energy 0.5) at each door fitting |
| Utility | (1.0, 0.87, 0.68), about 3,400 K | �1.3, range �0.75, hard falloff: pools with dark between | `light_warm` | each caged wall lamp now lights (range 4.5, warm) |

Styles that are story colours (`service` flicker, `core`, `red`) keep their own colour. Dead fittings stay dead and dark. A panel's glow now matches its lamp, and the two new emissive keys go dark with the others when the power is cut (`EMISSIVE_OFF`).

**Reflection probes.** One per room above a floor area that depends on the finish (lab 30 m�, hall 45, utility 40, office 110): box-fitted to the room, interior, captured once, no ambient. 91 in the zone (HQ 69, R&D 16, Security 5, stair head 1). They live next to the lamps, not in the room pieces, because pieces are removed at raid start. In the views measured they cost nothing visible: steady fps was the same with and without them, and the raid-start frame (about 100 ms) was the same. Not measured on the GTX 1660, and not while walking between rooms on slower hardware, so **V10 is still open for this too**.

**Grade.** `MapRoom` has a new `mood` option, carried into `ZoneGrade`. Kit labs set it to `clinical`; it can be set per room in the spec (`"kit": {"mood": ...}`).

**Counts.** HQ 182 ceiling lamps and R&D 44, as before. New: 79 and 18 practicals (all unshadowed, faded from 22 to 28 m, ranges 3.5 to 4.5 m). At most 32 unshadowed lights in view is the standard; the busiest view measured stayed in range, but I did not count lights in view directly.

**Look check.** `check_look.py` now knows the six new colours; without that it raised 200 warnings about them. It is back to its 8 old warnings and the one decal-budget error that predates this.

Views (`Documentation/Phase6/`): `hq_cafeteria_light.png` (office), `rd_labs_light.png` (lab), `hq_corridor_dusk.png` (hall at dusk: amber lamps at the doors, cool light between), `rd_workshop_dusk.png` (utility at dusk). Draw calls and primitives in these views are the same as in the table above: lights and probes add none.

What this does not fix: day views of offices differ from before only slightly, because the overcast ambient dominates; the identities show at dusk, in fog and with the lights as the main source. The cafeteria is still over the primitive budget.

## Tests and QA

- Map QA on all of Eidolon (60 buildings, 128 rooms, 2,939 pieces, 124 doors, 24,878 navmesh polygons): **0 new errors, 0 new warnings**.
- `kit, kit_dresser, layouts, eidolon_traverse, map_scene`: all pass except one check that predates the transition (the perimeter's 13 authored scav spawns against 10). `test_pilot_rooms_are_kit_finished` was rewritten for the larger scope: 16 R&D kit rooms, no ceiling required in the open-top hall, the void room and the substructure undressed, HQ, Security and the stair head dressed with kit door leaves.
- Full suite: 76,983 checks, 23 failures, the same count and groups as before the transition (scav spawn count, progression and traits, prop moving parts and variants, Galil profile and family, one brute AI check). None in the kit, kit dresser, layouts or Eidolon suites. The new Phase 6 checks pass.
- `Zone.GEOMETRY_VERSION` 12 → 13.

## Consistency review

Of what is migrated, against the checklist in the brief:

| Check | Result |
|---|---|
| Proportions | Kit modules and props share real scale and the two storey heights; unchanged legacy furniture is rematerialed in place at its own size |
| Materials behave consistently | One wear level (`abandoned`) for every kit room; steel, drywall, concrete, vinyl and tile come from one library. Legacy furniture is the weak spot: its shape is simple beside the kit props, and several pieces (chairs, tables in the cafeteria) read as legacy next to the new ceiling and walls |
| Lighting follows the standards | **For the HQ and R&D, yes (batch 6.1, below).** Each finish has a lighting identity, big rooms have reflection probes, and kit labs grade clinical. Light positions and counts are unchanged. Security Operations and the stair head take the same identities but were not reviewed one by one. Room lighting outside these buildings is unchanged |
| Architecture believable | Suspended ceilings or exposed services, skirting, rails, switches, sockets, kit door leaves, 12 mm linings. Open-top hall correctly has none |
| Characters fit the world | **Not migrated.** Scavs and infected still wear painted textures with no normal maps; they will look flat next to the new rooms until batches 6.6 and 6.7 |
| Infected share one biological identity | Unchanged by this batch (three creatures from one pipeline); the biological material family exists |
| Storytelling consistent | Each finish carries the abandoned story rules; the HQ and Security have no authored story beyond them (what was it for, who used it, what happened, what is left) |
| No legacy elements left unintentionally | Intentional and listed: the substructure's contaminated rooms, the bridge, the garage and exterior structures, outdoor ground and trees, the weapons, humans, infected and UI |

The Eidolon zone is therefore **not yet whole**: the plan says a zone is switched only when whole. The partial state is deliberate (the substructure is a different district reached by stairs and lift, and its finish needs the contaminated variants), and the tracker lists it as Deferred.

## What is left

In priority order from the [plan](ART_DIRECTION_MIGRATION_PLAN.md#phase-6--project-wide-rework). Each is one batch with its own validation; none should start without the owner's go-ahead, because they change what the player sees every frame.

| Batch | Work | Gate |
|---|---|---|
| 6.1 Lighting, rest | HQ and R&D done (section "Batch 6.1"). Left: the substructure's contaminated light, per-zone presets, the probe presets in `Graphics`, a power-cut check of the new emissive keys, and a flashlight-only and fog review per room | V5 per area |
| 6.2b Substructure and exteriors | Contaminated finish for flooded, nest and core rooms; skybridge, garage, outdoor ground families | Map QA, V10 |
| 6.4 Weapons | One atlas per weapon (albedo, normal, ORM) with `tools/realism/blender/remat.py`, keeping markers and the part system. The AK-47 passed V4 as a test scene; Galil first for its failing entries. First-person animation compatibility stays | V4 per weapon, weapon tests |
| 6.5 Props | Rematerial by use count; slot merging for the 143 over-slot models | V6 |
| 6.6 Infected | Atlas per creature on the existing mesh; Runner passed V4 | V4, rig and ragdoll tests, V8 silhouettes |
| 6.7 Humans | Per-scav rematerial, gear split kept | V4, V8 |
| 6.3 Loot containers outside migrated areas | Readable forms and looted states | V8 |
| 6.8 Vegetation, vehicles, distant scenery | Bark and foliage families, far meshes | V10 |
| Zones | Hub, Perimeter, Terminal, Everglades, one at a time through their generators (Terminal and Everglades overwrite their scenes; read `docs/development/River Map/brief.md` first) | Map QA, `check_look.py` updated for the new look, V9 and V10 per zone |

Open owner decisions that these depend on: D6 (non-redistributable assets), D7 (AI-generated assets; blocks reuse of the infected and survivor sources), D9 (anti-aliasing), D10 (UI), D13 (retro option), and V10 on the GTX 1660.

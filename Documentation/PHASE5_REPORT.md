> Historical reference only. Use the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Phase 5 report: production pipeline integration

Direction: Stylized Low-Poly Realism (version 3). Brief: `art transition goals/phase4.md` (this plan's Phase 5). Plan: [migration plan](ART_DIRECTION_MIGRATION_PLAN.md#phase-5--production-pipeline-integration). Branch `art/enhanced-realism`, 2026-12-06.

The plan starts Phase 5 after the pilot is accepted; the owner asked for both now, pilot first. If the pilot review changes the look, the skills change with it: they point at the standards and data rather than repeating numbers.

## Result

| Brief deliverable | Where |
|---|---|
| Audit of production skills | Below |
| Updated hard-prop production skill | `.claude/skills/last-haul-props/SKILL.md` (new, in the repository; supersedes the user-level `lowpoly-props-godot` for this project and keeps its modelling, validation, naming and export discipline) |
| Free-asset discovery, mandatory, with a cache | `tools/assets/find_asset.py`; skill section 1; pipeline step 2 |
| Modular prop workflow | `tools/kit/blender/components.py`, `@family` in `props.py`, skill section 3 |
| Updated map-generation skills | `last-haul-maps` (two looks, `references/realism_areas.md`), `last-haul-level-generation`, `map-room-forge`, `environment-naturalization`; `last-haul-humans` notes what changes later |
| Procedural placement | `KitDresser` (room-type rules, wall, centre, hung, on-prop, loose story props, damaged share), `KitGrunge`, the Eidolon realism pass |
| Godot integration | `MapKit`, `PbrRemat` and `remat` on map pieces, `kit_leaf` and `wear` on doors, `KitLib.worn` |
| AI usage recommendations | [AI usage](AssetProduction/AI_USAGE.md) |
| Documentation | [Asset pipeline](AssetProduction/ASSET_PIPELINE.md) (commands, skill table), [Phase 4 report](PHASE4_REPORT.md) |

## Audit

| Skill or tool | Finding | Done |
|---|---|---|
| `lowpoly-props-godot` (user level) | Flat colours, PSX chunkiness, baked vertex grime; no free-asset step; no PBR | Replaced for this project by `last-haul-props`; the user-level skill is untouched |
| `last-haul-maps` | Describes only the current PS2 look; nothing on kit rooms | Added "two looks during the transition" and the realism areas reference; the old rules still maintain unmigrated areas |
| `check_look.py` | Encodes the old look (decal alpha, light colours, decal budget) | Not changed: its rules still hold for unmigrated maps, and migrated rooms pass them. Noted in the reference as what it still assumes |
| `last-haul-level-generation` | No ceiling void, kit heights or service routes | Short section added |
| `map-room-forge` | Cover and clearance rules hold; nothing on kit dressing | Paragraph added |
| `environment-naturalization` | Flat palette ground | Note on PBR ground families in migrated areas |
| `last-haul-humans` | Painted light, matte only | Note: unchanged until humans migrate, what to keep |
| `tools/kit/blender` | Each prop built from scratch; no variants | Shared components and families |
| Prop research | Catalog workbook and audit read in full each time | `find_asset.py` prints matching rows only |

Nothing was removed. The user-level `lowpoly-gun-godot`, `lowpoly-humans-godot` and `lowpoly-organics-godot` are outside the repository and their groups migrate later; they were not changed.

## Validation on representative tasks

| Task | Run | Result |
|---|---|---|
| Hard-surface prop | Laboratory fume hood (large, 1.52 x 0.90 x 2.65 m): `find_asset.py fume hood` returned the research gap (no free source on Poly Haven) and the code-built modular `mod_chm_fumehood` (a modular-props chamber, no kit variants); built as an original kit family from components, sash as a sliding part | `build.py --check` clean after two fixes it found (bounds, a floating sash handle); 1,386 triangles, 5 slots (ceiling 5,000 / 5); reads as a fume hood in the dressed lab |
| Modular prop assembly | Steel locker and fume hood from the same `carcass`, `door` and `handle`, each with a `damaged` variant (doors ajar or hanging, sash dropped, glass gone) | Four props, one build, 0 check failures; locker 1,564 triangles (medium 2,000) |
| Room layout | The four pilot rooms: finish per room type, linings, ceilings, trims, fittings, doors | Map QA 0 errors and warnings; floor plan unchanged |
| Procedural placement | KitDresser in the pilot rooms with the abandoned story rules and damaged variants | Deterministic per seed; doors and stairs kept clear; `test_kit_dresser` passes; one fume hood in the lab, a forced locker and crates in the review room, carts and a crate in the corridor |
| Godot integration | New props into `data/kit.json` by the build, `--import`, KitLib, MapKit in the regenerated Eidolon scenes, remat of existing furniture | `test_kit` (2,351 checks with Eidolon traverse), pilot test, full suite with no new failures |

Compared with the Phase 1 standards (budgets, slots, real proportions, PBR keys by name, no baked wear) and Phase 3 (components at the same detail as the existing kit), all five pass. Effort: the two families took about one build and two check fixes; the rest of each task was data and rules, not models.

Renders: [prop families](Phase4/prop_families.jpg) (`review.tscn -- families`), [kit lab, abandoned](Phase4/kit_lab_abandoned.jpg).

## Not done

- **LOD**: still Godot's automatic mesh LOD on import; no authored LODs.
- **`check_look.py` for the new look** (density, value range, PBR families): deferred until a second area migrates, so the rules are drawn from more than one example.
- **Lighting identities and probes per room**: not part of the pilot; the realism pass reuses the existing light grid.
- **Catalog research-gap row** for laboratory equipment: should now name the fume hood as built in the kit. The workbook is edited by hand and was not changed.
- **AI-generated geometry**: D7 open; blockouts and references only.

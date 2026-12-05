# Art direction migration plan

From the PS2 survival-horror look to Enhanced Stylized Realism. Standards: [art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md).

## Rules

1. Nothing is deleted or overwritten until its replacement is validated in game.
2. Gameplay, data keys, item ids, saves, floor plans and collision are preserved.
3. Migrate by area or asset group, never by scattering new assets into old areas.
4. The game stays playable and tests stay green after every batch.
5. Search and licence checks come before modelling ([pipeline](AssetProduction/ASSET_PIPELINE.md)).

## Classification

| Class | Test | Action |
|---|---|---|
| **Reusable** | Passes the [quality checklist](AssetProduction/QUALITY_CHECKLIST.md) as is | Keep |
| **Upgradeable** | Scale, silhouette and gameplay setup are right; fixable with bevels, UVs, materials or added detail for less than half the cost of new | Adapt in place, same key |
| **Replaceable** | A licensed candidate meets the standard for less than upgrading | Integrate behind the same key; keep the old file until validated |
| **New Production Required** | No acceptable existing or free asset | Original production |

Procedure for each asset:

1. Run `python tools/assets/audit_models.py`.
2. View it in engine beside the art bible.
3. Check the catalog and search for candidates.
4. Write the decision in the `reviewed_class` column of the [audit CSV](AssetProduction/EXISTING_ASSET_AUDIT.csv). The script keeps that column.

## Provisional assessment

The CSV's `provisional_class` is **sorted by rule from folder and measurements. No model has been individually reviewed.**

| Group | Provisional class | Basis |
|---|---|---|
| Gameplay code, data, collision, navigation, floor plans | Reusable | Not art |
| Audio | Reusable | Recorded, licensed, direction-neutral |
| `assets/props` (262) | Upgradeable | Real dimensions and `Mats` keys; 213 lack complete UVs, none has normal maps, 143 exceed slot budgets |
| Modular props (109, code-built) | Upgradeable | Condition system maps onto material variants |
| Code-built props (`props*.gd`) | Upgradeable or Replaceable | Not covered by the GLB audit; review by use count |
| Textures (`assets/textures`) | Upgradeable | Same CC0 sets exist with full PBR maps |
| Trees (12) | Upgradeable | Silhouettes work; materials don't |
| Scripted weapons: AR-15, Galil, AK-47, UMP | Upgradeable | Part system, markers and rebuild scripts exist |
| Pistol, Model 700, shotgun | Replaceable | Low-poly remakes; replacement candidates are incomplete |
| Retired weapons (`m1911`, `m4`, `rifle`, `coachgun`) | Replaceable, no work | Unused |
| Scavs and survivor parts (20) | New Production Required | Under budget, not PBR |
| Infected (3) | New Production Required | Faceted palette models; their cmodel source pipeline is no longer on this machine |
| HD AK-47 | Under licence review | See below |
| Maps (4) | Upgradeable | Layouts stay; kit, materials, lighting and dressing change |
| UI kit | **UNDECIDED** | A PSX horror skin; changing it is outside this goal |

## Phases

| Phase | Scope | Exit gate |
|---|---|---|
| 1. Foundation (this) | Standards, kit and pipeline documents, catalog, audit tools | Owner accepts the direction and answers the blocking decisions |
| 2. Materials and prototypes | Surface shader PBR path, material families, kit priority 1, ten props, Blender to Godot automation, performance measurements | Four test rooms and ten props pass the checklist |
| 3. Eidolon pilot | One laboratory, corridor, office and utility space; lighting and post-processing switch | Before and after captures, within budget, tests and map QA unchanged |
| 4. Workflow integration | Update production skills and scripts from pilot lessons | Representative tasks pass using the updated skills |
| 5. Full migration | Remaining areas and asset groups in batches | Project-wide consistency review |

Briefs for phases 2–5 are in `art transition goals/` at the repository root.

## Next production phase: Phase 2

Do these in order. Each unblocks the next.

1. **Settle blocking decisions** 1–4 below.
2. **Material test scene** with a fixed camera list under the checklist's lighting conditions, and a harness extension that logs draw calls, primitives, frame time and texture memory.
3. **PBR path** in `surface.gdshader` and `Mats` ([engine work](ArtDirection/MATERIAL_STANDARDS.md#10-engine-work-needed-phase-2-not-done)). Start with painted plaster, concrete, vinyl and painted metal, using the full maps of the ambientCG sets already integrated.
4. Remaining families and the two trim sheets.
5. **Kit priority 1** modules and the four test rooms.
6. **Ten props**, searching the catalog first. The research gaps already show that the medical cabinet, medical cart, filing cabinet and most lab equipment need more searching.
7. Performance report, standards corrections, catalog update.

Eidolon is the Phase 3 pilot. Its modular props are built but not yet placed in its rooms ([prop audit](../docs/development/eidolon/prop_audit.md)); do that as part of the pilot rather than separately in the old style.

## Risks

| Risk | Effect | Mitigation |
|---|---|---|
| Better materials on box geometry still look flat | Pilot disappoints | Kit trim and bevels ship with materials, not after |
| Mixed styles during migration | Looks worse than either | Whole areas only |
| Draw calls rise with kit pieces and PBR props | Frame budget broken | Slot limits, per-room batching, measure each batch |
| Free assets vary in style and weight | Inconsistent world | Consistency rules; adaptation step is mandatory |
| Characters and infected are all new work | Largest cost, unscheduled | Prove one human base and one infected early in Phase 5, or sooner |
| Generators overwrite hand edits | Lost work | Change generators; read each map's brief first |
| Old look enforced by tests and `check_look.py` | False failures | Update checks with the assets they cover |
| Repository size grows with 2K sources | Slow clones (`.git` is already about 430 MB) | Commit final textures only; consider Git LFS before Phase 3 |

## Licensing and provenance findings

Found during inspection. Nothing was removed.

| Item | Finding | Needed |
|---|---|---|
| `assets/weapons_hd/ak47` | Generated with Hunyuan3D 2.1, whose licence excludes the EU, UK and South Korea. Whether that covers outputs isn't established. The export preset includes all resources, so it ships even with the setting off | Read the licence; keep, exclude from export, or remove |
| `addons/psx` | No licence file here or in the local download | Find the source licence, or remove with the PSX effects |
| `assets/infected`, `assets/survivor` | AI pipeline (Qwen image edit, TRELLIS.2) from reference sheets whose origin isn't recorded | Record model licences and sheet origin; both groups are due for replacement |
| `docs/design/inspo/`, `Design References/Tarkov/**/images` | Third-party screenshots with no licence record, in a repository that appears public | Owner decides whether to keep them in the repository |
| `docs/last_haul_lore_bible` | Notes a name collision between MedTac and another company in the lore | Resolve before signage is designed |

## Open decisions

Blocking Phase 2:

1. **Target hardware.** Accept the [proposed tiers](ArtDirection/PERFORMANCE_STANDARDS.md#1-target-hardware-undecided-proposed-tiers)?
2. **Repository visibility and non-redistributable assets.** Stay public and use only redistributable assets, or go private or add a separate asset store?
3. **AI-generated assets.** Allowed in shipped content, and under which model licences?
4. **Rendering switch.** Agree that PSX effects, half-resolution rendering and heavy grain are removed with the first migrated area?

Needed later:

5. Anti-aliasing method (measured in Phase 2).
6. UI restyle: keep the PSX horror kit or replace it.
7. Budget for paid assets, if free sources can't cover characters and infected.
8. Whether first-person arms and animations move to a new rig with the characters.
9. Player-selectable "retro" look: keep as an option, or drop (current proposal: drop).

## Assumptions

- Cooperative multiplayer is a design goal; no netcode exists, so art work only has to avoid putting gameplay state in presentation.
- "Free-to-use first" applies to new and replacement assets; existing original assets are upgraded when that is cheaper.
- The brief's MedTac "accidental release" matches the lore bible: an engineered, transmissible HELIX agent, followed by concealment.
- Godot stays at 4.7.2, Forward+, Jolt.

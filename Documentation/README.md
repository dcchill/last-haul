> Current art authority: [Cinematic Low-Poly Biopunk v4](ArtDirection/LAST_HAUL_ART_BIBLE.md), implemented only in the opt-in Project Eden benchmark pending visual approval. Legacy version 3 descriptions and reports below are historical; other maps remain frozen. [Foundation progress](ArtDirection/FOUNDATION_PROGRESS.md).

# Art direction and asset production

> Current production: **Everglades First**. All new environment work initially serves Everglades; unfinished project-wide or Eidolon-specific expansion is deferred. Existing reports below remain historical evidence. See [current policy/roadmap](EVERGLADES_FIRST.md).


Standards for Last Haul's move to **Stylized Low-Poly Realism** (version 3): low-poly geometry with PBR materials, realistic lighting and atmosphere. The material library, architecture kit and ten props built in Phase 2 sit beside the existing assets; the [revalidation](PHASE2_REVALIDATION.md) judges them against version 3. The target look is the [laboratory render](Phase2/lab.jpg) at version 3 budgets. The Eidolon interiors (R&D, HQ, Security, stair head) are migrated (Phases 4 and 6); the other maps, the substructure and the weapon, character and infected assets are not yet.

## Documents

| Document | Use it for |
|---|---|
| [Art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) | The look. Start here |
| [Geometry standards](ArtDirection/GEOMETRY_STANDARDS.md) | Triangle, material-slot and LOD budgets, pivots, collision |
| [Material standards](ArtDirection/MATERIAL_STANDARDS.md) | PBR families, texture sizes, texel density, trim sheets, variants |
| [Lighting standards](ArtDirection/LIGHTING_STANDARDS.md) | Light types, room identities, exposure, post-processing |
| [Performance standards](ArtDirection/PERFORMANCE_STANDARDS.md) | Target hardware, frame budgets, culling, measured baseline |
| [Architecture kit](ModularSystems/ARCHITECTURE_KIT.md) | Modular grid, module list, snapping and connection rules |
| [Asset pipeline](AssetProduction/ASSET_PIPELINE.md) | Sourcing, licensing, Blender and Godot steps, skill update requirements |
| [Quality checklist](AssetProduction/QUALITY_CHECKLIST.md) | Gate before anything is integrated |
| [Acquisition catalog](AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) | Every third-party candidate and integration, with licence |
| [Existing asset audit](AssetProduction/EXISTING_ASSET_AUDIT.csv) | Measured list of current models with a provisional migration class |
| [Transition plan](ART_DIRECTION_MIGRATION_PLAN.md) | Roadmap, priorities, classification, validation tests, open decisions |
| [Version 3 change summary](ART_REVISION_V3_SUMMARY.md) | What was kept, changed and removed |
| [Phase 2 report](PHASE2_REPORT.md) | What was built, test and performance results, limitations |
| [Phase 2 revalidation](PHASE2_REVALIDATION.md) | Phase 2 judged against version 3: tests V1–V5, what passes, what is left |
| [Phase 3 report](PHASE3_REPORT.md) | Props under budget, facets, side-by-side, the room placer, door leaves, gaps, timing |
| [Phase 4 report](PHASE4_REPORT.md) | Eidolon pilot: the abandoned grunge level, before and after, storytelling, performance |
| [Phase 5 report](PHASE5_REPORT.md) | Skills and tools updated for the new look, validated on representative tasks |
| [Phase 6 report](PHASE6_REPORT.md) | Project-wide rework: audit, batches landed, performance, consistency review, what is left |
| [Migration tracker](MIGRATION_TRACKER.csv) | Every area, asset group and measured asset with status, sourcing, licence, integration and validation |
| [AI usage](AssetProduction/AI_USAGE.md) | Which steps use a model, a script or a check; keeping context small |

## Authority

- For **art direction and asset standards**, this folder replaces [docs/design/01_ART_DIRECTION_BIBLE.md](../docs/design/01_ART_DIRECTION_BIBLE.md). The art bible is authoritative over the other documents here and over the older phase briefs.
- For **gameplay, world, infection, economy and audio**, [docs/design](../docs/design/00_MASTER_GAME_DESIGN_BIBLE.md) is unchanged and still authoritative.
- [docs/art-direction.md](../docs/art-direction.md), [docs/props.md](../docs/props.md), [docs/modular_props.md](../docs/modular_props.md) and [docs/map_editing.md](../docs/map_editing.md) describe **how the current build works**. They stay accurate until the code changes.
- Until a map or asset group is migrated, maintain it in its current style. Don't mix the two looks inside one area.

## Status labels

| Label | Meaning |
|---|---|
| **DECIDED** | Follows directly from the project owner's direction or from existing code that stays |
| **PROPOSED** | A starting value. Validation tests it and may change it, with the reason written down |
| **UNDECIDED** | Needs the project owner. Listed in the [migration plan](ART_DIRECTION_MIGRATION_PLAN.md#open-decisions) |

Numbers in these documents are **PROPOSED** unless marked otherwise.

## Tools

```powershell
# Check the catalog's licence and completeness rules (exit code 1 on errors)
python tools/assets/check_catalog.py

# Look an asset need up in the kit, registries, audit and catalog before any search
python tools/assets/find_asset.py <words>

# Re-measure every model and rewrite the audit CSV
python tools/assets/audit_models.py

# Rewrite the migration tracker (area status comes from the built scenes)
python tools/assets/migration_tracker.py
```

Both use only the Python standard library. This folder holds a `.gdignore`, so Godot doesn't import it.

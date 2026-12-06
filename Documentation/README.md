# Art direction and asset production

Standards for Last Haul's move to **Enhanced Stylized Realism**. Phase 1 wrote the standards; Phase 2 added a material library, an architecture kit and ten props beside the existing assets. No map, existing asset or setting has changed.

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
| [Migration plan](ART_DIRECTION_MIGRATION_PLAN.md) | Classification rules, phases, open decisions, next step |
| [Phase 2 report](PHASE2_REPORT.md) | What was built, test and performance results, limitations |

## Authority

- For **art direction and asset standards**, this folder replaces [docs/design/01_ART_DIRECTION_BIBLE.md](../docs/design/01_ART_DIRECTION_BIBLE.md) and the "low-poly" art statements in the master design bible.
- For **gameplay, world, infection, economy and audio**, [docs/design](../docs/design/00_MASTER_GAME_DESIGN_BIBLE.md) is unchanged and still authoritative.
- [docs/art-direction.md](../docs/art-direction.md), [docs/props.md](../docs/props.md), [docs/modular_props.md](../docs/modular_props.md) and [docs/map_editing.md](../docs/map_editing.md) describe **how the current build works**. They stay accurate until the code changes.
- Until a map or asset group is migrated, maintain it in its current style. Don't mix the two looks inside one area.

## Status labels

| Label | Meaning |
|---|---|
| **DECIDED** | Follows directly from the Phase 1 goal or from existing code that stays |
| **PROPOSED** | A starting value. Phase 2 tests it and may change it, with the reason written down |
| **UNDECIDED** | Needs the project owner. Listed in the [migration plan](ART_DIRECTION_MIGRATION_PLAN.md#open-decisions) |

Numbers in these documents are **PROPOSED** unless marked otherwise.

## Tools

```powershell
# Check the catalog's licence and completeness rules (exit code 1 on errors)
python tools/assets/check_catalog.py

# Re-measure every model and rewrite the audit CSV
python tools/assets/audit_models.py
```

Both use only the Python standard library. This folder holds a `.gdignore`, so Godot doesn't import it.

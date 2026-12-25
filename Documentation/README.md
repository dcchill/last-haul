# Art direction and asset production

For Sentinel and Spectre, follow the [AR optics standard and validation record](AROptics/README.md). It covers the physical sights, display boundaries, power, supply and tests.

For fictional weapon art, use the [weapon art standard](../.agents/skills/last-haul-weapon-art-standard/SKILL.md) and the [Vektor PC-9 Meridian review](Meridian/README.md). Check weapon and attachment imports against the [scale reference](../tools/weapons/scale/reference-v1.json). Run the [catalog guard and full assembly check](../tools/weapons/scale/verify.py) before accepting changed art.

For first-person handling, use the [AR-15 motion standard and local review procedure](HumanAnimation/WeaponMotion.md).

Use the [regional environment standard](Environment/STANDARD.md) for site and material reviews. The [regional survey](Environment/README.md) records current coverage, matched views, test results and unresolved work.

For raid lighting, see the [SDFGI profiles and performance review](GI/README.md) and [matched gameplay views](GI/index.html).

Apply the mandatory [architecture and environmental loot standard](ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

**[Grounded survival realism](ArtDirection/LAST_HAUL_ART_BIBLE.md) is the approved visual direction for all future Last Haul work.** Use the [Woodlands comparison](Woodlands/compare.html) and [in-engine captures](Woodlands/README.md) as the quality reference. Adapt the treatment to the location and gameplay.

The [HELIX wildlife field guide](Wildlife/README.md) covers solo raids, wildlife sourcing, sample recovery, population checks and performance.

The [Drifter production ledger](Drifters/README.md) tracks raid integration, asset provenance, captures, checks and outstanding performance work.

The [HELIX implementation and capture log](HELIX/README.md) covers mutation mechanics, FIELD OS, raid checks and remaining work.

The [survivor campaign guide](Replayability/README.md) covers field assignments, investigations, regional freight, the bunker display, equipment history and replay tests.

The [Quest Studio guide](QuestStudio/README.md) covers visual campaign authoring, the existing runtime integration, playtest isolation and validation.

The [Environmental Detail Generator](PEDS/README.md) covers reversible building weathering, pilot captures and performance checks.

## Production documents

| Document | Use it for |
|---|---|
| [Art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) | The look. Start here |
| [Geometry standards](ArtDirection/GEOMETRY_STANDARDS.md) | Screen coverage, construction, detail levels, pivots and collision |
| [Material standards](ArtDirection/MATERIAL_STANDARDS.md) | PBR families, texture sizes, texel density, trim sheets, variants |
| [Lighting standards](ArtDirection/LIGHTING_STANDARDS.md) | Light types, room identities, exposure, post-processing |
| [Performance standards](ArtDirection/PERFORMANCE_STANDARDS.md) | Target hardware, frame budgets, culling, measured baseline |
| [Woodlands implementation](Woodlands/Fieldwork.md) | Research, project files and captured evidence |
| [World events](WorldEvents/README.md) | Raid operations, aircraft source, console controls, Godot captures and timings |
| [Helicopter flight and risk](development/Aircraft/README.md) | Simple controls, noise, Drifter and scav response, Redline airspace, condition, hangar and recovery, tuning and limitations |
| [Player experience and usability](UI/usability/README.md) | Journey audit, interaction and UI standard, implementation ledger, updated captures and regression results |
| [FIELD OS](FieldOS/README.md) | Physical tablet controls, integration contracts, captures and validation |
| [Quarantine War canon](Lore/Last_Haul_Quarantine_War_Canon.md) | [History](Lore/Last_Haul_Master_Timeline.md), [dictionary](Lore/Last_Haul_Lore_Dictionary.md), [JCC and Redline](Lore/JCC_AND_REDLINE.md), [One Nation](Lore/ONE_NATION.md) and [integration status](Lore/JCC_INTEGRATION.md) |
| [Quarantine War field records](Lore/README.md) | Discovery, radio, site captures, evidence and asset manifests, checks and limitations |
| [Loot and inventory art](Loot/README.md) | Item catalogue, model and print sources, Godot contact sheets, performance and outstanding reviews |
| [Interface art review](UI/README.md) | Production screens, concepts, 182 decisions and regression evidence |
| [Blackwater Everglades](Blackwater/README.md) | Prop placements, wetland details, matched Godot captures and performance |
| [Asset pipeline](AssetProduction/ASSET_PIPELINE.md) | Sourcing, licensing, Blender and Godot steps, skill update requirements |
| [Quality checklist](AssetProduction/QUALITY_CHECKLIST.md) | Gate before anything is integrated |
| [Acquisition catalog](AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) | Every third-party candidate and integration, with licence |
| [Existing asset audit](AssetProduction/EXISTING_ASSET_AUDIT.csv) | Measured list of current models with a provisional migration class |
| [Adoption](ART_DIRECTION_MIGRATION_PLAN.md) | Applying the standard within an existing area |
| [AI usage](AssetProduction/AI_USAGE.md) | Responsibilities, asset provenance and tooling |

## Historical evidence

These records describe previous milestones. Treat numerical caps and classifications as information about those builds.

| Document | Contents |
|---|---|
| [Version 3 change summary](ART_REVISION_V3_SUMMARY.md) | What was kept, changed and removed |
| [Phase 2 report](PHASE2_REPORT.md) | What was built, test and performance results, limitations |
| [Phase 2 revalidation](PHASE2_REVALIDATION.md) | Phase 2 judged against version 3: tests V1–V5, what passes, what is left |
| [Phase 3 report](PHASE3_REPORT.md) | Props under budget, facets, side-by-side, the room placer, door leaves, gaps, timing |
| [Phase 4 report](PHASE4_REPORT.md) | Eidolon pilot: the abandoned grunge level, before and after, storytelling, performance |
| [Phase 5 report](PHASE5_REPORT.md) | Skills and tools updated for the new look, validated on representative tasks |
| [Phase 6 report](PHASE6_REPORT.md) | Project-wide rework: audit, batches landed, performance, consistency review, what is left |
| [Migration tracker](MIGRATION_TRACKER.csv) | Every area, asset group and measured asset with status, sourcing, licence, integration and validation |

## Authority

The [master design bible](design/00_MASTER_GAME_DESIGN_BIBLE.md) and its supporting documents govern gameplay and world design. The current art bible governs presentation. [Everglades First](EVERGLADES_FIRST.md) sets extraction development priorities. Woodlands is the deployable visual reference. Respect the requested scope, map status and existing gameplay contracts.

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

The Python utilities above use the standard library. This directory contains a .gdignore to keep the reference captures out of Godot imports.

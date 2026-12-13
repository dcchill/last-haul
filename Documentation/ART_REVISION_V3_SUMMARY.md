> Historical reference only. Use the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Art direction revision 3.0: change summary

From "Enhanced Stylized Realism" (version 2) to **Stylized Low-Poly Realism** (version 3). Documentation only: no asset, map, code, setting or production skill changed.

## Retained

- Meter scale and the gameplay dimension table; doorway and navigation clearances.
- Desaturated industrial palette with functional accents; Runner and Brute green.
- PBR channel conventions (albedo without baked light, ORM, OpenGL normals), `Mats` as the only material source, `pbr_` keys, six variants, four-layer wear.
- Lighting strategy: dynamic lights, one shadowed sun, probes indoors, AgX, light budgets, room identities, readability rule.
- Architecture kit grid, pivots, connection and gameplay rules; dressing existing shells without redrawing floor plans.
- Environmental storytelling questions; MedTac's characterization.
- Infected archetype designs, including the Stalker's lack of eyes; weapon markers, parts and fictional names; rig and hit-zone contracts.
- Twelve-step asset pipeline, licence table, public repository rule, acquisition catalog.
- Frame budgets, proposed hardware tiers, rendering strategy, measurement method.
- Removal of PSX effects; no voxel art.

## Modified

| Topic | Version 2 | Version 3 |
|---|---|---|
| Identity | Grounded realism that may use modelled depth | Low-poly geometry is the identity; realism comes from materials and light |
| Facets | Flat-shaded faceted models not allowed | Deliberate facets allowed; untextured flat colour still not allowed |
| Proportions | Real proportions; humans about 7.5 heads | Near-real overall sizes, chunkier parts; current stylized characters kept |
| Edges and curves | Bevel everything approachable; 12–32 segments | Selective single chamfers; 6–24 segments |
| Depth threshold for geometry | 15 mm | About 25 mm |
| Triangle budgets | For example character 15–25k, first-person weapon 15–30k, medium prop 1–5k, with minimums | Character 3.5–10k, weapon 3–10k, medium prop up to 2k, ceilings only |
| Character textures | 2K body | 1K body; 2K for bosses and first person |
| Existing characters and infected | New production | Upgrade first; silhouettes preserved |
| Free asset fit | Realism quality bar | Must also fit low-poly density after adaptation |
| Roadmap | Five phases | Six phases, with material and modular prototypes revalidated separately |
| Evaluation | Checklist and six consistency rules | Eight scored criteria plus the checklist |

## Added

Quality tiers, an approved reference collection, a geometry-or-material rule, standards for rusted metal, biological surfaces and contamination, space-type, clutter, loot and point-of-interest standards, animation and deformation rules, scalability presets, zone and group priority order, and visual validation tests V1–V10.

## Removed

- "Don't use low-poly" statements, and the rule rejecting low-poly source libraries outright.
- Photoreal-leaning targets: minimum triangle counts, high-density character, infected and weapon budgets, real facial topology as a requirement.
- Voxel-related requirements: none remained in version 2. The prohibition on voxel art stays.

## Documents touched

Art bible, transition plan, geometry, material, lighting and performance standards, architecture kit, asset pipeline, quality checklist and the folder README; pointer text in the master design bible, the legacy art bible, `docs/art-direction.md`, the root README and `CLAUDE.md`.

## Not updated, on purpose

| Item | Why | When |
|---|---|---|
| Production skills | The brief defers them until the bible is final | Phase 5 |
| `tools/assets/audit_models.py` and the audit CSV | Code and generated data; still on version 2 budgets | Phase 2, first item |
| Acquisition catalog | No acquisitions; candidate scores predate version 3 | As candidates are revisited |
| `art transition goals/` | Owner's briefs; mapped in the plan (decision D15) | Owner |
| Phase 2 report, code comments naming version 2 | Historical record; code | As files are next edited |

Unresolved decisions (D1–D15) and validation tests are in the [transition plan](ART_DIRECTION_MIGRATION_PLAN.md).

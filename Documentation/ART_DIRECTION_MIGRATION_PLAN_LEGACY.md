> Historical reference only. Use the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Last Haul — Art Direction Transition Plan

> Priority update 2026-12-07: **Everglades First** supersedes the remaining production order. Preserve completed phases and decisions; the next environment pilot is the Everglades marina. Further frozen-map migration and broad asset batches are deferred. See [current policy/roadmap](EVERGLADES_ROADMAP.md).


**Version 3.0.** The project-wide art rework roadmap toward **Stylized Low-Poly Realism**: from the current PS2 survival-horror build to low-poly geometry with PBR materials and realistic light. Standards: [art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md).

## Rules

1. Nothing is deleted or overwritten until its replacement is validated in game.
2. Gameplay, data keys, item ids, saves, lore, floor plans and collision are preserved.
3. Rework before replace. An existing low-poly model with a good silhouette is kept and rematerialed.
4. Migrate by area or asset group, never by scattering new assets into old areas.
5. The game stays playable, and no batch adds test failures.
6. Search and licence checks come before modeling ([pipeline](AssetProduction/ASSET_PIPELINE.md)).

## Starting point

| Item | State |
|---|---|
| Build | PS2 survival-horror look: colour-only textures, PSX effects, half-resolution render |
| Existing models | Already low-poly (median 781 triangles for props, about 3k for infected). No embedded normal maps; most lack complete UVs |
| Prototypes | A PBR library (15 families, 7 variants), 98 kit modules and ten props exist beside the game ([report](PHASE2_REPORT.md), [revalidation](PHASE2_REVALIDATION.md)). No map uses them |
| Version 3 validation | V1–V5 pass ([revalidation](PHASE2_REVALIDATION.md)). V6–V10 not run |

## Roadmap

| Phase | Scope | State | Exit gate |
|---|---|---|---|
| 1. Visual foundation | Art bible, material and lighting standards, quality tiers, references, approved reference collection | Documents revised; approvals open | Owner accepts the bible and approves the first reference assets |
| 2. Material and rendering prototypes | PBR libraries, materials on low-poly models, lighting configurations, interior and exterior tests | **Complete** (2026-12-05) | Tests V1–V5 pass and decisions D1–D4 are made |
| 3. Modular asset prototypes | Representative architecture and props, material consistency, assembly, workflow efficiency | Largely built; needs revalidation | Tests V6–V8 pass; effort per asset recorded |
| 4. Environment visual pilot | Eidolon Headquarters | **Complete** (2026-12-06, [report](PHASE4_REPORT.md)): V9 accepted, D5 and D8 decided; V10 on the minimum tier still to measure | Test V9 and V10 pass; owner accepts before and after |
| 5. Production pipeline integration | Skills, scripts, checks, procedural placement | **Complete** (2026-12-06, [report](PHASE5_REPORT.md)) | Representative tasks succeed with the updated workflows |
| 6. Project-wide rework | Prioritized batches | **In progress** (started 2026-12-06, [report](PHASE6_REPORT.md), [tracker](MIGRATION_TRACKER.csv)): batch 6.2 landed for the Eidolon interiors and batch 6.1 (lighting identities, probes) for the HQ and R&D; weapons, infected, humans, the other zones and vegetation are planned | Final consistency and performance review |

### Phase 1 — Visual foundation

| Work | Status |
|---|---|
| Revise the art bible | Done (version 3.0) |
| Material standards | Revised ([material standards](ArtDirection/MATERIAL_STANDARDS.md)) |
| Lighting standards | Revised ([lighting standards](ArtDirection/LIGHTING_STANDARDS.md)) |
| Asset quality tiers | Defined ([bible section 5](ArtDirection/LAST_HAUL_ART_BIBLE.md#5-quality-tiers)) |
| Visual reference standards | Defined ([sections 2–3](ArtDirection/LAST_HAUL_ART_BIBLE.md#2-where-we-are-now)) |
| Approved reference collection | Slots listed ([section 4](ArtDirection/LAST_HAUL_ART_BIBLE.md#4-approved-reference-collection)); **nothing approved** |

### Phase 2 — Material and rendering prototypes

Reuse the built library; don't start over. Results: [revalidation report](PHASE2_REVALIDATION.md). Target look: the [laboratory render](Phase2/lab.jpg) at version 3 budgets ([art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md#owners-direction-the-laboratory-render)).

| Work | Status |
|---|---|
| 1. Align audit budgets with version 3 and rewrite the audit CSV | Done, with `tools/kit` and `test_kit` |
| 2. Review the material board on low-poly models; tune normal depth and detail scale | Done; passes V1 |
| 3. Add wood, ground, biological and contamination | Done; biological is an authored tissue set |
| 4. Rematerial one prop, weapon, human and infected | Done with authored maps in test scenes; passes V4 |
| 5. Lighting configurations and probe presets | Done in test scenes; passes V5 with proposed values |
| 6. Prototype the new post-processing values | Done in test scenes |

### Phase 3 — Modular asset prototypes

1. **Done.** Check the 98 kit modules against version 3: facets, chamfers, chunkiness of trim and frames.
2. **Done; reviewed in the props lineup.** Rework or replace the Phase 2 props that exceeded version 3 budgets (office desk 6,898, electrical panel 4,800, storage container 4,500, shelving 4,348, medical cart 2,500, workstation 2,196 against 2,000 for medium; industrial lamp 1,500 and microscope 1,499 against 600 if classed small).
3. **Done.** Test original, existing and adapted third-party props side by side.
4. **Placer and door leaves done; gaps assessed, not built ([report](PHASE3_REPORT.md)).** Close kit gaps the pilot needs; write the placer that dresses existing shells from room data; connect door leaves to `Door`.
5. **Done for machine time; authoring time not measured.** Record time per module and per prop, to confirm the workflow stays efficient.

### Phase 4 — Environment visual pilot: Eidolon Headquarters

Pilot area: one laboratory, one corridor, one office and one utility space, adjacent enough to walk through. **Complete** on the R&D ground floor with the owner's grunge level, abandoned facility ([report](PHASE4_REPORT.md)). The owner accepted it (V9) and decided D5 and D8; the rendering switch is applied.

- Floor plans, gameplay layout, cover, loot and navigation are preserved. Any layout change needs owner approval.
- Upgrade materials and lighting; add architectural detail (frames, trim, ceilings, services) and prop density with a purpose.
- Improve storytelling per [bible section 11](ArtDirection/LAST_HAUL_ART_BIBLE.md#11-environment-art). Eidolon's modular props are built but unplaced ([prop audit](../docs/development/eidolon/prop_audit.md)); place them during the pilot, rematerialed.
- Change the generator, not the generated scenes.
- The rendering switch (PSX effects off, render scale, grade) lands here as one reviewed change, including saved settings.
- Validate in Godot: before and after captures, performance on a target-tier machine, map QA, test suites, `Zone.GEOMETRY_VERSION` bumped.

### Phase 5 — Production pipeline integration

Done alongside the pilot, at the owner's request. Skill states are in the [pipeline](AssetProduction/ASSET_PIPELINE.md#production-skills-updated-in-phase-5); results in the [Phase 5 report](PHASE5_REPORT.md).

| Area | Work |
|---|---|
| Modular asset creation | Shared components, variant generation, version 3 budgets in build checks |
| Procedural placement | Room-type rules, wall and floor placement, clearance constraints, deterministic seeds |
| Blender to Godot | One scripted export, import and validation path |
| AI-assisted modeling | Simplification step, licence and input-origin records, same checklist |
| Material creation and reuse | Family and variant workflow; no per-asset duplicates |
| Consistency checks | Update `check_look.py`, budget tests and map QA to the new look, together with the assets they cover |
| Effort | Cheap deterministic steps in scripts; models read only the documents and catalog rows they need |

### Phase 6 — Project-wide rework

Priority score per item: **visual impact + reuse + gameplay importance**, each 1–3. Higher first; cheaper first on ties. Scores below are proposed from inspection and use no play data.

| Order | Group | Impact | Reuse | Gameplay | Total | Main work |
|---|---|---|---|---|---|---|
| 1 | Lighting, atmosphere and rendering settings | 3 | 3 | 3 | 9 | Presets, probes, grade, room identities; lands per area |
| 2 | Architecture and shared materials | 3 | 3 | 2 | 8 | Kit dressing, families on shells, facades, ground |
| 3 | Loot containers and interactables | 2 | 3 | 3 | 8 | Readable forms, looted states, rematerial |
| 4 | Weapons, arms and equipment | 3 | 2 | 3 | 8 | Rematerial, UVs, selective geometry |
| 5 | Environmental props | 2 | 3 | 2 | 7 | Rematerial by use count; fix slot counts |
| 6 | Infected | 3 | 1 | 3 | 7 | Preserve silhouettes; textures, UVs, deformation |
| 7 | Human characters and bosses | 2 | 2 | 2 | 6 | Rematerial; keep rig and gear split |
| 8 | Vegetation, vehicles, distant scenery | 2 | 2 | 1 | 5 | Bark and foliage materials, far meshes |

Infected and human prototypes happen early (Phase 2, item 4), even though their full rework comes late.

**Zone order (proposed):** Eidolon (pilot), then hub, Outbreak Perimeter, Shipping Terminal, Everglades. Shared assets migrate with the first zone that uses them; a zone is switched only when whole.

Track each item and area in the [migration tracker](MIGRATION_TRACKER.csv) (`python tools/assets/migration_tracker.py`; area status is read from the built scenes) with: status, class, required changes, sourcing, licence, integration, validation.

## Classification

| Class | Test | Action |
|---|---|---|
| **Reusable** | Passes the [quality checklist](AssetProduction/QUALITY_CHECKLIST.md) as is | Keep |
| **Upgradeable** | Silhouette, scale and gameplay setup are right; fixable with UVs, materials, slot merging or modest geometry for less than half the cost of new | Adapt in place, same key |
| **Replaceable** | The silhouette or construction fails, and a licensed candidate meets the standard for less | Integrate behind the same key; keep the old file until validated |
| **New Production Required** | Can't be upgraded and no acceptable free asset exists | Original production |

Procedure for each asset: run `python tools/assets/audit_models.py`; view it in engine beside the reference collection; check the catalog and search; write the decision in the `reviewed_class` column of the [audit CSV](AssetProduction/EXISTING_ASSET_AUDIT.csv), which the script keeps.

## Provisional assessment under version 3

By group, from measurements and the captures. **No model has been individually reviewed**. The CSV's `provisional_class` and flags now follow version 3.

| Group | Provisional class | Basis |
|---|---|---|
| Gameplay code, data, collision, navigation, floor plans | Reusable | Not art |
| Audio | Reusable | Recorded, licensed, direction-neutral |
| `assets/props` (262) | Upgradeable | Density suits the style; need UVs, PBR families, fewer slots |
| Modular props (109, code-built) | Upgradeable | Conditions map onto material variants |
| Code-built props (`props*.gd`) | Upgradeable or Replaceable | Review by use count |
| Textures (`assets/textures`) | Upgradeable | Same CC0 sets exist with full PBR maps |
| Trees (12) | Upgradeable | Silhouettes work; materials don't |
| Scripted weapons: AR-15, Galil, AK-47, UMP | Upgradeable | Part system, markers and rebuild scripts exist |
| Pistol, Model 700, shotgun | Upgradeable, replace if silhouette fails | Single-piece remakes; review first |
| Retired weapons (`m1911`, `m4`, `rifle`, `coachgun`) | No work | Unused |
| Scavs and survivor parts (20) | Upgradeable | Chunky silhouettes and gear split fit; need PBR and UVs |
| Infected (3) | Upgradeable if UVs and weights allow, otherwise new production to the same design | Silhouettes are preserved either way; original source pipeline is gone |
| HD AK-47 (40k triangles) | Not in this direction | Four times the budget, and under licence review |
| Maps (4) | Upgradeable | Layouts stay; kit, materials, lighting and dressing change |
| UI kit | **UNDECIDED** | PSX horror skin |

## Free asset acquisition

Search, verify the licence (commercial use, and redistribution if committed), judge fit with the style, adapt, and create originals only when nothing suits. Never assume a free download permits commercial use. Rules, licence table and catalog fields: [asset pipeline](AssetProduction/ASSET_PIPELINE.md). Existing catalog candidates were scored for version 2; re-check their fit before download.

## Visual validation tests

Proposed for Phases 2–4. Capture with the screenshot harness or `tools/realism/review.tscn`; post-processing off unless stated. Save captures and numbers beside the phase report.

| ID | Test | Setup | Pass when |
|---|---|---|---|
| V1 | Material board on low-poly forms | Every family and variant on a faceted barrel, chamfered box and flat wall; sun, overcast, interior, flashlight | Each material is identifiable without its colour name; no crawl or sparkle at 5 m; values in range |
| V2 | Detail frequency | One wall and one prop at 1 m, 5 m and 15 m, also downscaled to half size | Silhouette and large wear still read; fine detail fades to calm |
| V3 | Facet acceptance | Barrel, pipe and wheel at the segment guide, then doubled | Owner picks the lowest version that looks intentional at 1.5 m |
| V4 | Rematerialed legacy asset | One existing prop, weapon, human and infected, before and after, same view | Silhouette unchanged; clearly better surface response; rig, markers and tests intact |
| V5 | Lighting configurations | One interior and one exterior in day, dusk, fog, practicals only, flashlight only | Mid-grey card reads as mid-grey when lit; routes and doors readable; a threat at 10 m detectable |
| V6 | Mixed-source lineup | Original, existing and adapted third-party props together, plus a 1.75 m reference | Blind viewers can't pick out the third-party ones by density or noise; all score no 0 in the checklist |
| V7 | Modular assembly | Four kit rooms at both heights, one rotated 30°, plus a 20 m corridor | No seams or coplanar faces; navmesh through every door; repeat not countable |
| V8 | Silhouette read | Infected, scavs, loot containers and weapons as black shapes in fog at 15 and 40 m | Correct identification by someone who didn't make them |
| V9 | Pilot comparison | Fixed Eidolon views before and after, including dusk and flashlight | Owner accepts; rooms answer the four storytelling questions |
| V10 | Performance | Pilot views on a minimum-tier and recommended-tier machine, per preset, with probes and shadows | Within [frame budgets](ArtDirection/PERFORMANCE_STANDARDS.md#2-frame-budgets); load time within limit |

## Open decisions

D1–D4 were **decided** on 2026-12-05 as proposed below, with D2 as real proportions and D3 adding authored maps for characters and held items ([record](PHASE2_REVALIDATION.md#decisions-d1d4)):

| ID | Decision | Proposed answer |
|---|---|---|
| D1 | How faceted? Flat-shaded facets on round forms, or smoothed normals with polygonal outlines? | Smooth shells and pipes with sharp edges at about 48°, flat on boxes and cloth folds; confirm with V3 |
| D2 | How exaggerated? Part thickness up to 1.5 times; how stylized are human proportions? | Keep current character proportions; confirm with V4 |
| D3 | Texture character: photo-sourced sets as downloaded, or simplified/hand-adjusted to calm detail? | Photo-sourced, reduced detail; confirm with V1 and V2 |
| D4 | Do version 3 triangle budgets hold, including adapted scans? | Hold as ceilings; note exceptions per asset |

Needed before Phase 4:

| ID | Decision |
|---|---|
| D5 | **Decided 2026-12-06:** minimum is a GTX 1660 build; High to Ultra on an RTX 4080/4090 ([performance standards](ArtDirection/PERFORMANCE_STANDARDS.md#1-target-hardware-decided-d5-2026-12-06)) |
| D6 | Repository visibility and non-redistributable assets: stay public with redistributable files only, go private, or add a separate store? |
| D7 | AI-generated assets: allowed in shipped content, and under which model licences? |
| D8 | **Decided 2026-12-06:** turned off by default with the pilot; settings kept for now (D13), saved settings migrated ([lighting standards](ArtDirection/LIGHTING_STANDARDS.md#7-post-processing-under-the-new-direction)) |

Needed later:

| ID | Decision |
|---|---|
| D9 | Anti-aliasing method |
| D10 | UI restyle: keep the PSX horror kit or replace it |
| D11 | Budget for paid assets |
| D12 | Whether first-person arms and animations move to a new rig |
| D13 | Optional "retro" look as a player setting, or drop it (proposal: drop) |
| D14 | Target look reference: should the untracked industrial-interior screenshot in `docs/design/inspo/` be an official mood reference? Its source and licence aren't recorded |
| D15 | The version 2 phase briefs in `art transition goals/`: rewrite for this roadmap, or retire |

## Relationship to the phase briefs

The briefs in `art transition goals/` predate version 3 and number phases differently. Where they disagree, this plan and the art bible win.

| Brief | This plan |
|---|---|
| `phase2.md` (materials and prototypes) | Phases 2 and 3 |
| `phase3.md` (Eidolon pilot) | Phase 4 |
| `phase4.md` (workflow integration) | Phase 5 |
| `phase5.md` (full migration) | Phase 6 |

"Enhanced stylized realism", "realistic proportions" and "improved geometry" in the briefs are to be read as the version 3 standards.

## Risks

| Risk | Effect | Mitigation |
|---|---|---|
| Realistic materials on very simple boxes still look flat | Pilot disappoints | Trim, frames, chamfers and lighting ship with materials |
| Photo textures fight low-poly shapes | Reads as cheap realism | V1–V3 and V6 before volume work |
| Mixed styles during migration | Looks worse than either | Whole areas only |
| Draw calls rise with kit pieces and PBR props | Frame budget broken | Slot limits, per-room merging, measure each batch |
| Free assets vary in density and style | Inconsistent world | Mandatory adaptation step; reject poor fits |
| Existing models lack UVs | Rematerial costs more than expected | Triplanar families first; unwrap by priority |
| Generators overwrite hand edits | Lost work | Change generators; read each map's brief |
| Old look enforced by tests and `check_look.py` | False failures | Update checks with the assets they cover |
| Test failures that predate the transition | Regressions hide | Compare against a recorded baseline ([report](PHASE2_REPORT.md#testing)) |
| Repository size grows with textures | Slow clones | Commit final textures only; consider Git LFS before Phase 4 |

## Licensing and provenance findings

Recorded in Phase 1 of version 2. Nothing was removed.

| Item | Finding | Needed |
|---|---|---|
| `assets/weapons_hd/ak47` | Generated with Hunyuan3D 2.1, whose licence excludes the EU, UK and South Korea. Whether that covers outputs isn't established. The export preset includes all resources, so it ships even with the setting off | Read the licence; keep, exclude from export, or remove |
| `addons/psx` | No licence file here or in the local download | Find the source licence, or remove with the PSX effects |
| `assets/infected`, `assets/survivor` | AI pipeline from reference sheets whose origin isn't recorded | Record model licences and sheet origin before reusing them |
| `docs/design/inspo/`, `Design References/Tarkov/**/images` | Third-party screenshots with no licence record, in a repository that appears public | Owner decides whether to keep them |
| `docs/last_haul_lore_bible` | Notes a name collision between MedTac and another company | Resolve before signage is designed |

## Assumptions

- Cooperative multiplayer is a design goal; no netcode exists, so art work only keeps gameplay state out of presentation.
- Godot stays at 4.7.2, Forward+, Jolt.
- "Free-to-use first" applies to new and replacement assets; existing original assets are upgraded when that is cheaper.

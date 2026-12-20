# AI usage in art production

Apply the mandatory [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

Brief all tools and assistants against the [current art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md) and relevant [Woodlands images](../Woodlands/README.md). For buildings, furniture and props, open the nearest revised [Station 07 view](../Woodlands/station07/README.md). Give the generator a concrete description of visible joins, hardware, contact wear and evidence of use, especially when it cannot access repository images. Include physical scale, function, surfaces, wear causes, lighting conditions and the intended camera distance. Use an in-engine review for acceptance.

How to spend model time on art work without losing quality. It applies to every skill
that makes or places assets (`last-haul-props`, `last-haul-maps`, `last-haul-level-generation`,
`map-room-forge`, `last-haul-humans`, `environment-naturalization`).

## Who does what

| Work | Use | Why |
|---|---|---|
| Is it already made or researched? | `python tools/assets/find_asset.py <words>` | Searches the kit, the prop registry, modular props, the audit and the catalog (including rejected candidates and research gaps) and prints matching rows only. No model needed. |
| Geometry, UVs, budgets, coplanar and floating checks | `tools/kit/blender/build.py --check` | Deterministic, catches the faults reviewers miss |
| Material families and wear | `data/pbr_materials.json`, KitLib options | Data, not code; one line per variant |
| Rematerialing existing props | `data/pbr_remat.json`, `PbrRemat` | One table for every prop; no per-prop work |
| Dressing a room | `KitDresser` rules, `KitGrunge` | Seeded and repeatable; rules are reviewed once |
| Map checks | Map QA, `check_look.py`, the test suites | Pass or fail without reading the scene |
| Design: what a room is for, what reads, what to cut | Claude (strongest available model) | Judgement against the bible, the reference and the render |
| Reviewing a render against the standard | Claude | The checks can't judge silhouette, proportion or mood |
| Writing a generator, rule or option from a clear spec | A cheaper coding model (Qwen, Codex or a smaller Claude) | The spec and the checks carry the quality |
| Repetitive edits across many files | A Python script, kept in `tools/` if it will be used again | Cheaper and exact |

Rule of thumb: **a model decides, a script repeats, a check judges.** If a step is done the
same way twice, it belongs in a script or a data table.

## Keep context small

- Start with `find_asset.py`, not the catalog workbook or the audit CSV. Read the rows it prints.
- Read one section of a standard (the skills' authority tables point to it), not the whole
  `Documentation/` folder.
- For a map change, read `realism_areas.md` and the room's spec line, not the generated scenes.
  Generated scenes are output; the generator and specs are the source.
- Pass a cheaper model the filled prompt template from `last-haul-props` plus the component
  signatures (`tools/kit/blender/components.py` docstrings), not the whole kit.
- Keep decisions in documents (plan, reports, catalog rows, research gaps) so the next session
  reads a line instead of repeating the work.

## Where a model is still needed

- Choosing the room's purpose and story beats (bible section 11).
- Judging renders at reach, room distance and 15 m.
- Deciding reuse, adapt or original when a catalog row is close but not right.
- Document decisions requiring the owner with the supporting evidence.

## AI-generated geometry

The existing exception covers the three generated infected models and five textured props recorded in the repository. Preserve its scope. Additional generated meshes need the applicable authorization and license review before shipping. Record the tool, model, input origin and rights. Apply the same quality and performance checks as for authored assets.

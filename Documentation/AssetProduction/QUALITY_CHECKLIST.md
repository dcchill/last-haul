# Quality checklist

Run before marking an asset or area `Integrated`. Every item is pass, fail or not applicable. A fail blocks unless a note says why it's accepted.

## A. Source and licence

- [ ] Project and catalog searched first
- [ ] Catalog row complete: creator, URL, licence, attribution, download date
- [ ] Licence read on the asset's own page and allows commercial use and, if committed, redistribution
- [ ] No ripped content, real brands or unclear origin
- [ ] Credit added to `CREDITS.md` (and the in-game Credits window for CC BY)
- [ ] `python tools/assets/check_catalog.py` passes

## B. Scale and construction

- [ ] Metres; dimensions match the real object; checked beside a 1.8 m reference
- [ ] Origin, facing and wall-back follow the convention
- [ ] No floating or interpenetrating parts; construction makes sense
- [ ] No coplanar faces in different materials (2 mm)
- [ ] Silhouette is clear; chamfers or sharp edges chosen deliberately; facets read as intentional at 1.5 m
- [ ] Detail that doesn't affect silhouette, shadow or gameplay is in materials, not triangles

## C. Geometry and materials

- [ ] Triangles and material slots within the class budget
- [ ] UVs present; tangents if normal-mapped
- [ ] LOD or visibility range set
- [ ] Materials use shared families where possible
- [ ] Texture sizes and texel density within the standard
- [ ] Albedo in range with no baked light; metallic is 0 or 1; normals are OpenGL
- [ ] Wear has a physical cause and varies roughness
- [ ] Detail stays calm at 5 m: no noise, crawl or sparkle

## D. Gameplay

- [ ] Collision is simple and matches what looks solid; footprint unchanged if replacing
- [ ] Surface type and penetration set
- [ ] Keys, item ids and loot tables unchanged
- [ ] Doors, drawers and looted states still work
- [ ] Navmesh: doors and routes walkable (map QA for map changes)
- [ ] Cover, sightlines and loot visibility still read

## E. Look, in engine

Capture each and compare with neighbours:

- [ ] Neutral studio light
- [ ] Overcast day outdoors, or practicals indoors
- [ ] Flashlight only
- [ ] Dusk
- [ ] Fog
- [ ] Post-processing off (`X`)
- [ ] Readable silhouette at engagement distance
- [ ] Consistent density, value, palette and wear with its surroundings
- [ ] Rooms: function, occupant and event are legible

## F. Performance and tests

- [ ] Draw calls and primitives measured before and after in a fixed view
- [ ] Within the [frame budgets](../ArtDirection/PERFORMANCE_STANDARDS.md#2-frame-budgets)
- [ ] Repeats batched; no duplicate materials
- [ ] `check_compile.gd` and the relevant test suites run, results recorded
- [ ] `Zone.GEOMETRY_VERSION` bumped if geometry changed

## G. Scorecard

Score 0 (fails), 1 (needs work) or 2 (meets it), as defined in [art bible section 16](../ArtDirection/LAST_HAUL_ART_BIBLE.md#16-consistency-and-evaluation). Any 0 blocks.

| Low-poly identity | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale | Cohesion | Performance |
|---|---|---|---|---|---|---|---|
| | | | | | | | |

## Review record

| Asset or area | Date | Reviewer | Sections passed | Captures | Draw calls before → after | Notes |
|---|---|---|---|---|---|---|

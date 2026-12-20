# Quality checklist

- [ ] For environmental work, verify the [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md), the current ledger, seeded item conservation, capsule clearance and live search on the actual support.

Use for every new or revised asset or area. Compare with [the art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md) and the closest [approved Woodlands views](../Woodlands/README.md). Record pass, fail or inapplicable with evidence. Identify unresolved checks before integration.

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
- [ ] For built assets and props, compare the approach and nearest playable view with the revised [Station 07 gallery](../Woodlands/station07/README.md). Check visible joins, hardware, material differences and localized wear.
- [ ] For armor, record the closest [JCC reference](../ArtDirection/LAST_HAUL_ART_BIBLE.md#armor-quality-standard) alongside matching Godot inspection and worn views. Check fit alone and in compatible loadouts while standing, crouching and moving.
- [ ] Silhouette, thickness, shading and edge detail hold up at the nearest gameplay distance.
- [ ] Check the [silhouette and bevels](../ArtDirection/GEOMETRY_STANDARDS.md#prop-and-item-edges) from the approach and up close in side light. Curves flow smoothly, bevels suit the material and flat panels stay flat. Reject voxel-like steps, stacked-box silhouettes and puffy, uniformly rounded forms.
- [ ] Geometry supports recognizable construction, articulation, shadows or gameplay. Fine surface detail uses suitable maps.

## C. Geometry and materials

- [ ] Geometry, material slots, overdraw and LOD choices reflect frequency and screen coverage. Verify applicable tool constraints.
- [ ] Verify UV density and tangents or equivalent shader projection and normal handling.
- [ ] LOD or visibility range set
- [ ] Materials use shared families where possible
- [ ] Texture resolution, filtering, mipmaps and compression preserve detail and foliage coverage in motion.
- [ ] Albedo excludes directional light. Check roughness, conductor and dielectric response, OpenGL normals and packed channels.
- [ ] Wear has a physical cause and varies roughness
- [ ] Use the JCC finish for armor and the lower image in the closest [wear comparison](../ArtDirection/MATERIAL_STANDARDS.md#prop-and-item-wear) for other props and items. Record the reference and check fading at approach distance, contact wear and seam grime up close, and consistent pickup, icon, inspection and equipped finishes where applicable.
- [ ] [Armor stitching and markings](../ArtDirection/MATERIAL_STANDARDS.md#armor-stitching-and-markings) follow the panel through turns and folds. Check for stray lines, stretched insignia and shimmer on both faces of each variant.
- [ ] Detail stays calm at 5 m: no noise, crawl or sparkle

## D. Gameplay

- [ ] Collision is simple and matches what looks solid; footprint unchanged if replacing
- [ ] Surface type and penetration set
- [ ] Keys, item ids and loot tables unchanged
- [ ] Doors, drawers and looted states still work
- [ ] Navmesh: doors and routes walkable (map QA for map changes)
- [ ] Cover, sightlines and loot visibility still read

## E. Look, in engine

Capture matched Godot views before and after. Compare the revised frame with Woodlands and its local neighbors. Include applicable conditions below.

- [ ] Neutral studio light
- [ ] Overcast day outdoors, or practicals indoors
- [ ] Flashlight only
- [ ] Dusk
- [ ] Fog
- [ ] Post-processing off (`X`)
- [ ] Readable silhouette at engagement distance
- [ ] Consistent density, value, palette and wear with its surroundings
- [ ] Construction, routes, occupants and the event that interrupted the place are legible.
- [ ] Vegetation follows habitat, clearings and disturbance. Inspect ground transitions, road edges, banks, distant silhouettes and tile boundaries.
- [ ] Contamination has a source and stays localized. Check priority gameplay cues and HUD contrast.
- [ ] A player can read the scene without forced retro effects, exaggerated color grading or artificial darkness.

## F. Performance and tests

- [ ] For new or revised props and items, run [the Godot material checks](../ArtDirection/MATERIAL_STANDARDS.md#prop-and-item-wear) after import and record the result.
- [ ] Draw calls and primitives measured before and after in a fixed view
- [ ] Compare CPU and GPU cost, p95/p99, worst frames, graphics memory and load time against the [performance targets](../ArtDirection/PERFORMANCE_STANDARDS.md#targets) in equivalent conditions.
- [ ] Repeats batched; no duplicate materials
- [ ] `check_compile.gd` and the relevant test suites run, results recorded
- [ ] Navigation caches refreshed where affected by geometry changes.

## G. Scorecard

Score 0 for a failure, 1 for a documented issue and 2 for a pass. Any 0 blocks acceptance. Record exceptions and outstanding work.

| Grounded realism | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale | Cohesion | Performance |
|---|---|---|---|---|---|---|---|
| | | | | | | | |

## Review record

| Asset or area | Date | Reviewer | Sections passed | Captures | Draw calls before → after | Notes |
|---|---|---|---|---|---|---|

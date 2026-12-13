> Historical reference only. Use the [current art bible](LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Last Haul Art Bible: Cinematic Low-Poly Biopunk

Version 4 foundation, 2026-12-07. Archived proposal. Woodlands superseded this direction.

This consolidates [the implementation contract](../../LAST_HAUL_ART_DIRECTION_GOAL_V4_ARCHIVE.md). It supersedes conflicting visual guidance in the [version 3 archive](LAST_HAUL_ART_BIBLE_V3_ARCHIVE.md), the phase reports, older art bibles and skills. Gameplay and Eden lore retain their authority. Existing maps outside Everglades are frozen, including their appearance through shared resources.

## Mission
Implement a unified technical and artistic foundation in the existing Godot 4 repository, verified through a playable Project Eden visual benchmark in the Everglades. Do not merely write a plan. Audit, implement, test, capture evidence, and revise within the boundaries below. Low-poly geometry is permanent; prioritize visual fidelity within that constraint.

## Scope and authority
- Work in the existing last-haul repository. Read AGENTS.md, project.godot, existing art/lore documents, development references, material resources, shaders, asset pipelines and map scenes before editing.
- The selected art direction below supersedes conflicting visual guidance, not established gameplay or lore. Consolidate into LAST_HAUL_ART_BIBLE.md using the existing documentation structure; archive or mark superseded guidance without deleting unrelated content.
- Everglades and Project Eden are the only active map scope. Locate Everglades Addition.png and existing Eden references. Preserve approved building footprints, floorplans, gameplay routes, collisions, navigation, extraction and loot functionality. Other maps remain frozen; do not silently alter their appearance through shared resources. Use opt-in profiles or isolated variants until migration is approved.
- Owner exception, 2026-12-08: the three infected (runner, stalker, brute) and five props (barrel, store shelf, outboard motor, checkout counter, vending machine) are replaced with generated textured models on **all maps**, frozen ones included. Contamination growths were left out. This does not approve any other change to a frozen map.
- Reuse existing assets first. No wholesale replacement, engine migration, paid services, external downloads without approval, destructive Git operations, or unrelated refactors. Preserve user changes.

## Authoritative visual direction
**Cinematic Low-Poly Biopunk:** a believable near-future civilization consumed by biological catastrophe, rendered with clean simplified geometry, visible texels, believable PBR response, rich colors and modern cinematic lighting. Oppressive, melancholic, beautiful and mysterious. No voxel or cartoon proportions, photorealistic high-poly asset drift, permanent vertex wobble, generic neon cyberpunk, magical nanotechnology or antigravity.

### Geometry
Realistic dimensions and anatomy; recognizable silhouettes; selective faceting, smooth shading and bevels. Model silhouette-critical details, texture small details. Remove hidden geometry and unnecessary subdivisions. Starting triangle budgets per asset (target / soft maximum):

| Category | Target | Soft max |
|---|---:|---:|
| Small loot | 50–200 | 400 |
| Common props | 100–600 | 1200 |
| Furniture | 200–1000 | 2000 |
| Machinery | 500–2000 | 4000 |
| Architectural modules | 12–400 | 1000 |
| Small vegetation | 20–200 | 400 |
| Large vegetation | 200–800 | 1500 |
| Trees | 300–1200 | 2500 |
| Third-person weapons | 500–2000 | 3000 |
| First-person weapons | 2000–6000 | 10000 |
| Humans | 2000–5000 | 8000 |
| Infected | 3000–6000 | 10000 |
| Bosses | 5000–10000 | 15000 |

These are provisional production budgets, not engine limits. Document justified exceptions; do not decimate blindly or destroy rigging, silhouettes or attachment points.

### Pixelated PBR
Low-resolution albedo with visible texels, simplified physically believable roughness/metallic response, subtle normal maps, no baked directional lighting. Exaggerated readable rust, cracks and stains rather than noisy microdetail. Starting environmental density 128 texels/meter; validate against first-person viewing distance. Typical texture sizes: loot 64–128, props 128–256, furniture/machinery 256–512, tileable architecture 256–512, foliage atlases 256–512, characters and first-person weapons 512–1024. Use nearest-style filtering with mipmaps for distance stability; test shimmer, aliasing and normal-map response. Avoid blanket downsampling or global import overrides. Use correct color spaces and preserve alpha coverage.

### Color and lighting
Atmosphere: thin nearby fog that grows into super-dense distant mist. Preserve nearby threats, doors and route readability; let distant silhouettes disappear to create mystery. Eden's opt-in profile uses sage-grey (`#A3B6A0`) depth fog from 6 to 90 m, a quadratic curve and full opacity at the far limit, with matching sky fog. Keep distance fog across all quality tiers; localized volumetric haze remains optional.

Rich environmental colors and strong contrast, not uniform desaturation. Natural directional lighting with cinematic composition, deep readable shadows, believable fixtures, selective saturated emergency lighting, localized fog and controlled reflections. Proposed palette: forest #294B38, foliage #72934B, concrete #B7B1A0, steel #384C59, rust #A4512C, shadow #242B30; amber #E5B447, emergency #C7453C, corporate #4BB9C4, biological #B4CF58, medical #E8DFBE. Treat these as references, not mandatory recolors.

Map identities (document all; implement Eden/Everglades only): Everglades lush greens, warm sunlight, reflective water; Eden warm concrete, botanical greens, bronze; Eidolon cold grey, sterile cyan; Terminal rust orange, industrial blue, safety yellow; bunker brick, warm amber, dark steel.

### Architecture and deterioration
Three design families: monumental brutalism (heavy concrete, recessed windows, exposed supports); industrial retro-futurism (physical controls, cables, utilitarian machinery); sleek near-future corporate architecture (integrated technology, glass, clean signage). Require coherent family, era, purpose, material palette and condition for generated buildings. Preserve structural plausibility and functional layouts.

Condition levels: 0 preserved; 1 abandoned/dust; 2 weathered/rust/cracks; 3 reclaimed by vegetation; 4 ruined/structural damage. Contamination is independent. Eden HQ predominantly 2, visitor center 2–3, greenhouse 3–4 (proposed). Greenhouse must retain its former public botanical garden identity, walkable paths and displays; do not turn all buildings into ruins. HQ should feel weathered but largely intact.

### Vegetation and infection
Faceted trunks and angular foliage clusters combined with pixelated foliage cards; appropriate wetland species, restrained wind, alpha overlap control, spatially grouped instancing and distance simplification. Infection is engineered biology, not supernatural: early discoloration and veins; advanced distorted anatomy; branching tendrils, abnormal botanical growth, translucent membranes and grotesque body horror. Use simplified geometry and selective translucency; avoid costly blanket transparency and generic zombie-only design.

### Characters and technology
Realistic anatomy and silhouettes, simplified faces, recognizable clothing and faction equipment. Conventional weapons retain realistic proportions and attachment functionality. Progression: improvised salvaged low tier; conventional mid tier; advanced manufactured high tier; sleek experimental military-exclusive technology (including laser/plasma where supported by lore). Do not add weapons or gameplay systems as part of this goal.

### Post-processing
Clean modern gameplay rendering with subtle film grain, custom cinematic grading, controlled bloom, ambient occlusion and minimal chromatic aberration. CRT/VHS effects primarily on security cameras, terminals, recordings and damaged displays; optional menu treatment and selective infection distortion. No permanent heavy filters, loss of target readability or forced low internal resolution. This contextual separation is a proposed implementation choice; expose optional effects rather than hard-coding them.


## Implementation and adoption

Visual references are the existing Project Eden HQ, brutalism and greenhouse images under `Documentation/development/Everglades/Project Eden/`; placement remains defined by `Everglades Addition.png` and `tools/maps/eden/plan.gd`. Eden was a legitimate restoration initiative, not the origin of the infection: [Eden lore](../development/Everglades/Project%20Eden/PROJECT_EDEN_LORE.md) remains canon. Its public botanical-garden identity must survive the contamination treatment.

The opt-in library and profile live in `tools/art_direction/`; production map scenes, source materials, source shaders and texture imports remain unchanged. Run `benchmark.tscn` for the playable approved campus geometry, and `material_test.tscn` for family swatches under daylight and interior light. The benchmark reuses the existing player, doors, containers, furnishings, character rig and AK-47. No game-wide rollout is approved.

Environmental preview maps are 256 pixels with generated mipmaps and nearest mipmap sampling, at 0.5 repeats/m (128 texels/m). Normal mipmaps are renormalized; source sampler hints and color/data conventions are retained. Glass keeps the existing glass shader. Bark and moss reuse wood and soil families; mud alters soil roughness. A membrane is a selective thin translucent surface using the existing glass shader, not blanket transparent tissue. Emissive displays use a standard material. These are benchmark candidates, not approved production assets.

Conditions 0?4 select clean, aged, weathered, abandoned and damaged respectively; contamination is an independent input. A condition level is an authoring intent, not proof that a mesh has structural damage. Geometry changes require an explicitly authored variant and navigation review.

The profile uses native resolution, AgX, warm sunlight, readable cool ambient light and distance fog that stays thin nearby and becomes dense far away. Low disables SSAO, volumetrics and bloom; High enables them; Ultra additionally enables SSR. Distance fog stays enabled on every tier. GI stays off until measured. The benchmark reuses the existing screen shader for subtle grain and contrast; G toggles that local pass. CRT/VHS belongs on contextual displays, not the gameplay camera. No new weapons or mechanics are introduced.

See [pipeline and verification](FOUNDATION_WORKFLOW.md), [progress](FOUNDATION_PROGRESS.md) and [results](FOUNDATION_REPORT.md) for actual evidence and open acceptance gates. Written intent does not imply visual approval or measured hardware compliance.

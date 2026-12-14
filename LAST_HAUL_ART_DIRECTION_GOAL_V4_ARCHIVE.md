> Historical reference only. Use the [current art bible](Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Last Haul — Cinematic Low-Poly Biopunk Implementation Goal

## Mission
Implement a unified technical and artistic foundation in the existing Godot 4 repository, verified through a playable Project Eden visual benchmark in the Everglades. Do not merely write a plan. Audit, implement, test, capture evidence, and revise within the boundaries below. Low-poly geometry is permanent; prioritize visual fidelity within that constraint.

## Scope and authority
- Work in the existing last-haul repository. Read AGENTS.md, project.godot, existing art/lore documents, development references, material resources, shaders, asset pipelines and map scenes before editing.
- The selected art direction below supersedes conflicting visual guidance, not established gameplay or lore. Consolidate into LAST_HAUL_ART_BIBLE.md using the existing documentation structure; archive or mark superseded guidance without deleting unrelated content.
- Everglades and Project Eden are the only active map scope. Locate Everglades Addition.png and existing Eden references. Preserve approved building footprints, floorplans, gameplay routes, collisions, navigation, extraction and loot functionality. Other maps remain frozen; do not silently alter their appearance through shared resources. Use opt-in profiles or isolated variants until migration is approved.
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
Atmosphere: thin nearby fog that grows into super-dense distant mist, creating mystery while preserving nearby threats, doors and route readability. Eden's opt-in profile uses sage-grey depth fog from 6 to 90 m with a quadratic curve and full distant opacity; keep this distance treatment on all quality tiers, with localized volumetric haze optional.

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

## Execution phases and gates
### 1. Audit and baseline
Inventory existing art documents, material families, texture imports, rendering profiles, shaders, generators, asset workflows and Eden scenes. Identify conflicts, reusable assets, dependencies and current renderer/version. Capture reproducible before screenshots and frame-time baseline in representative exterior/interior locations. Record hardware, resolution, settings, scene, camera, AI count and test duration. If Godot or graphical capture is unavailable, report the limitation; do not claim visual validation.

### 2. Art bible and material foundation
Consolidate authoritative art bible. Create or extend a shared material library with concrete, metal, plastic, wood, glass, fabric, soil/mud/bark/moss, brick/plaster/roofing, biological tissue/membranes and display/emissive families. Define approved variants, texture sizes, filtering, roughness and weathering. Reuse existing shaders where viable; avoid needless shader proliferation. Implement opt-in Eden rendering profile and scalable effects. Create a material test scene with representative objects under daylight and interior lighting. Verify import, texture consistency and visual response before proceeding.

### 3. Project Eden visual benchmark
Create a small playable benchmark using existing approved geometry: one HQ exterior facade, one furnished interior, one visitor/greenhouse section with botanical paths, one contaminated area, one existing weapon and character, and representative loot/props. Establish architecture, materials, vegetation, infection, lighting and atmosphere. Preserve traversal, cover, doors, navmesh and loot. Capture matched before/after screenshots from fixed cameras, including close-ups and combat-distance views. Inspect actual rendered screenshots where tooling supports it; never substitute scene-tree inspection for visual evidence. Iterate on obvious inconsistencies. Stop for user visual approval before broad conversion or changing frozen maps.

### 4. Pipeline enforcement
Implement reusable asset specification and validation rules for procedural building generator, architectural blocks, prop workflow and ComfyUI/TRELLIS/Blender integration. Discover actual existing tools rather than assuming paths or APIs. Asset spec includes purpose, dimensions, triangle count, material family, condition, UV/texel density, collision and LOD requirements. Workflow: reference -> generation or handcrafted mesh -> Blender cleanup/retopology -> UV/material standardization -> optimization -> Godot import -> in-engine validation. Treat generated assets as intermediate. Produce machine-readable audit output with pass/warn/fail and reasons; visual review remains required. Do not invoke paid generation or replace production assets in bulk.

### 5. Performance and regression verification
Use MultiMeshInstance3D for compatible repeated static assets and vegetation, spatially partitioned for culling; shared materials/atlases; mesh LODs and visibility ranges/HLOD; occluders for suitable buildings; simplified collisions; distance and shadow culling. Consider baked lighting only where compatible with dynamic time-of-day; use selective dynamic lights. Forward+ is preferred if compatible with existing project; verify rather than force renderer changes. Offer scalable fog, shadows, reflections and GI; avoid assuming low triangles alone guarantee speed.

Provisional targets: GTX 1060 6GB 1080p Low 60 FPS; RTX 3060 1080p High 60 FPS; RTX 4070 1440p High 90 FPS; RTX 4090 4K Ultra 120 FPS. Frame budgets 16.67, 11.11, 8.33 ms respectively for 60/90/120 FPS. These are aspirations, not measured guarantees. On available hardware compare baseline and final using identical routes/settings; report median and p95 frame time, FPS, draw calls, visible triangles, memory and CPU/GPU timings where available. Include representative AI, physics, foliage, combat and multiplayer workload when supported. Investigate regressions; document unavoidable quality trade-offs and untested hardware. Do not fabricate results.

## Acceptance and deliverables
- Updated authoritative LAST_HAUL_ART_BIBLE.md and supersession notes.
- Reusable material library, Eden rendering profile, material test scene and playable benchmark.
- Pipeline rules, validation utility/report and documented integration points.
- Before/after screenshots, reproducible performance report, test commands/results and list of changed files.
- Godot imports and relevant tests pass; no new errors; existing gameplay preserved; frozen maps unchanged.
- Benchmark assets satisfy scale, silhouette, triangle/texture budgets, UVs, normals, materials, collision, LOD and condition rules, or documented exceptions.
- Visual approval remains a human gate. Do not mark game-wide rollout complete or migrate other maps.

## Iteration and stop policy
Maintain a concise progress file with completed gates, evidence and next action. Work in bounded batches. After each batch run relevant checks, inspect results and fix root causes. If the same failure persists after two materially different attempts, record the blocker and move to independent work or stop if critical. Do not loop indefinitely, regenerate assets without evidence, or repeatedly reread unchanged files. Ask only when a missing dependency, destructive change, cost or conflicting requirement genuinely blocks progress. Finish with a clear handoff, outstanding risks and next steps. After user approval, a separate goal can roll out the benchmark standard across the Everglades and later other maps.

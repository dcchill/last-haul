---
name: last-haul-architecture
description: Design, model, generate, reconstruct, furnish, populate, and visually validate believable architectural assets, buildings, interiors, properties, and settlements for Last Haul (Godot 4 and Blender). Automatically apply when creating or editing a building, architectural component, room, furniture kit, building generator, map, POI, settlement, property, or environmental loot placement; also use for architecture audits, regional building archetypes, and visual quality regressions. Prioritize original reference-backed architecture and function over generic textured box geometry.
---

# Last Haul architectural asset and building generation standard

Apply this standard to every relevant asset or building task, not just a named architectural overhaul. The player must recognize an authentic human-built place through massing, construction, function, materials, furnishings and possessions, without depending on signs.

Open the [owner-approved visual standard and all four original gameplay views](../../../Documentation/ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md#approved-visual-standard) and the closest [approved regional gameplay view](../../../Documentation/Environment/Photoreal/Woodlands/Pass/README.md) before any building or environment work. Compare service elevations, interiors, vehicles, field edges, roads and wilderness at player height. Reuse approved parts only where the local function and climate support them. Apply [source replacement](../../../Documentation/Environment/STANDARD.md#source-replacement) to terrain, vegetation, infrastructure and all procedural variants and fallbacks.

## Non-negotiable rules

- Architecture before decoration; function before randomization; regional identity before generic templates; property before isolated building; visual quality before asset quotas.
- Reject the textured-blockout anti-pattern: a rectangular shell with repeated door/window arrays is not fixed by adding an awning, grime, trim or extra furniture. Simple volumes are acceptable only when the building type and actual reference justify them.
- Preserve Last Haul's established art direction, setting, lore, gameplay, access restrictions, quest dependencies and existing systems. The world is relatively recently abandoned, not uniformly ancient or ruined.
- Do not silently expand authorized scope. Full reconstruction is permitted when the task authorizes it; preserve critical playability and integration rather than obsolete geometry. When Phase 2 reconstruction is the active task, protect Eidolon HQ, Shipping Terminal and Outbreak Perimeter, including indirect dependency and loot changes. Those exclusions are task-specific, not a permanent ban on a later explicitly authorized edit. The separate Eden complex in Everglades is not automatically excluded.
- Do not create exact copies of proprietary game assets or levels. Use reference photographs and floor plans to create original architecture; track source, license and attribution for imported assets.
- Do not claim a visual success based on a successful import, a valid scene tree, generated metadata, asset counts or concept images. Render and inspect the actual imported game asset.

## 1. Discover context and scope

Read applicable AGENTS.md, art style documentation, architecture standards, map identities and approved goals. Inspect actual project assets, scripts, generators, material conventions, import pipeline, loot/interaction systems and structural dependencies before assuming implementation details.

Identify target region, climate, building type, era, former occupants, access status, gameplay purpose, dimensions, footprint, stable scene/instance IDs and any protected dependencies. For an isolated asset, determine its intended use, adjacent assemblies, scale, style, dimensions, mounting and variation requirements. For a retrofit, record comparable baseline screenshots and inspect gameplay references.

For map work, inventory covered buildings and identify which can retain existing geometry versus which need targeted redesign or complete reconstruction. Maintain a coverage ledger.

## 2. Reference and architectural program

Gather relevant real-world reference imagery and plans: exterior front/side/rear, roof, structural or material details, room layout and furnishings where relevant. Use architectural facts visible in references, not superficial imitation. Research by intended region, function and era.

Before modeling a building, establish:
- Purpose, occupant/business/faction history, and regional architectural family.
- Dimensioned footprint, floor-to-floor heights, room program, circulation and access.
- Site, entrances, exterior openings, utility connections and roof/drainage logic.
- Primary/secondary massing and silhouette; define intentionally simple versus complex components.
- Material and construction palette; define variants and where weathering occurs.
- Player clearance, navigation, interaction points, loot eligibility and likely cover.

Consult [architecture-patterns.md](references/architecture-patterns.md) for region and building-type guidance. Do not constrain the design to legacy templates if the requested result warrants an authorized reconstruction.

## 3. Model believable assets and buildings

Use Blender/custom meshes, procedural geometry or an appropriate hybrid pipeline. Prefer authored high-quality archetypes with constrained deterministic variation over arbitrary box generation. Use existing quality assets when they fit; rebuild outdated assets when quality is inadequate and scope permits.

- Build primary volumes, offsets, roof sections, recesses, porches, foundations, garages, extensions or service volumes from function. Avoid randomly attaching meaningless shapes.
- Construct compatible walls, corners, structural openings, door/window assemblies, depth/reveals, sill/jamb/lintel/threshold, trim, eaves/soffit/fascia, roofing, gutters and drainage, stairs/railings and structural supports.
- Include credible utilities: vents, meter/conduit, mechanical equipment, exterior lighting, service access and roof penetrations where appropriate.
- Design exterior and interior together; openings must match room structure. Rear and side elevations deserve the same care as the front.
- Model dimensional detail that creates readable silhouette and real shadows. Use material maps for appropriate microdetail, not fake major architectural depth.
- Use physically credible meter scale, consistent transforms, appropriate origins/pivots, clean normals, UVs, coherent texel density, non-destructive reusable source when beneficial, consistent PBR maps and material transitions. Verify actual engine import conventions and collision.
- Avoid floating geometry, intersecting roof panels, unsupported elements, z-fighting, inaccessible thresholds, texture stretching, implausible scale and overly sharp uniform edges.
- Use the current art style, not automatically photorealism. Weathering must reflect construction, exposure, drainage, climate and recent abandonment. Integrate the existing PEDS system when available.

## 4. Interior and property generation

Build the functional room program with believable adjacency and circulation before furnishing. Use room-appropriate architectural fixtures, built-in cabinetry, furniture, lighting, personal effects and contextual clutter; derive placement from use, layout, door swing, window access and expected human activity. Keep pathways and interactions accessible.

Use household/occupant profiles, business identity, era, renovation and abandonment history to differentiate layouts and possessions. Do not merely swap paint colors or use identical room compositions. Deliberately vary furniture arrangements, not randomize critical room functions.

Generate the whole parcel: approach, foundation-to-terrain transition, driveways, paths, parking, fences, yard, landscaping, sheds, service access and utilities as appropriate. Connect to streets and adjacent infrastructure; respect intended open terrain. Do not scatter stand-alone boxes across featureless ground.

## 5. Environmental loot

When building or modifying lootable structures, design search opportunities alongside furniture and room function. Read [loot-and-integration.md](references/loot-and-integration.md) for the allocation/placement and runtime checks. The default single-duffle catch-all is prohibited. Preserve scarcity, progression, quest items, persistence and contextual diegetic interactions; more search locations do not automatically mean more loot.

## 6. Godot integration and variants

Inspect and follow the project's real import, naming and resource conventions. Integrate with existing collision, navmesh, occlusion, map/floor plan data, quest references, interaction registration, room metadata, faction access, environmental systems and save/raid state where relevant.

Produce reusable assemblies and coherent variants with verified dimensions, compatibility and stable identifiers. Use seeded choices for deterministic generation. Ensure chosen roof, walls, openings and interior plans agree; do not randomize dependent modules independently. Favor shared meshes/materials, versioned resources when dependencies are sensitive and authored overrides for signature POIs.

Preserve protected scenes against indirect shared-asset changes. Audit dependents and isolate new versions or opt-in generation where needed. For migrations, retain stable IDs or explicitly remap dependent references, and test affected gameplay paths.

## 7. Mandatory visual and technical acceptance

Read [quality-gate.md](references/quality-gate.md). Render actual Godot views before declaring work done. Inspect the asset at intended use distance and close range; for a building inspect street approach, front/rear/side, oblique, roof, doorway, every accessible room, and site relationship. Use comparable time/weather/exposure for before/after. Where tools allow, inspect in daylight and dark conditions.

Evaluate architectural composition, function, construction, regional identity, dimension, geometry, materials, believable interiors, site integration and loot. Reject unchanged massing disguised with cosmetic detail when fundamental redesign is required. Fix failed checks and rerender. Verify technical and runtime integration across representative variants and migrated locations; screenshot evidence cannot prove persistence or gameplay.

Prioritize fidelity before optimization during model design, then check sensible mesh/material reuse, LOD, occlusion, collision, generation cost and real runtime performance. Follow actual user-specified performance constraints; do not assert measured results without measurement.

## 8. Maintain the permanent standard

When working in Last Haul's repository, locate the existing architectural master standard and applicable AGENTS.md rules. If absent, create a version-controlled concise standard and add an instruction to consult this skill and the standard for any building, environment, property, interior, architectural asset, generator or environmental loot change. Avoid overwriting more specific existing instructions; adapt to repo conventions. Keep approved exemplars, reusable templates and validation checks available, including explicit protection/isolation rules for task-specific excluded maps.

At delivery, identify what was created or rebuilt, map/asset coverage, references and licenses, visual proof, tested behavior, compatibility safeguards, and unresolved requirements. State any unavailable rendering/testing capability; do not present unverified or incomplete work as finished.

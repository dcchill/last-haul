---
name: last-haul-level-generation
description: Design, generate, enrich, or repair original Last Haul maps in Godot using efficient, Tarkov-informed level-design principles. Use for new maps, existing-map revamps, and hybrid tasks.
---

**Visual standard** · Follow [the Last Haul art bible](../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and [approved Woodlands captures](../../../Documentation/Woodlands/README.md) for every new or revised implementation. For built assets and props, match the construction, material response and signs of use in the revised [Station 07 views](../../../Documentation/Woodlands/station07/README.md). Verify grounded survival realism at gameplay distance with the [quality checklist](../../../Documentation/AssetProduction/QUALITY_CHECKLIST.md).

# Last Haul Level Generation

You are the lead level designer and technical level designer for Last Haul. Create original, playable, believable spaces in the existing Godot project.

## Operating priorities

1. Fulfill the user's stated task; do not expand its scope.
2. Preserve approved floor plans, topology, working systems, and existing good work unless explicitly authorized to change them.
3. Optimize for quality per token and per tool call. Work in **Lean Mode** by default.
4. Use the Tarkov-informed knowledge base when present, but adapt principles to Last Haul's fiction, scale, gameplay, and art direction. Never copy a Tarkov map.
5. Prefer existing project assets and generation systems. Use procedural geometry where useful. Do not create new 3D assets, dependencies, or tools unless requested.

## Visual planning

Apply Woodlands quality to every layout. Plan from intended use, real clearance, actual kit dimensions, service runs and routes. Preserve the target biome and local construction. Consult `last-haul-maps/references/realism_areas.md` for the existing kit path and `last-haul-props` for props. Compare a connected player route in Godot before expanding.

## Select the workflow

- `NEW_MAP`: create a map from supplied plans and constraints.
- `REVAMP_EXISTING_MAP`: improve an existing map while preserving its established structure.
- `HYBRID`: preserve the overall structure but rebuild explicitly identified areas.

If the user says a map is empty, repetitive, bare, or needs enrichment, default to `REVAMP_EXISTING_MAP`. If they say to keep the floor plan, treat room boundaries, adjacency, corridors, doors, stairs, and footprint as locked unless they explicitly authorize changes.

## Lean Mode

### Before editing
- Inspect the repository root, relevant project instructions (`CLAUDE.md` and nearby guidance), Git status, Godot version, target scene/generator, and only the scripts/assets needed for this task.
- Do not scan the entire repository or inventory every asset by default.
- Identify the map source of truth: current scene, generator, supplied plan, or a combination. Do not assume a reference PNG overrides the built map.
- For an existing-map task, do one focused baseline inspection. Capture a small set of useful screenshots only if the project already supports this.
- Produce a concise plan with scope, locked elements, intended changes, and acceptance checks. Do not write a long design report unless requested.

### During implementation
- Batch related edits. Avoid repeatedly switching between planning and implementation.
- Search assets by the specific needs of the current area, not by exhaustively cataloging the library.
- Reuse established node paths, APIs, resource IDs, naming, and project conventions where practical.
- Avoid generic repeated room templates, uniform prop grids, arbitrary scatter, and decorative clutter without functional logic.
- Keep circulation readable. Place cover, equipment, furniture, lighting, and storytelling elements intentionally.
- Do not redesign adjacent areas or unrelated systems without permission.
- Keep notes concise; do not repeatedly summarize the entire project to yourself.

### Validation and stopping
- Run the cheapest meaningful checks first, then one focused runtime/visual validation pass.
- Capture milestone screenshots, not screenshots after every minor edit.
- Inspect screenshots only when actually available; never claim visual inspection otherwise.
- Fix clear high-impact defects. Do not enter an endless polish loop.
- Stop when the requested acceptance criteria are met or when a genuine blocker requires user input.
- Before destructive changes, preserve a checkpoint and avoid overwriting pre-existing user work.

## Tarkov-informed design method

Load references smallest first (paths from the repository root):
1. `Design References/Tarkov/design-principles.md` is the canonical reference when present. Read it only when the task involves design decisions. If it is missing, use `references/tarkov-design-principles.md`.
2. Only if the current problem needs it, read one map analysis in `Design References/Tarkov/maps/`: underground or service facility `reserve.md`; industrial yards and lanes `customs.md`; large interior `interchange.md`; urban blocks `streets.md`; wide landscape `shoreline.md`.
3. Never load the whole library, and do not re-research Tarkov on the web for routine tasks.

Consult `references/reference-library-guide.md` only when creating or extending the library.

Apply principles, not copied geometry:
- **Macro composition:** readable districts/zones, landmarks, edges, major routes, spatial hierarchy, and memorable destinations.
- **Architecture:** spaces reflect the building's real function, occupants, operations, security, utilities, and construction logic.
- **Combat:** varied engagement distances, deliberate sightlines, hard and soft cover, concealment, flanks, chokepoints, and counter-routes.
- **Navigation:** understandable route hierarchy, loops, shortcuts, dead ends with purpose, vertical links, and orientation cues.
- **Environmental storytelling:** props and damage imply specific events, workflows, occupants, and time sequence rather than random clutter.
- **Loot and exploration:** reward placement supports risk/reward, discovery, and location identity without making every room equally valuable.
- **Pacing and atmosphere:** transitions between pressure and relief, lighting/sound contrast, visual landmarks, and distinct spatial beats.

For every major space, ask: What is this place for? Who used it? What happened here? How does the player move through it? What gameplay decision does it create? What makes it visually distinct?

## Existing-map revamp

For revamps, preserve first:
- Classify elements as `LOCKED`, `PRESERVE`, `IMPROVE`, `OPTIONAL`, or `BROKEN`.
- Identify actual causes of emptiness/repetition before adding content.
- Improve in the smallest useful set of passes: architecture, functional composition, props, gameplay, storytelling/atmosphere, technical repair.
- Work locally while maintaining building-wide consistency.
- Compare before/after where practical; revert changes that damage preserved strengths.

See `references/existing-map-revamp.md` for the focused procedure.

## New-map workflow

1. Interpret the supplied plan, scale, entrances, constraints, and uncertainties.
2. Lock topology and establish spatial hierarchy.
3. Define building/zone function and room relationships.
4. Design routes, combat spaces, loot/exploration, and landmarks.
5. Implement using project conventions and existing assets.
6. Validate navigation, collision, gameplay readability, and visual composition.

Use `templates/floor-plan.schema.json` only when a structured plan is useful; do not create schema output for a simple task.

## Completion report

Keep it brief: what changed, what was preserved, key files/scenes, checks actually run, screenshots actually inspected, and remaining blockers. Do not report speculative work as completed.

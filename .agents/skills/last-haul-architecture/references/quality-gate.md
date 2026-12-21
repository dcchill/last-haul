# Architecture visual and technical acceptance gate

Apply all applicable checks; document N/A and why. Every critical failure must be corrected before acceptance. Do not average failures away with a numeric rating or use quotas as proof. When a real in-engine inspection is unavailable, mark visual acceptance pending.

## Visual checklist

| Gate | Pass evidence | Reject when |
|---|---|---|
| Purpose and silhouette | Recognizable use at street distance, construction and volumes match reference | Generic hall with a sign or trivial decorative facade |
| Proportion and scale | Doors, windows, roof, rooms, fixtures and player scale agree | Oversized empty rooms, strange heights or tiny/oversized furniture |
| Structural depth | Real wall thickness, openings, supported assemblies, roof joints and foundation | Flat texture imitation, floating attachments or unexplained roof volumes |
| Regional character | Materials, roof, era, style and climate fit the map | Same generic model transplanted everywhere |
| All elevations | Front, side, rear and roof make functional sense | Blank ignored rear, mismatched window/room positions |
| Materials and lighting | Credible physical scale, surface response, localized wear, contextual light | Stretching, repeated grime, uniform banding, near-black daytime rooms without cause |
| Interior logic | Planned circulation, coherent functional rooms, meaningful furnishing | Token bed/table, identical room template, doors blocked by props |
| Property integration | Ground/foundation contact, connected paths, yard/service access | Isolated building on dirt, floating stairs, arbitrary slab |
| Variation | Adjacent houses/archetypes show meaningful plans, forms and occupation differences | Recolor-only variants or repeated signatures |
| Loot presentation | Physically plausible searchable furniture and loose items with contextual scarcity | Central duffle fallback, invisible or misleading search objects |

## Required views

- Single asset: neutral reference view, all relevant sides and closeups of features, plus intended in-engine context and scale. Check imported materials, seams and pivots, not only Blender render.
- Building: street approach, front/rear/side, oblique corner, elevated roof/aerial, doorway, all accessible rooms, property/adjacency. Inspect day/night or environmental variations when available. Use matching lens/camera/weather/exposure for before/after.
- Map rollout: approved examples of each materially distinct archetype and variation, representative neighborhoods and exceptional landmarks; inspect migration coverage and site integration. Do not accept a map from one showcase building.
- Inspect actual images at usable resolution, identify defects, fix mesh/material/layout/lighting as appropriate, rerender and compare again. Don't count additional screenshot files as additional improvements.

## Technical acceptance

- Geometry, normals, UVs, transforms, scale, import resource references, collisions, animation pivots and material consistency.
- No cracks, overlap, floating intersections, terrain burial, impossible stairs, broken openings or unreachable intended rooms.
- Stable determinism, seeded variants, no invalid module combinations, compatible layout/opening/roof choices.
- Actual traversal and navigation, interactions, gameplay-critical objectives, extraction and faction restrictions.
- Loot eligibility, reachability, pickup/transfer, persistence, no duplication, no hidden fallback concentration, economy consistency.
- Protected content: map-local diffs and shared-resource dependency checks; compare before/after runtime outputs where feasible.
- Cost: realistic geometry/material reuse and measured performance where possible after visual quality; report hardware/settings and avoid fabricated measurements.

## Coverage ledger

Maintain a machine-readable or tabular ledger using real scene/instance identities:
map | building ID | archetype | access | baseline defects | strategy | reference sources | changed asset/scene pointers | visual evidence | runtime checks | loot checks | outstanding issues | disposition.

Use retain only when the relevant gates already pass; targeted redesign only when it resolves actual defects; reconstruct if massing/function are inadequate and authorized; preserve protected content; distinguish intentionally decorative scenery from accessible structures.

Delivery is complete only after applicable acceptance evidence supports the actual requested scope. Record unverified or skipped work explicitly. Avoid replacing architectural judgment with quantity targets, successful generation or cosmetic additions.

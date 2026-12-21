# Architectural patterns and asset design

Use these as design guidance, not a requirement to add every component to every building. Read repository-specific lore and use authentic references to confirm regional details. Typical dimensions are starting points for game-scale authoring, not building-code compliance claims; tune for the actual player collider and gameplay mechanics.

## Architecture families by map

| Region | Coherent architectural vocabulary |
|---|---|
| Badlands | Southwestern ranch, adobe/stucco-inspired housing, manufactured homes, bungalows, small-town storefronts with recessed entrances, rural workshops, industrial yards and military facilities; gravel lots, shaded porches, detached or attached garages, utility services and dust/sun wear. |
| Woodlands | Rural American farmhouse, cabins, barns, small-town streets and stores, additions, siding, porches, stairs and agriculture-specific outbuildings; yards, fencing, paths, sheds and vegetation transitions. |
| Everglades | Florida wetland/coastal vernacular, climate-adapted and sometimes raised dwellings, screened porches, metal roofs, waterfront/service structures, marina shops, drainage and moisture wear. Keep distinct Eden facilities purpose-designed as corporate/research architecture. |
| Whiteout | Alpine research and industrial facilities with sheltered entrances, insulated envelopes, engineered flat or snow-shedding roofs, utility/mechanical spaces, ducts, maintenance access, wind and snow transitions. Respect existing restricted zones, utilities and lore. |
| Other regions | Establish local climate, history, former land use and faction context from current project docs before authoring. Never transplant desert or alpine templates indiscriminately. |

## Functional archetypes

- Family home: entrance, living, kitchen, bedrooms, bathroom, storage; garage/laundry/dining/study as size warrants; privacy and utility adjacencies.
- Ranch: broad low profile, varied roof and porch/garage volumes, window placement tied to rooms. Do not force the same center-door front.
- Adobe-inspired: coherent stepped parapets, thick wall reveals, compatible roof drainage, sheltered entries or courtyard. Avoid merely painting a flat box orange.
- Manufactured home: appropriate proportions, support/skirting, stairs, utilities, roof and porch logic.
- Diner or cafe: customer seating, counter, kitchen, pantry, staff/service access, restrooms as appropriate; recognizable storefront, exhaust and waste areas.
- Retail: specific merchandise, customer circulation, checkout, stockroom, loading/service relationship, display windows.
- Clinic: reception/waiting, exam and staff/service areas, medical storage, privacy.
- Chapel: congregation space, sanctuary, distinct roof/elevation, appropriate circulation and support rooms; recognizable without a chapel sign.
- Warehouse/workshop: structural bays, loading area, handling access, racks, utility/service and staff areas. Simplicity can be realistic; detail the actual structural logic.
- Military/scientific facilities: purpose-built circulation, administration, operations, accommodation, utility and security boundaries as required by established lore/gameplay; distinct rather than generic halls.
- Special POI: prioritize recognizable authored architecture and narrative function over automatic random variants.

## Modular component planning

Agree interface dimensions, attachment conventions and semantics across families. Useful categories: structural wall and corner modules; openings and reveals; interior/exterior doors; windows, glazing and frames; facade trim; roof hips, valleys and caps; drainage; porch assemblies; foundation, stairs, railings; HVAC/vents; utilities; service doors and loading assemblies; fences and gates; furniture and fixtures.

Do not use arbitrary fixed module widths that force every building into the same facade. Use real dimensions and adjustable parameters as appropriate. As starting references, common residential doors may be roughly 0.8–1.0 m wide and around 2 m high, and rooms commonly have ceilings around 2.4–3 m; confirm with reference and enlarge only where gameplay requires. Maintain consistent scale across props and building parts.

Build high-quality mesh assemblies:
1. Reference sheet and dimensions.
2. Silhouette blockout to check overall proportions, never as final.
3. Primary structure and architectural openings.
4. Secondary structural detail, bevels, realistic seams and physical assembly.
5. Surface UVs, materials, decals, localized wear and coherent palette.
6. Component attachment, pivot, collision and import checks.
7. Render in context, inspect variation and fix.

## Interiors and occupant profiles

A functional layout is the foundation, not a decoration procedure. Design zone-specific furniture and fixture positions, access and daylight. Consider kitchen appliance/counter arrangement, bathroom privacy and plumbing, bedroom storage, service areas, outlets, switches, trim, lamps, mirrors, curtains and hardware.

Profiles influence possessions and arrangement: household with children, older household, young adult, rural worker or mechanic, higher-income household, survivalist, recently evacuated household or later scavenger occupants. Use grounded contextual variation, not stereotypical token props or a rigid loot reward. Rooms of similar purpose should vary in plan and furnishing, but remain navigable.

## Properties, materials and storytelling

Design lot and massing together. Vary setback, driveway, parking, path, fence, backyard, patio, ventilation equipment, route to service entrance, outbuilding, landscaping and terrain grading. Use purpose-appropriate density; do not fill intentionally open rural, military, industrial or desert space with arbitrary scenery.

Weathering is directional and contextual: dust at wall bases, sun bleaching, runoff below drainage, moisture around wet transitions, ice/snow accumulation, localized paint damage and windblown debris. Select visibly maintained, neglected, damaged or occupied variants according to location. Avoid a universally dirty material mask.

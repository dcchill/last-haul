# Last Haul Art Bible: Enhanced Stylized Realism

**Status:** The direction is **DECIDED**. Specific numbers are **PROPOSED** until Phase 2 tests them on real assets. This replaces the PS2-era direction in [docs/design/01_ART_DIRECTION_BIBLE.md](../../docs/design/01_ART_DIRECTION_BIBLE.md). Gameplay, geography and fiction are unchanged.

## 1. Identity

A grounded survival-extraction shooter: real places, built the way real places are built, abandoned in a hurry and left to rot. The player should believe a person once worked in the room, and understand from the room itself what went wrong.

"Stylized" means we choose what to show. We keep controlled palettes, strong silhouettes, readable value structure and deliberate wear. We don't chase photo-scan density, and we don't flatten surfaces into low-poly colour facets.

**One sentence test:** would this asset look at home beside a photographed concrete wall, at arm's length, under a flashlight?

### What changes

| Area | Before (PS2 survival horror) | Now |
|---|---|---|
| Geometry | Restrained, faceted curves accepted | Real proportions, bevelled edges, rounded curves, modelled depth |
| Surfaces | Colour photo detail, grime in shader, simple response | PBR: albedo, normal, roughness, metallic, ambient occlusion |
| Lighting in textures | Baked into albedo | Not baked. The engine lights the surface |
| Image | Half-resolution render, grain, dither, vertex wobble | Native or near-native resolution, restrained grade. No PSX effects |
| Characters | About 3–6k triangles, palette swatches | 15–25k triangles, textured PBR, deforming joints |

### What stays

- Fog, darkness and motivated light as design tools, with the readability rule: threats are detectable at engagement range by silhouette, movement or sound, and atmosphere never hides a route the player must use.
- Hand-authored geography, logical floor plans, environmental storytelling over clutter.
- The desaturated palette, with saturated colour reserved for function.
- Meter scale, real prop dimensions, deterministic variants, shared materials.
- Gameplay readability. Loot, cover, doors and extraction read at the distance where the player decides.

### Not allowed

- Flat-shaded faceted models, palette-swatch colouring, voxel construction.
- Cartoon exaggeration, glossy "showcase PBR" that looks new, clean untouched surfaces.
- PSX artefacts: vertex snapping, affine warp, texel snapping, forced low colour depth.
- Copied designs, creatures, symbols, UI or map geometry from any reference.
- Brands, logos or trade dress of real companies.

## 2. Where we are now

Captures from the build at the start of Phase 1. Use them as the "before" in every comparison.

| | |
|---|---|
| ![Perimeter exterior](reference/current_perimeter_exterior.png) | ![Eidolon interior, post effects off](reference/current_eidolon_interior_nofx.png) |
| Perimeter: fog and sky carry the mood well. Keep that. Ground and facades read as flat tone. | Eidolon interior, effects off: no trim, frames, ceiling build-up or surface response. Rooms read as boxes. |
| ![Weapons](reference/current_weapons.png) | ![Infected](reference/current_infected.png) |
| Weapons: correct silhouettes and lengths. Flat colour, no material separation. | Infected: three silhouettes read instantly. Keep the silhouettes, replace the faceted surfaces. |

## 3. References

Use these for **feel and standard of construction only**. Don't import their images into the game, trace them or copy designs.

| Reference | Take from it |
|---|---|
| Escape from Tarkov | Industrial and institutional interiors, material weight, loot plausibility |
| S.T.A.L.K.E.R. 2 | Exterior decay, overcast light, vegetation reclaiming infrastructure |
| Resident Evil 2 (remake) | Wet, stained interiors under a flashlight; readable darkness |
| The Last of Us Part I | Environmental storytelling through arrangement; how wear follows water and use |
| Control | Institutional concrete and corporate order, for Eidolon and MedTac interiors |
| [Poly Haven](https://polyhaven.com) (CC0) | The concrete quality bar for materials and props. Candidates are in the [catalog](../AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) |

The existing [Design References](../../Design%20References/README.md) library covers level design. Its screenshots are study material, not assets.

## 4. Proportion standards (DECIDED: real-world meter scale)

Fixed by current code: player capsule 1.75 m tall and 0.32 m radius, eye height 1.62 m, navigation agent radius 0.3 m, height 1.6 m, step 0.35 m.

| Element | Dimension (m) |
|---|---|
| Interior door leaf | 0.9–1.0 × 2.05–2.15 |
| Doorway clear width in play spaces | 1.55 default, 2.4 double (see [architecture kit](../ModularSystems/ARCHITECTURE_KIT.md)) |
| Corridor clear width | 1.8 minimum, 2.4 preferred |
| Storey, floor to floor | 3.6 standard, 4.5 institutional ground floor |
| Window sill / head | 0.95 / 2.35 |
| Wall thickness | 0.30 exterior, 0.12 partition |
| Stair riser / tread | 0.17 / 0.28 |
| Handrail height | 1.0 |
| Desk / counter / lab bench height | 0.75 / 0.90–1.05 / 0.90 |
| Chair seat | 0.45 |
| Light switch / socket | 1.1 / 0.3 |
| Low cover / full cover | 0.9–1.1 / 1.8 or more |
| Shipping container (20 ft) | 6.06 × 2.44 × 2.59 |
| Adult human | 1.65–1.90 |

Doors are wider than domestic doors on purpose: narrower ones pinch the navmesh, and a first-person camera makes true widths feel tight.

## 5. Geometry and modeling philosophy

- Silhouette first, then depth, then surface. A frame, lip, recess or gap that casts a shadow is geometry. A scratch, bolt head under 15 mm or panel seam is normal map.
- Every visible hard edge catches light: bevel it or give it weighted normals.
- Spend triangles where the player's camera goes: hands, weapon, doors, containers, bench tops, faces.
- Construction must make sense. Shelves have brackets, pipes have supports and end somewhere, cables come from a source.

Budgets and rules: [geometry standards](GEOMETRY_STANDARDS.md).

## 6. Textures and PBR

- Default 1K for a tiling material at about 512 px per metre. 2K for trim sheets, first-person weapons and characters.
- Albedo holds colour only. Light, shadow and reflections come from the engine.
- Wear changes roughness as much as colour. Polished by hands is smoother; dust and oxide are rougher; wet is darker and smoother.
- Share material families. A unique texture set needs a reason.

Details: [material standards](MATERIAL_STANDARDS.md).

## 7. Palette

Desaturated industrial decay, carried over from the previous bible: fog grey, damp concrete, rust brown and orange, nicotine yellow, faded olive, sickly institutional green, dirty medical white, muted vegetation green. Deep red marks biological danger and emergencies. Safety yellow, orange and signal green are functional accents.

- Saturation is low by default. Accents stay saturated and rare.
- Infected tissue is the main exception: the Runner's and Brute's green is part of their identity.
- Each zone keeps its own colour temperature and value range.
- The existing tints in [mats.gd](../../scripts/art/mats.gd) are the starting palette.

## 8. Lighting

Natural, motivated and atmospheric. Every light has a visible source or a believable one (sky, window, fixture, fire, flashlight). Interiors are shaped by pools of light and the dark between them. Details: [lighting standards](LIGHTING_STANDARDS.md).

## 9. Surface wear and damage

Build wear in four layers, in this order. Each needs a physical cause.

| Layer | Cause | Examples |
|---|---|---|
| 1. Base | Manufacture | Paint, coating, grain, weave |
| 2. Use | Hands, feet, carts, chairs | Rubbed edges and handles, floor paths, scuffed skirting and door bottoms |
| 3. Environment | Water, time, neglect | Streaks below leaks, rust where paint broke, dust on tops, mould at cold junctions |
| 4. Incident | The outbreak and after | Impacts, burns, blood, forced locks, barricade damage, biological growth |

- Damage follows structure: concrete spalls to rebar, drywall tears to studs, tile cracks from an impact point, glass breaks radially.
- Not everywhere is ruined. Contrast intact rooms with destroyed ones.
- Avoid uniform noise. If a stain could be rotated or moved anywhere and still look the same, it is wrong.

## 10. Environmental storytelling

Every room must answer four questions through objects alone:

| Question | Example: MedTac intake room |
|---|---|
| What was this for? | Counter, waiting chairs in a row, intake forms, handwash station |
| Who used it? | A nurse's coat, a lanyard, a child's backpack |
| What happened? | Queue barriers down toward the exit, a restraint strap on one chair |
| What came after? | Drawers forced open, a scavenger's cigarette ends, dust over the older damage |

Rules:

- One clear focal arrangement per room. The rest supports it.
- Leave some rooms quiet.
- Signage, labels and documents agree with the department and the lore ([lore bible](../../docs/last_haul_lore_bible/LAST_HAUL_LORE_BIBLE.md)).
- MedTac is a legitimate medical company that concealed a classified program. Its public spaces are orderly and reassuring; its restricted spaces are functional and contained. No cartoon villainy.
- A room shows the same history every raid. Conditions and loot vary; geography doesn't.

## 11. Characters

- Realistic adult proportions (about 7.5 heads), readable at 40 m by silhouette.
- Layered, mismatched, lived-in clothing. Civilian items repurposed alongside surplus gear.
- Separate materials for skin, cloth, webbing, leather, polymer and metal, each with its own roughness.
- Faces get real topology around eyes and mouth. Masks, hoods and shadow are legitimate ways to limit face cost.
- Worn equipment must match inventory: what a scav wears is what can be recovered.
- Bosses keep a unique silhouette and one signature element (the Collector's mask and pack).

## 12. Infected

All three archetypes are outcomes of one engineered platform, HELIX. They should look like **biological engineering gone wrong**: growth that follows anatomy, asymmetry that has a function, and traces of the original person (clothing remains, an ID band, an injection site).

| | Runner | Brute | Stalker |
|---|---|---|---|
| Mutation | Muscular hyperdevelopment | Structural hyperdevelopment | Sensory adaptation |
| Silhouette | Lean, elongated, forward-driving | Massive upper body, oversized arms | Gaunt, still, unusual posture |
| Surface | Saturated green discoloration over taut muscle | Thickened green tissue, bony reinforcement | Pale, damp skin |
| Non-negotiable | Reads as fast before it moves | Unmistakable at any range | **No eyes, sockets or facial features.** Enlarged hearing structures |

- Wrongness over gore.
- Tissue varies in thickness, wetness and translucency. Use roughness and normal detail; add subsurface scattering only if a close-up test justifies its cost.
- Keep the current height classes (Runner and Stalker about 1.8 m, Brute about 2.4 m), hit zones and rig bone names unless gameplay changes with them.

## 13. Weapons and equipment

- Mechanically correct components and proportions. Keep existing lengths, markers (`Muzzle`, `Sight`, `GripR`, `GripL`), attachment mounts and part splits.
- Keep fictional in-game names. No real manufacturer logos or markings.
- Material separation is the priority: blued steel, parkerized steel, anodized aluminium, polymer, wood, each distinct under a flashlight.
- Wear at the magazine well, charging handle, safety, sling points and muzzle. Improvised repairs fit the world.
- No attachment without gameplay or a believable fit. No lineup growth for its own sake.

## 14. Environment assets

- Buildings need structure a player can read: columns, beams, floor build-up, frames, trim and services.
- Build facilities from the [architecture kit](../ModularSystems/ARCHITECTURE_KIT.md); break repetition with variants, decals, damage modules and dressing.
- Outdoor work follows the `environment-naturalization` skill for terrain and composition; its look rules change in Phase 4.
- Props look like objects that served a purpose before the outbreak.

## 15. Performance

The look must run on mid-range hardware. Reuse materials, batch repeats, give everything a visibility range or LOD, and don't switch on an expensive renderer feature without a before-and-after capture and a measurement. See [performance standards](PERFORMANCE_STANDARDS.md).

## 16. Consistency rules

An asset is consistent when it matches its neighbours in all of these:

1. **Scale:** real dimensions, checked against a 1.8 m reference.
2. **Texel density:** within the [standard range](MATERIAL_STANDARDS.md#2-texel-density-and-resolution). A sharp crate beside a blurry wall fails.
3. **Value:** albedo inside the PBR range, so nothing glows or sinks in the same light.
4. **Palette:** low saturation except functional accents.
5. **Wear:** same history as the room it stands in.
6. **Detail frequency:** no photoscan noise next to smooth hand-made surfaces without adaptation.

Judge assets in the lighting test conditions of the [quality checklist](../AssetProduction/QUALITY_CHECKLIST.md), not in a model viewer.

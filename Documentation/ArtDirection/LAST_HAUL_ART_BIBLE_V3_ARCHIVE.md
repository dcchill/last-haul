> Historical reference only. Use the [current art bible](LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Last Haul Art Bible: Stylized Low-Poly Realism

**Version 3.0.** The authoritative reference for new art and art rework.

**Status:** The direction is **DECIDED**. Specific numbers are **PROPOSED** until the [visual validation tests](../ART_DIRECTION_MIGRATION_PLAN.md#visual-validation-tests) confirm them. Version 3.0 replaces the version 2 "Enhanced Stylized Realism" text of this file and the PS2-era direction in [docs/design/01_ART_DIRECTION_BIBLE.md](../../docs/design/01_ART_DIRECTION_BIBLE.md). Gameplay, geography and fiction are unchanged. What changed from version 2: [revision summary](../ART_REVISION_V3_SUMMARY.md).

## 1. Identity

**Low-poly geometry, physically based materials, realistic light, thick atmosphere.**

A believable world constructed from stylized geometry. Shapes are chunky, simple and recognizable. Surfaces and light behave like the real thing: steel reads as steel, wet concrete darkens and shines, a flashlight picks out an edge and loses the far wall in haze. The player should believe a person once worked in the room, and understand from the room what went wrong.

It is **not** a photorealistic game with cheap models, and **not** a flat-colour low-poly game with better lights.

**One-sentence test:** does the shape read as deliberately low-poly, while the surface and light read as physically real?

### Owner's direction: the laboratory render

Chosen 2026-12-05. The [Phase 2 laboratory render](../Phase2/lab.jpg) is the target look: **real proportions, bevelled and smooth shapes, PBR surfaces, no PSX effects**, built within version 3's low-poly budgets for characters, props and weapons. Where the text below asks for chunky or exaggerated forms, or visible faceting, this takes precedence.

### Principles

1. **Geometry carries identity.** Low-poly models are the foundation, not a limitation to hide.
2. **Silhouette before detail.** An asset is recognizable in black against fog.
3. **Materials carry richness.** Surface detail, grime, damage and variation come from PBR textures, masks and decals before triangles.
4. **Light carries realism.** Shadows, reflections, occlusion and atmosphere make simple forms feel solid.
5. **Large shapes read first.** Texture detail never competes with the silhouette or turns into noise.
6. **One world.** Environments, props, weapons, characters and infected follow the same rules.
7. **Survival, not a military showroom.** Gear is improvised, worn and civilian as often as tactical.

### Not allowed

- Voxel construction, voxel destruction cells or block characters.
- Untextured flat-colour or palette-swatch surfaces as a finished look.
- Photorealistic modeling as a goal: scan-density meshes, micro-bevelled everything, geometry no player can see.
- Cartoon exaggeration, toon shading, outlines, glossy factory-new "showcase PBR".
- PSX artefacts: vertex snapping, affine warp, texel snapping, forced low colour depth, nearest filtering on 3D.
- Copied designs, creatures, symbols, UI or map geometry from any reference. No real brands, logos or trade dress.

## 2. Where we are now

Captures from the build before any migration. Use them as the "before" in every comparison.

| | |
|---|---|
| ![Perimeter exterior](reference/current_perimeter_exterior.png) | ![Eidolon interior, post effects off](reference/current_eidolon_interior_nofx.png) |
| Perimeter: fog and sky carry the mood. Keep that. Ground and facades read as flat tone. | Eidolon interior, effects off: no trim, frames, ceiling build-up or surface response. Rooms read as boxes. |
| ![Weapons](reference/current_weapons.png) | ![Infected](reference/current_infected.png) |
| Weapons: correct silhouettes and lengths. No material separation. | Infected: three silhouettes read instantly. Keep the shapes; give the surfaces material response. |

The Phase 2 prototypes ([report](../PHASE2_REPORT.md)) show the material, kit and pipeline approach working. They were built to version 2 targets and haven't been judged against this version.

## 3. References

Use references for **feel and standard of construction only**. Don't import their images into the game, trace them or copy designs.

| Reference | Take from it |
|---|---|
| Escape from Tarkov | Industrial and institutional interiors, material weight, loot plausibility. Not its modeling density or military focus |
| S.T.A.L.K.E.R. 2 | Overcast exterior decay, vegetation reclaiming infrastructure |
| Resident Evil 2 (remake) | Wet, stained interiors under a flashlight; readable darkness |
| The Last of Us Part I | Storytelling through arrangement; how wear follows water and use |
| Control | Institutional concrete and corporate order, for Eidolon and MedTac interiors |
| [Poly Haven](https://polyhaven.com) (CC0) | Material quality bar |

None of these shows the geometry target. That is defined by Last Haul's own approved reference assets (section 4). The [Design References](../../Design%20References/README.md) library covers level design; its screenshots are study material, not assets.

## 4. Approved reference collection

Written standards are not enough to hold a style. A small set of in-game assets, approved by the owner, becomes the visual yardstick: new work is captured beside it.

| Slot | Candidate to evaluate | Status |
|---|---|---|
| Wall, door and floor assembly | Phase 2 kit laboratory room | Not approved |
| Medium prop, original | Phase 2 filing cabinet and industrial workstation | Not approved |
| Medium prop, adapted third party | Phase 2 office desk | Not approved; over the version 3 budget |
| Small prop | Phase 2 microscope | Not approved; over the version 3 budget |
| Weapon | AK-47 or AR-15, re-materialed | Not built |
| Human | Collector, re-materialed | Not built |
| Infected | Runner, re-materialed | Not built |
| Exterior slice | One Perimeter or Eidolon forecourt view | Not built |

An approved entry records its capture, triangle count, material list and approval date here.

## 5. Quality tiers

Every asset gets a tier before work starts. The tier sets where effort goes.

| Tier | What | Geometry | Materials | Review |
|---|---|---|---|---|
| **A. Held and hero** | First-person weapons and arms, bosses, landmarks, focal story objects | Highest budget in class; chamfers on near edges | Unique maps up to 2K | Close-up and gameplay distance |
| **B. Gameplay** | Characters, infected, loot containers, doors, cover, interactables | Clear silhouette; moving parts separate | Shared families, unique maps where identity needs them | Engagement distance and arm's length |
| **C. Environment** | Architecture, furniture, equipment, vehicles | Simple forms, reused modules | Shared families, trim sheets, atlases | In a room, under room light |
| **D. Background** | Clutter, debris, distant buildings, scatter | Minimum that holds shape | Atlas or one family | In batches, at distance |

## 6. Geometry and modeling

### Philosophy

- Model the silhouette, then the depth that casts a visible shadow, then stop. The surface does the rest.
- **Chunky is intentional.** Handles, frames, rails, rims, straps, pipe supports and trim may be 1.2–1.5 times real thickness so they read and light well.
- **Facets are allowed.** A visibly polygonal barrel, wheel or pipe is part of the style, as long as it reads as round at gameplay distance and doesn't look broken at arm's length.
- Edges are chosen: a single-segment chamfer or weighted normals where light should catch; hard edges where the form is sharp. No multi-segment micro-bevels on tier C and D.
- Construction makes sense. Shelves have brackets, pipes have supports and end somewhere, cables come from a source.

### When geometry, when material

| Make it geometry | Make it texture, normal map or decal |
|---|---|
| Changes the silhouette | Scratches, pitting, grain, weave |
| Recess, lip or gap of about 25 mm or more that casts a readable shadow | Panel seams, bolt and rivet heads, shallow vents |
| Moves, breaks or is interacted with | Labels, signs, gauges, screen content, printed marks |
| Is cover, or can be seen through or shot through | Small cracks, chips, stains, rust bloom |
| Held or inspected in first person | Stitching, small buckles on distant gear |

### Density by category (LOD0 triangles, PROPOSED)

Ceilings, not targets. There are no minimums: an asset that reads well with fewer is better.

| Category | Triangles | Segment guide for round forms |
|---|---|---|
| Clutter | 12–200 | 6–8 |
| Small prop or loot | 50–600 | 8–10 |
| Medium prop or furniture | 150–2,000 | 8–12 |
| Large prop or machine; vehicle | 800–5,000; up to 8,000 | 12–16 |
| Architecture module | 12–1,000 | 8–12 |
| Hero or landmark | 3,000–15,000 | 16–24 |
| Scav (body and headgear) | 3,500–6,000, plus wearable gear | |
| Player, all meshes | 6,000–10,000 | |
| Common infected | 3,000–8,000 | |
| Boss, all meshes | 12,000–19,000 | |
| First-person weapon, with parts | 3,000–10,000 | 12–24 on the barrel and optics |
| First-person arms | 3,000–6,000 | |
| World or dropped weapon | 500–2,500 | |

Material slots, LOD and collision rules: [geometry standards](GEOMETRY_STANDARDS.md).

## 7. Scale and proportions

Gameplay dimensions are fixed by current code: player capsule 1.75 m tall and 0.32 m radius, eye height 1.62 m, navigation agent radius 0.3 m, height 1.6 m, step 0.35 m. One unit is one metre.

Overall object sizes stay close to real ones (about ±10 %) so cover, reach and navigation read correctly. Stylization happens in part thickness, edge treatment and simplification, not in overall size.

| Element | Dimension (m) |
|---|---|
| Interior door leaf | 0.9–1.0 × 2.05–2.15 |
| Doorway clear width in play spaces | 1.55 default, 2.4 double ([architecture kit](../ModularSystems/ARCHITECTURE_KIT.md)) |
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
| Scav / player / boss height | 1.70–1.85 / 1.80 / 1.95–2.15 |

Doors are wider than domestic doors on purpose: narrower ones pinch the navmesh, and a first-person camera makes true widths feel tight.

## 8. Materials and textures

### Shared rules

| Property | Standard |
|---|---|
| Albedo | Colour only, no baked light, shadow or reflection. sRGB 30–240; most surfaces 60–180 |
| Roughness | The main storytelling channel. Varies on any surface over 0.5 m: handled is smoother, dust and oxide rougher, wet darker and smoother |
| Metallic | 0 or 1. In between only through a mask at paint, rust or dirt edges |
| Normal | Supports the form, never replaces it. OpenGL (+Y). If it looks embossed under the flashlight, halve it |
| Ambient occlusion | Cavities only. Vertex colour may add broad contact darkening and grime pooling |
| Detail frequency | Broad value variation first, mid-size wear second, fine grain barely. A surface that sparkles or crawls at 5 m is too noisy |

### Surface standard (PROPOSED)

| Surface | Albedo (sRGB mid) | Roughness | Metallic | Normal strength | Typical wear |
|---|---|---|---|---|---|
| Concrete | 100–160 | 0.70–0.95 | 0 | Medium-low | Water streaks, floor-line grime, spalls to rebar, cracks along stress |
| Painted metal | tinted, 60–170 | 0.40–0.70 | 0, 1 at chips | Low | Edge chips to primer or steel, scuffs at kick and hand height |
| Rusted metal | 60–130, orange-brown | 0.80–0.95 | 0 | Medium | Starts where paint broke or water sits; runs downward |
| Bare metal (steel, stainless) | 150–180; stainless 170–200 | 0.20–0.60 | 1 | Very low | Handling polish, scratches along use, dull oxide |
| Wood | 70–160 | 0.40–0.80 | 0 | Medium-low | Worn finish at contact, swelling and darkening where wet, split ends |
| Glass | tinted, alpha | 0.02–0.25 | 0 | Almost none | Dust at edges, drips, radial cracks |
| Plastic | tinted | 0.35–0.65 | 0 | Very low | Yellowing, sun fade, scratches, grime in recesses |
| Fabric | tinted | 0.80–1.0 | 0 | Low weave; folds are geometry or authored normal | Stains, fraying, darkening at contact |
| Rubber | 35–60 | 0.75–0.95 | 0 | Low | Dusting, cracking, compression shine |
| Biological | tinted, 60–170 | 0.25–0.75, varied | 0 | Medium, anatomical | Wet in folds, dry and flaking on exposed growth |
| Dirt and contamination | layer, 40–110 | 0.85–1.0 dry, 0.10–0.30 wet | 0 | Low | Follows gravity, traffic and leaks; mould at cold junctions; bio-residue near breaches |

Ceramic tile and ground families, and how each maps to current keys, are in [material standards](MATERIAL_STANDARDS.md#5-core-families).

### Resolution, reuse and variation

- Tiling architecture: about 512 px per metre (floor 256), 1K covering about 2 m.
- Props: shared families first; 512 px unique, 1K for large ones.
- Characters and infected: 1K body, 512–1K gear; 2K only for bosses and where a close-up test shows the need.
- First-person weapons and arms: 2K allowed. No 4K anywhere.
- A unique texture set needs a reason: identity (character, weapon, hero, signage) or an adapted asset whose quality depends on it.
- Variation comes from tint, mask parameters (aged, dirty, damaged, weathered, rusted), vertex colour and decals. A variant is never a new full texture set.
- Linear filtering with mipmaps. Nearest is for the UI canvas only.

### Surface wear

Build in four layers, in order. Each needs a physical cause.

| Layer | Cause | Examples |
|---|---|---|
| 1. Base | Manufacture | Paint, coating, grain, weave |
| 2. Use | Hands, feet, carts, chairs | Rubbed edges and handles, floor paths, scuffed skirting |
| 3. Environment | Water, time, neglect | Streaks below leaks, rust at broken paint, dust on tops, mould |
| 4. Incident | The outbreak and after | Impacts, burns, blood, forced locks, barricades, biological growth |

Not everywhere is ruined. Keep quiet, intact surfaces so damage means something. If a stain could be moved or rotated anywhere and look the same, it is wrong.

## 9. Palette

Carried over unchanged: fog grey, damp concrete, rust brown and orange, nicotine yellow, faded olive, sickly institutional green, dirty medical white, muted vegetation green. Deep red marks biological danger and emergencies. Safety yellow, orange and signal green are functional accents.

- Saturation is low by default. Accents stay saturated and rare.
- Infected tissue is the main exception: the Runner's and Brute's green is part of their identity.
- Each zone keeps its own colour temperature and value range.
- The tints in [mats.gd](../../scripts/art/mats.gd) are the starting palette.

## 10. Lighting and atmosphere

Light does most of the work of making simple forms believable. Values and budgets: [lighting standards](LIGHTING_STANDARDS.md).

| Area | Standard |
|---|---|
| Directional | One shadowed sun or moon with overcast sky ambient. Soft by day, long and low at dusk. Facets must show a clear light side and shade side |
| Interiors | Shaped by pools of light and the dark between them. Daylight enters from real openings. No unmotivated fill |
| Facility lighting | Every light has a visible fixture. Department identity comes from colour temperature, rhythm and failures |
| Shadows | Few shadowed practicals, spent where they shape a space or a fight. The flashlight casts shadows |
| Ambient occlusion | Screen-space AO plus material and vertex AO, so objects sit on floors and corners hold depth. No black halos |
| Reflections | Reflection probes indoors for metal, glass and wet floors. Sky reflection outdoors. Screen-space reflections optional |
| Volumetrics | Thin haze for beams and shafts, localized, switchable. Never the main source of mood |
| Fog and depth | Zone-coloured distance fog separates planes and keeps silhouettes legible |
| Dark spaces | Dark is a tool. Use one cool and one warm source against shadow; the flashlight is the main indoor tool |
| Post-processing | Restrained grade, light vignette, very light optional grain. Every effect has a player setting |

**Readability rule:** threats are detectable at engagement range by silhouette, movement or sound; loot, cover, doors and extraction read at the distance where the player decides; atmosphere never hides a route the player must use.

## 11. Environment art

### Modular architecture

- Build from the [architecture kit](../ModularSystems/ARCHITECTURE_KIT.md): walls, openings, floors, ceilings, columns, trim and services on a shared grid, layered over existing room data so floor plans survive.
- Buildings show structure the player can read: columns, beams, floor build-up, frames, skirting and services.
- Break repetition with variants, a missing panel, a replaced tile, decals and damage modules. Review long runs from one end.

### Interiors and exteriors

| | Standard |
|---|---|
| Interiors | A plausible function and circulation. Ceiling and floor are designed surfaces, not afterthoughts. Wall bases and tops get trim |
| Exteriors | Massing and rooflines read in fog. Facades have depth at openings. Ground shows drainage, wear paths, debris and encroaching vegetation. Terrain composition follows the `environment-naturalization` skill |

### Space types

| Space | Core vocabulary |
|---|---|
| Abandoned facilities | Dust over older damage, failed power, water ingress, forced doors, improvised barricades |
| Industrial and plant | Exposed steel, ducts, pipe runs with supports, grating, hazard paint, oil and rust, large simple machine forms |
| Laboratories | Sealed floors, tile or coated walls, benches, hoods, specimen storage, clinical light, containment that failed in a specific place |
| Medical | Wipeable surfaces, curtains, trolleys, handwash points, triage disorder |
| Offices and residential | Soft materials, paper, personal items, daylight, small signs of interrupted routine |
| MedTac | A legitimate medical company that concealed a classified program. Public spaces orderly and reassuring; restricted spaces functional and contained. No cartoon villainy |

### Decals and damage

- Damage follows structure: concrete spalls to rebar, drywall tears to studs, tile cracks from an impact, glass breaks radially. Large breaks are modeled damage modules; fine damage is decals and masks.
- Decals break tiling and tell events: leaks, scorch, blood trails, drag marks, posters, notes, hazard marks. Stay within the map decal budget.

### Clutter and prop placement

- One focal arrangement per room; the rest supports it. Leave some rooms quiet.
- Place by cause: against walls, under shelves, along escape paths, where someone would have dropped it. No uniform random scatter. Procedural placement is deterministic and constrained by room type, collision, navigation and interaction clearance.
- Keep routes, door swings and firing positions clear.

### Storytelling

Every room answers through objects: **What was this for? Who used it? What happened? What came after?** For a MedTac intake room: counter and numbered chairs; a nurse's coat and a child's backpack; queue barriers down toward the exit; forced drawers and dust over older damage. Signs and documents agree with the [lore bible](../../docs/last_haul_lore_bible/LAST_HAUL_LORE_BIBLE.md). A room shows the same history every raid.

### Loot and points of interest

- Searchable containers share a recognizable form and wear language, and stand clear of clutter.
- Valuable places are announced by architecture and light: a distinct door, a lit cabinet, a landmark silhouette. Never a glowing outline.
- Looted states are visible: open lids, pulled drawers, empty slots.
- Each point of interest has a silhouette or colour cue that reads from its approach.

## 12. Characters, infected, weapons and equipment

### Player and human NPCs

- Stylized adult proportions with a readable silhouette at 40 m. Chunky gear is preferred over fine gear.
- Layered, mismatched, lived-in clothing; civilian items repurposed beside surplus.
- Separate material response for skin, cloth, webbing, leather, polymer and metal.
- Faces are simple: planes that light well, features helped by texture. Masks, hoods and shadow are legitimate.
- Spend triangles on head, headgear, chest and pack. Every human has one signature feature readable at 15 m (bosses at 30 m).
- Worn equipment matches inventory. Bosses keep their unique silhouette and signature element (the Collector's mask and pack).

### Infected

All three archetypes come from one engineered platform, HELIX: **biological engineering gone wrong**, with growth that follows anatomy, asymmetry with a function, and traces of the original person. **Existing designs and silhouettes are preserved.** The rework is surface, deformation and light response, not redesign toward realism.

| | Runner | Brute | Stalker |
|---|---|---|---|
| Mutation | Muscular hyperdevelopment | Structural hyperdevelopment | Sensory adaptation |
| Silhouette | Lean, elongated, forward-driving | Massive upper body, oversized arms | Gaunt, still, unusual posture |
| Surface | Saturated green over taut muscle | Thickened green tissue, bony reinforcement | Pale, damp skin |
| Non-negotiable | Reads as fast before it moves | Unmistakable at any range | **No eyes, sockets or facial features.** Enlarged hearing structures |

- Wrongness over gore. Biological danger doesn't rely on red alone.
- Planes of muscle and bone stay clear; wetness, veins and tissue variation come from roughness, normal and colour. Subsurface scattering only if a close-up test justifies its cost.

### Weapons and equipment

- Mechanically plausible profiles and parts in simplified geometry. Controls, magazines and sights are distinct shapes.
- Keep fictional names, current lengths, markers (`Muzzle`, `Sight`, `GripR`, `GripL`), attachment mounts and part splits. No manufacturer markings.
- Material separation is the priority: blued steel, parkerized steel, aluminium, polymer, wood, tape and cloth, each distinct under a flashlight.
- Wear at magazine well, charging handle, safety, sling points and muzzle. Improvised repairs fit the world.
- No attachment without gameplay or a believable fit. The lineup doesn't grow for its own sake.

### Animation and deformation

- Keep rig bone names and layout, hit zones, height classes and hand and head markers. Weapon IK, the procedural player body ([DPM animation](../../docs/DPM/DPM_ANIMATION.md)), hit detection and corpses depend on them.
- Put edge loops at shoulders, elbows, hips, knees and neck. Low-poly must still bend without collapsing.
- Hard gear is weighted fully to one bone. Skin and clothing stay closed under removable gear.
- Silhouettes are checked in motion: crouch, aim, attack, run, death.
- Motion is part of infected identity: stiff, twitching or uncanny movement is designed with the mesh.

## 13. Asset sourcing

**Search before making.** For every new or replacement asset:

1. Search the project and the catalog, then approved free libraries.
2. Verify the licence on the asset's own page, including commercial use (and redistribution if the file is committed). A free download is not permission.
3. Judge it against this bible: silhouette, density, proportions.
4. Adapt it: simplify geometry, rematerial to our families, rescale, repivot, meet budgets.
5. Create original work when nothing suitable exists.

A cheap asset that breaks consistency is not cheap. Record everything in the [catalog](../AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx). Full rules: [asset pipeline](../AssetProduction/ASSET_PIPELINE.md).

## 14. Production methods

Modular and procedural work is the default.

- Reusable components, shared families and variant parameters come before one-off assets.
- Blender work is scripted, seeded and repeatable, with automatic checks, then imported into Godot by key.
- Procedural placement follows authored rules; it never invents floor plans.
- AI-assisted modeling output is raw material: it is retopologized or simplified to this style, passes the same checklist, and its model licence and input origin are recorded.
- Data keys, item ids, collision footprints and generators' ownership of their scenes are respected.

## 15. Performance

The look must run on a range of gaming hardware, not only the development PC. Reuse materials, batch repeats, give everything a LOD or visibility range, treat shadows and transparency as costs, and adopt no expensive renderer feature without a measured before and after. Low-poly savings pay for materials and light. Budgets and presets: [performance standards](PERFORMANCE_STANDARDS.md).

## 16. Consistency and evaluation

Judge assets in engine, beside approved neighbours, under the lighting conditions of the [quality checklist](../AssetProduction/QUALITY_CHECKLIST.md). Score each criterion 0 (fails), 1 (needs work) or 2 (meets it). Any 0 blocks integration.

| Criterion | Question |
|---|---|
| Low-poly identity | Does the geometry look deliberately simple, neither scan-dense nor primitive? |
| Silhouette readability | Recognizable in black at the distance where it matters? |
| Material quality | Do surfaces separate correctly under flashlight and sun, with values in range? |
| Surface detail | Rich at arm's length, calm at 10 m, wear with a cause? |
| Lighting compatibility | No baked light; correct under day, dusk, fog, interior and flashlight, post off? |
| Scale consistency | Correct beside a 1.75 m reference and its gameplay role? |
| Visual cohesion | Same density, palette, wear history and detail frequency as its neighbours? |
| Performance | Within triangle, slot, texture and draw-call budgets, with LOD or range set? |

Until an area is migrated, maintain it in its current style. Never mix the two looks inside one area.

> Superseded visual direction (2026-12-07): [Cinematic Low-Poly Biopunk v4](../ArtDirection/LAST_HAUL_ART_BIBLE.md) is authoritative for new art. The implementation described below remains the legacy/frozen-map baseline; adopt changes only through opt-in Eden resources pending visual approval.

# Art Direction Bible

> **Superseded.** The project is moving to Stylized Low-Poly Realism. New work follows [Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md). This page describes the look of areas that haven't been migrated yet; use it only to maintain them.

**Status:** The art direction is **REVISED** to a PS2-era, grunge survival-horror low-poly style (see Style rule). The palette and material language are updated to match. Per-asset budgets, render resolution, post-processing values and production tools remain **PROPOSED** pending target hardware and asset review.

## Style rule

Every 3D asset belongs to one consistent world: grimy, decaying low-poly, in the spirit of early-2000s console survival horror. That covers environment, building, weapon, character, infected, furniture, vehicle, loot, equipment, vegetation and destructible object.

The look comes from three things working together:

1. **Restrained geometry.** Readable silhouettes with era-appropriate polygon density.
2. **Texture-led detail.** Low-resolution, photo-sourced, heavily weathered textures with grime and lighting baked in.
3. **Atmosphere.** Fog, darkness, film grain and motivated light that turn mundane places unsettling.

Reference touchstones are PS2-era survival horror (for example, Silent Hill 2 and 3) for mood, texture treatment and use of fog and darkness. They are references for feel, not sources to copy: no borrowed designs, creatures, locations, symbols or UI.

"Low-poly" describes era-appropriate restraint, not primitive shapes. Do not mix in voxel-built assets, stylized flat-shaded "indie low-poly" or modern PBR-showcase assets as parallel styles.

**Explicitly excluded PS1 artifacts:** vertex snapping or jitter, affine texture warping, nearest-neighbor (pixelated) texture filtering and aggressive screen pixelation. The target is PS2, not PS1.

## Geometry and modeling

- Start from silhouette, believable proportions, functional structure and intended viewing distance. In fog and darkness, silhouette is often all the player sees, so it must read on its own.
- Spend polygons on silhouette and on parts the player inspects up close (hands, weapons, faces, door handles). Leave flat surfaces flat and let texture carry their detail.
- Avoid unnecessary bevels and micro-detail geometry. Small damage, cracks, bolts and seams belong in the texture, not the mesh.
- Use hard and soft edges deliberately. Faceting on curved surfaces is acceptable and in period, as long as the shape reads.
- Keep meter scale, coherent pivots, sensible origins, clear collision separate from fine decoration, and consistent detail for a common asset class.
- Paint vertex colors on every environment mesh for baked ambient occlusion, grime pooling, water staining and light falloff. Model with enough vertices to carry that paint where it matters, such as floor-to-wall junctions and corners.
- Review assets in neutral light, in representative gameplay light (including flashlight-only and in fog) and at intended camera distance. Verify the render stays readable with post-processing switched off.

**Indicative triangle budgets (PROPOSED, pending hardware):**

| Asset class | Starting range |
|---|---|
| Player / hero character | 4,000–8,000 |
| Infected (common) | 2,500–6,000 |
| First-person weapon | 2,000–5,000 |
| Large prop (vehicle, machinery) | 1,500–5,000 |
| Furniture / medium prop | 150–1,200 |
| Small prop / loot | 30–400 |

## Textures

- Base textures on photo sources, then downscale, paint over and weather them. Avoid clean procedural noise.
- Proposed resolutions: 256 px for small props, 512 px for most assets and environment tiles, 1024 px only for hero characters, first-person weapons and key story surfaces.
- Use linear (bilinear) filtering with mipmaps. No nearest-neighbor filtering.
- Bake shading, grime, rust runs, water stains and soot into the albedo. Textures should look "lit" before engine lighting is applied.
- Prefer non-PBR or simplified materials: albedo, vertex color, and an optional emission or specular mask. Use roughness and metallic maps only where they serve wet, oily or reflective surfaces that matter to the mood.
- Use decals for storytelling: blood trails, graffiti, leaks, scorch marks, handwritten notes and posters.
- Hide tiling with variation tiles, vertex color blending and decals. Repetition breaks dread.

## Environments and architecture

Buildings need a believable structural system, recognizable massing, layered facade detail, damage consistent with construction, and convincing interiors. Rooms need a plausible function and circulation to doors, stairs and adjacent spaces.

Favor mundane, institutional and industrial spaces: apartment blocks, hospitals, schools, motels, service corridors, maintenance basements, warehouses and roadside businesses. The horror comes from familiar places that are wrong: abandoned mid-use, decaying, stained or quietly disturbed.

- Show structural thickness and material transitions. Rust, damp, peeling paint, collapsed ceilings, exposed pipes and grating are core vocabulary.
- Use chain-link, grates, mesh and fences (alpha-tested) to layer space and block sight lines while allowing glimpses through.
- Compose environmental storytelling through layout, objects and damage rather than indiscriminate clutter. One overturned wheelchair in an empty corridor beats a room full of random debris.
- Use negative space deliberately. Empty, quiet rooms are part of the pacing.
- Place cover for combat and traversal while preserving readable routes.

Use explicit authored floor plans and connected room graphs. A procedural dressing tool may vary contents after the architecture is sound; it must not invent nonsensical floor plans or disconnected checkerboard rooms. Entrances, windows, stairs, service routes and sight lines require review at player scale, including in fog and flashlight-only conditions.

## Weapons, equipment and props

Show mechanically plausible components, recognizable profiles, functional attachment geometry, and wear near contact points, edges, mechanisms and exposure. Mechanical detail at small scale belongs in the texture.

Do not add attachments that have no corresponding gameplay or believable fit. Improvised and worn equipment fits the tone better than tactical or pristine gear.

Props should look like objects that served a real pre-outbreak purpose and were abandoned, damaged or repurposed. Loot must be distinguishable at the scale and lighting where players decide whether to search or carry it. In dark areas, use a subtle shape or specular cue, never a glowing outline.

## Characters and infected

Characters use distinct silhouettes, believable proportions and layered clothing or equipment with consistent materials. Faces may be modeled simply, with expression and age carried by the texture. Clothing should look lived-in: stains, creases, tears and mismatched layers.

Infected designs communicate species, anatomy, mutation and capability through silhouette and posture. They must be readable as a threat when partly hidden by fog or darkness.

- Favor unsettling wrongness over gore: wrong proportions, wrong posture, wrong movement, obscured or absent faces, bodies constrained or distorted by what infected them.
- Avoid mutations that are only surface decoration. Visible anatomy should support the creature's movement, senses or threat.
- Texture flesh with damp, sickly variation. Biological danger should not rely on red alone.
- Animation is part of the design. Twitching, stiff or uncanny motion should be planned alongside the mesh.

## Material standards

Materials are mostly communicated through texture and vertex color. Engine material response is kept simple.

| Material | Visual cues |
|---|---|
| Metal | Painted or oxidized color, heavy rust blooms and runs, flaking paint, edge wear; specular only on wet or freshly exposed metal |
| Concrete | Mineral gray variation, water staining, soot, mold at junctions, cracks and spalling consistent with load and weather |
| Tile | Grimy grout lines, cracked and missing tiles, discoloration; key surface for hospitals, bathrooms and institutions |
| Wood | Grain direction, worn edges, swelling, rot and moisture where exposed |
| Plastic | Molded form, yellowing, sun fade, scratches and grime in recesses |
| Glass | Readable thickness and reflection, grime and condensation, cracks; preserve transparency where gameplay needs sight |
| Fabric | Matte response, seams, folds, stains, mildew and wear at contact points |
| Rubber | Dark, low-gloss response, cracking and compression wear |
| Organic | Damp, sickly texture and color variation appropriate to tissue; communicate biological danger without relying on red alone |

Shared materials should make related assets feel related. Color, grime and wear should describe physical history (water, use, neglect, contamination) rather than uniform noise.

## Palette

Use a desaturated, decayed industrial palette: fog gray, damp concrete gray, rust brown and rust orange, nicotine yellow, faded olive, sickly institutional green, dirty medical white, muted vegetation green, and deep red for biological danger or emergency signals.

- Keep overall saturation low. Color should feel aged, stained and slightly sick.
- Give each zone a distinct color temperature and value range (for example, cold gray-green exteriors, yellow-brown interiors, red-black contaminated areas) so restraint does not make every place identical.
- Reserve saturated accents for functional cues, emergency signals and discoveries. They should feel startling against the muted world.

## Lighting and atmosphere

Fog and darkness are primary design tools, not just effects. They set mood, control what the player sees and limit draw distance.

- **Fog:** use dense, colored distance fog outdoors. Fog color should match the zone palette (gray-white by day, near-black at night). Prefer classic depth fog over modern volumetric fog for the era look; use volumetrics only sparingly for localized light shafts.
- **Darkness:** interiors may be dark enough that the flashlight is the main light. Darkness should feel dangerous but never make navigation guesswork. Keep a faint ambient term and motivated practical lights so layouts stay readable.
- **Flashlight:** the flashlight reveals form, texture and danger. It should have a visible falloff and slight color tint, and cast shadows where performance allows.
- **Practical lights:** use few, motivated sources (sodium streetlamps, flickering fluorescents, emergency lights, fire). Warm practicals against cold ambient light is the core contrast.
- **Baking:** bake lighting (lightmaps or vertex lighting) wherever geometry is static. Prefer per-vertex shading for a period look; use per-pixel only where flashlight quality demands it.
- **Particles:** dust, ash, rain, drips and biological particles need visible sources, scale and distance falloff.

**Readability rule:** fog and darkness may hide distant silhouettes, which is part of the dread, but threats must be detectable at engagement range through silhouette, movement or audio cues. Fog and darkness must not hide routes the player has to use. Weather and atmosphere support composition and do not silently become damage mechanics. Keep all atmospheric effects within performance budgets.

## Post-processing

Post-processing finishes the era look. It is a controlled layer, not a substitute for good assets. All values below are **PROPOSED** and should be tuned against representative scenes.

| Effect | Direction |
|---|---|
| Render resolution | Lower internal resolution with smooth (linear) upscaling and a light sharpen for a crunchy, period image; target value to be set after hardware testing. No blocky pixelation by default; a nearest-style blocky upscale may be offered as an opt-in player setting |
| Film grain | Always-on, subtle, animated; slightly stronger in dark scenes |
| Color depth | Mild reduction toward 15/16-bit color with faint ordered dither to create gentle banding; never posterized to the point of hurting readability |
| Bloom / glow | Soft, wide, low-threshold bloom on practical lights and bright fog |
| Color grade | Desaturated, per-zone grade via LUT or color correction |
| Vignette | Light; stronger only for specific states (injury, panic) |
| Anti-aliasing | Off. Aliased geometry edges are part of the period crunch |
| Contrast | Mild S-curve and black crush for bite, eased in deep shadows so dark spaces stay navigable |
| Optional | Faint frame-blend motion trails and light interlace or scanline texture, behind a player setting |

Every post effect needs a player-facing intensity or toggle setting for accessibility (especially grain, trails and flicker). All assets must also pass review with post-processing switched off.

## Consistency and legacy migration

All new 3D work follows this bible. Audit existing assets individually:

- **Voxel geometry and block characters:** legacy. Replace them.
- **Screen pixelation and pixel-pattern surface treatments:** legacy as implemented. A controlled post-process stage (low internal resolution with smooth upscaling, subtle dither and grain, as defined above) is now part of the direction. Blocky pixelation and pixel-art surface patterns are not.
- **Assets made for the previous detailed low-poly direction:** may be kept if they can be adapted. That usually means re-texturing with weathered, baked-lighting textures, adding vertex color grime and simplifying unnecessary micro-geometry.

Keep any existing functional behavior only when it can be decoupled from the obsolete presentation and passes visual review. Replace assets through reviewed asset groups; do not let imported source art silently define the project style.
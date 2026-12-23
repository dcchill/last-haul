# Last Haul art bible · Grounded survival realism

Apply the mandatory [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

**Version 6 · Regional reference approved 23 December 2026.** The [approved Woodlands regional pass](../Environment/Photoreal/Woodlands/Pass/README.md) and [original Phase 1 gameplay views](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md#approved-visual-standard) set the minimum for built and natural environments. Keep the [original Woodlands survey](../Woodlands/README.md) for context. Use the [Woodlands comparison](../Woodlands/compare.html) for terrain, vegetation and atmospheric depth. The revised [Station 07 gallery](../Woodlands/station07/README.md) supersedes the earlier office and checkpoint views for built assets. The images below are actual Godot frames.

| First-person scale and forest depth | Infrastructure and interior light |
|---|---|
| ![Northwest Ridge](../Woodlands/after/deployment.jpg) | ![The checkpoint](../Woodlands/station07/after-verge.jpg) |
| ![Ferns at ground level](../Woodlands/after/understory.jpg) | ![Station 07 interior](../Woodlands/station07/after-office.jpg) |

## Authority and scope

Apply this standard to new and revised maps, rooms, props, pickups, vehicles, characters, infected, equipment, first-person models, effects, UI imagery, generators, asset prompts and reviews. It supersedes the visual rules of previous bibles, phase goals, skill examples and benchmark profiles. Earlier polygon ceilings, mandatory facets, enlarged texels, nearest filtering, fixed fog walls and retro camera effects have no project-wide authority.

The [design bible](../design/00_MASTER_GAME_DESIGN_BIBLE.md) governs gameplay. Established lore, map scope, asset licenses, rig and import contracts still apply. The style decision does not authorize a bulk conversion, changed progression, new mechanics or unrelated changes to shared resources. Keep legacy content working while improving the area in scope. Treat old validator thresholds as tool-specific constraints and document conflicts.

## What the player should see

A real place interrupted by a biological catastrophe. The player can tell what a building did, what failed and where to go next. Daylight reaches the ground through a broken canopy. Weathering gathers along seams, drains and contact points. A warm desk lamp and a few transfer orders give the abandoned station a recent history. A split sample drum provides the first clear evidence of HELIX.

Road to Vostok remains an external quality reference for composition, materials, scale and performance. Last Haul owns the world, landmarks and visual storytelling. Use the [research notes](../Woodlands/Fieldwork.md) to distinguish documented techniques from visual interpretation. Build original locations with licensed or project-owned assets.

## Environment and vegetation

* Preserve terrain shape, drainage, sightlines and important routes. Blend soil, litter, grass, mud, gravel, rock, pavement and bank sediment using the local slope, elevation, moisture, use and disturbance. Combine broad variation with close detail. Ground roads in worn shoulders and drainage. Let wetness darken and smooth the appropriate surfaces.
* Place vegetation in communities. Use the local species, age range, canopy, soil, shade, water and disturbance to shape density. Mix mature growth, saplings, deadwood, understory and clearings. Protect paths, approaches, spawns and interaction volumes. Keep distant silhouettes legible across detail changes.
* Carry the same quality into other biomes. Everglades keeps tidal marsh, palms and working waterfronts. Eden retains its public restoration and botanical identity. Eidolon uses cool clinical spaces. Terminal uses freight infrastructure and safety paint. The bunker uses close brick, warm lamps and steel. Choose materials and lighting that explain each location.

## Architecture and objects

Shape [props and items](GEOMETRY_STANDARDS.md#prop-and-item-edges) around how each part was made. The Station 07 radio combines a flat faceplate, bevelled housing, recessed grille and round knobs. The desk lamp has a tapered shade and angled arms with open space between them. Keep these changes of profile visible at play distance. Avoid voxel-like steps, stacked blocks and inflated, toy-like forms.

Use [prop and item wear](MATERIAL_STANDARDS.md#prop-and-item-wear) for every new or revised object. Pair the Station 07 construction reference with the lower image in the closest [worn material comparison](../Loot/README.md). Even at approach distance, the player should see how the object has been handled and where dirt has settled.

Block out in metres. Design a functional footprint with foundations, support, drainage, door swings, window depth, roof edges, utilities and maintenance access. Use convincing construction, thickness, joins and restrained bevels. Furnish from occupation and movement. Preserve negative space around routes, openings and interactables.

Give everyday objects a recognizable purpose. Signal industrial, corporate and medical equipment through fabrication, finishes and labeling. Spend detail on player-facing silhouettes and handled surfaces. Check the first-person view, third-person view and inventory image where relevant. Preserve the model's existing gameplay interfaces.

Track condition separately from contamination. Use preserved, dusty, weathered, reclaimed or structurally damaged variants. Give corrosion, stains, faded paint, plant growth, abandoned supplies and repairs a cause. Avoid repeated grime stamps. Keep a few maintained or sheltered surfaces so deterioration has contrast.

### Station 07 detail standard

Use these revised frames to judge new models, procedural assets, prompts and replacements. Carry the level of craftsmanship into each location. Choose objects, finishes and signs that belong to its occupants.

* [Doorway](../Woodlands/station07/after-door.jpg) and [player view](../Woodlands/station07/after-entered.jpg) ? Check the silhouette and route first. Give frames depth, show how fixtures attach and connect utilities to plausible sources. Keep controls, sightlines and usable space clear.
* [Desk](../Woodlands/station07/after-desk.jpg) ? Model details that change the outline, catch light or cast a visible shadow. Examples include drawer gaps, rolled edges, pivots, handles and cable connections. Use mapped surface detail for fine grain, stitching, print and scratches. A textured block alone is unfinished when the player can inspect its construction.
* [Lockers](../Woodlands/station07/after-lockers.jpg) ? Distinguish painted metal, exposed steel, fabric, wood and plastic through texture scale, normals and roughness. Place chips at latches, scuffs near the floor and leaks below seams. Keep sheltered surfaces cleaner. Avoid repeating one grime mask across materials.
* [Room](../Woodlands/station07/after-office.jpg) ? Arrange a few related objects around a task. Vary documents and labels by function. Allow room to work and walk. Keep HELIX markings and contamination specific to the story.

Review the approach and the closest playable view in Godot under the location?s normal lighting and a contrasting condition. Keep fine detail stable in motion. Use measured frame cost to choose batching, shadow detail and LODs.

## Armor quality standard

The [JCC standard issue set](../Loot/jcc/README.md) is the gold standard for armor across factions. It supersedes older in-game armor and rig references for all new and revised models, variants, imports, generators and prompts. Match the craftsmanship while keeping the silhouette, materials, markings and condition appropriate to the wearer.

* Compare the [front](../Loot/jcc/issue.jpg) and [reverse](../Loot/jcc/reverse.jpg) at inspection scale. Show how curved plates sit in bound fabric, loaded pouches compress and straps thread through hardware. Match the [stitching and markings](MATERIAL_STANDARDS.md#armor-stitching-and-markings) up close.
* Check [helmet profiles](../Loot/jcc/helmets.jpg) and [worn fit](../Loot/jcc/patrol_head.jpg). Give shells a visible rim and lining, seat attachments on real mounts and route retention straps around ears and under the jaw.
* Compare the [standalone rig](../Loot/jcc/recon_front.jpg), [carrier](../Loot/jcc/patrol_front.jpg) and [layered loadout](../Loot/jcc/assault_crouch.jpg) in Godot. Check that panels and straps meet their anchors, harnesses do not double up and pouches clear the body when standing, crouching and moving.

## Characters, infection and effects

Use believable anatomy, posture, fabric thickness, load-bearing straps, wear patterns and movement. Read role and faction through silhouette, equipment and material differences at gameplay distance. Check skin, cloth, hair and hard surfaces together under sun, shade and indoor light.

HELIX is engineered biology. Establish where it entered, what it feeds on and how far it has spread. Limit veins, branching tissue, swollen membranes and altered vegetation to plausible hosts and contact paths. Preserve infected archetype silhouettes and gameplay cues. Use the [sample drum](../Woodlands/after/breach.jpg) as an example of restraint. Reserve emissive highlights, emergency colors and distortion for a specific physical or gameplay reason.

## Lighting and presentation

Use natural key light, diffuse fill, grounded contact shadows, readable dark values, graduated haze and restrained grading. Check [dusk](../Woodlands/after/dusk.jpg), [night](../Woodlands/after/night.jpg) and [rain](../Woodlands/after/rain-low.jpg). Keep exits, faces, threats and usable objects readable. Tie interior light to actual fixtures. Avoid plastic highlights, uniform desaturation, excessive bloom, sharpening, screen noise and forced pixelation.

The HUD must stay legible over bright sky and dark vegetation. Keep existing control meanings, readability and accessibility. Use worn graphics on physical signs and contextual displays where appropriate. Optional retro modes remain user choices.

## Acceptance

Start with the closest Woodlands capture and an in-game baseline for the actual change. Review matched Godot views, movement, light transitions, gameplay and measured cost. Record source and license information, material choices, settings, evidence and remaining limitations. A successful import alone is insufficient.

* [Geometry and collision](GEOMETRY_STANDARDS.md) · [Materials](MATERIAL_STANDARDS.md) · [Lighting](LIGHTING_STANDARDS.md) · [Performance](PERFORMANCE_STANDARDS.md)
* [Asset pipeline](../AssetProduction/ASSET_PIPELINE.md) · [Quality checklist](../AssetProduction/QUALITY_CHECKLIST.md) · [Adoption](../ART_DIRECTION_MIGRATION_PLAN.md)
* Historical [v4](LAST_HAUL_ART_BIBLE_V4_ARCHIVE.md) and [v3](LAST_HAUL_ART_BIBLE_V3_ARCHIVE.md) decisions are retained for maintenance.

---
name: last-haul-maps
description: Keeps Last Haul map work in the established look (grimy PS2-era survival horror). Use whenever creating or changing anything that affects how a map looks or is laid out - a new zone, district, building, floor plan, room or interior; placing or dressing props, furniture, loot rooms, lights, decals, blood, signs or foliage; adding a material or texture for architecture; or tuning fog, sky, colour grade or practical lights. Also use it to review or critique a map area, and when the user says something looks off, too clean, too bright, too empty, cluttered, flat or "not like the rest of the game", even if they never mention art direction.
---

# Last Haul map authoring

The goal is that a player cannot tell which parts of the map are new. The look is **grimy, desaturated, PS2-era survival horror**: familiar places that are wrong, abandoned mid-use. It comes from restrained geometry, weathered photo textures and atmosphere together. Most mistakes come from solving a look problem locally (a new material, a brighter light, more clutter) when a shared system already handles it.

## Sources, in order of authority

1. `docs/design/01_ART_DIRECTION_BIBLE.md` - creative intent.
2. `docs/art-direction.md` - how the game implements that intent. Where the two differ on technique, follow this one. For example, the bible asks for vertex-colour grime, but the surface shader already computes grime, so don't paint it.
3. The existing scenes in `scenes/maps/outbreak_perimeter/` - established practice. Open the closest existing building or district and match it before inventing anything.
4. `docs/map_editing.md` (map node types and edit limits) and `docs/props.md` (prop library). Read these before editing scenes or adding props.
5. `docs/design/05_WORLD_AND_ZONE_DESIGN.md` - layout and zone standards.

`docs/world-generation.md` describes an older campus build pipeline whose tools are no longer in the repo. Don't follow it. The images in `docs/design/inspo/` are weapon references with a bright flat-shaded look, not map references.

Numbers below are measured from the current map. If the code or scenes have moved on, they win; say so.

## Workflow

1. **Pick a reference.** Name the existing building, room or district closest to what you're making, and read its `.tscn`.
2. **Render it before you start** (see Review), so you have something to compare against.
3. **State the story** in one or two sentences: what this place was for, what happened, what the player should notice. Every prop, stain and light should follow from it.
4. **Build** with existing map nodes, props, materials and decals.
5. **Check, test and render**, then compare with the reference.

## What the shared systems own

Map scenes hold geography and set dressing. The look is controlled centrally, which is what keeps it consistent.

| Concern | Owner | In a map scene |
|---|---|---|
| Fog, sky, sun, tonemap, SSAO, bloom | `ZonePerimeter._environment()` | No `WorldEnvironment` or `DirectionalLight3D` |
| District and indoor mood | `scripts/world/zone_grade.gd` | Set the room's `recipe` and the mood follows |
| Surfaces and grime | `scripts/art/mats.gd`, `shaders/surface.gdshader` | No embedded or override materials |
| Grain, dither, vignette, render scale | `ScreenFx` | Nothing per map |

If an area reads wrong, first work out which layer is responsible. A district that is too warm is a `MOODS` edit, not a ring of tinted lights. Changes to these files affect the whole game, so tell the user before making one.

## Palette and materials

Use existing keys from `Mats.DEFS`. Typical choices:

- **Houses:** `siding_*`, `brick`, `shingle*`, `wood_floor`, `carpet*`, `plaster`
- **Clinical:** `tile`, `tile_white`, `lino`, `plaster_green`, `concrete_white`
- **Civic, office and city:** `concrete_panel`, `brick_pale`, `metal_galv`, `carpet`
- **Industrial and damaged:** `concrete`, `concrete_dark`, `rust`, `metal_olive`, `char`

Saturated colour is reserved for function: warnings, medical and emergency signals, discoveries (`Mats.ACCENTS`). A decorative bright surface steals the signal from those.

Add a material only when no key fits the physical surface. It needs a `DEFS` row (muted tint, simple roughness; `world` for architecture, `obj` for props) and a `TEX` row. Textures are weathered CC0 photos added through `tools/textures/prep_textures.gd` (steps in `docs/art-direction.md`), with linear filtering and mipmaps, never nearest.

## Layout

- Draw an explicit floor plan with a connected room graph. Every room has a plausible job and reaches doors, corridors and stairs believably.
- Offer more than one route between important places, with different exposure. Give each point of interest a readable landmark and a reason to visit.
- Architecture is the same every raid. Raids vary conditions, loot and encounters only.
- What looks walkable must be walkable, and what looks open must not be a dead prop.

House conventions: floor-to-floor 2.8 m (offices and city 3.6 m, hospital 4 m); exterior walls 0.3 m, interior 0.12 m; doors 1.15 x 2.04 m; window sill 0.95 m and head 2.35 m. For other building types, measure the reference building.

## Rooms and dressing

Each indoor space gets a `MapRoom` with a `recipe`. The recipe chooses the mood, so reuse existing names. `REQUIRED` in `tests/test_layouts.gd` lists what a room must contain to read as that recipe.

Mood by recipe (`zone_grade.gd`): **clinical** (cold green) and **contaminated** (red-black) are explicit lists; everything else is the yellow-brown **interior** mood. A new clinical or contaminated recipe must be added to the matching list, or it silently renders yellow-brown. A new recipe also needs a `REQUIRED` entry.

Typical furniture plus containers per room (median): hall 0, bath 3, kitchen 3, bedroom 5, living 6, office_cell 7, supply 7, nurse 9, lab 11, icu 12, biolab 13, storage 15, ward 22, large office 22, server 41. Compare with the same recipe and a similar room size.

- Dress by story, not by filling space. One overturned wheelchair in an empty corridor beats a random pile. Quiet, empty rooms are pacing, so keep halls clear.
- Furniture faces the way people would use it and sits against walls where it would. Leave doors, windows and the walking line clear.
- Use `MapFurniture` (merged, indoors), `MapContainer` or `MapCatalogContainer` (searchable), `MapProp` and `MapScatter` (outdoors). Check `data/props.json` and `scripts/art/props_catalog*.gd` before modelling anything.
- A new prop is modelled in code with `MeshKit` and existing material keys (`docs/props.md`). It has real-world size, a silhouette that reads in fog, simple box collision, and wear that fits its history.
- Loot must be recognisable by shape under a flashlight. No glow or outlines.
- Vary repeated items by rotation, prop variant and which things are damaged. Visible repetition breaks the dread.

## Decals

Decals tell what happened and hide texture tiling. Textures are in `assets/textures/decals/`.

| Texture | Use | Typical width |
|---|---|---|
| `grime_patch` | Floor grime, in most rooms | 0.9-2.6 m |
| `streaks`, `drips`, `drips_b`, `leak_stain` | Down solid walls and facades | 0.6-2.6 m |
| `blood_pool`, `blood_smear` | Clinical and contamination rooms; smears point toward the door | 0.75-1.8 m |
| `scorch` | Occasional, with a cause | 1.2-2.2 m |

Every decal uses these settings. Copying an existing decal node gets them right:

```
modulate = Color(1, 1, 1, A)   # A: 0.75 grime, 0.8-0.85 leaks and scorch, 0.85-0.9 blood
normal_fade = 0.35
upper_fade = 0.15
lower_fade = 0.15
distance_fade_enabled = true
distance_fade_begin = 32.0
cull_mask = 1044479            # leaves out the infected layer, so stains never paint onto them
```

- Wall decals never cross a door or window.
- Blood is rare outside clinical and contamination spaces. If it is everywhere, it stops meaning anything.
- A room shows the same history every raid.
- Keep the whole map under about 2,600 decals.
- `MapMark` is for flat ground marks (blood, drag, scorch, oil, puddle, stain, crack).

## Lights

Interiors are meant to be dark enough for the flashlight to matter, but never so dark that the route is guesswork. Use few lights, each with a visible source. If a room reads flat, remove light before adding any.

| Practical | `light_color` | Energy | Range |
|---|---|---|---|
| Stale fluorescent ceiling | `(0.908, 0.938, 0.808)` | 0.5-0.7 | 8-12 m |
| Warm domestic or lamp | `(1, 0.85, 0.65)` | 0.5 | 5-6 m |
| Emergency red | `(1, 0.3, 0.18)` or `(1, 0.25, 0.15)` | 0.7-0.85 | 8-10 m |
| Screen or clinical green | `(0.6, 1, 0.8)` or `(0.75, 0.95, 0.85)` | 0.6-0.75 | 8-12 m |

- Ordinary interior lights: `omni_attenuation = 1.2`, `light_indirect_energy = 8.0`, distance fade on (begin 55, length 15, shadow 25), shadows off.
- A light is two nodes: a `MapFurniture` fixture (`light_ceiling`, `light_ceiling_off`, `light_emergency`) and an `OmniLight3D`. Keep them together. Dead fixtures with no light are normal and useful.
- About a third of ceiling and emergency lights have a child node running `scripts/world/flicker.gd`.
- Lamps restored by campus power go in the `power_lamps` group.
- Outdoors, `streetlight_lit` brings its own sodium light. About every third streetlight is lit. Warm pools against cold fog are the core contrast.

## Outdoors

Fog sets how far the player sees, so give landmarks a silhouette that reads through it. Break up open ground and sight lines with fences, vehicles, barriers and `twall`, while keeping routes readable. Use `MapScatter` for grass and tree patches and the `TreeModels` families for trees. Distant massing needs less detail than anything the player can walk up to.

## New buildings, districts and zones

**Walls, floors, stairs, roofs and roads are baked meshes**, and the old building generator has been removed. A new shell therefore takes more than adding nodes. Reusing an existing building scene is the cheapest route. For new architecture:

- Write a one-off Godot tool script that builds the shell with `MeshKit`, then clear each surface's material (`mesh.surface_set_material(i, null)`) before `ResourceSaver.save`. Surface names are material keys, and `MapMesh` restores the materials on load.
- Match the node structure of a reference building: `MapBuilding` root (`map_title`, `footprint`), static bodies with box collision and `surface`, `pen_resist` and `thickness` metadata copied from comparable walls, `Mesh` and `Interior` using `map_mesh.gd`, `Occluder`, then rooms, doors, lights, decals and landmarks.
- Add `NavigationLink3D` nodes on stairs, as the existing multi-storey buildings do.
- Add leaks to the facades.
- If geometry changes, bump `Zone.GEOMETRY_VERSION` so cached navigation is rebuilt.

**New district:** give it its own colour temperature and value range, and add a `DISTRICTS` rect and `MOODS` entry in `zone_grade.gd`. Keep it muted and distinct from its neighbours.

**New zone:** agree the identity, history, landmarks, routes, extracts and mood with the user before building. `ZoneGrade`, `ZonePerimeter.INSERTIONS` and the map tests are currently tied to the Outbreak Perimeter, so plan which of these the new zone needs to share or copy.

## Check, test, review

From the repo root. `<godot>` is the Godot 4.7.2 **console** executable; ask the user if you can't find it.

**1. Look conventions** (decals, lights, materials, recipes). The tests don't cover these.

```
python .claude/skills/last-haul-maps/scripts/check_look.py
```

Fix errors. Warnings mark departures from established practice: fix them, or tell the user why each is deliberate. To check a scene stored elsewhere, pass its folder as an argument.

**2. Tests** (ids, kinds, room contents, reachability). PowerShell:

```
$env:LH_SUITES='map_scene,layouts,raid'; <godot> --headless --path . res://tests/test_runner.tscn
```

These only load the Outbreak Perimeter scene. A new building must be placed in it to be covered.

**3. Render and look.** A passing check says nothing about whether it looks right, so open the images.

```
<godot> --path . --position -4000,-4000 res://tests/screenshot.tscn -- raid:x,y,z,yaw,pitch,FLAGS <out.png>
```

- Coordinates are world metres: x east, negative z north, `y` is floor height + 0.2. Yaw 0 faces north, -90 faces east.
- Positions inside a building scene are local. Add the building's transform from its district scene, including any rotation.
- Always use `F` (freeze). Add `f` flashlight, `D` dusk, `O` fog weather, `X` screen treatment off.
- Save images outside the repo.

For each new area, render an approach from outside and each distinct room type. Interiors need a view with the flashlight and one without; the whole area needs one with `X` (the bible requires it to read without post effects) and, outdoors, `D` and `O`.

Put the new view next to the reference render and ask:

- Is the saturation and brightness in the same family? Does anything pop that isn't a functional signal?
- Do silhouettes and doorways read in fog and in the dark?
- Does the room's purpose come across at a glance?
- Is there a visible story, or just scattered objects?
- Do any surfaces look flat, clean or tiled next to the reference?
- Does every light have a visible source?
- Any floating props, clipping, z-fighting or decals across openings?

## Report back

Say which reference you matched, what you changed, the checker and test results, and show or link the renders. List any new materials, recipes, moods or props, and any rule you departed from, with the reason. Automated checks can't judge atmosphere or how a route plays, so leave that call to the user and say what still needs a playtest.

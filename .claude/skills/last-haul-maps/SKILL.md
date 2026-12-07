---
name: last-haul-maps
description: Creates and checks Last Haul maps, and the props they need, in the Outbreak Perimeter art style (grimy PS2-era survival horror), then verifies them in Godot and iterates until they pass. Use whenever the user wants a new map or zone (including from a plan image), a new map prop or model, map QA, screenshots of a level, or a check for navmesh, AI pathing, floating objects, clipping, z-fighting, repetitive layouts or one-way-in fights. Also use whenever creating or changing anything that affects how a map looks or is laid out - a new zone, district, building, floor plan, room or interior; placing or dressing props, furniture, loot rooms, lights, decals, blood, signs or foliage; adding a material or texture for architecture; or tuning fog, sky, colour grade or practical lights. Also use it to review or critique a map area, and when the user says something looks off, too clean, too bright, too empty, cluttered, flat or "not like the rest of the game", even if they never mention art direction.
---

# Last Haul map authoring

The goal is that a player cannot tell which parts of the map are new. The look is **grimy, desaturated, PS2-era survival horror**: familiar places that are wrong, abandoned mid-use. It comes from restrained geometry, weathered photo textures and atmosphere together. Most mistakes come from solving a look problem locally (a new material, a brighter light, more clutter) when a shared system already handles it.

## Two looks during the art transition

The game is moving area by area to **Stylized Low-Poly Realism** (`Documentation/`, start at its README; target wear "abandoned facility": clean real-scale shapes, heavy grime). Decide first which look the area has:

- **Not migrated** (almost everything): this skill's look rules below apply unchanged. Don't drop PBR materials or kit pieces into these areas.
- **Migrated** (so far the Eidolon R&D ground floor; any room whose spec has a `"kit"` option or holds a `map_kit` piece) or **being migrated**: read `references/realism_areas.md`. Layout, QA, cover and storytelling rules here still apply; its materials, lights fittings, decals and props come from the realism pass. New props for it: the `last-haul-props` skill.

## Sources, in order of authority

1. `docs/design/01_ART_DIRECTION_BIBLE.md` - creative intent.
2. `docs/art-direction.md` - how the game implements that intent. Where the two differ on technique, follow this one. For example, the bible asks for vertex-colour grime, but the surface shader already computes grime, so don't paint it.
3. The existing scenes in `scenes/maps/outbreak_perimeter/` - established practice. Open the closest existing building or district and match it before inventing anything.
4. `docs/map_editing.md` (map node types and edit limits) and `docs/props.md` (prop library). Read these before editing scenes or adding props.
5. `docs/design/05_WORLD_AND_ZONE_DESIGN.md` - layout and zone standards.

`docs/world-generation.md` describes an older campus build pipeline whose tools are no longer in the repo. Don't follow it. The images in `docs/design/inspo/` are weapon references with a bright flat-shaded look, not map references.

Numbers below are measured from the current map. If the code or scenes have moved on, they win; say so.

## Which guide to read

- **A whole new map or zone** (from a plan image or an idea): read `references/new_map.md` first.
- **A prop that doesn't exist yet:** read `references/new_props.md` for an unmigrated area; the `last-haul-props` skill for a migrated one (and always run `python tools/assets/find_asset.py <words>` first).
- **Migrating an area to the new look, or changing a migrated one:** read `references/realism_areas.md`.
- **Any change to a map:** follow the workflow below and finish with the QA loop.

"Outbreak style" means the look of this game's Outbreak Perimeter map, as set out here.

## Workflow

1. **Pick a reference.** Name the existing building, room or district closest to what you're making, and read its `.tscn`.
2. **Before editing, save a baseline:** run QA (below) on the area, and render it, so you can tell your problems from existing ones and have something to compare against.
3. **State the story** in one or two sentences: what this place was for, what happened, what the player should notice. Every prop, stain and light should follow from it.
4. **Build** with existing map nodes, props, materials and decals.
5. **Run the QA loop** until the map meets the requirement.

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
- New hard-surface props are Blender models (`references/new_props.md`); organic ones are `MeshKit` code. Both use existing material keys. Each has real-world size, a silhouette that reads in fog, simple box collision, and wear that fits its history.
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

**New zone:** follow `references/new_map.md`.

## QA loop

A map is finished when it **meets the requirement**, not when it has been built. From the repo root. `<godot>` is the Godot 4.7.2 **console** executable; ask the user if you can't find it. `<qa>` is `res://.claude/skills/last-haul-maps/scripts/map_qa.tscn`. Put all output outside the repo.

### The requirement

1. The raid launches with no new script errors.
2. QA reports no new errors in the scope.
3. Every new QA warning is fixed, or explained to the user.
4. `check_look.py` reports no new errors.
5. The `map_scene`, `layouts` and `raid` suites pass.
6. You have opened the renders and each passes the visual review.

Add any requirement the user gave for this task (room count, a landmark, a sightline, a performance limit).

### Each round

**1. Launch and check.** This builds a real raid, bakes its navmesh and checks it. It takes about a minute.

```
<godot> --headless --path . <qa> -- --out <dir> --building police_substation_9 --baseline <before>/report.json
```

Add `--zone everglades` for the second map (the default is the perimeter; the screenshot harness takes it from the `LH_ZONE` environment variable). Scope with `--building <part of scene path>` or `--area x0,z0,x1,z1`; leave both out for the whole map. `--checks` picks from `nav,approaches,geometry,repetition`. `--baseline` hides what was there before your change, so make the baseline with the same scope before editing. For a new building or zone there is no baseline and every finding is yours. Read `<dir>/report.md`, and search the log for `SCRIPT ERROR` and `Parse Error`; an exit code of 2, or no report, means the map didn't launch.

**2. Look conventions and tests.**

```
python .claude/skills/last-haul-maps/scripts/check_look.py
$env:LH_SUITES='map_scene,layouts,raid'; <godot> --headless --path . res://tests/test_runner.tscn
```

The checker covers decals, lights, materials and recipes. Pass it a folder to check scenes stored elsewhere. The tests load only what the zone scene contains, so a new building must be placed in it.

**3. Photograph.** Same command with a window and `--shots`:

```
<godot> --path . --position -4000,-4000 <qa> -- --out <dir> --building <name> --shots --max-shots 60
```

It takes places that failed a check first, then each room type in a building with and without the flashlight, then each building from four sides. Add positions with `--view x,y,z,yaw,pitch` (world metres, y is floor + 0.2, yaw 0 north, -90 east; repeatable). Positions inside a building scene are local, so add the building's transform. Room views need `--building` or `--area`. Raise `--max-shots` if the log says views were left out.

For floor plans and for views without screen effects, at dusk or in fog, use the screenshot harness:

```
<godot> --path . --position -4000,-4000 res://tests/screenshot.tscn -- plans:name:center_x:center_z:width_m:floor_y <out.png>
<godot> --path . --position -4000,-4000 res://tests/screenshot.tscn -- raid:x,y,z,yaw,pitch,FX <out.png>
```

`plans` writes `<out>_name.png`, one per floor given (separate entries with `;`). `raid` flags: `F` freeze (always), `f` flashlight, `D` dusk, `O` fog, `X` screen treatment off, `N` navmesh overlay. The whole area needs a view with `X` (it must read without post effects) and, outdoors, `D` and `O`.

**4. Review every image and plan.** A passing check says nothing about how it looks. Beside the reference render:

- Interior layout: does each room have a plausible job, a sensible way in, a clear walking line and furniture facing the way it would be used? Is anything stranded in the middle, blocking a window, or facing a wall?
- Plan: does the building read as designed for a use, or as rows of equal boxes? Are there main spaces, service spaces and more than one loop?
- Combat spaces: are the approaches from different directions, with cover, or two doors side by side?
- Is saturation and brightness in the reference's family? Does anything pop that isn't a functional signal?
- Do silhouettes and doorways read in fog and in the dark? Does every light have a visible source?
- Is there a visible story, or scattered objects? Any flat, clean or visibly tiled surface?
- Floating, clipping, flickering surfaces, decals across openings?

**5. Fix and repeat.** Fix causes, in this order: launch errors, routes and navmesh, approaches, geometry, layout, look. Moving walls or doors invalidates later work. After geometry changes bump `Zone.GEOMETRY_VERSION`. Rerun the whole round, since a fix can break something that passed. Keep a short note per round: what failed, what you changed, what remains.

**Stop** when the requirement is met. Stop and ask the user if the same finding survives two rounds of different fixes, after five rounds, or if meeting the requirement needs a change to shared systems or to the design. Don't reach a pass by narrowing the scope, baselining your own findings, editing the checker or a test to hide a real problem, or deleting the content that fails. If the checker itself is wrong, show the user the evidence.

### What the findings mean

| Check | Finds | Usual fix |
|---|---|---|
| `nav` | Spawns, patrol points, rooms or loot off the navmesh or cut off; insertions with no route to an extract | A doorway too narrow once the 0.3 m agent radius is taken off each side, furniture pinching a route, a missing `NavigationLink3D` on stairs |
| `approaches` | A room, or open ground, with an infected spawn and fewer than two ways in | Add a second door, breach or route; or move the spawn if the room should be quiet |
| `floating` | A floor prop with nothing under it | Set it on the surface |
| `clipping` | Solid props cutting into walls (error) or each other (warning) | Move or rotate. Deliberate stacking and tucking can be waived |
| `layout` | Furniture in a doorway's swing space. Room contents are checked by the `layouts` suite | Clear the doorway |
| `z-fighting` | Duplicate props, and coplanar faces of two materials in baked meshes | Delete the duplicate; for meshes run `tools/maps/repair_meshes.gd` (report first, `--write` with the map closed in the editor, and only after telling the user) |
| `repetition` | Buildings whose rooms are mostly one size, identically dressed rooms, twin buildings close together | Check the floor plan. Vary room sizes by use, then dressing and damage. Apartments, wards and cell blocks may repeat for a reason |

An intentional exception goes in a waivers file passed with `--waivers`: `{"<key from report.md>": "why this is intentional"}`. Waive only what you can defend from the render, and list every waiver in your report.

### Existing findings

The Outbreak Perimeter does not pass this QA clean, so always baseline before editing it. A whole-map run when the tool was written found several hundred errors, mostly rooms cut off from the navmesh (many in the City Block apartments and Northgate offices, confirmed on a navmesh plot of one City Block A floor, although the test suites pass), plus furniture cutting into walls and combat rooms with one way in. The clipping and one-way-in results were not each checked by eye. Don't fix these unasked; mention the ones in your scope.

### What QA can't tell you

- Paths are checked on the navmesh. No infected walks them, and the mesh assumes a 0.3 m radius, so check by eye that large infected fit where they spawn.
- The QA tool searches whole paths. `scripts/ai/infected.gd` calls `map_get_path`, which stops after a few thousand polygons, so very long pursuits can behave differently.
- Approaches are counted from walkable openings around a room, or around a 12 m ring outdoors. Two openings can still lead to the same corridor.
- Clipping uses collision boxes, so props with no collision and overlaps between visual meshes only show in renders. Floating covers hand-placed props, not scatter, trees given as a family name, loose items or `MapCatalogContainer`.
- Baked-mesh z-fighting covers axis-aligned boxes in `Audit.DIR`. Decals and angled faces only show in renders.
- Atmosphere, fun and pacing need the user to play it.

## Report back

Say which reference you matched and what you changed, how many rounds you ran, and where each requirement stands. Give the QA, checker and test results, show or link the renders, and list waivers, new props, materials, recipes and moods, stand-ins, and any rule you departed from, with the reason. Mention problems QA found outside your scope without fixing them. Say what still needs a playtest.

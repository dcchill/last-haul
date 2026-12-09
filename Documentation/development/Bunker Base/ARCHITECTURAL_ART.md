# Bunker architectural art, materials and lighting

2026-12-07. Permanent architecture pass on the approved 32 × 44 m, two-floor bunker.
Launch `res://scenes/tools/bunker_walkthrough.tscn` for interactive review.

## Direction and scope

The two `bunker_base*.jpg` photographs establish the reference: aged brown/red
brick, concrete structure, dark steel walkways, exposed services and warm practical
light. This is an occupied military facility converted into a refuge and market.
Maintenance patches and local seepage show its age; open circulation and working
lights show continued use. There are no combat or cover requirements.

The existing Arch shell, dimensions, columns, returning staircase, atrium, balcony,
shop openings and construction footprints are retained. No expedition map, shared
lighting setting, player controller, profile schema, trading or construction system
is changed. The scene remains an isolated development entry point.

`tools/bunker/greybox.gd` still defines the approved architecture. The existing
build command now applies `tools/bunker/art.gd` before saving the ordinary editable
Godot nodes to `scenes/maps/bunker/bunker_greybox.tscn`. Despite the historical
filename, this is now the finished architecture scene. Regeneration overwrites
scene edits: retain changes in these two source files.

## Materials

| Surface | Shared family / treatment |
|---|---|
| Main masonry | `pbr_brick_red@aged` |
| Reserved frontage | `pbr_brick_dark@aged` |
| Residential partitions | `pbr_brick_painted@aged`, with existing red perimeter brick |
| Infilled utility penetrations | `pbr_brick_repair@aged`, placed on solid wall runs |
| Additional reusable brick options | `pbr_brick_damp`; existing dirty, damaged and weathered variants supply dampness, mortar wear and paint deterioration |
| Floors, slabs, columns, military access | `pbr_concrete_grey@aged` |
| Beams, stairs, balcony rails/decks | `pbr_metal_painted_black@aged` |
| Ducts, fittings, door hardware | Galvanised steel / aged painted metal from the existing kit |
| Door seal | `pbr_rubber_black` |
| Mattress | `pbr_fabric_tan@aged` |

Brick uses an additive family in `data/pbr_materials.json`, served by the existing
PbrLib shader and material cache. No existing family or shader behavior is changed.
The original source is [ambientCG Bricks071](https://ambientcg.com/view?id=Bricks071),
already recorded as ACG-005 in the acquisition catalog. Its full 1K PBR set adds an
OpenGL normal map and packed occlusion/roughness/metallic, with normal depth 0.4,
metallic 0 and muted albedo detail. World projection at 0.69 repeats/metre preserves
the source's approximately 1.45 m tile scale on both wall orientations without UV
stretching. Other architecture uses the existing metric world projection.

Colours and wear are parameters over shared maps. External `.tres` resources in
`assets/materials/bunker/` make the baked materials reusable and keep material
overrides out of the scene. `floor_y` is set for the upper storey. Four restrained
wall drip decals sit below utility runs, clear of openings; repairs sit on full
wall sections. No blood, damage debris or loose clutter is added.

## Architecture and identities

Existing industrial kit modules provide ducts, grilles, paired utility mains,
valves, battens and caged lamps. Hall ducts run between end walls, on ceiling rods
and saddles, with branches into upper service grilles. Smaller mains and cable
trays follow the storefront and residential frontages, above door heads. Services
are batched by storey to reduce draw calls. They are visual infrastructure above
player clearance and add no traversal collision.

Shop jambs, lintels and permanent signboards keep the existing apertures. Arms and
gunsmith have shutter housings and security detailing, with olive and blue trim.
Medical has white trim and a green cross; food bays have shallow painted canopies.
Apparel has a wider metal header, materials a utilitarian grey frontage, and random
goods a repaired timber/painted frame. Original shop planning boxes and their
collision are removed. Staff and interaction markers remain available for future
work; interiors stay empty.

Upper reserved doors retain collision and receive frames, handles and number
plates. The maintenance room has a sealed door and crossed warning bars. Surface
access has reinforced jambs, stiffened blast doors, a rubber seal, an existing
electrical-panel asset, and edge safety strips. The quarters keep usable walls and
floor space and the original mattress.

The brief requires expansion rooms to be inaccessible. Removable static leaves
seal the three **existing internal apertures**, preserving their dimensions for
later unlocking. Their markers now report `accessible=false`; the real-controller
route visits the starting room and verifies the expansion seals through collision
tests. No unlock behavior is implemented.

## Lighting

| Area | Implementation |
|---|---|
| Trading hall | Five suspended warm 3.5-energy spots (two cast shadows), each with a low uplight into the vault |
| Hall piers | Eight caged lamps under the balconies |
| Storefronts | Warm caged threshold lamp beside each door plus a ceiling batten in each shop |
| Medical | More neutral-white lights, with a second one at the north end |
| Balcony | Warm wall lamps, plus four on the piers beside the stairwell and facing gap; grey decks |
| Quarters | Warm functional batten; reduced lighting behind expansion seals |
| Stairs | Two caged lamps illuminate both flights and return landing |
| Surface access | Two warm-neutral utility battens with short ranges |

Every light has an existing visible fixture and distance fade (35 m + 10 m).
Two shadowed **spots**, rather than shadowed omnis, shape the hall; service batches
do not cast additional shadows. Two interior, box-projected reflection probes
update once. AgX, warm ambient at 0.45 and moderate SSAO provide grounding.
No sky, sun, fog, SDFGI or lightmap bake is required. Keeping illumination dynamic
allows future player furniture and lighting without baking movable content.

This scene owns its existing local WorldEnvironment because it is outside the
raid/ZoneGrade assembly. It does not change other maps. The general map checker
expects raid map pieces, so this is an intentional exception to its zone-owned
environment rule. A geometry-cache version bump is unnecessary: the standalone
bunker has no raid navigation cache or NPC navigation mesh.

## Dressing (2026-12-08)

`tools/bunker/dressing.gd` runs after the art pass and adds the props and clutter:
army stores, stalls, pipework, notices, shop stock and the furnished starting
quarters. It supersedes the "mattress only" and "following phase" notes in this
file. Edit it, not the scene.

- Walking lines come from `walk_route.gd`; `test_bunker.gd` walks them.
- The quarters follow `player_room.png` at its full-build tier and live in one node,
  `PlayerRoomDressing`, so a construction system can replace them.
- Do not use the flat `paper` material for sheets with print on them: its shader
  draws over anything just in front.
- `review.tscn -- <out> --at name,x,y,z,tx,ty,tz;...` renders any view.

## Arches and wall detail (2026-12-08)

`tools/bunker/masonry.gd` runs after the dressing pass: pier arcades on both
storeys, barrel vaults and ribs over the hall, shops, corridor and quarters,
arched openings, blind arches, pilasters, wall fittings and seep stains. It adds
no collision. It replaces the shopfront jambs and lintels described above.

- Each shop's lower walls are painted its own colour (`SHOP_PAINT`; colours are in
  the brick family of `data/pbr_materials.json`).
- The opening lists in it must follow the walls; a pilaster placed over an
  opening floats.
- A custom `SurfaceTool` mesh needs `index()` before it is merged with box
  meshes, or the merge silently drops it.

## Reproduction

Use the project's Godot 4.7.2 console executable as `godot`, from the repository root.

```powershell
godot --headless --path . --script res://tools/bunker/build.gd
godot --path . res://scenes/tools/bunker_walkthrough.tscn

# Rebuild the original greybox, or the small northern materials benchmark.
# Both overwrite the same scene: rebuild normally afterwards.
godot --headless --path . --script res://tools/bunker/build.gd -- --greybox
godot --headless --path . --script res://tools/bunker/build.gd -- --benchmark

# Recreate only the brick PBR maps; downloaded sources stay outside the repo.
python -I tools/textures/fetch_ambientcg.py <outside-repo-source-folder> Bricks071
godot --headless --path . --script res://tools/textures/prep_textures.gd -- <outside-repo-source-folder> --pbr --only brick
godot --headless --path . --import

godot --headless --path . --script res://tests/check_compile.gd
$env:LH_SUITES='bunker,arch,arch_pro,kit,map_availability'
godot --headless --path . --fixed-fps 60 res://tests/test_runner.tscn

# Continuous actual-controller route; no checkpoint teleporting.
godot --path . --position -4000,-4000 --fixed-fps 60 res://tools/bunker/review.tscn -- <outside-repo-output>

# Five matching stationary views with measured frame times, plus floor cutaways.
# Run separately from other test/render processes and without --fixed-fps.
godot --path . --position -4000,-4000 res://tools/bunker/review.tscn -- <outside-repo-output> --views
godot --path . --position -4000,-4000 res://tools/bunker/review.tscn -- <outside-repo-output> --views --no-fx
godot --path . --position -4000,-4000 res://tools/bunker/review.tscn -- <outside-repo-output> --fronts
```

`--scene <path>` selects a saved baseline for the same stationary comparison.
The `--no-fx` flag changes only this harness's in-memory settings. Stationary
views reposition the camera/player and are **not** traversal evidence. The full
route's checkpoint list and positions are the traversal evidence.

## Following phase

Place shop counters, fixtures and merchandise inside the retained footprints,
checking staff access and the main circulation after each shop. Introduce
shopkeepers and trading separately. Reserve the player room for its future
construction system. Add a few maintenance records and evidence of occupation
only where they reinforce a shop or service's function; keep the hall and balcony
clear. Do not introduce combat cover into this refuge.

See [screenshots and comparisons](ART_SCREENSHOTS.md) and
[validation/performance](ART_VALIDATION.md) for results and remaining limits.

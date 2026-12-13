---
name: last-haul-buildings
description: Generates Last Haul buildings with the Building Studio (tools/building_studio) - turns a described building into rooms, doors, windows, storeys, stairs, roofs, porches and basements, exports a native Godot scene, checks in the real game that every room is reachable, and renders it for review. Use whenever the user wants a building, house, shack, cabin, shop, office, warehouse, garage, clinic or other enterable structure made, generated, drafted or revised, mentions Building Studio or a blueprint or floor plan to turn into 3D, or asks to change a building generated this way - even if they never name the Studio. Not for placing buildings in a map or editing existing map geometry (last-haul-maps).
---

**Visual standard** · Follow [the Last Haul art bible](../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and [approved Woodlands captures](../../../Documentation/Woodlands/README.md) for every new or revised implementation. For built assets and props, match the construction, material response and signs of use in the revised [Station 07 views](../../../Documentation/Woodlands/station07/README.md). Verify grounded survival realism at gameplay distance with the [quality checklist](../../../Documentation/AssetProduction/QUALITY_CHECKLIST.md).

# Last Haul buildings

You write a short **spec** (JSON); `scripts/build.py` turns it into a building:

1. **author** - the Studio's own editor core builds the blueprint (shared walls, junctions, floors, ceilings, roof, foundation) and rejects stairs that run into walls.
2. **export** - the Studio's exporter writes `building.tscn` with game materials, collision and working doors.
3. **check** - the real game bakes its navmesh and requires a route from outside to every playable room. The real player controller tests doors, stairs and ladders in both directions. A room reached through a ladder still needs a navmesh path from the landing.

```powershell
python .claude/skills/last-haul-buildings/scripts/build.py tools/building_studio/library/specs/<id>.json
```

Add `--no-renders` for quick headless iterations on layout. Use `--output ranger_house_review` to select a new package name under `tools/building_studio/builds/`. The CLI returns nonzero on failure and emits a final `BUILDING_RESULT` JSON line. Existing packages are refused. Failed export and check artifacts stay in `builds/.staging/`. When the gameplay check completes, `validation.json` records its result, room routes and package-relative render paths. Passing packages await developer review. Godot is `$env:GODOT`, else the console executable in the repo root. A run takes one to three minutes.

`metadata.json` includes placement data for the package. The [Building Studio site survey](../../../tools/building_studio/README.md#site-survey) checks a proposed transform against authored terrain and building footprints without editing the map.

For a specific Everglades trial, add `--site=12,0.08,112,90 --connect door_4` for the bait shop or `--site=32,0.08,104,180 --connect door_1` for the ranger house. This runs the survey and checks the building with vegetation clearance and foundation cuts in a disposable zone before publication. The optional `--connect` extends one approach to a facing trail. Review `site_survey` and `site_trial` in the package validation report and the two `site/` views. Production placement remains separate.

## Workflow

1. **Understand the building.** What it is, rough size, storeys, what the player does inside. Fill gaps with sensible choices and say which you made; ask only if the answer would change the whole plan.
2. **Plan the rooms on a grid** before writing JSON: x east, -z north, metres, ground at y = 0. Give each room a purpose, put doors so every room is reached from an outside door, and keep at least two ways in unless the user wants a dead end (it makes a poor fight).
3. **Write the spec** to `tools/building_studio/library/specs/<id>.json`. This file is the source of the building and is kept; `tools/building_studio/builds/` is git-ignored output.
4. **Build.** Errors name the element and what to change. Fix the spec, never the generated files.
5. **Look at the renders** in `<package>/renders/` with Read: both exteriors, each `plan_level_N.png` (black = wall, blue = window, gap = door, pale grey = stair or ladder) and the `room_*.png` views. A passing check says nothing about whether it looks like the building asked for, so compare them with the request and iterate.
6. **Report**: the package path, the spec path, the renders worth opening, anything you simplified, and that it is `pending_developer_review`. Never call it approved.

## Spec

`library/specs/bait_shop.json` (one storey, porch, gable) and `ranger_house.json` (two storeys, U-stair, cellar ladder, hip and shed roofs) are working examples - copy the nearest one.

```json
{
  "id": "bait_shop", "name": "Roadside bait shop",
  "materials": {"exterior": "pbr_planks_blue", "interior": "pbr_planks_bare", "floor": "pbr_planks_grey"},
  "levels": [
    {"name": "Ground", "elevation": 0, "height": 3.0,
     "rooms": [{"purpose": "shop", "rect": [0, 0, 7, 6]}],
     "doors": [{"at": [3.5, 6]}],
     "windows": [{"at": [0, 3]}]}
  ],
  "circulation": [], "roofs": [{"kind": "gable"}], "foundations": [{}], "structures": []
}
```

- **id**: lowercase letters, digits, `_ . -`.
- **levels**: list order gives the index used by `from`, `to` and `level`. `height` default 3.0. The next storey's `elevation` must be at least previous elevation + height + 0.25 (ceiling and floor thickness); omit it to get exactly that. A basement is a later entry with a negative elevation. `wall_thickness` default 0.3.
- **rooms**: `rect` [x0, z0, x1, z1] or `polygon` [[x, z], ...] along wall centrelines. Neighbours share walls automatically. Optional `floor: false`, `ceiling: false`, `floor_material`, `ceiling_material`. Rooms on one level must not overlap.
- **partitions**: free walls, `[[[x0, z0], [x1, z1]], ...]`.
- **doors / windows / gaps** (per level): `at` is the **centre** of the opening on a wall line. Defaults: door 1.4 x 2.04; window 1.5 x 1.2, sill 0.95; gap (open archway, no door) 1.4 x 2.04. Override `width`, `height`, `sill`. An opening cannot cross a junction.
- **circulation**: `{"kind": "u_stair" | "l_stair" | "straight_stair" | "ladder" | "elevator_shaft", "from": 0, "to": 1, "at": [x, z], "yaw": 0, "width": 1.4}`. `from` is the lower level. `yaw` is the direction of the first flight: 0 east, 90 north, 180 west, 270 south.
- **roofs**: `kind` gable, hip, flat, shed, gambrel or butterfly; `pitch` 18, `overhang` 0.35; `level` default the top one. Automatic fit needs a rectangular top storey; otherwise list several roofs, each with a `rect`.
- **foundations**: `[{}]` (the default) is a slab under the lowest level. `kind` slab, raised_slab, pier, stilt, basement; `depth`, `support_height`, `spacing`; `level`, `rect`. A non-ground level defaults to basement.
- **structures**: `{"kind": ..., "level": 0, "at": [x, z], "y": 0, "yaw": 0, "length": 3, "width": 0.3, "height": 2.8}`. Kinds: column, beam, truss, deck, porch, balcony, awning, landing, railing, parapet, trim, baseboard, sill, fascia, soffit, gutter, downspout, vent, pipe, conduit. Long members start at `at` and run `length` along the yaw direction, centred across `width`; columns are centred on `at`. Decks and porches hang **below** `y`, so give a ground porch `"y": 0.08` or it flickers against the ground.
- **materials**: roles `exterior`, `interior`, `edge`, `trim`, `floor`, `ceiling`, `roof`, `structure`. Keys are `pbr_<family>_<colour>` from `data/pbr_materials.json`.

## Fitting stairs and passages

Anything people walk through needs about 1.25 m after the navmesh erodes it, which is why doors, stairs and ladders default to 1.4 m.

For a 3.25 m rise (3.0 m storey), measured from `at` with yaw 0; rotate for other yaws:

| Kind | Runs (x) | Spreads (z) | Arrives |
|---|---|---|---|
| u_stair | -1.7 to +4.1 | -0.7 to +2.1 | heading back west |
| l_stair | 0 to +4.1 | -0.7 to +5.1 | heading south |
| straight_stair | 0 to +7.1 | -0.7 to +0.7 | heading east |

- Keep the footprint 0.15 m inside every wall, leave 0.5 m before the first step, and leave **at least 1.25 m of floor upstairs** from the stair top to the rest of the storey. A stairwell that fills the room's width strands the upper floor; the check reports it as unreachable.
- A ladder cuts a `width` x 2.4 m hole centred on `at` and sets the climber down at local z = -1.8 m (yaw 0). Keep the upper approach clear on that side and leave a walkable route beside the opening. Infected cannot climb ladders. The report marks rooms that only the player can reach.
- For basements, keep ground foundations clear of stairs and ladders. The ranger house uses a ground foundation under its hall and a separate footing below the cellar.
- Stairwells get no guard rail by itself. Add `railing` structures where a fall would look wrong, without closing the way off the stair.

## Automatic furnishing

Game export uses the room purpose and building seed to fit catalog props. Use shop, storeroom, office, hall, landing, kitchen, living room, bedroom, bathroom, cellar, clinic or workshop. Use `unassigned` for an empty room. The standalone preview shows architectural trim only. Review the exported plan, room views and `metadata.json` furnishings list. Tight rooms can omit items to preserve access.

## What the Studio cannot do yet

Say so plainly instead of faking it:

- No manual furniture editing, loot, working lights, damage or weathering. Ceiling fixtures are unpowered.
- Ladder metal and window glazing use fixed materials. Door leaves use the game's native building door finish.
- No curved or sloped walls, no AI ladder use, no working elevator.
- The ground check is flat at y = 0, so a house raised on stilts needs exterior access the check cannot verify.
- The check covers navmesh reachability, local controller traversal and renders. The developer walkthrough still needs to assess how the building plays in context.

The exported scene is a prototype under `builds/`. Placing it in a map is a separate step that needs the owner's authorisation (Everglades is the only active map): do not copy it into `scenes/maps/` on your own. To try it on foot:

```powershell
godot --path . res://scenes/tools/building_studio_review.tscn -- --package=<absolute package path>
```

That scene was written for the Studio's first bungalow: it spawns the player at (3, -2) facing south, and its test ground surrounds a 10 x 7 m footprint at the origin. Larger or differently placed buildings will overlap the ground or leave gaps in it.

## If something fails

- `author failed` / `export failed`: the message names the element id (`door_2`, `u_stair_1`, `room_3`).
- `Unreachable on the game navmesh`: look at that level's plan render for a narrow gap, a stairwell filling the room, or a missing door.
- A Godot script error prints the log tail; the fault is in the scripts or the Studio core, not the spec. `scripts/author.gd` runs inside the Studio project, `scripts/check.gd` inside the game.

Run `python .claude/skills/last-haul-buildings/scripts/test_build.py` to check CLI validation and package handling without launching Godot.

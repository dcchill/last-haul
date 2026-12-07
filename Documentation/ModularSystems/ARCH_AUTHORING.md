# Authoring architectural components

New components need no engine change. There are three routes, cheapest first.

## 1. A data-only component (JSON, no code)

1. Copy `data/arch/templates/component_boxes.json` to `data/arch/authored/<name>.json`.
2. Change `id` (unique, snake_case), `name`, `description`, `kits`, `group` and `category` (lists in `ArchCatalog.GROUPS` and
   `ArchCatalog.CATEGORIES`), `source`.
3. Edit `params`: the numeric parameters you want resizable, `boxes` (the primitives) and `sockets`. Any number may be
   an expression over the numeric parameters (`"size*0.5"`).
4. List the ranges that are valid in `ranges`. They must hold at both ends.
5. Check it: `godot --headless --path . res://tools/arch/validate_authored.tscn -- <id>`.
6. It appears in the editor, in `ArchCatalog` and in assemblies immediately. `data/arch/authored/example_slim_pier.json`
   is a worked example.

`boxes` primitives: `{slot, c, s, yaw, bottom, solid, repeat: {axis, count, step}}` or
`{slot, shape: "cyl", c, r, h, sides, solid}`. A `slot` names a material: `surface`, `trim`, `glass`, `detail`, `accent`, `leaf`;
`detail` and `overlay_*` slots are drawn in the detail group with a visibility range. `solid: true` adds collision.

A drop-in file may also add `assemblies` (prefabs: `data/arch/templates/prefab.json`), `socket_kinds` and `finishes`
(`data/arch/templates/socket_kind_and_finish.json`).

## 2. A generator (one script)

For geometry that is not boxes (a wall profile, a stair, a truss), write a script with two static functions:

```gdscript
static func resolve(part: ArchPart) -> void      # size, sockets, collision prisms, errors via part.fail()
static func build_mesh(part: ArchPart, buf: ArchMeshBuf) -> void
```

and name it in a drop-in file: `"generators": {"my_gen": "res://scripts/arch/gen/my_gen.gd"}`, then give the component
`"generator": "my_gen"`. `scripts/arch/gen/` has six examples (column, tee, boxes, extrude, stair, railing).

## 3. A family in the generated catalog

For components that ship with the game, add them to `tools/arch/fam_<family>.py` with `add(id=..., ...)`, run
`python tools/arch/build_catalog.py`, then `godot --headless --path . res://tools/arch/export_resources.tscn`. Tests fail
when the JSON, the `.tres` files and the engine drift.

## Rules a component must meet

* Geometry never depends on a finish; material, colour and variant are separate from parameters.
* Sockets use a kind from `socket_kinds`; a wall-like piece uses `wall_end`, `wall_base` and `wall_top` where it meets a wall.
* The component builds at the default and at both ends of every range (`validate_authored.tscn`).
* Two faces in different materials do not share a plane (keep at least 2 mm apart).
* Coordinates: x east, y up, -z north, metres; a wall runs along local +x with its centreline on z = 0 and stands on y = 0.

## The editor

`godot --path . res://tools/arch/editor.tscn`. Pick a kit and search in the list, click an entry, click in the view to place
(snaps to the grid and, near a free socket, to it); `R` rotates, `Delete` removes, `Ctrl+Z` and `Ctrl+Y` undo and redo; the
side panel shows the selected part's ranged parameters as resize fields. Buttons replace the selected component, validate,
and save or load `data/arch/buildings/building.json`. All of it is `ArchEditorModel`, which is testable headless.

A saved building goes into a scene as an `ArchBuilding` node (set `file`); it rebuilds in the editor when the file changes.

## Asset licensing

* The system generates its own geometry; no external mesh or texture is added by the production pass.
* Handcrafted components (16 of them) instance GLBs from `data/kit.json`, built by `tools/kit` from Blender sources written
  for this project, or adapted from Poly Haven (CC0) through `tools/kit/fetch_polyhaven.py` and `adapt.py`, which write
  the licence and credit files. Credits are in the matching `CREDITS.md`.
* PBR material families come from `data/pbr_materials.json`; their sources are recorded there and in `CREDITS.md`.
* A component that takes its form from an outside design or asset records it in its `source` field, and the asset goes
  through `Documentation/AssetProduction/ASSET_PIPELINE.md` and `python tools/assets/check_catalog.py`.
* Search the existing kit (`data/kit.json`) and the catalog before modelling anything new.

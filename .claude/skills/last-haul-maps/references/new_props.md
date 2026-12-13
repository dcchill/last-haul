# Making new props

Hard-surface props are modelled in Blender by `tools/props/blender`. The remodel of the original props runs in waves, so check `waves.py` and `data/prop_models.json` for what is already built. A new map prop uses the same pipeline, so it matches the rest. Organic things (bushes, rocks, trees, the `ORGANIC` list in `waves.py`) stay as `MeshKit` or tree-model code; see `docs/props.md`.

For new props follow [the current art bible](../../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and the `last-haul-props` workflow. This guide covers the older Mats registry. Its exporter checks and material keys are specific to that path.

## The look

Read two or three builders close to the new prop in `kinds_*.py`, and open their sheets in `renders/`, before writing one.

- Real-world dimensions. The silhouette must identify the object in fog.
- Chamfer the edges that catch light (`ch`, about 0.006-0.018 on furniture). The chamfers carry the painted edge wear.
- Build the structure the real object has: frame, panels, legs, rim, a cavity where something opens (`shell`). Small detail such as slats, handles and hinges is shallow geometry. Don't spend triangles on what a texture shows.
- Doors, lids and drawers are separate parts with `swing` or `slide`, so searching opens them.
- Every piece touches another, and the lowest touches the floor.
- Wear is painted into vertex colours automatically. Don't model grime.
- Use as few materials as possible. Each is another draw call.
- Saturated materials only where the colour has a function.

`propkit.py` is the toolbox: `box`, `shell`, `tube`, `path`, `wheel`, `extrude`, `quad`, `pane`, `at` (moved frame), `part`, `empty`. Coordinates are the game's: x right, y up, z towards the front. Reuse shared helpers such as `drawer` and `door` from the `kinds_*.py` files.

## Steps

**1. Register it.** This writes the spec the build checks against, lists the prop in wave 9, and prints a GDScript branch.

```
python .claude/skills/last-haul-maps/scripts/new_prop.py <kind> --size W H D --mats a,b --class furniture --surface wood --pen 12
```

Add `--wall` for wall-mounted props, `--box cx cy cz sx sy sz` (repeatable) for collision that follows the shape, or `--no-collision` for things players walk through. Classes and triangle ranges are `BUDGETS` in `waves.py`.

`dump_baseline.gd` is not part of this: it records the old models and refuses to run.

**2. Paste the printed branch** into `Props._draw` in `scripts/art/props.gd`, above `_:`. Without it the game reports an unknown prop even though the model exists, because collision and impact surface still come from GDScript.

**3. Write the builder** as `def <kind>(m):` in a `kinds_*.py` file (for a set of map props, one new `kinds_<map>.py`) and add it to that file's `KINDS` dictionary. Write large files with the Write tool.

**4. Build.** The review sheets `renders/_sheet*.png` are tracked in git and every run overwrites them, so copy them to the scratchpad first and copy them back afterwards. Don't restore with `git checkout`: other sessions may be editing this tree.

```
<blender> -b --factory-startup -P tools/props/blender/build_props.py -- --only <kind>[,<kind>]
```

Blender 4.5 is required; ask the user for its path if you can't find it. A model that misses its size (about 3 cm tolerance) or triangle range, floats, or uses too many materials is not exported. Fix the model. Change the registered size or class only if the spec was wrong.

**5. Look at `renders/<kind>.png`:** side view beside a 1.8 m figure, front, top, three-quarter, and opened. Check scale, silhouette, that nothing looks like a stack of plain boxes, and that opened parts reveal an interior. Revise until it sits naturally beside an existing prop of the same class.

**6. Import and test.**

```
<godot> --headless --path . --import
$env:LH_SUITES='props'; <godot> --headless --path . res://tests/test_runner.tscn
<godot> --path . --position -4000,-4000 res://tests/screenshot.tscn -- propline:<kind>,<existing_kind> <out.png>
```

`propline` shows true scale in the game's own materials, which the Blender sheet does not.

## Searchable and catalog props

A kind name is enough for `MapFurniture`, `MapProp` and `MapContainer` (set `label` and `table`). A prop with moving parts opens when searched through `MapContainer`. Add a row to the 200-prop catalog only if it must be spawnable through `PropRegistry`; that loader and `test_props.gd` expect exactly ids 1-200, so ask the user before extending it.

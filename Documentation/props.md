# Prop library

> Use Woodlands quality for new assets. The registry and generator constraints below describe their respective integration paths. See the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md).

The environment registry provides 200 base props with 656 variant entries. Spawn them by ID or key. The renderer uses authored Blender models, UV-textured imports and procedural `MeshKit` geometry. See the [world prop review](Props/README.md) and [searchable Godot captures](Props/index.html).

Furniture, enclosures, wall fixtures, containment equipment, screens, grounds pieces and machines assembled from shared parts are a separate set: [modular_props.md](modular_props.md).

## Using a prop

```gdscript
# Inside a Zone. Searchable props join the zone's containers automatically.
catalog_prop(parent, "hatchback", Vector3(4, 0, 2), 90.0)     # variant chosen from position
catalog_prop(parent, 157, Vector3(9, 0, 2), 0.0, 2)           # id 157, third variant

# Anywhere else.
PropRegistry.spawn(parent, "wall_safe", pos, rot, 0, rng, out_containers)
```

Leaving the variant at -1 picks one from the position, so a map rebuilds identically.

## Where things live

| Path | Purpose |
| --- | --- |
| `tools/props/catalog.py` | The 200 rows: id, key, name, variants, target height, description |
| `tools/props/build_registry.py` | Rules for gameplay class, placement, loot and variant operations |
| `data/props.json` | Generated registry read at runtime. Do not edit by hand |
| `scripts/art/props_catalog*.gd` | Hand-written models |
| `scripts/art/prop_variants.gd` | Geometry operations behind the variants |
| `scripts/art/prop_registry.gd` | Lookup, spawning and validation |
| `data/loot_tables.json` | Loot pools, which use existing item ids only |
| `tests/test_props.gd` | Automated validation |
| `scenes/tools/` | Prop browser and example interior and exterior |

## Adding a prop

1. Add a row to `ROWS` in `catalog.py`. Use a new id and list 1 to 4 variants, with the base first. The loader currently expects ids 1 to 200, so raise that range and `CATEGORIES` if you go past 200.
2. Draw it in the matching `props_catalog*.gd` file and add its key to that file's `draw` dispatch.
   - Origin on the floor, front facing +Z. Vehicles run along X with the nose at +X. Wall-mounted props have their back at z = 0.
   - Build the silhouette first. Use real-world dimensions and existing `Mats` keys.
   - Add simple box collision to `cols`, and set `info.surface` and `info.pen`.
3. In `build_registry.py`, add any class, surface, faction, cluster or loot override it needs.
4. Run `python tools/props/build_registry.py`.
5. Run the tests, then inspect it in the browser:

```
godot --headless --path . res://tests/test_runner.tscn
godot --path . res://scenes/tools/prop_browser.tscn
```

## Variants

A variant kind is written `base#op,op`, for example `hatchback#break,dent,rust`. Props builds and caches each one once, so instances share a mesh.

| Operation | Effect |
| --- | --- |
| `break` | Cuts the prop along a jagged line, with a dark inner shell and trimmed collision |
| `open` | Cuts away the top to expose the inside. Also used as the looted look |
| `dent`, `bend`, `tilt`, `crush`, `topple` | Deform or reposition the mesh and its collision |
| `strip`, `shatter` | Remove loose parts or glass |
| `rust`, `burn`, `blood`, `grow` | Add weathering, char, stains or plant growth |
| `stack`, `load` | Add a second copy or cargo on top |
| `small`, `large`, `alt` | Change proportions; `alt` also swaps materials |
| `dark` | Turns off lights and screens |
| `mat_<key>` | Replaces every material, used by the puddle overlays |

To give a variant a bespoke shape, add a branch to the prop's draw function keyed on a new operation.

## Searchable containers

Each `loot` entry sets a table, a label and these options:

- `locked`: the player forces it open, which takes longer and carries further. The game has no key items yet, so this is the only way in.
- `hidden`: no prompt appears until a crouching player is within 2.2 m.
- `compartments`: separate searches on one prop, such as the four filing cabinet drawers.

Searched containers stay searched for the raid and switch to their looted model where one exists.

## Performance

Meshes and materials are shared per kind and variant. Static props run no per-frame scripts. For dense scatter, use `PropBatch`, which draws by MultiMesh and merges collision.

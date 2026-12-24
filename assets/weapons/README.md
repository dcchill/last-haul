# Weapon models

For new or revised digital props, follow the [weapon scale reference](../../tools/weapons/scale/reference-v1.json). Keep the shared art rigid in every presentation. Run the source guard and Godot matrix before promoting an import.

> This document describes existing assets and implementation choices. For new visual work use the [current art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and the approved Woodlands reference.

The table includes current models and historical exports. The P9 uses a [supplied pistol and first-person animations](pistol/CREDITS.md) under CC BY 4.0. Rebuild it with [p9.py](../../tools/weapons/p9.py). Only a local player holding a P9 loads the separate arm rig.

Legacy `qt_` exports used cmodel (`C:\Users\daria\Desktop\cmodel`, override with `CMODEL_DIR`) and Quaternius' [Ultimate Gun Pack](https://quaternius.itch.io/50-lowpoly-guns) under CC0 1.0. The [pack on OpenGameArt](https://opengameart.org/content/low-poly-guns-pack) also includes the original models. Attachments were stripped from the source in 3D before the remake (`--accessories`). The in-game names stay fictional.

| `model` | Game weapon | Source | Export | Length | Sights |
|---|---|---|---|---|---|
| `pistol` | P9 Service Pistol | [1Matzh, Urpo and Blue Spirit, CC BY 4.0](pistol/CREDITS.md) | pistol + p9_view | 0.191 m | iron |
| `m1911` | M1911 Pistol | Pistol_1 | qt_pistol1 | 0.21 m | iron |
| `smg` | K-45 Hornet (a UMP-45) | none: original, built by script (below) | n/a | 0.69 m | iron |
| `vektor_m45` | Vektor M45 | none: original, built by script (below) | n/a | 0.69 m | iron |
| `m4` | M4A1 Carbine | AssaultRifle2_1 | qt_carbine1 | 0.84 m | iron |
| `ak47` | AK-47 | supplied FBX, see review below | n/a | 0.88 m | iron |
| `ak105` | AK-105 | [supplied FBX and texture maps](../../Documentation/AssetProduction/Equipment/Armory/README.md#ak-105) | receiver + five parts | 0.827 m | iron |
| `aks74u` | AKS-74U | [supplied FBX and texture maps](../../Documentation/AssetProduction/Equipment/Armory/README.md#aks-74u) | railed receiver + four parts | 0.858 m | iron |
| `rem700` | Model 700 Hunting Rifle | SniperRifle_1, scope stripped | qt_sniper1 | 1.10 m | iron |
| `rifle` | MR-7 Warden | SniperRifle_4, scope stripped | qt_sniper4 | 1.10 m | iron |
| `shotgun` | Mason 12 Farmhand | Shotgun_1 | qt_shotgun1 | 1.00 m | bead |
| `coachgun` | Double-Barrel Shotgun | Shotgun_SawedOff | qt_sawedoff | 0.72 m | bead |

`m1911`, `m4`, `rifle` and `coachgun` belong to retired weapons and are kept on disk unused.

Each folder has:
- `<model>.glb` with `Body`, `Mag` and `Action` objects. Action is an empty anchor when the charging handle isn't a separate piece. Guns loaded one round at a time (`round` in the JSON) get a procedural shell or cartridge for `Mag`.
- `<model>.json` with markers (Muzzle, Sight, GripR, GripL) in the side frame, the sight kind, and the source.
- Legacy palette exports have an extracted palette PNG. Its `.import` disables mipmaps and `detect_3d` compression so the 16 px swatches stay exact. After re-export, run `godot --headless --path . --import`, then `python tools/weapons/fix_palette_imports.py`, then import again.

`WeaponModels.build()` loads these and falls back to the procedural models if a file is missing.

## The AK-47

The current game uses the supplied exterior. [read_fbx.py](../../tools/weapons/ak47/read_fbx.py) reads the original in Blender and [supplied.py](../../tools/weapons/ak47/supplied.py) stages the standalone, split and two loose exports outside the project. Keep all four together with their shared textures. The older Blender study and its exporter predate this set. See the [integration review](../../Documentation/AssetProduction/Equipment/Checkpoint/README.md) for provenance and limitations.

The export keeps the animated components in separate nodes. Its JSON supplies these fields to `WeaponModels`:
- `parts`: the GLB nodes that make up `Body`, `Mag`, `Action` and `Trigger`
- `forward`: `"-z"`, because the GLB already points down -Z
- `origin`: the GLB's pivot (the pistol grip) in the side frame
- `matte`: disables the palette conversion for this textured asset

In `data/items.json`, `cycle_action` makes a gun's charging handle move with every shot.

## The UMP-45 (`smg`)

Built the same way by [tools/weapons/ump45/build_ump45.py](../../tools/weapons/ump45/build_ump45.py), with the same JSON fields:

```
blender -b --factory-startup -P tools/weapons/ump45/build_ump45.py -- --game assets/weapons/smg
```

Don't run `cmodel_weapons.py parts smg`: it overwrites this model with the old one. Its charging handle only moves on reloads, so the K-45 has no `cycle_action`.

## The Vektor M45

The [editable source](../../tools/weapons/vektor_m45/vektor_m45.blend) contains the original exterior and review studio. Rebuild the GLB and its model metadata from the repo root.

```
blender -b --factory-startup -P tools/weapons/vektor_m45/build_vektor_m45.py -- --game
```

The export has separate Body, Mag, Action and Trigger nodes and embeds 512 px albedo, normal and metallic-roughness maps. Use `-- ads` in place of `-- --game` to render the iron-sight view.

## The M4 and M16 (`ar15`)

Both items share module metadata. The M4 base and its two matching detachable items use `ar15/checkpoint.glb`, authored with [build.py](../../tools/weapons/m4/build.py) and [finish.py](../../tools/weapons/m4/finish.py). The M16 default and remaining modules use the [shared platform pipeline](../../tools/weapons/ar15/build_ar15.py):

```
blender -b --factory-startup -P tools/weapons/ar15/build_ar15.py -- --game assets/weapons/ar15
```

It checks every legal build before writing anything. `WeaponModels.build_stack()` assembles a weapon from its fitted parts, and `WeaponParts` holds the fit rules and stat effects. Each JSON has `nodes`, `markers`, `mounts` (where rail and muzzle attachments go), `hides` (nodes this part removes from others) and `companion` (a second model placed at a mount). Afterwards run `--import`, bake the icons again, and import once more.

The old `m4` folder belongs to the retired rifle. The item ids `rifle_m4`, `rifle_m16` and `ammo_556` must stay unused: old saves refund them.

## Rebuilding legacy cmodel weapons

The P9 has its own [conversion and icon steps](pistol/CREDITS.md#rebuild). The legacy pistol recipe produces the retired model.

Run from the repo root (system Python for the driver; ComfyUI starts on demand). Sources, output names and lengths are in `CC0` in `tools/weapons/cmodel_weapons.py`.

```
# 1. cmodel remake of the CC0 gun: attachments stripped in 3D, Qwen concept, TRELLIS.2, faceted
#    low-poly, game-ready pass (weapon frame + Grip / SupportHand / Muzzle sockets). ~10 min on the GPU.
python tools/weapons/cmodel_weapons.py remake <model>

# 2. cut parts, set markers, export here (+ grid previews with the sockets drawn in orange)
python tools/weapons/cmodel_weapons.py parts <model> --preview <dir>
```

The part layout for each weapon lives in `tools/weapons/parts.json`, read in metres off `<dir>/<model>_side.png`. The cmodel GLB's own frame is used, so the bore is already level and no `pitch` is needed. Each entry has:
- origin at the trigger on the bore line
- magazine and action cut boxes, or an action `anchor` when the charging handle isn't a separate piece
- marker positions, which may name a cmodel socket: `"socket:Muzzle"` or `["socket:SupportHand", dx, dz]`
- `round` (`shell` / `cartridge`) for guns loaded one round at a time

`<model>_parts.png` shows the result: the magazine dropped 6 cm, cut boxes in blue, markers in green, the origin in magenta. Run `parts` without a `parts.json` entry first to get just the preview.

The older real-firearm path (`concept` / `mesh`: a Qwen redraw of the procedural layout guide, then TRELLIS.2) is still in `cmodel_weapons.py` for guns that have no CC0 source.

## The Galil (`galil`)

The Collector's rifle, built like the AR-15 by [tools/weapons/galil/build_galil.py](../../tools/weapons/galil/build_galil.py), which reuses that builder's kit and checks. One GLB and JSON per part (`receiver`, `barrel_long`, `handguard_classic`, `handguard_modern`, `stock_folding`, `stock_modern`, `grip_vertical`, `scope_1_4x`), platform `galil`, 0.84 m long with the stock out:

```
blender -b --factory-startup -P tools/weapons/galil/build_galil.py -- --game assets/weapons/galil
```

The plain rifle has the wood handguard and folding stock. The modern handguard (it opens an under rail) and modern stock are boss drops: no loot table or vendor has them, and `rifle_galil` is `boss_only`, so no ordinary scav is handed one. See [docs/development/Collector Boss](../../Documentation/development/Collector%20Boss/COLLECTOR_BOSS.md).

## The M-77 Parallax (`parallax`)

The [Whiteout exterior](../../Documentation/Parallax/README.md) is the current model for the Overseer and `rifle_parallax`. The [Blender source](../../tools/weapons/parallax/whiteout.py) and [atlas builder](../../tools/weapons/parallax/coatings.py) use the original game pivots and marker metadata. Run Blender 5.3 with NumPy and Pillow from the project root, using an external staging folder.

```bash
blender -b --factory-startup --python-exit-code 1 -P tools/weapons/parallax/whiteout.py -- /tmp/parallax-review
```

Keep the packed Blender copy outside the project. Compare the staged assembly in Godot before copying the three GLBs, JSON files and three shared PNGs into `assets/weapons/parallax/`. Preserve their import settings. The receiver mounts the integrated thermal scope and the fixed shroud separately. The composite stock, stabilizer and enhanced sensor replace their corresponding factory pieces. See the [gameplay notes](../../Documentation/development/Overseer%20Boss/M77_PARALLAX.md).

## Attachments on single-piece guns

The AK-47, UMP-45, Model 700, shotgun and pistol are one model each, so attachments bolt on at the `mounts` in the gun's JSON (`[forward, up, right]` in metres, per slot). Which parts fit is set in `data/items.json`: the gun lists its `slots`, and the part lists the gun's `platform` (or `also`). Parts keep their own platform's model, which is also how the Galil borrows AR-15 optics and rail parts.

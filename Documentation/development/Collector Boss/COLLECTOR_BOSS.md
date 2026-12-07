# The Collector (Terminal boss): how it is built

Design: [collector_lore.txt](collector_lore.txt), the [character sheet](collector%20character%20sheet.png) and the [pack sheet](collectors%20backpack.png). The mask follows the product photos [mask (1)](mask%20%281%29.png) and [mask (2)](mask%20%282%29.png).

## What he is in the game

One `CollectorBoss` ([scripts/ai/collector_boss.gd](../../../scripts/ai/collector_boss.gd)) spawns in the Collector's Lair office on the Terminal, with squad id `terminal_collector`. It is a `Scavenger` with the tunables that class exposes turned up, so states, shooting, hit zones and corpses are the ordinary scav code.

| | Scav | Collector |
|---|---|---|
| Health | 100 | 500 |
| Hit chance (base / clamp) | 25% / 5-40% | 50% / 15-65% |
| Aim delay | 0.45 to 1.1 s | 0.2 to 0.45 s |
| Burst | 3 rounds, 0.75 to 1.35 s pause | 5 rounds, 0.3 to 0.65 s |
| Vision / field of view | 42 m / 65 deg | 60 m / 100 deg |
| Hearing | x1.0 | x1.6 |
| Perception tick | 0.2 s | 0.1 s |
| Loses a target after | 8 s | 14 s |
| Cover | when hurt or in a squad | from the first shot |
| Height | 1.75 m body | 1.95 m body (capsule, hit zones and eye scale) |
| Leash | none | 22 m around his spawn |

**Radio.** The first time he targets someone (and again after 25 s of a long fight) he shares that target with every crew squad: `terminal_collector`, `terminal_barracks`, `terminal_shop`. Each member picks it up on its next perception tick and runs to its own cover point (the existing squad rank spreads them round the target), which is the flank. A squad that is not his crew does not hear it.

**Behaviour.** His decisions come from the shared scav brain (`scripts/ai/scav_brain.gd`), keyed on the `is_boss` snapshot field: he mostly **holds** and **suppresses**, effectively never **hides**, and only **retreats** when badly hurt or out of ammunition and not far. He can **rush** a busy player (reloading, healing, looting, carrying something bulky), but shares a one-rusher limit and warning delay with every other scav engaging that target. While he holds or suppresses, his crew squads are biased toward **flanking** (`boss_directing` in the snapshot, set by `Raid.boss_directing`). He stays inside his compound: `limit_goal` clamps every movement goal (cover, flank, rush, search, retreat) to `LEASH_R` (22 m) of his spawn, which he remembers as `_anchor`. See [docs/scav-ai.md](../../scav-ai.md) for the whole system.

**Loot** (body, 6x5, 5 s to search): the Galil with its modern parts and the 1-4x scope fitted, 6 magazines of 5.56, **The Collector's Pack** always, **the armory key** always, **Collector's ID** 33%, **Encrypted Radio** 50%. The key is guaranteed because the armory cannot be opened any other way. The radio is a sellable item only; nothing in the game reads it yet.

## Items

All in [data/items.json](../../../data/items.json).

- `rifle_galil`: 5.56, 30 rounds, 650 rpm, 4 kg stock (classic wood handguard, folding stock, 460 mm barrel). `boss_only`: `Raid.spawn_scavenger` never rolls it for an ordinary scav, and it is in no loot table or vendor list (checked by `tests/test_collector.gd`).
- `part_galil_handguard_modern`, `part_galil_stock_modern`: epic, boss drop only. The modern handguard opens the under rail for `part_galil_grip_vertical`.
- `part_scope_1_4x` (the existing variable scope) fits the Galil as well as the AR-15 platform: a part can list `"also": ["galil"]`, which `WeaponParts.refusal` honours. The Galil's optic slot is on the receiver's dust cover, in front of the flip-up rear sight. The Collector's Galil wears one.
- `key_collector_armory`: valuable, tagged `key`. Opens the two doors into the Collector's armory (from the office and from outside). The stash behind it is only reachable through the armory.
- `elec_radio_encrypted`: epic electronics.
- `bag_collector`: backpack, 2x1 footprint, 4x3 (12 cell) interior, epic.
- `val_collector_id`: epic valuable.

## Models and how to rebuild them

Blender 4.5 is at `C:\Users\daria\AppData\Local\SINNON\AssetGenerator\modules\blender\blender-4.5.17-windows-x64\blender.exe`. Pass **absolute** paths to `--out` and `--preview`. After any rebuild run `godot --headless --path . --import`, then bake icons: `godot --path . --position -4000,-4000 res://tools/icons/bake_item_icons.tscn -- <ids>`.

```
# Galil: one GLB + JSON per part, checks every build (floating parts, sight line, length, tris), renders
blender -b --factory-startup -P tools/weapons/galil/build_galil.py -- --game assets/weapons/galil

# His painted textures (Pillow + numpy). Run before either model if the paint changes
python tools/scavs/collector_textures.py

# The Collector: Body / Headgear / Vest / Backpack, one rig, Head_Point and Hand_R_Point. 1.95 m, <= 19000 tris
blender -b --factory-startup -P tools/scavs/build_collector.py -- --preview <abs dir>

# The loose pack, from the same geometry as the worn one. <= 9000 tris
blender -b --factory-startup -P tools/props/blender/collectors_pack.py -- --preview <abs dir>
```

- `build_galil.py` imports the AR-15 builder's kit and checks. Modules: `receiver`, `barrel_long`, `handguard_classic`, `handguard_modern`, `stock_folding`, `stock_modern`, `grip_vertical`. The look follows the reference photos in `Galil/`.
- `build_collector.py` imports `build_scavs.py` and registers a `collector` kind. It is not in `ScavModel.KINDS`, so no ordinary scav can roll his look. His body is painted in vertex colours like the other scavs. The skull mask and the pack are in `tools/scavs/collector_gear.py` and, being unique to him, carry far more triangles than ordinary gear plus painted textures (materials named `Tex_*`: mask camouflage, metal teeth, pack canvas, webbing, and the lid with the skull logo, which the shoulder patch reuses). The paint comes from `tools/scavs/collector_textures.py` into `tools/scavs/textures_collector/`; Godot extracts copies next to each GLB. `InfectedModels._matte` leaves `Tex_*` textures unweathered. He keeps his vest and pack on the body, so `build_collector.py` clears the scav kit's `GEAR_GROUPS`.
- Review renders are in `tools/scavs/renders_collector/`, `tools/props/blender/renders/collectors_pack/` and `tools/weapons/galil/renders/`. The `game_*.png` files in the first folder are in-engine: `godot --path . --position -4000,-4000 res://tests/screenshot.tscn -- collector|collector_back|collector_gun|collector_mask|collector_pack <abs png>`.

## Locked doors

`Door` has `key_id` and `locked` (`lock_with(item_id)`). A locked door stays shut: it says "Locked" with no key, "Unlock door (name)" when the player carries the item whose id is `key_id`, opens on that interact, and keeps the key. Infected cannot force it. `MapDoor.key_id` places one in a map scene. A building spec lists it as the sixth entry of a door: `["office", "armory", 0.5, "door", 1.55, "key_collector_armory"]` (the width, 1.55, comes first).

## Map

`tools/maps/terminal/specs.gd`: the lair's office spawn is `["collector"]` (chance 1.0, rest), and the armory's office door and south door need the armory key. The Terminal build rewrites `scenes/maps/shipping_terminal/` (every scene gets new node ids, so the diff is noisy): `godot --headless --path . res://tools/maps/terminal/build.tscn`.

## Tests

`tests/test_collector.gd`: Galil stats and part rules, every Galil build assembles, the scope fits and zooms 1-4x, a locked door needs its key and is never forced, the armory's two locked doors, boss-only items are not for sale or in any table, the pack is 2x1 holding 12, the model loads with its rig and four meshes, boss stats and hit zones, the Galil never reaches an ordinary scav, damage and drops, the 33% ID, the radio call, tighter aim, and one Collector in the Terminal's lair. `tests/test_scav_ai.gd` covers the boss brain (never hides when healthy, mostly holds and suppresses, rushes a busy target) and that he never leaves his leash.

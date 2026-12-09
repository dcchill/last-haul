# Eidolon M-77 Parallax

An experimental bullpup bolt-action rifle, built in the Eidolon labs and meant to be carried by the Overseer. It has an integrated thermal scope and an integrated suppressor. The Overseer is not in the game yet, so for now the rifle only comes from the dev console (`give rifle_parallax`). It is `boss_only` and `legendary`: no loot table, vendor or scav loadout includes it, and `tests/test_parallax.gd` checks that.

Reference sheets are in this folder (`overseer_sheet.png`). Model renders are in [tools/weapons/parallax/renders/](../../../tools/weapons/parallax/renders/).

## In play

| | Parallax | Model 700 (for comparison) |
|---|---|---|
| Damage | 115 (7.62 rifle round, scaled from its 68) | 68 (the round's own) |
| Magazine | 5 + 1 chambered | 5 |
| Shot to shot | 1.25 s (bolt cycles on its own after each shot) | |
| Reload | 3.0 s, 3.6 s empty | |
| Weight | 5.8 kg | |
| ADS | 0.45 s | |
| Recoil | 85 % of the Model 700 | 100 % |
| Sway | 80 % | 100 % |
| Handling | 115 % of the Model 700 | 100 % |
| Heard at | 46 m, 40 % of the unsuppressed rifle (115 m) | 115 m |
| Zoom | 2x / 4x / 8x (scroll steps through them) | |

Keys (in `Game.ACTIONS`, rebindable):

- **N**: cycle the optic mode while aiming.
- **O**: optic power on or off.
- **J**: inspect the weapon. This works for every weapon; on the Parallax it also reports optic condition and battery.

**Balance note.** 115 damage kills an unarmoured runner (110 HP) with one torso hit inside the falloff range. Headshots already kill with the Model 700, so the main change is to body shots. The slow cycle, the weight, the battery and the rifle's rarity are the counterweight. Retune `damage` in `data/items.json` if this proves too strong.

## Optic

Four powered modes, cycled in this order (`thermal_optic.mode_order`):

| Mode | Battery drain | What it shows |
|---|---|---|
| Digital | 0.05 %/s | The daylight channel: an electronic image of the scene |
| White hot | 0.20 %/s | Heat as white on a dark background |
| Black hot | 0.20 %/s | Heat as black on a light background |
| Heat gradient | 0.30 %/s | A muted iron palette |

A full battery lasts about 33 minutes in digital mode and about 5.5 minutes in heat gradient. When the optic is switched off, the battery is flat, or the battery is too cold (the existing `Reliability.optic_on` rule for electronic sights), the scope falls back to **passive backup glass**: 2x, no overlay, no drain. Startup takes 0.45 s. Below 15 % battery the gauge blinks and a warning appears. A spare battery (`maint_battery`) replaces it through the normal maintenance flow.

**Optical condition** (`ItemStack.optic`, 0 to 1) is tracked separately from the mechanical condition and never affects stoppages:

| Condition | Effect |
|---|---|
| 75–100 % | Normal |
| 50–74 % | Visual noise |
| 25–49 % | Reduced clarity (blur) |
| 1–24 % | Intermittent failures: dropouts with tearing and static |
| 0 % | Thermal dead; only the digital channel works |

Each shot wears the optic 0.15 %. Damage to the holder wears it 0.35 % per point of damage, and falls 1.6 times as much. The `maint_optic_service` module (Eidolon service kit, maintenance kind `optic_repair`) restores 60 %. It is not in any loot table or vendor yet.

**Environment**:

- Contrast follows the air temperature. In cold air the display span narrows and bodies stand out strongly; on a hot day they fade into the background.
- Distance fades heat, and rain and fog fade it more (`atmosphere_per_m` with `rain_mult` and `fog_mult`).
- A fire in view blooms and flattens everything else in the frame.
- Heat does not pass through walls, glass or cover: the signatures are depth-tested against the scene.

## Thermal signatures

`ThermalSignature` is a child node anyone can attach, via `ThermalSignature.attach(owner, kind, mesh_root, temperature_callable)`. Profiles come from `thermal_optic.profiles` in `data/thermal.json`:

| Profile | Surface temperature |
|---|---|
| `human` (scavs) | Fixed 33 °C |
| `player` | Body core −4 °C |
| `runner` | Infected tissue +12 °C: hot |
| `brute` | Tissue +9 °C, patchy (irregular 0.7) |
| `stalker` | Tissue +2 °C at 55 % contrast: close to the air |
| Corpses | Cool toward the air (τ 900 s) and go even |
| `machine` | Per `thermal_optic.machines`: campfire 420 °C, generators 75–85 °C, wall heater 55 °C, cold unit −14 °C, and so on; only while running |

Infected, scavs, the player and `ThermalMachine` visuals carry one. The player's own signature is never shown in the player's own scope.

## How it is rendered

The scope already renders through its own `SubViewport` camera. Thermal imaging adds to that view and nothing else:

1. While some scope is imaging (reference-counted in `ThermalSignature.set_imaging`), each signature makes **proxies**: copies of its meshes that share the mesh, skin and skeleton, on render layer 20 (`PROXY_LAYER = 1 << 19`). They use `thermal_proxy.gdshader`: unshaded and fog-free, writing `ALBEDO = 200 + temperature` into the HDR viewport, with a small depth bias so the proxy wins against its own character. When imaging stops, the proxies are freed.
2. The scope camera adds the proxy layer and drops the character layer, and uses a thermal `Environment`: black background, no fog, SDFGI or SSAO, linear tonemap. The player's main camera never includes layer 20.
3. `thermal_lens.gdshader` on the lens quad decodes any pixel above 120 as heat and treats everything else as the cold background (from luminance). It then applies the mode palette, blur, bloom, grain, dropouts, the startup fade, vignette, reticle, battery gauge and mode marks.

The alternative was a full-screen post-process with a separate heat buffer. It was rejected because it would cost the whole frame, not just the scope, and would need a second depth pass to respect occlusion. Proxies get occlusion from the ordinary depth buffer at no extra cost.

**Cost**: nothing while not aiming through the thermal scope. While imaging: one proxy draw per signature mesh, in a 512 px viewport (`scope_resolution`). Signature temperatures update at 10 Hz (`update_hz`), and there is one raycast per visible fire for bloom.

## E-Frame

`EFrame.stabilization(stacks, wdef)` reads `eframe.stabilization` from each worn module and takes the best value per stat. Bonuses therefore do not stack. They are clamped to `EFrame.LIMITS`, never include damage, and apply only to weapons with `eframe: true`. The brief's values are sway 0.85, recoil 0.9, ADS time 0.9 and recovery 0.85. `PlayerWeapons` applies them to sway, recoil, ADS time, and to recovery (movement spread and DPM weight).

**No E-Frame item exists yet.** Add one with an `eframe.stabilization` block in `data/items.json` and it works without code changes; the tests use temporary definitions.

## Persistence

`ItemStack` saves `optic` (only for weapons with the thermal optic), next to the battery, rounds, ammo type, fitted parts and fouling that already persisted. Nothing resets at the settlement between raids. `ThermalOptic.roll_recovered(stack, rng, rounds_left)` produces a worn, partly charged rifle for the future boss drop. It is not called anywhere yet.

## Files

| What | Where |
|---|---|
| Model builder (Blender) | `tools/weapons/parallax/build_parallax.py`, renders in `renders/` |
| Game models | `assets/weapons/parallax/` (`receiver`, `scope_thermal`) |
| Items | `data/items.json`: `rifle_parallax`, `maint_optic_service`; `parallax` added to the bipod, laser and light `also` lists |
| Thermal config | `data/thermal.json`: `thermal_optic` block, reliability profile `bolt_precision` |
| Optic rules (pure) | `scripts/thermal/thermal_optic.gd` |
| Signatures | `scripts/thermal/thermal_signature.gd`, `assets/shaders/thermal/thermal_proxy.gdshader` |
| Scope presentation | `scripts/player/thermal_scope.gd`, `assets/shaders/thermal/thermal_lens.gdshader` |
| E-Frame | `scripts/inventory/eframe.gd` |
| Integrated parts | `WeaponParts.integrated_optic`, `zoom_steps`, `damage_scale`; `WeaponModels.build_stack` (`integrated` in the receiver JSON) |
| Weapon behaviour | `scripts/player/player_weapons.gd` (inspection, casings, E-Frame, optic wear, suppression values) |
| Icons | `assets/ui/items/rifle_parallax.png`, `maint_optic_service.png` |

Model: 1,852 triangles (receiver 1,420, scope 432); 2,272 with bipod and light. The integrated suppressor and scope cannot be removed or doubled up: the optic and muzzle slots are not open. Bipod (under rail), and light or laser (side rail) fit.

## Tests

- `tests/test_parallax.gd` (headless, in the normal runner): definition and balance, model and attachments, optic modes, drain, bands, contrast, signature profiles, E-Frame non-stacking, persistence, maintenance, boss-only, and, in a raid, firing, damage, noise radius, bolt cycling, reloads and interrupted reloads.
- `tests/thermal_occlusion.tscn` (needs a GPU): a body in the open reads as 33.9 °C, a body behind a wall reads as nothing, the main view shows no heat, and the proxies are freed afterwards.
  `godot --path . --position -4000,-4000 res://tests/thermal_occlusion.tscn`
- Screenshots: weapon flag `L` in `tests/screenshot.gd`, with `LH_OPTIC` (`digital`, `white_hot`, `black_hot`, `gradient` or `off`), `LH_OPTIC_ZOOM` and `LH_OPTIC_COND`.

## Limitations

- **Overseer drop not wired.** There is no boss yet, and `roll_recovered` is unused.
- **No E-Frame item.** The bonus logic is in place, but nothing grants it.
- **Optic service kit unobtainable** except through the console.
- **One magazine type.** There are no extended or alternative magazines.
- **Reused sounds.** The shot is the rifle sound suppressed (−11 dB, pitch 0.74). The bolt, power-on, mode click, low-battery and dropout sounds are existing recordings (`bolt`, `power_on`, `relay_click`, `extract_beep`, `radio_static`, `dry_fire`). There are no new recordings.
- **Chamber is implied by the round count** (5 + 1 after a tactical reload), as for every other magazine-fed gun. There is no separate chamber state.
- **Generic inspection.** The inspection pose and timing are the same for every weapon; only the text differs.
- **Signatures are per mesh, not per limb.** A brute's patchiness is shader noise, not real hot spots.

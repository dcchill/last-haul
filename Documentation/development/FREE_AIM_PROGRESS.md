# Physical free-aim and weapon handling: progress

## Architecture (extends DPM, no new parallel system)
- `scripts/dpm/dpm_freeaim.gd` (`DPMFreeAim`): pure maths. `intended` (mouse) -> `actual` (damped spring) and camera hand-off via an elliptical region with a smoothstep soft band. Recoil `kick`s only `actual`.
- `scripts/dpm/dpm_handling.gd` (`DPMHandling`): reads `data/handling.json`; weapon class (explicit `handling_class`, model map, weight fallback), presets, per-weapon profile (frequency from class, weight^-0.25, ergonomics, ADS, preset inertia; limits from class x preset x ADS), capped modifiers.
- `PlayerWeapons`: `free_input()` (mouse -> camera remainder), `_update_free_aim()`, `aim_basis()` (shot direction = camera x actual offset, + existing sway), `muzzle_origin()` (muzzle with eye->muzzle obstruction ray, easing to the eye as sights rise), low ready pose, weapon-length wall probe. Viewmodel pivots about the shoulder using the same offset, so bore == shot direction.
- `Player.turn_camera()` is the single camera-turn path; `free_aim_roll` feeds `DPMView` roll (limit ±2°, off in ADS).
- Settings (Game.settings): `aim_preset`, `aim_free_intensity`, `aim_camera`, `aim_roll`, `aim_inertia`, `aim_procedural`, `aim_ads_sens`, `aim_centered`. Input: `low_ready` (`,`), `aim_debug` (F6, debug builds only; `[ ]` intensity, `; '` inertia).

## Decisions
- Third person converges on the crosshair, so free-aim is off there; both views agree (weapon == camera).
- Shots start at the muzzle and fly along the bore; sights-up (ADS) eases origin to the eye. Nothing is redirected to screen centre.
- Instability is NOT re-penalised: `condition.sway_mult()` (injury, cold, HELIX, character) already drives sway; handling only derives recovery frequency from it (capped 0.65-1.25) plus exhaustion and load.
- 35% of recoil's vertical/horizontal kick goes to the physical weapon, the camera gets the rest; only the camera share is recovered (no double application).
- Arms are children of the weapon model, so hands stay on grips under free aim; no new IK needed for the first-person view.

## Phases
1. Architecture/free-aim: done. 2. Springs/profiles/recoil: done. 3. Readiness/ADS: low ready (toggle + optional auto after idle), ADS region shrink hands offset to camera; sight alignment already uses the model's `Sight` marker (existing). 4. Environment: wall probe uses weapon length and real aim. 5. Settings/modifiers: done in data/settings; no UI screen yet. 6. Validation: unit + raid tests in `tests/test_freeaim.gd`.

## Outstanding
- Settings menu widgets for the new keys (values are in `Game.settings`, saved automatically).
- Hands-on tuning of `data/handling.json` values; no feel test possible headless.
- Per-skill weapon proficiency modifier not wired (no existing proficiency stat found).
- 3D CPU profile in-game not measured; per-frame cost is one 32-step-max spring, two ray queries.

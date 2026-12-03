# Scav AI Overhaul Plan

## Context

Scavs currently rush the player and have no real tactics. The goal is for them to act naturally and
strategically: take cover, hide, flank, and sometimes rush. Normal scavs should hit about 25% of
shots and bosses about 50%. This follows the design bible: positioning, cover and teamwork matter,
and enemies are dangerous through behaviour rather than health.

Decisions already made:
- 25% / 50% is a **baseline with modifiers** (standing, exposed, stationary player at mid range).
- **Crouching is in scope from the start.**

## Why they rush today (`scripts/ai/scavenger.gd`)

| Cause | Where |
|---|---|
| Losing sight means pathing straight to the target | `_combat`, 281-284 |
| `_squad_targets` never expires, so a lost target is re-acquired with its live position | `_perceive`, 226-229; `raid.gd:462-468` |
| Hearing a hostile within 45 m gives the exact actor, through walls | `on_stimulus`, 189-190 |
| "Cover" is a 10 m ring around the player, so taking cover means closing in | `_choose_cover`, 311-334 |
| A hurt solo scav or squad leader picks cover but never moves to it | 288 vs 291 |
| Standing behind cover blocks sight, which sends the scav back toward the player | 280-284 |

Accuracy today is only a random cone. Normal scavs hit about 19% or less beyond 10 m. The Collector
hits about 97% at 5 m, nearly all headshots. (Estimated by simulation, not measured in engine.)

## Design

Keep sensing, decisions and movement separate (design doc 04), so `scavenger.gd` doesn't grow into one block:

| File | Role |
|---|---|
| `scripts/ai/scav_knowledge.gd` (new) | What this scav believes: last known position, age, source (seen, heard, shared), uncertainty |
| `scripts/ai/scav_brain.gd` (new) | `RefCounted`, no scene access: takes a snapshot and an RNG, returns a tactic and the reason |
| `scripts/ai/cover_finder.gd` (new) | Finds and scores cover, hiding and flank spots |
| `scripts/ai/scav_aim.gd` (new) | Hit chance and shot direction |
| `scripts/ai/scavenger.gd` | Body: senses, executes the tactic, moves, shoots |
| `scripts/ai/collector_boss.gd` | Boss tunables only |

## Phases

Each phase leaves the game playable and the tests passing.

### 0. Fixes and measuring tools
- Fix the unused cover goal.
- Zero velocity when a path ends short; add stuck detection (pattern: `infected.gd:409-416`).
- Let scavs open unlocked doors (reuse `infected.gd:435-452`).
- Give a scav with no ammunition a fallback (retreat and hide) instead of standing idle.
- Add `tests/test_scav_ai.gd` and register it in `tests/run_tests.gd`. Build on `_raid`, `_sim` and
  `_place_player` in `test_ai.gd` and the `ai_field` landmark.
- Add an F3 debug label with tactic, reason, knowledge age and last hit chance.

### 1. Crouching
- `ScavModel`: add `set_crouch(amount)`. Lower the upper body and re-solve `UpperLeg`/`LowerLeg`/`Foot`
  with `DPMIK` so feet stay planted. The held weapon, helmet and gear must move with it. Blend over about 0.25 s.
- `Scavenger`: shrink the capsule (1.75 to about 1.2 m), move both hitboxes and `eye_pos()` down
  (eye about 1.05 m), multiplied by `body_scale`. Check headroom before standing.
- Crouched movement at about 55% speed, with quieter footsteps if scavs emit any.
- `die` and `_become_corpse`: stand the pose up before laying the body down.
- Check every scav look and the Collector with screenshots, since no leg posing exists today.

### 2. Accuracy
Replace the cone with a hit roll in `_fire`, keeping physical projectiles so cover still stops rounds.

- Roll with the scav's seeded `_rng`.
- **Hit:** aim at a `Hitbox` on the target that is actually visible, compensating for drop and target movement.
  Head share about 8% for scavs and 15% for bosses.
- **Miss:** aim clearly outside the silhouette, close enough that tracers and impacts are felt.

`chance = base × modifiers`, with `base` 0.25 (scav) or 0.50 (boss). Starting values:

| Condition | Multiplier |
|---|---|
| Under 6 m | 1.3 |
| 6-25 m (reference) | 1.0 |
| 25-40 m | 1.0 falling to 0.5 |
| Beyond 40 m | 0.4 |
| Target walking / sprinting | 0.75 / 0.55 |
| Target crouched / prone | 0.8 / 0.65 |
| Shooter moving | 0.6 |
| Shooter recently hit or suppressed | 0.7 |
| First second after spotting | 0.6 |

Clamp to 0.05-0.40 for scavs and 0.15-0.65 for bosses. Suppressive fire at an unseen position never rolls a hit.
`aim_spread_mult` gives way to `base_hit_chance` and `head_share`; update `test_collector.gd:162` and `:268-275`.
Infected targets use the same path.

### 3. Perception and memory
- Detection builds up over time from distance, view angle, stance, movement, flashlight and darkness
  (follow `infected.gd:255-265`) instead of being instant.
- Hearing gives an approximate position, with error growing with distance. It never hands over the target.
- Being shot gives a rough direction and puts the scav into a "find cover" reaction.
- Squad blackboard (`raid.gd:462-486`) stores position and timestamp, expires after about 12 s without a
  sighting, and reaches squadmates after a short delay.
- Without sight, scavs act on the last known position only, never `target.global_position`.
- The Collector's radio call shares a position through the same blackboard.

### 4. Cover
- Search around **the scav** (rings of about 2-11 m), snapped to the navmesh; reject unreachable points
  (pattern: `infected.gd:604-613`).
- Test rays from the threat's last known eye position at about 0.6, 1.0 and 1.5 m:
  - **Tall cover:** all blocked, with a side step that gives a firing line.
  - **Low cover:** hidden crouched, can shoot standing.
- A thin collider that bullets pass through (`pen_resist` meta, e.g. fences) counts as concealment, not cover.
- Score protection, path length, firing angle, distance from the threat and spacing from allies.
  Reserve spots through `_cover_goal` / `squad_cover_taken`, extended to cover all scavs.
- Spread each search over several physics ticks and cap searches per frame; scavs have no AI sleep today.
- Cover loop: move in, duck, peek (stand or step out), fire a burst, duck. Reload only while ducked.
  Relocate when flanked, hit, or after a few peeks.
- No authored cover markers, so `Zone.GEOMETRY_VERSION` and map generators stay untouched.

### 5. Tactics and squads
Each scav gets a temperament from its seed, using a separate RNG so weapon, look and gear rolls don't shift.

| Temperament | Share | Leaning |
|---|---|---|
| Defensive | 45% | Holds cover, peeks, repositions |
| Cautious | 30% | Hides, ambushes, withdraws early |
| Aggressive | 25% | Flanks and rushes |

| Tactic | Behaviour | Favoured when |
|---|---|---|
| Hold | The cover loop | Default under fire |
| Suppress | Short bursts at the last known position | Ally is moving, target just ducked |
| Flank | Path to a point 60-120° around the threat | Another ally is holding |
| Rush | Close in, fire at short range | Player is reloading, healing or looting (`player_busy`, `infected.gd:231-238`), hurt, or close |
| Hide | Crouch out of sight, face the approach, hold fire until close or the player looks away | Cautious, hurt, outmatched |
| Retreat | Break line of sight and gain distance (`stalker.gd` `_begin_retreat`, `infected.gd:543-560`) | Low health, no ammo |
| Search | Check the last known position and nearby hiding places, then give up and resume patrol | Contact lost |

- `scav_brain.gd` scores tactics and commits to one for 3-6 s unless something urgent happens, to prevent dithering.
- Encounter limit: at most one rusher across all squads engaging the same target; the rusher warns
  the player and waits 1.5 seconds before moving. With two or more alive,
  someone holds while another moves. Rank no longer decides whether a scav uses cover.
- A squadmate's death pushes the others toward caution.
- Reaction and decision delays are randomised so groups don't move in unison.

### 6. Boss, tuning and docs
- Collector: mostly Hold and Suppress, rarely hides or retreats far, rushes a busy player, directs flanks,
  and stays within his compound.
- Playtest on Perimeter, Everglades and Terminal; tune the numbers above.
- Update `docs/development/Collector Boss/COLLECTOR_BOSS.md` and the `CLAUDE.md` documentation list if a new system doc is added.

## Must not break
- `raid.scavengers`, `spawn_scavenger`, `spawn_collector`; collision layers 3 (body) and 4 (hitbox).
- The duck-typed actor contract: `eye_pos`, `hearing_mult`, `on_stimulus`, `apply_hit`, `apply_damage`.
- Scav and infected fighting each other; no changes to infected behaviour.
- Corpse, loot, helmet and gear flow; same raid seed gives the same weapons, looks and gear.
- Decision and aim logic takes randomness as input and holds no presentation, for later co-op.

## Out of scope
Voice barks, grenades, scav melee, prone, vaulting, authored cover markers.

## Verification

```powershell
$env:LH_SUITES='scav_ai,ai,collector,scav_gear,helmets,raid'; godot --headless --path . res://tests/test_runner.tscn
godot --headless --path . --script res://tests/check_compile.gd
```

Run `godot --headless --path . --import` after adding the new `class_name` scripts. `test_raid.gd:79`
likely fails already (expects 10 Perimeter scavs, the scene has 13).

New tests in `test_scav_ai.gd`:
- Hit rate over at least 1,000 shots at 15 m against a standing, still player: 22-28% scav, 46-54% boss,
  measured through actual damage; lower when sprinting, crouched or at 40 m.
- Misses don't damage; a wall between them stops every round.
- Breaking line of sight does not send a scav to the player's new position.
- Squad knowledge expires; hearing never gives an exact target.
- A chosen cover spot blocks the threat's view; crouching lowers eye and hitboxes and standing restores them.
- Brain unit tests: low health favours retreat or hide, a busy player favours rush, and only one
  rusher can engage a target across squads.

Manual: fight a squad with F3 labels on and confirm a mix of holding, flanking, hiding and rushing.
Check crouch poses with the `scav:` and `collector` views in `tests/screenshot.gd`.

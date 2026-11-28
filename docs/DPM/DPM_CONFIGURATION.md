# DPM configuration

| Resource | Purpose |
| --- | --- |
| `data/dpm/default_config.tres` | Live tuning. Stores only overrides of the defaults in `scripts/dpm/dpm_config.gd` |
| `data/dpm/surfaces.tres` | Eleven surface profiles |

Open either file in the Godot inspector to tune it. Values are grouped as Locomotion, Air, Landing, Stance, Slide, Dive, Traversal, Condition, Equipment profile, Balance, Injuries, Body presentation, Weapon dynamics, Camera and Noise.

## Most useful values

| Value | Default | Effect |
| --- | --- | --- |
| `accel` / `decel` | 16 / 18 | How quickly speed builds and bleeds |
| `turn_grip` | 28 | How sharply momentum can change direction |
| `sprint_turn_resist` | 0.9 | Extra turning resistance at sprint speed |
| `slide_drag` | 3.4 | Slide length |
| `dive_impulse` | 2.2 | Dive speed added to the run |
| `mantle_max` | 2.05 | Highest climbable ledge |
| `inertia_exponent` | 0.8 | How strongly carried mass affects handling |
| `balance_limit` | 2.4 | Acceleration (in g) a standing body tolerates |
| `stagger_impulse` | 3.2 | Shove speed that staggers a steady body |
| `injury_per_damage` | 0.022 | Severity added per point of damage |
| `chase_distance` | 2.6 | Third-person camera distance |

`Player.SPRINT` (5.6) remains because weapon spread and the HUD use it as a reference speed. Keep it equal to `sprint_speed`.

## Surface values

`friction` scales braking and turning, `traction` scales acceleration, `slide_drag` scales slide loss, `landing_hardness` scales impact, `noise` scales audible radius, and `sound` selects a recorded `step_*` group.

Colliders choose a profile with the existing `surface` meta. Unknown names fall back to concrete.

## Equipment profile

Carried mass is grouped into pack, rig and hands. Their heights and offsets move the center of mass. Individual inventory items are not simulated separately.

## HELIX modifiers

Adaptations can use `handling_mult`, `balance_mult`, `recovery_mult` and `stagger_resist_mult`, alongside the existing `speed_mult` and `jump_mult`. No adaptation in `data/helix.json` uses the four new keys yet.

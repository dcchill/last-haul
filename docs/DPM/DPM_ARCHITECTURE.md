# DPM architecture

`Player` remains the `CharacterBody3D`. Each physics tick it builds a `DPMIntent` and calls `DPMController.step()`. Weapons, interaction, stamina and condition stay on their existing nodes.

```text
Player._physics_process
  DPMIntent        one tick of requested movement (local input, test, or future host)
  DPMController    the solver
    DPMCondition   reads load, injuries, health, thermal and HELIX into modifiers
    DPMEnv         ground, headroom, step and ledge queries
    DPMBalance     continuous balance and center of mass
    DPMWeapon      physical weapon response
    DPMState       published after collision for all readers
DPMBody            full-body pose solver (reads DPMState each frame)
  SurvivorModel    chosen skinned outfit and head, posed from the solved joints
DPMView            first-person and chase cameras (reads DPMState)
LimbInjuries       persistent injury rules, stored in Profile.injuries
```

| File in `scripts/dpm/` | Responsibility |
| --- | --- |
| `dpm_controller.gd` | Forces, actions, stance, landing, body rotation |
| `dpm_state.gd` | Shared physical state and derived mode name |
| `dpm_intent.gd` | Input-independent movement request |
| `dpm_condition.gd` | Read-only bridge to gameplay systems |
| `dpm_env.gd` | Physics queries with reused query objects |
| `dpm_config.gd`, `dpm_surface.gd`, `dpm_surface_library.gd` | Resources |
| `dpm_balance.gd` | Balance solver |
| `dpm_weapon.gd` | Weapon inertia and posture |
| `dpm_body.gd`, `dpm_ik.gd` | Body pose, foot placement, two-bone IK, fallback segments |
| `dpm_view.gd` | Camera dynamics, perspective switching, third-person aim |
| `dpm_debug.gd` | F4 overlay |
| `dpm_arena.gd` | Test range |

## Rules

- Actions are not separate controllers. Slide, dive and recovery change the forces inside one integration step.
- Vault and mantle follow a pre-validated route using `move_and_collide`. If geometry blocks the route, the action ends and free movement resumes.
- `DPMState.mode_name()` is derived from the simulation, so it cannot drift from it.
- The solver reads `DPMIntent` and never polls `Input`, which keeps it compatible with host-authoritative movement later. No networking is implemented.
- The first-person camera remains the aim authority in both views. In third person it turns toward the point under the crosshair, so shots land where the player is looking. Aiming down sights temporarily uses first person.
- Perspective switching changes only cameras and visibility.

## Not built yet

Networking, NPC use of DPM and authored animation clips do not exist. Headless runs skip the body's meshes and per-frame update. The skinned survivor is in `scripts/art/survivor_model.gd`.

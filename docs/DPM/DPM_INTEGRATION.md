# DPM integration and project audit

Audited against Godot 4.7.2 with Jolt Physics at 60 ticks per second.

| System | Found | DPM outcome |
| --- | --- | --- |
| Player controller | `scripts/player/player.gd`, code-built `CharacterBody3D` | Kept. Movement block replaced by `DPMController` |
| Collision | Capsule, radius 0.32. Player layer 2, masks world, enemy, door | Reused. Height now has three stances |
| Injuries | Did not exist | Added `LimbInjuries`, saved in the profile |
| Input | `Game.ACTIONS`, created in code | Added `prone`, `dive`, `dpm_debug`, `view_toggle` |
| First-person weapons | Procedural viewmodel in `player_weapons.gd` | Kept. `DPMWeapon` adds physical inertia on top |
| Third-person body | None | Added `DPMBody`, drawn with the chosen `SurvivorModel` |
| Player animation | None | Procedural, in `DPMBody` |
| Inventory weight | `Loadout.total_weight()`, `Player.load_factor()` | Consumed |
| Stamina | `Player.stamina` | Remains authoritative |
| Health | One value in `Profile.health` | Remains authoritative. Injuries sit beside it |
| Temperature | `PlayerThermal` modifiers | Consumed |
| Infection and HELIX | `Infection`, `HelixController.mod()` | Consumed. Added four movement effect keys |
| Terrain | Static colliders tagged with `surface` | Compatible |
| Voxels and destruction | Mentioned in `docs/architecture.md`, absent from code | Out of scope by owner decision |
| AI hearing | `Stimuli` | Reused |
| NPC movement | Separate `CharacterBody3D` logic in `infected.gd` | Unchanged |

## Compatibility

Other systems keep using `player.crouching`, `player.sprinting`, `player.velocity`, `speed_mult()` and `load_factor()`. Prone counts as crouching, so infected vision treats it the same way.

## Gameplay changes from the old controller

- Acceleration is 16 m/s² (was 20) and braking is 18 m/s² (was 24), before load and surface effects.
- Strafing is 5% slower and walking backward 15% slower.
- Sprinting now works in every direction.
- Jumping from a crouch is allowed when there is headroom.
- Stairs without ramps can now be walked up.
- Material now changes footstep radius, so metal is louder and grass quieter than before.
- Weapons cannot be fired or aimed during a vault or mantle.
- Infected melee now causes limb injuries, and strong knockback can stagger the player.
- Bandages and trauma kits can be used at full health to treat injuries.
- The settlement's treatment price now includes injuries.

## Character progression

Survivor modifiers reach DPM in four places: `DPMCondition.recovery` and `balance`, stamina costs of jumping, sliding, diving and climbing, stagger resistance, and movement noise. Speed, acceleration, jump, mass and momentum have no modifiers. Pain traits scale how injuries are felt. `can_sprint` and ledge limits always read the real injury.

## Saves

`Profile.injuries` is saved with the profile. `Profile.look` stores the chosen outfit and head. Older saves load with no injuries and the default look, so the save version did not change.

## Dependencies

DPM reads `Player`, `PlayerCondition`, `PlayerThermal`, `HelixController` and `Stimuli`, and it plays sounds through `Sfx`. It spends stamina through `Player._spend_stamina()` and applies fall damage through `PlayerCondition.take_fall_damage()`. Infected knockback goes through `DPMController.apply_knockback()`.

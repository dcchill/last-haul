# HELIX infection and adaptation system

The player carries MedTac's HELIX agent. Its **infection level** (0–100%) is the persistent meter that drives symptoms and determines which adaptation tiers you can use. You drive an adaptation by choice. Every activation pushes the level up, and the drawback that follows depends on the adaptation family. All numbers are **PROPOSED** and live in `data/helix.json`.

HELIX is independent of character progression ([progression.md](progression.md)). Skills, traits and perks never change infection rules, tiers, costs or adaptations. Experimental Subject and Previous Patient change only a new survivor's starting values.

## Rules at a glance

| Level | Stage | Access | Symptoms (data `stages[].mods`) |
|---|---|---|---|
| 0–24% | Latent | none | — |
| 25–49% | Symptomatic | Tier I | tremor sway, warned coughing |
| 50–74% | Advanced | Tier II | lower max stamina, edge pulse |
| 75–89% | Severe | Tier III | max health 85, healing ×0.75 |
| 90–100% | Critical | Tier III | max health 70, healing ×0.5, stamina recovery ×0.7, heartbeat and breathing, telegraphed aim spasms, spikes ×1.3, treatment ×0.6 |

- **Activation** fires the equipped adaptation at the highest tier the level allows, up to the slot's tier cap. It costs +3/+7/+12% (plus 2% if another adaptation is already running) and raises infection activity. Press again after 0.5 s to end it early.
- **Cooldown** is the tier's `cooldown` value, halved at Tier II and quartered at Tier III (`cooldown_tier_mult`). It follows the tier that fired, so a slot capped at Tier I keeps the full cooldown.
- **Blocked when:** the level is below Tier I, suppression is at or above 50% (a suppressant also shuts down running adaptations), or the adaptation is still cooling down. The HUD and notices give the exact reason.
- **After-effects** are specific to each family and listed in data. They stack with what is running and expire on their own.
- **Suppression:** Virex lowers the level 6% and adds 40% suppression. The Stabilizer and clinic services lower it more. While critical, treatment works at 60%.
- **Raising it on purpose:** the HX-2 Catalyst adds 12% (Varga sells it once you have an adaptation; it also appears in lab loot). Biolab procedures add 6–10%. Infected contact and raid time add the rest.
- At baseline activity without suppression, infection rises from 0% to 100% in 30 minutes of raid time. Activity, exposure, adaptations and treatment affect that timing. At 100%, HELIX kills the player; recovery after a HELIX death resets the infection state. A spasm jerks your aim after a 1.6 s warning.

## Families

| Family | I | II | III | Drawbacks |
|---|---|---|---|---|
| Overdrive (Muscular) | speed +12% | speed +20%, melee ×1.6 | speed +32%, melee ×2.4, carry +18 kg | sprint stamina cost up; muscle fatigue then exhaustion (slower, weak stamina recovery) |
| Hyperawareness (Sensory) | hear movement direction within 16 m | 26 m, tells heavy from light, hears breathing and vocalising | outlines moving threats within 20 m (through walls within 9 m) | loud sounds within 14/22/30 m cause overload; disorientation (sway), then a sensory crash (sway and muffled hearing) |
| Reinforcement (Structural) | damage taken −15% | −30%, flinch −60% | −55%, flinch −85% | slower, sprint costs more, lower jumps; stiffness afterwards |
| Recovery (Regenerative) | bleeding −80%, seals at end | 1.4 hp/s, bleeding stops | stops bleeding now, 4 hp/s | infection activity +3/+5/+8; weakness, then a metabolic crash (stamina) |

Sensing reports only what makes noise. A still, quiet infected, including a watched Stalker, stays hidden. Hearing gives a jittered direction, never a position.

Unlocks are permanent and handled in the biolab: Hyperawareness needs Stalker research and a gland. Overdrive needs 3 Runner kills (career) and an adrenal sac. Reinforcement needs the classified HELIX dossier (clinic office desk) and a Brute plate. Recovery needs the EX-7 memo and two tissue samples. Each also costs potential and scrip. You equip two before deploying (`loadout_slots`).

## Architecture

| Concern | Where | Notes |
|---|---|---|
| Definitions, thresholds, tuning | `data/helix.json`, `scripts/helix/helix_db.gd` | `HelixDB.validate()` reports bad data (unknown effect keys, tier count mismatch, thresholds out of order). |
| Infection tracking | `scripts/core/infection.gd` | Pure functions over `Profile.infection`. The level is `severity`. Adds `tier()`, `is_critical()`, `raise()`, `mod()`. |
| Effect vocabulary | `scripts/helix/helix_effects.gd` | Every effect key, how values combine (mult/add/max), and generated descriptions. |
| Progression and loadout | `scripts/helix/helix_progression.gd` | Unlock requirements, establish, equip, tier caps, save migration (`sensory` → `hyperawareness`). |
| Persistence | `scripts/core/profile.gd` | `adaptations` (owned) and `helix_loadout` (`[{family, cap}]`). Save version 2. |
| Activation runtime | `scripts/helix/helix_controller.gd` | Child of the player. Handles duration, cooldown, cost, after-effects, regeneration, the sensory scan, `status()` for UI, and signals. |
| Effect application | `player.gd`, `player_condition.gd`, `player_melee.gd` | Ask `helix.mod(key)`. They never check for a specific ability. |
| Presentation | `scripts/ui/hud.gd`, `scripts/ui/hub.gd` | Read `status()`, signals and data only. |

Effect keys used by gameplay: `speed_mult`, `sprint_drain_mult`, `stamina_regen_mult`, `max_stamina_mult`, `jump_mult`, `melee_damage_mult`, `carry_bonus`, `damage_taken_mult`, `flinch_mult`, `sway_mult`, `bleed_rate_mult`, `regen_per_sec`, `stop_bleed`, `seal_bleed`, `hear_range`, `hear_identify`, `echo_range`, `echo_walls`, `overload_range`, `overload_time`, `muffled`.

### Adding a family

Add an entry under `families` in `data/helix.json` with `name`, `branch`, `color`, `blurb`, an `unlock` block and one tier per row of the tier table. Each tier needs `name`, `duration`, `cooldown`, `effects`, and optionally `after`, `cost` and `activity`. If the family uses only existing effect keys, no code changes. A new kind of effect needs a key in `HelixEffects.KEYS` and one consumer that calls `helix.mod("<key>")`.

## Controls

Q / E fire adaptation slots 1 and 2; X is reserved for a third slot. Press again to end early. V is a melee strike. On a gamepad: LB / RB fire the slots, Y the third slot, and R3 strikes. Stick movement and look are not implemented yet.

## Not yet implemented

- Recovery's metabolic cost is still modelled as stamina weakness plus infection activity. Hunger and hydration now exist (see [thermal.md](thermal.md)), but Recovery doesn't draw on them yet.
- Infected don't react to the player's infection level yet. `Infected.sense_signature()` is the hook the sensory scan uses.
- A third loadout slot and respec. The four thermal families are passive while slotted and are described in [thermal.md](thermal.md).
- Balance comes only from automated tests. Nobody has played it yet.

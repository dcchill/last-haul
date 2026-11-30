# Character identity and progression

Who a survivor was (background), what they are like (traits), what they have learned (skills) and what they have mastered (perks). HELIX is separate: see [helix.md](helix.md). All numbers are **PROPOSED** and live in `data/progression/`.

## Rules

- **Skills.** Ten, level 0 to 10, learned only by use. There is no character level. Death, MIA and extraction never touch them.
- **Background.** One of fifteen. Gives 100 XP in a main skill, 50 in a second (Office Worker: 150 in one), and some things it recognizes. It locks nothing. It may conflict with a trait (three physical jobs refuse Frail).
- **Traits.** 12 points. Benefits cost, drawbacks refund up to 12, at most 4 drawbacks, points may be left over. Opposites and doubled benefits exclude each other. Traits are permanent.
- **Starting level** never exceeds 2, whatever stacks.
- **Perks.** One choice at levels 2, 4, 6, 8 and 10, made in the settlement and permanent.
  - Firearms offers two perks per milestone and you take one. At 10, Specialist asks for a firearm family.
  - Every other skill has four perks with two ranks and a capstone. At 2, 4, 6 and 8 you take a new perk or raise one to rank II. At 10 you take the capstone or deepen a perk you own. If you own nothing that can be deepened, new perks are offered instead, so there is always a choice.
- **Volumes.** Five per skill. A volume you have read doubles XP while the skill is in its range. One can be read per deployment (Fast Reader two, Slow Reader one per two). Reading grants no XP itself. The total multiplier is capped at 3.

## Architecture

| Concern | Where |
|---|---|
| Definitions | `data/progression/*.json`, read by `SkillDB`, `TraitDB`, `BackgroundDB`, `PerkDB`. Each has `validate()` and `override()`. |
| Effect vocabulary | `SkillEffects`: every key, how it combines, its limits, and generated descriptions |
| XP, levels, anti-farming | `SkillProgression` (pure functions) |
| Trait rules, random builds | `TraitManager` (pure functions) |
| Perk rules | `PerkManager` (pure functions) |
| Biographies | `Biography` (authored fragments) |
| One survivor | `CharacterProgression`: state, queries, awards, save data |
| In a raid | `RaidTracker`, a child of the player |
| UI | `character_creator.gd`, `CharacterProfileUI`, `ProgressionUI` (the hub's Survivor tab), HUD, results |

### Ownership

`Profile.character` is the persistent survivor. Each `Player` holds its own reference (`player.character`), as it does `helix`. World objects ask `CharacterProgression.of(actor)`, which returns a neutral survivor for anything that has none. Nothing is global or shared, so a co-op host can hold one per participant. Saved supplies build up by a fixed share rather than a roll, so they replicate.

### Asking for an effect

```gdscript
player.character.mod("reload_time_mult")   # combined value, cached
player.character.flag("lockpick")          # a capability
player.character.knows("medtac")           # recognition from an old job or training
player.character.award("search", {"source": id, "scale": 1.0})
```

Gameplay never checks a trait, perk or background by name. A test enforces this.

### How effects combine

Within a key, bonuses of the same source type (skill, trait, perk) add. The source types then multiply, and the key's limits apply last. The consumer multiplies the result with HELIX, thermal and injury factors, which are unchanged. There is no key for damage, maximum speed or loot.

An effect block may be limited by a situation (`when`): `dusk`, `glare`, `light_load`, `crouched`, `under_pressure`, `specialty`. `RaidTracker` sets them five times a second (`crouched` every tick).

### Experience

`award()` goes through `SkillProgression.claim()`. Each event in `skills.json` has a per-raid `cap`, a `decay` for repetition, and where it has a target a `per_source` limit. `once` events pay once in a survivor's life. Callers scale by what was achieved, so treating no wound or servicing a clean weapon pays nothing. The record is saved and resets at the next deployment, so reloading can't be used to farm.

| Skill | Learned by |
|---|---|
| Firearms | hits and kills on infected, reloading after real shooting, clearing stoppages. ×1.5 under pressure |
| Close Quarters | striking infected, more when they are attacking |
| Fieldcraft | losing a pursuer, slipping past one unseen, spotting a calm one |
| Scavenging | first search of a container, recovering valuables, extracting bulky salvage |
| Survival | recovering from real cold or heat, eating and drinking when low, a safe extraction from harsh weather |
| Mobility | vaults, climbs, slides, dives and new ground, per 8 m cell |
| Maintenance | condition actually restored, stoppages diagnosed |
| Engineering | starting machinery, restoring the switchgear |
| Medicine | health, limbs, bleeding and infection actually treated |
| Biology | harvesting, research records, watching a calm infected, analyzing specimens (biolab, uses the specimen), establishing an adaptation |

## Saves

Save version 5 adds a `character` block. Levels are recomputed from total XP. Unknown, unavailable or illegal IDs are dropped. A trait is never removed for being over budget, so rebalancing costs can't take something from an existing survivor.

**Older saves** are given a valid background and traits on load. The seed comes from the save, so loading it again before saving gives the same survivor. Traits that alter starting HELIX or injuries are left out, so nothing earned changes. The hub announces it once. The file is backed up first, as before.

**Quitting mid-raid** still resolves as MIA with gear lost. What was learned is kept: on level-up, every 60 s and on window close, `Profile.checkpoint_character()` rewrites only the `character` block of the save made when the raid began.

## Adding things

- **Trait or perk with existing effects:** data only.
- **New kind of effect:** a key in `SkillEffects.KEYS`, one consumer that calls `mod()` or `flag()`, and a probe in `tests/test_progression_gameplay.gd`. Tests fail without all three.
- **Activating a pending trait:** build its system, replace `pending` with `effects`, and add a probe.

## Pending traits

Defined and shown greyed out with the reason. They can't be picked, randomized or loaded.

| Needs | Traits |
|---|---|
| A stress system | Composed, Anxious, Claustrophobic, Hemophobic, Paranoid |
| A fear system | Fearless |
| A sleep system | Nightmares, Early Riser, Heavy Sleeper, Light Sleeper |
| An addiction system | Smoker, Coffee Dependent |
| A chronic condition system | Chronic Illness |
| A medication schedule system | Medication Dependent |

# Character progression: implementation report

2026-11-30. How it works: [progression.md](../progression.md).

## Completed

| Area | Result |
|---|---|
| Skills | 10, levels 0 to 10, your XP curve, 32 XP events, all connected to existing systems |
| Traits | 61 defined, 47 selectable, 14 pending |
| Trait economy | 12 points, refund cap 12, 4 drawbacks, exclusions, prerequisites, background conflicts |
| Backgrounds | 15, with starting experience and recognition |
| Perks | 55, as milestone choices with ranks and masteries |
| Creator | 8 pages with the 3D preview throughout, random survivors, review before Begin |
| Learning | 50 volumes in loot and at vendors, read in the settlement |
| Interactions | Trade knowledge on containers, machines, corpses and the switchgear |
| Saves | Version 5, migration from v1 to v4, mid-raid checkpoint |
| UI | Survivor tab, HUD feed and senses, results summary |

## Choices that differ from the goal text

- **Instances, not a static class.** `CharacterProgression.mod()` became `player.character.mod()`, so each co-op survivor can own one.
- **One `character` block in the profile** instead of five loose fields.
- **Perk ranks** for the nine skills with five perks, as you chose. If nothing owned can be deepened at level 10, new perks are offered, so there is always a choice.
- **`power_circuit.gd` is untouched.** It has no player in it. Engineering connects through `switchgear.gd` and `thermal_machine.gd`.
- **`stimuli.gd` is untouched.** Whoever makes a noise decides its radius, so the modifiers are there.
- **Backgrounds give recognition and traits give ability.** Otherwise Police Officer would have made Former Security worthless.
- **Biology gained one new action,** specimen analysis in the biolab, because the goal lists it as an XP source and nothing like it existed. It gives nothing toward HELIX.
- **Volume V covers level 9 only,** since level 10 has nothing left to learn.

## Deferred traits

Composed, Anxious, Claustrophobic, Hemophobic, Paranoid (stress). Fearless (fear). Nightmares, Early Riser, Heavy Sleeper, Light Sleeper (sleep). Smoker, Coffee Dependent (addiction). Chronic Illness. Medication Dependent.

The "paranoid former security guard" in the goal's definition of success can't be built until a stress system exists.

## Existing bugs found

- **Fixed:** an unfinished raid resolved as MIA was never written to disk on Windows, because the save was still open for reading.
- **Not touched:** four checks in `test_props` fail on the original code too (garage door, shutter, window frame).
- **Not touched:** with `LH_SUITES`, a raid-building suite that runs before any other has waited a frame hangs. Include an earlier asynchronous suite, or run everything.

## Tests

RESULT_LINE

`test_progression_gameplay` measures what each consumer does, for every live trait, every perk rank and every skill. Seven wirings were broken on purpose to check it: all seven were caught. The HELIX and DPM suites pass unmodified.

Five effects only change what is drawn and were checked by eye instead: glare, tunnel vision, the weapon readout, the infected readout and the HELIX readout.

## Known limitations

- Nobody has played it. Every number is a first guess.
- Poor Eyesight and Night Vision use camera effects. How strong they look depends on the graphics settings.
- Hidden caches and locked containers are uncommon on the current map, so Locksmith, Keen Eye and part of Eagle Eyed will feel situational.
- There is no human-faction, vehicle or security-system content for some backgrounds to lean on.
- Sound cues use simulated noise. They are shown on the HUD and not yet matched to captions or accessibility options.
- Mechanical diagnosis is information and time saved. There is no weapon repair beyond the existing maintenance items.

## Balance values to playtest

1. **XP rates.** A typical raid should give a level in a skill you lean on early, and take several raids by level 6. Caps are in `skills.json`.
2. **Trait costs.** Fourteen pending traits remove several cheap drawbacks, so refunds are harder to find than intended.
3. **Fieldcraft and noise.** Clumsy to fully trained spans ×1.2 to ×0.62 footstep radius.
4. **Sound cues and watchers.** 6 to 14 m. Check that they help without replacing looking.
5. **Night Vision exposure** (×1.35) and **Poor Eyesight blur** (from 16 m).
6. **Resourceful, Improvised Repair and Efficient Bandaging** stacked: up to half of maintenance and 45% of medical supplies saved.
7. **Experimental Subject** starts at 26% HELIX, inside Tier I.
8. **Volumes:** loot weights, prices, and whether 2× is too strong early.

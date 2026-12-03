# Scav AI

How an armed scav sees, decides, moves and shoots. Sensing, decisions and movement are kept
separate, and the decision and aim logic is pure (no scene access, randomness passed in), so a
future co-op host could own the simulation.

## Files and roles

| File | Role |
|---|---|
| `scripts/ai/scav_knowledge.gd` (`ScavKnowledge`) | What one scav believes about a target: last known feet position, age, source (seen, heard, shared, shot) and uncertainty. A firm sighting is kept against vaguer facts for a couple of seconds. |
| `scripts/ai/scav_brain.gd` (`ScavBrain`) | Pure logic: takes a snapshot dictionary and an RNG, returns a tactic and the reason. Commits to a tactic for 3-6 s so a scav does not dither, breaking the commit only on something urgent. Also deals a temperament from the scav's seed. |
| `scripts/ai/cover_finder.gd` (`CoverFinder`) | Finds and scores cover, hiding and flank spots around the scav, snapped to the navmesh. Spread over several physics ticks with a per-frame budget. |
| `scripts/ai/scav_aim.gd` (`ScavAim`) | Hit chance from the modifier table, and the shot direction (hit at a visible box, or a miss clearly outside the silhouette). |
| `scripts/ai/scavenger.gd` (`Scavenger`) | The body: senses, runs the brain, executes the tactic, moves, shoots, crouches, reloads, dies into a corpse. |
| `scripts/ai/collector_boss.gd` (`CollectorBoss`) | The Terminal boss: a `Scavenger` with the tunables turned up and his own `limit_goal` leash. |

## Knowledge and the squad blackboard

Each scav holds a `ScavKnowledge`. Seeing the target writes an exact position; a hostile
sound writes an approximate one (error grows with distance, never zero); being shot writes a
rough point along the incoming direction; a squad call writes a shared position with the age
of the sighting behind it. Without sight a scav acts only on this last known position, never
the target's live position.

The squad blackboard lives in `Raid` (`share_squad_target`, `squad_target_entry`). An entry
stores a position and timestamp, expires `SQUAD_MEMORY_S` (12 s) after the sighting that fed
it, and is readable by squadmates only after `SQUAD_SHARE_DELAY_S` (0.6 s). The Collector's
radio call shares his target through the same blackboard.

## Perception

Detection builds up over time (`_awareness_rate`) from distance, view angle, stance,
movement, flashlight and darkness, instead of being instant. Hearing gives an approximate
place to investigate and never hands over the target. A hit from a visible attacker is a
target; otherwise it is only a rough direction, and the scav looks for cover.

## The cover loop

`CoverFinder` searches rings of about 2-11 m around the scav and tests rays from the threat's
last known eye at 0.6, 1.0 and 1.5 m. All blocked is **tall** cover (with a side step that
gives a firing line); blocked low but clear high is **low** cover (hidden crouched, can shoot
standing). A thin collider bullets pass through counts as concealment, not cover. Spots are
reserved per squad and per scav.

The loop (`Scavenger._cover_combat`) is: move in, duck, peek (stand or step out), fire a
burst, duck. Reload only while ducked. Relocate when flanked, hit, or after a few peeks.

## Tactics and temperaments

A temperament is dealt from the scav's seed with its own RNG: Defensive 45%, Cautious 30%,
Aggressive 25%. It leans the scoring but does not fix the tactic.

| Tactic | Behaviour |
|---|---|
| Hold | The cover loop (or fire from the open when no cover is held). |
| Suppress | Short bursts at the last known position; never rolls a hit. |
| Flank | Path to a reachable point 60-120 degrees around the believed threat. |
| Rush | Close on the believed position and fire at short range. |
| Hide | Crouch out of sight, face the approach, hold fire until the target is close or looks away. |
| Retreat | Break line of sight and gain distance; also the no-ammo fallback. |
| Search | Go to the last known position, check a couple of nearby spots, then give up and resume patrol. |

The brain scores every tactic from the snapshot (health, ammo, distance, under fire, target
busy or ducked, allies moving or holding, squadmate deaths, encounter rusher limit, lost contact)
plus small noise so groups do not move in unison. Only one scav engaging a given target can rush
at a time, across all squads; the rusher calls out and waits 1.5 seconds before moving. A squadmate's
death pushes the others toward caution for a while.

## Accuracy

`ScavAim.chance` multiplies a base (0.25 scav, 0.50 boss) by the modifiers below, then clamps
to the caller's floor and ceiling (0.05-0.40 scav, 0.15-0.65 boss). Suppressive fire at an
unseen position never rolls a hit.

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

A hit aims at a visible `Hitbox` (the head by `head_share`, 8% scav, 15% boss), leading the
target and holding over for drop. A miss aims 0.5-1.2 m outside the silhouette.

## The boss

`CollectorBoss` turns the tunables up (health, hit chance, senses, cover from the first shot)
and adds a leash: `limit_goal` clamps every movement goal to 22 m of his spawn anchor. The
brain keys his behaviour on the `is_boss` snapshot field (mostly Hold and Suppress, never
HIDE when healthy, RUSH a busy target), and while he is in combat his crew squads get a
`boss_directing` nudge toward flanking. See
[docs/development/Collector Boss/COLLECTOR_BOSS.md](development/Collector%20Boss/COLLECTOR_BOSS.md).

## Debug and tests

F3 toggles `Raid.debug_ai`, which shows a `Label3D` over each scav with its state, tactic,
reason, time since it last saw the target, and last hit chance.

`tests/test_scav_ai.gd` (run with `LH_SUITES=scav_ai`) covers the phase-0 fixes, crouching,
the hit rate and miss/wall behaviour, memory and hearing, the cover loop and spot reservation,
and the brain (temperament shares, low-health retreat/hide, busy-player rush, rusher limits,
the boss never hiding and never leaving its leash).

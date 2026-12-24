# Wildlife and existing combatants

An alarm gives nearby listeners a place to investigate. A warning or rush gives an animal a specific target. [Contact checks](../../scripts/wildlife/contacts.gd) require a living attacker and victim within 10 m of each other. Allies using the raid's hostility checks must also be within 10 m of the animal. The animal checks reach, facing and cover again when it strikes. Recovery, flight, injury and death clear the threat.

| Receiver | Response and limits |
| --- | --- |
| Physical Redline and scav patrols | The [director](../../scripts/ai/scav/scav_director.gd) checks direct attacks every 0.15 s. The threatened [ScavAgent](../../scripts/ai/scav/scav_agent.gd) uses its existing sight, reaction delay, ammunition, muzzle clearance and ballistics. Native firing orders take priority. No wildlife faction, pursuit order or radio target enters ScavSim. |
| West JCC and legacy scavs | The [sentry](../../scripts/world/badlands/watch.gd) uses [scav perception](../../scripts/ai/scavenger.gd) to see a local threat. It may fire from its post and drops the contact when sight or hostility ends. Wildlife reports stay out of squad memory. Both scav paths exclude rockets from defensive fire. |
| Drifters | [Encounters](../../scripts/ai/drifters/encounters.gd) consider human prey first. A sighting or bite can leave an investigation point. A close attack on an infected allows a timed counterstrike. Returning a [proxy](../../scripts/ai/drifters/director.gd) to the pool clears the animal's references to it. |
| Eidolon | An active [event security unit](../../scripts/events/operations.gd) checks its assigned Drifters and Redline actors first. It can then respond to a visible attack within 10 m. This applies to the event unit only. |
| Player and vehicle | Player melee, projectiles and [HELIX attacks](../../scripts/helix/combat.gd) use the head and torso hitboxes. A [vehicle](../../scripts/vehicle/vehicle.gd) checks the existing ram envelope and a clear path to the animal. An uninterrupted pass applies one impact. A seated survivor's shell receives a bite first. |

An animal killing an NPC gives the player no kill credit. Wildlife hits give no HELIX use credit. A ram against wildlife leaves the infected kill counter unchanged. For collection after death see [Wildlife evidence](Evidence.md).

## Test evidence

On 23 December 2026, [the contact suite](../../tests/test_wildlife_contacts.gd) ran in isolated Linux project copies with Godot 4.7.2, the native debug library, fixed 60 Hz and separate user data. The fixture uses Perimeter's AI field, seed 7451 and four Drifter slots. Perimeter receives no production spawns from this test. The wildlife director creates the bodies. The test controls timing and proximity.

* A dog selected a Drifter through its own sight and decision functions, warned, struck and broke contact without player action. The test then held a threat in place to check the Drifter's human priority, windup, damage, disengagement and proxy reuse.
* Controlled threats exercised JCC sight behind cover, defensive fire, Redline neutrality, scav hostility, pursuit limits and Eidolon checks through a wall. The player tests covered melee, a bullet, a bio spike, a vehicle impact, cabin protection and lethal environmental damage.
* Native scavs passed **54 of 54** checks. Legacy scavs passed **48 of 48**. The six additional native checks cover both patrols' local targeting, release and absence from the native actor registry. Both runs finished without script errors. The fixture waits for projectiles to finish before clearing a shooter.

Run from an imported project with the Linux extension present and a disposable test profile.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
export LH_TEST_TRACE=1 LH_SUITES=wildlife_contacts
LH_LEGACY_SCAVS=0 godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
LH_LEGACY_SCAVS=1 godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
```

## Regression sample and open checks

The native run and a separate pre-wildlife copy each returned **108 of 111** checks in the following sample. The same three assertions failed in both. The squad sharing test reads the legacy `target` field. The hearing test expects the legacy knowledge and investigate state. Running the three selected `ai` and `scav_ai` methods with `LH_LEGACY_SCAVS=1` passed **24 of 24**. Native Redline retaliation, HELIX obstruction and corrosion, infected run-downs, bull bar damage and cabin protection passed in the native sample.

```sh
export LH_SUITES=redline,vehicle_world,ai,scav_ai,helix
export LH_TESTS=native_retaliation,car_at_speed,runovers_kill,bull_bar_trades,infected_claw,scavengers_share,squad_target_drops,hearing_a_gunshot,obstruction_boss_and_corrosion
LH_LEGACY_SCAVS=0 godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
LH_LEGACY_SCAVS=1 LH_SUITES=ai,scav_ai godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
```

The Linux build logged the existing missing latency upscaling extension and navigation bake warnings. These controlled tests leave live encounter frequency, dense patrol costs, multiplayer behavior and presentation in the field open. The environmental test calls the shared receiver directly. It does not measure exposure to individual map hazards. Abstract scav records have no physical target for a wildlife strike.

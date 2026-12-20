# Helicopter flight and risk

The Kestrel should be easy to fly. What makes it dangerous is the world around it: Drifters hear it, scavengers rob it while it is parked, Redline closes the airspace over its posts, weather pushes it around, and losing it is permanent. This page covers what was built, where it lives, how to tune it, and what is still missing.

## Systems at a glance

| Area | What happens | Code | Data (`data/aircraft.json` unless noted) |
|---|---|---|---|
| Simple controls | WASD/Space/Ctrl/Q/E, assisted hover, the mouse moves the camera | `aircraft_flight.gd`, `aircraft_input.gd`, `aircraft_view.gd`, `player.gd` | `flight.simple` |
| Classic controls | The previous cyclic/collective/pedal scheme, still available | same | `flight` |
| Noise | One noise model per aircraft, published through `Stimuli` as `aircraft_<state>` | `aircraft_noise.gd` | `noise` |
| Drifters | Hordes are driven by rotor noise, follow it, and gather at landing sites | `ai/drifters/encounters.gd`, `director.gd`, `population.gd` | `data/drifters.json` `tuning.aircraft` |
| Scavengers | A parked aircraft with no one aboard becomes a loot target | `aircraft_cache.gd`, `ai/scav/scav_director.gd` | `scavs` |
| Redline airspace | Per-post disturbance through six states | `airspace.gd` | `airspace` |
| Weather | Gusts, low-level turbulence, icing, warnings | `aircraft_weather.gd` | `weather` |
| Condition | Five health bands plus destroyed; power, handling, stability, leaks | `aircraft_state.gd`, `aircraft_model.gd`, `aircraft_hud.gd` | `health.bands`, `damage` |
| Hangar | Buying, deploying, abandoning, recovering, permanent loss | `aircraft_hangar.gd`, `core/profile.gd` | `hangar`, `recovery` |
| Raid operations | Placement, flying out, scav watch, what the player last saw | `aircraft_ops.gd`, `aircraft_spawner.gd` | `insertion`, `extraction.<zone>.fly_out` |
| FIELD OS | Aircraft, flight out, restrictions, intercepts, Downed Bird jobs | `aircraft_intel.gd`, `field_os/pages.gd` | `airspace.intercepts` |

## Controls

The default is **simple** (Settings → Controls → Helicopter controls). The scheme is chosen when the player takes a seat.

| Input | Simple | Classic |
|---|---|---|
| Space / Ctrl | Climb / descend. Holding Space with the engine off starts it | Collective |
| W / S | Fly forward / back. The nose pitches to match | Cyclic pitch |
| A / D | Slide left / right. At speed this banks into a coordinated turn | Cyclic roll |
| Q / E | Turn | Pedals |
| Mouse | Camera only. It recentres behind the direction of travel after 2.2 s idle | Cyclic, or free look while held |
| Hold right mouse | Steer pitch and yaw while WASD controls movement | Steer pitch and yaw while A/D control bank |
| 1 / 2, left mouse | Select guns / rockets, then fire selected weapon | Same |
| Left stick / right stick | Move / climb and turn | Same axes |

While aiming, the circle shows the requested direction within the helicopter's pitch limits. The crosshair shows the selected weapon's current aim, including estimated drop for rockets. Release right mouse to resume normal controls.

Let go of everything and the aircraft brakes to a hover and holds its height. Holding a vertical speed and then releasing brakes it first, so the hold height does not overshoot. Near the ground the speed is capped and the descent slows, so a plain hold on Ctrl lands it. The assist row on the HUD reads HOVER, FLYING or LANDED. The pre-flight briefing matches the scheme. Version 3 settings migrations drop old `aircraft_*` bindings, except those for the guns and rockets.

## Noise

The aircraft is put into a state every `noise.interval` seconds and heard at that state's radius:

| State | Radius (m) | When |
|---|---|---|
| startup / spool | 500 / 550 | The engine is starting or winding up |
| ground_idle | 450 | Running on the ground |
| takeoff | 780 | For 6 s after lifting off |
| landing | 760 | Below 20 m and sinking |
| hover | 750 | Ground speed under 6 m/s |
| flight | 650 | Otherwise |
| shutdown / crash | 320 / 1,400 | Single events |
| gun / rocket / explosion | 1,000 / 1,100 / 1,200 | Sent as `gunshot` |

These radii are then adjusted:
- ×1.2 for a noise sustained between 15 and 60 s.
- ×0.8 at altitude (60–450 m above the ground).
- Reduced by rain (−0.15), snow (−0.12) and wind (−0.012 per m/s), with a floor of ×0.6.
- ×1.2 when the aircraft is damaged.

Lingering on the ground or low (the `lure.states`, below `lure.max_agl` = 25 m) also leaves a Drifter lure for 240 s.

## Drifter response

Hordes respond only to noise. Bodies are never spawned, and `pop.conserved()` is tested.
- A horde inside an aircraft noise radius scores the sound as `atten × √(1 − d/r) × gain`.
- It stays driven for up to `drive_s` (30 s), with more frequent and shorter bursts (`burst_chance`, `burst_gap`).
- While it has no target, it keeps homing on the newest position of the moving noise (`follow`).
- Lures within `merge_m` (45 m) merge, up to `lures` (8).
- A migrating or searching horde within `lure_pull_m` (1,400 m) heads for a live lure with chance `lure_chance`. Dormant groups are woken by the same hearing path.

## Scavengers

`AircraftOps` checks each aircraft once a second, and `ScavDirector.watch_aircraft` offers it to the native simulation as a loot target. The target is an `AircraftCache`: a `LootContainer` whose grid *is* the aircraft's hold. Nothing is copied, and what a scav takes ends up in its real pack.

| Rule | Detail |
|---|---|
| When it is a target | Parked: no one aboard, engine off, on the ground and still, with cargo or more than 1 L of fuel |
| Who robs it | Scavs with greed ≥ `greed_min` (0.62), or nerve (bravery × (1 − caution)) ≥ `reckless_min` (0.5). The rest walk up, look and leave (`can_interact` refuses them) |
| Fuel | After taking cargo, a greedy scav fills a jerrycan (`fuel_gasoline`, durability = litres) with chance greed × `siphon_chance` |
| Sabotage | Spite (aggression × (1 − discipline)) ≥ `sabotage_min` gives a `sabotage_chance` of 4–12 % damage, never below 12 % health |
| Abandoning a theft | Someone boarding or starting the engine marks the target in use, and the native AI drops it |
| Fighting over it | The native utility AI's existing loot contention and faction hostility |
| Moving targets | An aircraft flown and parked more than 4 m away is re-registered |
| Hearing aircraft | Scavs hear `aircraft_*` as machinery (kind 5). Weapons fire is a hostile gunshot |

## Redline airspace

`Airspace` listens for aircraft noise and gunfire from aircraft that the player flies or owns. It ignores Redline aircraft and world-event operations. Living Redline records are grouped into posts of `post_cell_m` (220 m). Each post adds `weights[kind] × √(1 − d/listen)` per heard event and starts decaying (`decay_per_s` 0.15) after `decay_delay_s` (20 s) of quiet. A state drops only once the level falls below `fall_fraction` (0.6) of its threshold.

| State | Level | Response |
|---|---|---|
| quiet | 0 | None |
| noticed | 4 | An intercept on FIELD OS |
| tracking | 12 | Up to 2 post members get an `inspect` objective at the place the noise was heard |
| warned | 24 | Airspace declared closed (650 m radius, 10 min), an intercept, a radio warning |
| engaging | 40 | Only if the aircraft is inside a declared area after a warning: raid-wide Redline alert (`raid.redline_alert`) |
| interdiction | 60 | At most once per raid, after 240 s, with a 50 % chance. Starts an existing world-events rotor operation (`overwatch`, else `recon`), under that director's budget |

Radio warnings are uncommon by design: a 0.7 chance, a 150 s cooldown, and the receiver's own spacing apply. A pass at height barely registers (weight 0.3 per second of flight, before the altitude reduction). Hovering near a post, landing, and shooting are what escalate it. The level is never shown to the player. The console command `airspace` prints it for developers.

## Weather and terrain

| Hazard | Effect |
|---|---|
| Gusts | Scale with rain, snow, storm and fog |
| Low-level turbulence | Stronger below 25 m (`flight.low_level_gust`) |
| Icing | Builds slowly in freezing moisture and takes up to `weather.cold.icing_max` of thrust. It clears in dry or warm air |
| HUD warnings | Wind, fog and night warnings appear only below 40 m |
| Rotor wash | The existing particle wash, a fixed budget of 90 particles |

## Condition

| Band | From | Power | Handling | Instability | Fuel leak (× `leak_lpm`) |
|---|---|---|---|---|---|
| Sound | 75 % | 1.0 | 1.0 | 0 | 0 |
| Damaged | 50 % | 1.0 | 0.95 | 0 | 0 |
| Heavily damaged | 25 % | 0.86 | 0.85 | 0.04 | 0.3 |
| Severely damaged | 10 % | 0.74 | 0.74 | 0.1 | 0.6 |
| Critical | 0 % | 0.6 | 0.6 | 0.2 | 1.0 |

Exact values are in `health.bands`.
- **Smoke and fire.** Smoke thickens with each band. Fire appears only at Critical.
- **Warnings.** Each band's `words` appear on the HUD, from "vibration" at Damaged to "land now" at Critical. Occupants hear an urgent tone from Severely damaged on, and for engine failure, the last 6 % of fuel or a doomed aircraft. A softer caution tone sounds for icing and fuel below 15 %.
- **Engine failure.** It happens only from a hit while below `engine_fail_health` (10 %). The chance scales with the hit size (`engine_fail_hit`, minimum `engine_fail_min`). **A healthy aircraft never fails on its own.**
- **Crashes and fuel.** Running dry, crash damage and occupant injury use the existing touchdown and impact code.

## Ownership and recovery

| Item | Cost (scrip) |
|---|---|
| Kestrel | 185,000 |
| Fuel | 22 per litre at the hangar |
| Gun pod belt | 1,800 for 200 rounds at the Arms Dealer, 9 per round for a partial fill |
| Transport conversion or return to the previous fit | 250 per change at the Arms Dealer |
| Deploying | 1,500 (crew and transport) |
| Leaving it in the field | 6,000 |
| Repairs | `repair_cost` |

The MH-6 (LH-6 Kestrel) fires 3,000 rounds per minute across its fitted gun pods. Each pod carries 800 rounds, enough for 16 seconds of trigger time in bursts. Sustained fire overheats a single pod after about 8.7 seconds. The gunship alternates pods and carries 1,600 rounds.

The Arms Dealer offers repeatable four-second belts when a stored aircraft has room. The crew loads each purchase directly into the pods, splitting it across twin guns. A full pod costs 7,200 scrip from empty. In the field, land and stop to reload from carried 7.62 FMJ. Existing saves keep their remaining ammunition.

For an unarmed **six-seat transport**, store the Kestrel and select **Fit unarmed transport benches** at the Arms Dealer. Two cockpit seats remain. Each side gains two outward-facing passenger places in place of the weapon mounts. Board at a bench or switch seats while stationary on the ground. The crew keeps the removed pods and remaining rounds at the hangar for the return refit. A transport acquired without a stored kit receives empty pods on its first armed refit.

The hangar has `max_owned` berths.

1. **Deploying.** Select an aircraft (`hangar select <n>`) and deploy. On the raid's first physics frame the crew sets it down on level, open ground within 250 m of the insertion (`insertion.rings_m`).
   - Where there is none, as on the Woodlands mountain insertions, the player starts at the controls hovering above the trees.
   - That needs `insertion.air_min_fuel_l` of fuel. Otherwise the aircraft stays home and the fee is refunded.
   - The player is told which of these happened.
2. **Flying out.** Climb above 80 m (`extraction.<zone>.fly_out.min_agl`) within 260 m of the map edge, carrying at least 8 L of fuel. A 12 s countdown runs on the HUD, and then the raid ends as extracted. The aircraft goes home with its fuel, damage and cargo. A found Kestrel flown out becomes yours if there is a free berth.
3. **Left in the field.** An aircraft still in one piece stays where it stood, at its condition, fuel and cargo. It must be recovered within `recovery.raids` (3) raids. Each raid that passes:
   - drains 2–10 L of fuel,
   - adds 0–12 % weathering damage,
   - with chance `scav_theft_chance`, lets scavengers take each cargo stack with chance `cargo_loss`.

   Visiting it without flying it out does not reset the clock. FIELD OS shows a **Downed Bird** job with the last known position. Next time you deploy to that map the aircraft is there, asleep until terrain collision has streamed in beneath it.
4. **Destroyed.** A destroyed aircraft is gone. So is one not recovered in time. Nothing is refunded.

Save version 10 stores `aircraft`, `selected_aircraft` and `deployed_aircraft`.

## FIELD OS

The Operations page adds these sections when they have content. Each holds only what the player has witnessed:

- **Aircraft**: condition band, fuel, hold count and last known position. These are as seen from aboard or within 40 m, with the time since.
- **Extraction by air**: available, or what is missing.
- **Known restrictions**: declared areas with the time left, and lapsed areas kept as history.
- **Intercepted transmissions**: the newest 8 Redline lines, with raid time.
- **Downed Bird** jobs: also shown at home, outside raids.

## Developer tools

| Command | Use |
|---|---|
| `hangar list \| buy [type] \| select <n> \| repair <n> \| refuel <n> \| rearm <n> \| scrap <n>` | Manage the stored aircraft. Rearm buys one gun belt at the dealer price. |
| `airspace` | Posts, hidden levels and states, restrictions, intercepts, radio count |
| `heli transport` | Spawn and pilot a fuelled six-seat Kestrel with benches and no weapons |
| `helicopter`, `redline helo`, `events status` | Existing commands |

## Verification

| Run | Result |
|---|---|
| `LH_SUITES=aircraft_world` (hangar lifecycle, abandon, recover, write-off, refund, save round trip, airspace escalation and decay, Drifter lures and conservation, the scav cache, one Woodlands raid with the owned aircraft) | 78 checks, 0 failures |
| `LH_SUITES=aircraft` without `test_woodlands_spawn` (directional takeoff, hover and landing, movement, high-speed turn, no lift without the engine, condition bands, noise states, weather, the classic regressions) | 166 checks, 0 failures |
| `LH_SUITES=profile,profile_migration,dev_console,redline,rocket` | 446 checks, 0 failures |
| `check_compile.gd` | 524 scripts, 0 failures |

`run_tests.gd` takes `LH_TESTS=<substr,...>` to run selected test methods.

## Known limitations

- **No enemy Kestrel pilot.** No AI flies an armed Kestrel against the player. `Aircraft.ai_pilot` is a hook nobody assigns. Interdiction uses the world-events rotor operations, which fly scripted, kinematic paths.
- **No AA vehicles and no aerial boss.** Rocket (Rook) operatives remain the ground-to-air threat.
- **Only Redline responds.** It is the only faction with posts. Scavs react through hearing only.
- **The Redline voice lines are synthesised.** They were generated with Windows speech synthesis (`tools/events/audio.ps1`). The turbine and siren come from `tools/events/sounds.py`. Both conflict with the project's recorded-audio rule. Aircraft warnings reuse `rl_warn`, `rl_last` and `rl_inbound` only when they exist, and are always logged as text. Replace them with recorded CC0/CC-BY lines.
- **Engaging is raid-wide.** It uses the existing `redline_alert`, so all Redline become hostile, not just the post that warned.
- **Aircraft are mapped only in Woodlands.** Everglades has no aircraft sites, fly-out or insertion data yet, so it cannot use aircraft.
- **Drifter hearing is budgeted.** It handles 24 group checks per tick. Under heavy load, a horde can react to the aircraft a tick or two late.

## Remaining issues

- **Hangar access.** The Arms Dealer handles transport conversions and gun pod refills. Aircraft purchases, selection, repairs and refuelling still go through the console. The data and functions are in `AircraftHangar` (`panel_text` is ready for a board).
- **Results screen.** The results screen does not yet show `aircraft_kept`, `aircraft_left`, `aircraft_lost` or `aircraft_fee`.
- **Air insertion.** It is not offered as a choice; it happens only when there is no level ground. Woodlands mountain insertions always use it.
- **Untested.** Long live raids with all systems active, gamepad feel, `LH_SUITES=world_events` and the full 600 s `test_woodlands_spawn` have not been re-run after these changes.

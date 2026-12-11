# Vehicle system: implementation tracker

Spec: the owner's "Vehicle System Implementation Goal" (2026-12-11). Phases run in
order; a phase starts only when the one before it meets its exit requirement.

## Status

| Phase | State |
|---|---|
| 0 Repository audit | Done |
| 1 Greybox driving | Done. Owner said to continue (2026-12-11); no specific handling notes yet |
| 2 Seating and cameras | Done and tested; feel not yet judged by the owner |
| 3 Interactions and access | Done and tested |
| 4 Components, fuel, damage | Done and tested; tuning not yet judged by the owner |
| 5 Cargo, repairs, recovery | Done and tested; not yet played by the owner |
| 6 Environment and infected | Done and tested; tuning not yet judged by the owner |
| 7 Spawning, ownership, extraction | Done and tested; not yet played by the owner |
| 8 Bunker garage | Logic, build data and console done and tested; no graphical panel |
| 9 Customization | Done and tested; mods have no visible geometry, only paint shows |
| 10 Vehicle combat | Done and tested; passenger firing not played, viewmodel stays hidden while seated |
| 11 Final assets | Model brought forward at the owner's request; LODs, damage stages, audio and effects not started |
| 12 Optimization and validation | Not started |

## Phase 0: what to reuse

| Need | Existing system | Adapter needed |
|---|---|---|
| Interaction prompts, timed holds | `Player._update_interaction`: `get_prompt` / `get_interact_time` / `interact`, `interactable` meta, `Interactables` (layer 5) | One interact-point node per door, hood, trunk and so on |
| Player movement | `DPMController` via `Player` | A seated state that stops DPM stepping and disables the capsule |
| Cameras | `DPMView` (first person and chase, boom sweep) | Separate vehicle cameras; `DPMView` is tied to the character |
| Input | `Game.ACTIONS` | `vehicle_*` actions, live only while seated |
| Ground material | `surface` meta on colliders; ids in `data/dpm/surfaces.tres`; river terrain already tags grass, dirt, mud, sand | Vehicle traction table in `data/vehicles.json` |
| Deep water | `WaterBody.submersion` | Engine stall above wading depth |
| Damage | `DamageInfo`, `Hitbox`, `apply_hit(info, hitbox)` from ballistics and infected | Hitbox per component zone |
| Inventory | `InvGrid` (`allow_bulky`), `ItemDB`, `data/items.json` | Weight-limited vehicle grid; new component and fuel items |
| Sound to AI | `Stimuli.emit`; `Infected.on_stimulus` wakes sleepers | New kinds `engine`, `horn`; add loud ones to `RaidTracker.LOUD` |
| Temperature | `ThermalWorld`, `ThermalVolume`, `ThermalBody` | Cabin as a moving volume |
| Extraction | `ExtractionPoint` (signal, countdown, noise), `Raid.extract` | Vehicle variant with the extra conditions |
| Persistence | `Profile` (save v7), `SaveMigration`, `apply_raid_result` | Save v8 `vehicles` block, resolved inside `apply_raid_result` |
| Garage | `BuildService`, `BuildCaps`, `data/build/` | Garage room and equipment as build data |
| Audio | `Sfx`, `tools/audio/build_sfx.py` (recorded sources only) | Vehicle recordings with credits |
| Scripted maps | `MapPiece` markers, `Raid` zone `match` blocks | `MapVehicleSpawn` / insertion / extraction pieces |

Nothing in the project models vehicles, fuel types or a garage today. Items have no
gasoline or diesel. Keys exist as items (`key_*`), so vehicle keys can follow them.

## Structure

```
data/vehicles.json              definitions, surface traction, seats, hull, interaction points, model nodes
scripts/vehicle/vehicle_db.gd   loads and validates definitions
scripts/vehicle/vehicle.gd      RigidBody3D: mass, openings, seats, exit finding
scripts/vehicle/vehicle_drive.gd   suspension, tyres, engine, gearbox (no presentation)
scripts/vehicle/vehicle_input.gd   one tick of driver intent
scripts/vehicle/vehicle_model.gd   draws the GLB: wheels, panels, glass, steering, dashboard, lamps
scripts/vehicle/vehicle_view.gd    seated first and third person cameras, minimal text
scripts/vehicle/vehicle_access.gd  locks, keys, ignition authorization
scripts/vehicle/vehicle_interact_point.gd   doors, hood, tailgate, fuel cap, cargo
scripts/vehicle/vehicle_state.gd   components, fuel, battery, heat, wear, damage (no presentation)
scripts/vehicle/vehicle_service.gd   fit, remove, repair, refuel (field or garage)
scripts/vehicle/vehicle_part_point.gd   one aim point per component
scripts/player/player.gd        board / change_seat / leave_vehicle, seated tick
assets/vehicles/suv/suv.glb     built by tools/vehicles/suv/suv.py
tools/vehicles/test_drive.tscn  greybox course, playable
tests/test_vehicle.gd           physics
tests/test_vehicle_use.gd       model parts, aiming, seating, cameras, access
tests/test_vehicle_parts.gd     components, resources, damage, cargo, repairs, recovery
```

A new vehicle is a new entry in `data/vehicles.json` and a GLB whose nodes it names.

## Decisions

1. **Single-player.** The driving code takes a `VehicleInput` and holds no
   presentation, matching how thermal and DPM are split. Nothing else is built for
   networking.
2. **Definitions are JSON** under `data/`, like items and props.
3. **Collision:** the body is on layer 1 (`world`) so bullets, sight lines and the
   player treat it as solid. Navmesh baking parses static colliders only, so a
   rigid body is not baked in.
4. **Everglades is the only production map for vehicles** (Everglades First). No
   other map declares support. Production maps are untouched until Phase 7.

5. **Components are slots on the definition** (`slots` in `data/vehicles.json`), 25 on
   the SUV. Categories, condition curves and service rules are the top-level `parts`
   block. Effects step with the five condition bands, so they can be predicted.
6. **Spare parts are ordinary items** (category `vehicle`) with a `vehicle_part` block
   for compatibility (type, size, class, fuel). Condition travels in the stack's
   `durability`, a battery's charge in `battery`, a jerrycan's litres in `durability`.
7. **Field or garage** is an argument to `VehicleService`. The garage rules exist and are
   tested; nothing calls them until Phase 8.

## Risks and constraints

- Everglades has narrow footbridges and river crossings. The highway is the only
  obvious wide route. Route widths need checking before Phase 7.
- The Everglades generator overwrites its scenes, so vehicle markers must live in
  the generator or in a node it keeps.
- Any map geometry change needs `Zone.GEOMETRY_VERSION` bumped.
- Item ids `rifle_m4`, `rifle_m16`, `ammo_556` stay unused.
- Quitting mid-raid resolves as MIA: a deployed vehicle must be lost on that path too.
- The player's interaction ray, `DPMEnv` ledge search and infected targeting all
  assume characters and static world; each needs a check when seating lands.
- Godot reads a node name ending `_wheel` as a physics wheel on import; the steering
  wheel node is `Steering`.

## Test strategy

- `tests/test_vehicle.gd`: headless physics scenarios with scripted input.
- `tools/vehicles/test_drive.tscn`: hands-on driving, for the judgments a test cannot make.
- `check_compile.gd` after edits; the full suite at each phase boundary.

## Phase 1: driving controller choice

Both candidates ran the same headless scenarios with the SUV's numbers (2026-12-11).
The `VehicleBody3D` side was a quick, lightly tuned prototype, since discarded.

| Scenario | Ray-sprung rigid body | VehicleBody3D |
|---|---|---|
| Ride height error at rest | 0.000 m | -0.029 m |
| Creep, handbrake on 14°, 5 s | 0.012 m | 0.100 m |
| 0-60 km/h | 5.2 s | 6.7 s |
| Peak vertical speed over bumps | 0.58 m/s | 1.30 m/s |
| Ice: 8 s throttle, then stop | 28 km/h, 32.7 m | 64 km/h, 16.3 m |

**Chosen: ray-sprung rigid body** (`vehicle_drive.gd`). The deciding point is surface
traction: lowering `wheel_friction_slip` did not make the built-in vehicle lose grip
on ice. Per-wheel surface, tyre condition and damper condition are also direct here.

Behaviour worth knowing:
- Steering lock narrows with speed to what the tyres can hold, so keyboard input
  does not spin the car.
- The off-road limit (45 km/h) applies when two or more wheels are on `offroad`
  surfaces. It is a governor, set in data.
- `asphalt`, `wet_asphalt` and `ice` are new surface ids in the vehicle table only.
  No map uses them yet, and the Everglades road surface needs checking in Phase 7.

## Model

The owner asked for the Jeep Cherokee SUV model. No such model file exists on the
machine, only listing pictures; `tools/vehicles/suv/suv.py` (made earlier the same day)
models that vehicle, so it is the source. It was extended with separate doors, glass,
hood, tailgate and fuel flap, an interior, dashboard needles and an engine bay: about
6,200 triangles, under the spec's 11,700-19,500 for a finished LOD0. Credits and the
note on the seven-slot grille are in `assets/vehicles/CREDITS.md`.

## Controls in a vehicle

W/S/A/D drive, Space handbrake, K ignition (hold to bypass), L headlights, H camera,
C next seat, wheel chase distance, F get out. On foot: F on a door, hood, tailgate or
fuel cap; sprint held gives the other action (break the window, shut the door).

To try it in a raid, open the console and run `vehicle` (or `vehicle locked`).

## Components, fuel and damage (Phase 4)

- Condition affects: engine and gearbox pull, shift and start time; brakes; each tyre's
  grip and ride height; each strut's spring and damping; radiator cooling; fuel leaks;
  lamp brightness; crash injury through doors and chassis. A broken door hangs open.
- Fuel burns at the spec's reference rates (idle 0.08, road 0.35, rough 0.55, laden
  0.8 L/min). At those rates 60 L lasts far longer than a raid, so scarcity has to come
  from low spawn fuel (Phase 7).
- Crashes are read from sudden speed changes and damage the face that was struck.
  Bullets damage whatever box in `damage.hit_boxes` they land in.
- Overheating comes from load and a poor radiator. Ambient is fixed at 16 C until Phase 6.
- Wear never takes a part below critical (5%); only damage breaks things.

## Cargo, repairs and recovery (Phase 5)

- Cargo: 12 x 10 grid, 250 kg, bulky items allowed, opened at the tailgate in the normal
  inventory screen. Bags stowed there count against the same limit.
- Work on a part: aim at it and hold F (fit, replace or repair, whichever is the better
  job); hold sprint and F to take it off. Engine bay parts need the hood up.
- In a raid: swap wheels, battery, windows and lamps; patch tyres, radiator, tank, brakes,
  struts, doors, engine and chassis up to a limit. Everything else needs the garage.
- Recovery: with a Recovery Winch, aim at a rolled or hung-up car and hold F. It is set
  down where it lay or just beside it, never through walls, and it is loud.

Console: `vehicle kit` (tools and spares), `vehicle status`, `vehicle fuel 3`,
`vehicle damage tire_fl 100` (or `all 50`).

## Environment and infected (Phase 6)

- Weather comes from the raid's `ThermalWorld` once a second (`Vehicle.set_weather`). Rain above
  `world.rain_min` scales hard-surface grip by `world.rain_grip`; soft ground is unaffected.
- The cabin (`cabin_seal`, `apply_cabin`) shelters the seated player from rain, snow and wind and
  holds its own air, warmed by the running engine. Open doors and missing panes let the weather in.
  `PlayerThermal` applies it after sampling the world.
- A running engine emits `engine` stimuli every 1.5 s, 14 m idle to 58 m flat out, louder when the
  engine is worn; the horn (Enter) emits `horn` at 75 m. Both are in `RaidTracker.LOUD`.
- Infected within the car's path at speed are run down (`Vehicle._ram`): damage by speed, knock-back,
  a little damage and speed lost to the car. Infected blows at a seated player land on the car
  (`Infected.melee` to `Vehicle.take_melee`); only an open door or empty window frame lets any through.
- Numbers are all in the `world` block of `data/vehicles.json`.

## Spawning, ownership and extraction (Phase 7)

- `VehicleSpawner.roll` is pure data from the raid number: 2 to 4 vehicles of the 7 highway sites
  in `spawns.everglades`, low fuel (4 to 35 percent), worn parts, some missing batteries, about half
  locked (a key lies beside some), some wrecks, sometimes a fuel can in the back. Sites that are not
  on level, dry, clear ground are skipped at raid start. `MapVehicleSpawn` adds sites in scenes.
  Test raids spawn none unless `conditions.vehicles` is set.
- The two highway roadblock exits have `vehicle_ok`. A driver who pulls up in the zone and stops calls
  the extraction without leaving the seat; the vehicle leaves with them if it is not wrecked, tipped or
  empty (`ExtractionPoint.vehicle_blocker`).
- Save v8: `Profile.vehicles`, `selected_vehicle`, `deployed_vehicle`. A vehicle that comes out is kept
  (a free bay is needed, otherwise it is lost and the results say so). The one taken out is lost if the
  player dies, goes MIA, or leaves it behind. The choice is saved before the raid starts, so quitting
  mid-raid loses it too.

## Garage (Phase 8)

- One bay from the start; each finished Garage Dispatch Desk (`garage_bay`, built like other furniture)
  adds one, up to four. Overhauls, refuelling, modifications and paint need a desk.
- Overhaul: mends every fitted part for scrip by wear (150 per part-equivalent); missing parts stay
  missing. Refuel draws fuel cans from the stash and containers. All in `VehicleGarage`.
- Console: `garage list|select|overhaul|refuel|mod|paint|scrap|store`. The desk's panel lists the
  vehicles. No graphical garage screen yet.
- The chosen vehicle is set down near the insertion point at raid start (`VehicleSpawner.bring_own`).

## Customization (Phase 9)

- Six mods in `mods` (one per category): bull bar, door armour, window mesh, roof rack, off-road kit,
  auxiliary tank. Effects are data (`effects`), costs are materials from the stash. Paint: five colours,
  applied to the GLB's `Paint` surfaces. Mods are saved with the vehicle and not shown on the model.

## Vehicle combat (Phase 10)

- A passenger may fire from a seat whose window is gone or door is open (`firing_blocker`); the car
  does not block its occupant's own shots. Rounds that land on an empty window frame reach whoever sits
  behind it; intact glass is stopped (and breaks). Bullets damage components by where they land.
- Ramming is Phase 6's `_ram`; a bull bar makes it hit harder and cost the car less.
- Not done: mounted weapons, and no scavenger behaviour specific to vehicles.

## Known gaps

- Third person shows empty seats: there is no seated character pose yet.
- No smoke, damaged meshes or failure sounds; a hurt car looks the same apart from
  broken glass, dead lamps, flat or missing wheels and hanging or missing doors (Phase 11).
- Spare parts, fuel and vehicle tools are in no loot table yet (fuel arrives only in found cars' cargo).
- Removed engine, battery and the like are not shown missing in the engine bay (Phase 11).
- A car bogged with all four wheels on the ground does not offer winching.
- No engine, tyre or horn audio. The project uses recordings only and none are sourced.
  The horn makes the noise stimulus only.
- Lock picks and the bypass kit exist as items but are not in any loot table (Phase 7).
- Scavengers do not treat a seated player differently. Infected do (Phase 6).
- No joypad bindings for driving.

## Validation log

- 2026-12-11 `test_vehicle`: 71 checks, 0 failures (rest and park, slope parking,
  engine start, acceleration and top speed, braking, reverse, handbrake turn,
  steering, dive/squat/roll/settle, surfaces, cargo, airborne, bumps, wall,
  18° climb, rollover, water stall).
- 2026-12-11 `vehicle, compile, build, build_ui, build_world, ui, dev_console`:
  881 checks, 0 failures. `check_compile.gd`: 342 scripts, 0 failures.
- 2026-12-11 test scene rendered and inspected.
- Not tested: real keyboard feel, joypad (no vehicle bindings yet), frame cost with
  several vehicles.
- Full-suite failures that predate this work (baseline run before the code was
  added): `test_raid` and `test_map_scene` scavenger counts, `test_ai` brute charge,
  `test_reliability` rifle_galil, `test_thermal_scenarios` performance, `test_props`
  shutters and window, `test_layouts` Everglades rooms.


- 2026-12-11 `dev_console, vehicle`: 102 checks, 0 failures. Added the `vehicle [id|exit]` console command and seated state (`Player.board` / `leave_vehicle`, `Vehicle.driver_seat` / `exit_point`). `weapons, dpm, raid`: 1263 checks, 1 failure (`test_raid` scavenger count, pre-existing). `check_compile.gd`: 342 scripts, 0 failures. Not tested: real keyboard feel, the seated view in a render, third-person while seated (forced to first person).
- 2026-12-11 `vehicle, vehicle_use, dev_console`: 230 checks, 0 failures. Seat and chase
  views rendered and inspected. Not tested: real keyboard and mouse feel.

- 2026-12-11 `vehicle_world`: 5,214 checks, 0 failures (weather and grip, cabin, noise, ramming, claws,
  rolled spawns, placement on the real Everglades scene, extraction rules, ownership through save v8,
  garage work, mods, paint, passenger fire and glass). Not tested: a full drive to a roadblock, real
  keyboard feel, firing from a seat with a visible weapon, the desk in the bunker UI.

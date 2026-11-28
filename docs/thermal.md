# Thermal simulation

Temperature is a property of the world in Last Haul. Weather, rooms, machines, clothing, weapons, items, the player's body and the infected all read from one simulation. All tuning lives in `data/thermal.json`, and thermal adaptations live in `data/helix.json`.

## How it runs

`ThermalWorld` is a child of the raid and advances on a fixed 4 Hz step, independent of frame rate. Everything exchanges heat with the same closed-form equation, so it stays stable at any step size:

```
T = Tenv + (T0 - Tenv) * exp(-dt / tau)
```

| Update | Rate |
|---|---|
| World, player body, moisture, needs | 4 Hz |
| Indoor air volumes | 1 Hz, in rotating slices |
| Weapons and carried items | 1 Hz |
| Each infected | 1 Hz, spread across four ticks |

Simulation code holds no presentation and takes its randomness as an input, so a future co-op host could own it. There is no netcode.

## World

- **Climate** (`climate.gd`) is rolled from the raid number with its own RNG, so it never shifts loot or spawns. It follows a day curve, a trend, gusts and a weather front.
- **Volumes** (`thermal_volume.gd`) are rooms and building shells whose air lags the outside. Open doors and wind raise exposure.
- **Sources and machines** (`thermal_source.gd`, `thermal_machine.gd`) heat or cool nearby air. Walls reduce their reach.
- **Standing water** comes from flooded rooms. It soaks clothing and pulls heat out quickly.

### Machines and power

Rooms get machines by kind through `machines.rooms`, so new buildings need no extra code.

| Machine | Found in | Effect |
|---|---|---|
| Walk-in Refrigeration | Cold rooms | Holds the room near 3°C while powered |
| Server Room Cooling | Server rooms | Holds 16°C. Powered racks overheat the room if it's off |
| Ventilation Fan | Isolation rooms | Pulls outside air through the building. Powering it down seals the building |
| Wall Heater | Break rooms, some offices | Warms the room while powered |
| Backup Power Unit | Some supply rooms | Powers one building on limited fuel |
| Yard Generator | Utility yard | Powers the campus on limited fuel. Very loud |
| Campfire | Survivor camps | Warms the area and needs no power |

The switchgear restores the grid. Running machines emit `machinery` stimuli, so power and warmth attract infected.

## Player

`ThermalBody` is a watt-based heat balance: metabolism, shivering, dry loss, sweat and evaporation, limited by a regulation capacity. Effects scale smoothly with severity. Only the critical bands (below 30°C or above 40°C) deal damage.

Clothing has insulation, ventilation, water resistance, retention, coverage and its own moisture. Rain soaks from the outside in, and sweat from the inside out.

Hunger and thirst apply graded penalties and never kill directly. The settlement provides a free ration floor.

## Weapons and items

`Reliability` is the single malfunction framework. Stoppage chance depends on weapon temperature, fouling, lubricant, moisture and ammunition temperature. Weapons have individual profiles in `reliability.weapons`.

Items only have thermal behavior if data gives them a class. Bad storage lowers potency down to a floor or makes an item temporarily unusable, and never destroys it. Thermal cases slow temperature change, and a powered cooler holds its setpoint until its charge runs out.

## Infection and adaptations

Infection stages raise baseline temperature and metabolism and reduce heat dissipation. The four thermal families are **passive while slotted**. They need the normal infection tier, switch off under suppression, and add slow HELIX growth while working.

| Family | Benefit | Cost |
|---|---|---|
| Cold Adaptation | Cold tolerance, retains heat | Overheats sooner, sweats less |
| Thermal Regulation | Holds core temperature in both directions | Hunger, thirst, reduced stamina at higher tiers |
| Metabolic Surge | More body heat, faster stamina recovery | Heavy hunger and thirst, lower heat tolerance |
| Heat Dissipation | Sheds heat, higher heat tolerance | Punished by cold, heavy thirst |

## Infected

Each infected tracks one tissue temperature (`infected_thermal.gd`). Cold and overheating reduce speed and senses, including Brute charges and Stalker lunges. Tolerances differ per archetype. When calm, a stressed infected may walk to a reachable warmer or cooler spot and stay for a while. Any disturbance interrupts this.

## Debug tools

In debug builds, **F4** opens the thermal panel. It can set climate, spawn heat or cold, change body temperature, moisture, infection and insulation, change weapon temperature, force malfunctions and control power and machines. It also shows exchange rates and draws volumes and sources in the world.

## Tests

`test_thermal`, `test_survival`, `test_reliability`, `test_items_thermal`, `test_thermal_infection`, `test_machines` and `test_thermal_scenarios` cover the simulation. Screenshot flags `1`, `2`, `3` and `4` force rain, snow, heat and frost.

## Known limits

- Balance values come from automated scenarios and still need playtesting.
- There is no recorded shivering sound yet. Cold is conveyed through visuals, the HUD and the heartbeat.
- A building's shell volume is a bounding box, so it can over-cover courtyards in L-shaped buildings.
- There is no third-person player model, so clothing doesn't visibly darken when wet. Wetness shows on the HUD.

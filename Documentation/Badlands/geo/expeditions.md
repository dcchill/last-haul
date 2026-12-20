# Badlands radio stations and raid checks

[Migration audit](migration.md) · [Survey and district plan](plan.html) · [Map tests](availability.txt) · [Route and settlement log](expeditions.txt) · [Inspection log](radios.txt)

## Which radio to use

The first four returns remain 10 m left of their insertion, outside the 5 m hold zone. Four additional radios let players finish a circuit without retracing it. All eight are available on foot without keys, payment or weather restrictions. The 1.6 s signal starts a noisy 10 s hold. Leaving the zone cancels it. A driver at 8 km/h or less can use the five vehicle stations with an upright, intact vehicle and at least 0.5 L of fuel. An aircraft must use the existing perimeter fly-out. No station accepts an aircraft. The [aircraft rules](../../../data/aircraft.json) specify an 80 m minimum height above ground, a 260 m edge band, 8 L of fuel and a 12 s countdown.

The distance in each approach is the Godot navigation path from the named district center. The last column gives a second destination if the approach is occupied. Coordinates are world metres, with X east, Y up, Z south. Clearance measures horizontal distance from the radio to the cordon. Cover references are staging landmarks. Ballistic protection and sightlines from every angle still need player review.

| Station | X, Y, Z | Cordon | Vehicle | Entry and staging | Fallback |
|---|---|---:|---|---|---|
| 01 [Ellis Command Court](radios/return_ellis_apron_day.jpg) | −330, 34.278, 298 | 1,688 m | Yes | Travel 118 m south from Ellis AFB. Stage by the divider 19 m west near the perimeter wall or approach from transport. Check for West JCC watch. | Leave the court for 02 via Last Chance. |
| 02 [Filter Road](radios/return_ellis_fan_day.jpg) | −430, 15.689, −1205 | 805 m | Yes | Walk 125 m south from Water Treatment. The lab and pump lanes converge near salvage 23 m northwest. The bypass rocks are southwest. | Follow the northern utility road to 06. |
| 03 [Isolation Approach](radios/return_ellis_ridge_day.jpg) | 1490, 26.516, 250 | 603 m | Yes | Go 140 m west from Site 09. The checkpoint 13 m north and the guard post frame the high-risk Redline approach. | Turn north for 07 on foot. |
| 04 [Mercy Commons](radios/return_ellis_basin_day.jpg) | −1360, 39.592, −448 | 707 m | Yes | Leave Mercy Springs south for 112 m. Cross from the trailers on the northwest side or use the wreck 22 m southwest from the Orchard road. | Break west to 05. |
| 05 [Wash Crossing](radios/wash_gate_day.jpg) | −1840, 43.760, −290 | 213 m | No | From Mercy travel 605 m west and south to the dry wash, or enter from the Orchard side. A divider sits 20 m east and a rock stands 24 m northwest. | Return east to 04. |
| 06 [North Freight](radios/north_freight_day.jpg) | −1030, 16.162, −1830 | 208 m | No | Follow the haul road 632 m from Freight Depot or arrive from Sunfield. Check salvage 18 m south and a wreck 28 m northeast. | Turn southeast to 02. |
| 07 [Relay Spur](radios/relay_spur_day.jpg) | 1600, 26.061, −678 | 425 m | No | Drop 177 m along the road south from Summit Relay or come north from processing. A divider 24 m northwest faces the rock 28 m southeast. | Follow the east road to 03. |
| 08 [South Haul](radios/haul_gate_day.jpg) | −160, 42.654, 1840 | 233 m | Yes | Drive 852 m southeast from Blackrock Quarry or come west from the salvage yard. Pull in between a wreck 23 m southeast and salvage 25 m northwest. | Take the northbound route to 01. |

## Route estimates in minutes

The expedition scene queried 182 directed paths between the 14 district centers and 144 paths from all districts and insertions to the radios. [Raw distances in metres](expeditions.txt) use the district and station order shown below. Each endpoint had to land within 1 m of its target. Divide by 204 m/min at the default 3.4 m/s walk speed. Times exclude combat, searching, stamina, surface effects, vehicle handling and signaling. The longest district-to-radio path was 4,723 m from the Boneyard to Wash Crossing. Some hub-to-hub paths double back along the authored roads. Off-road foot travel may be shorter.

| Start | 01 | 02 | 03 | 04 | 05 | 06 | 07 | 08 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Ellis AFB | 0.6 | 6.9 | 17.3 | 7.8 | 8.6 | 11.5 | 14.5 | 9.7 |
| Mercy Springs | 7.9 | 7.3 | 18.8 | 0.5 | 3.0 | 7.7 | 15.9 | 14.7 |
| Orchard Exchange | 5.4 | 10.5 | 21.9 | 2.9 | 3.3 | 11.2 | 19.0 | 11.2 |
| Freight Depot | 11.5 | 4.0 | 18.6 | 5.5 | 7.6 | 3.1 | 15.7 | 19.7 |
| The Boneyard | 17.8 | 17.5 | 4.9 | 21.4 | 23.2 | 21.5 | 9.4 | 8.7 |
| Sunfield | 11.2 | 3.7 | 14.5 | 11.2 | 13.9 | 5.2 | 10.8 | 20.2 |
| Water Treatment | 8.1 | 0.6 | 14.9 | 8.2 | 10.9 | 4.3 | 12.0 | 17.2 |
| Last Chance | 4.3 | 3.2 | 14.3 | 4.7 | 7.4 | 7.8 | 11.5 | 13.4 |
| Blackrock Quarry | 5.2 | 12.8 | 17.7 | 10.3 | 10.5 | 17.4 | 19.8 | 4.2 |
| Eidolon Site 09 | 18.2 | 15.9 | 0.7 | 19.8 | 22.4 | 19.8 | 5.7 | 13.4 |
| Summit Relay | 13.8 | 11.5 | 5.9 | 15.3 | 18.0 | 15.4 | 0.9 | 19.0 |
| Quarantine Processing | 13.8 | 11.5 | 4.0 | 15.3 | 18.0 | 15.4 | 3.7 | 15.1 |
| Proving Grounds | 10.1 | 7.8 | 7.7 | 11.7 | 14.4 | 11.7 | 4.5 | 18.8 |
| Camp Haven | 8.3 | 14.0 | 21.6 | 6.5 | 6.8 | 14.8 | 22.6 | 8.1 |
| ellis_apron | 0.05 | 7.6 | 17.5 | 7.9 | 8.7 | 12.2 | 14.6 | 9.1 |
| ellis_fan | 7.5 | 0.05 | 15.1 | 7.6 | 10.3 | 4.6 | 12.2 | 16.6 |
| ellis_ridge | 17.5 | 15.2 | 0.05 | 19.1 | 21.8 | 19.1 | 5.0 | 13.6 |
| ellis_basin | 7.9 | 7.6 | 19.0 | 0.05 | 3.1 | 8.3 | 16.2 | 14.2 |

## Four live raids on one isolated profile

The [test scene](../../../tools/maps/badlands/expeditions.gd) creates a separate save for the process, rolls each raid, fixes the insertion, time and weather and uses the normal player, HUD, inventory and settlement code. It walks away from the spawn, measures each route, moves the player to the final metre of each approach and checks standing reach. The test calls most interactions directly. It opens the field records and courier container, transfers a found-in-raid item into the loadout, checks the hold at halfway and advances the countdown to settlement. After each extraction it reloads the profile and checks the destination, physical recovery and saved FIELD OS copies.

| Deployment | Records and cargo | Exit | Path | Walking estimate |
|---|---|---|---:|---:|
| Command · clear day | Sunfield and command desks, West orders | 08 | 6,447 m | 31.61 min |
| Filter · clear dusk | Proving Grounds, prototype | 06 | 3,938 m | 19.30 min |
| Isolation · daytime fog | Site 09, Eidolon data | 07 | 1,493 m | 7.32 min |
| Mercy · clear day | Mercy Springs, Ellis records | 05 | 735 m | 3.60 min |

All 441 expedition checks and 199 map availability checks passed. Map tests cover the return order, station visibility in FIELD OS, vehicle eligibility, out-of-zone cancellation, dry footing, six SUV bays, two helicopter parking positions and a simulated pre-migration save. Continuous movement, manual aiming, combat, a driven departure and the return screen still require playtesting.

### Third-person search at Mercy Springs

The first round opened all four containers in first person. In third person, the Mercy driver's suitcase accepted a search but then refused to open its inventory. At three camera angles the sightline check treated the suitcase's own solid body as an obstruction. The Badlands container setup now links each prop's solid body to its existing search trigger. The physical collision remains in place.

A separate headless replay started on a fresh profile and aimed from 2.23 m eye distance. Holding the interaction action opened the spatial inventory with the third-person camera active. A temporary solid halfway to the suitcase blocked the sightline, and removing it restored access. The expedition scene now repeats the obstruction and third-person search at Mercy. Other couriers get first-person interaction and sightline checks. Camera composition across every room and angle remains unverified.

## Station inspection

The [48 views](radios/) use Forward+ High at 960 × 540 and 1.68 m eye height. Each row follows station order. The columns show clear day, near inspection, dusk, fog, flashlight at night and screen post-effects disabled. The unobstructed inspection uses a separate camera, no HUD and a copy of the player flashlight. The 99 checks cover deployment, camera footing and image writes. Inspection shows the visor, aerial and clearance markers distinguish station families. The vehicle line is small from 7 m, especially against the sun. Approach within the painted dashes to read it. The first four return lanes vary in exposure and the dry open ground at Filter offers little nearby concealment.

[![Eight station views across six lighting and inspection conditions](radios/sheet.jpg)](radios/sheet.jpg)

## Reproduce from the project root

Use Godot 4.7.2 after asset import and the Badlands bake. The last command requires a graphics device. Each command writes its own log.

```powershell
$review = (Resolve-Path Documentation/Badlands/geo).Path
$env:LH_SUITES = 'map_availability'
godot --headless --path . --log-file "$review/availability.txt" res://tests/test_runner.tscn
godot --headless --path . --log-file "$review/expeditions.txt" res://tools/maps/badlands/expeditions.tscn
godot --path . --resolution 960x540 --disable-vsync --audio-driver Dummy --log-file "$review/radios.txt" res://tools/maps/badlands/expeditions.tscn -- "$review/radios"
```

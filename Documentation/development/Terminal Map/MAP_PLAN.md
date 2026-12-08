# Shipping Terminal map plan

> **Frozen 2026-12-07.** Preserve this map, Collector, lore and remaining plans. No Terminal-specific production; shared compatibility fixes and internal testing remain allowed. See [current policy/roadmap](../../MAP_DEVELOPMENT_STATUS.md).


## Rules for Claude
- Build only the stage asked for, then stop.
- Use simple placeholder boxes unless a stage says otherwise.
- Put all positions and sizes in one data file so they are easy to tweak.
- Ask before guessing anything listed under "Open questions".
- Attach or open the sketch (terminal_plans.png) only if this file is unclear.

## Coordinates
Pixels from the sketch, origin top-left, x = east, y = south (Godot +Z).
Format: x1,y1 to x2,y2. Values are approximate.
Scale: METERS_PER_PIXEL = 0.25 (highway about 20 m wide; map about 460 m wide).

## Layout
Ground
- Forest (grass): x 100-1850, y 105-665. Dark tree border follows its irregular north edge (trace from sketch).
- Port pavement: x 0-1850, y 665-1135 east side; west side extends to y 1448.
- Coastline: (0,1448) > (837,1448) > (1150,1135) > (1850,1135). South of it is water.

Roads
- Highway (east-west, 4 lanes): x 797-1793, y 27-106
- Access road (north-south): x 1055-1115, y 106-665
- Port north street: y 684-737, x 100-1850
- Port middle street: y 920-980, x 100-1850
- West cross street: x 485-545, y 737-1365
- Gate street: x 1054-1113, y 684-1060
- Diagonal: (1085,1065) to (795,1365)
- South street: x 100-795, y 1335-1395
- East cross street: x 1495-1537, y 684-980

Buildings and props
- Warehouse A: 564,764 to 1039,894
- Warehouse B: 1120,758 to 1468,899
- Collectors Base: 132,1021 to 387,1191
- Containers 1: 120,765 to 465,893
- Containers 2: 141,1227 to 384,1303
- Containers 3 (T shape): 585,1018 to 972,1090 plus 593,1090 to 754,1308
- South boat: 293,1459 to 870,1558
- East boat: 1166,1154 to 1808,1253 (centered on the east fence, half on each side)

Barriers
- North fence: y 665-685, x 100-1850
- Customs Gate: 1029,659 to 1146,687
- East fence: x 1480-1495, y 684-1142
- Crashed train: curved line (102,437) > (73,860) > (95,1160) > (72,1397)
- Crashed cars: diagonal rows at (875,35)-(833,95) and (1708,32)-(1725,77)

Extracts
- Highway west: about 860,33 to 947,95
- West gate: 99,917 to 132,990
- Helipad on east boat: center 1735,1205

## Stages
- [x] 1. Ground, water, coastline, roads
- [x] 2. Barriers, gate, tree border (with collision)
- [x] 3. Warehouses, base, containers, boats as blockout boxes
- [x] 4. Extract zones and player spawns
- [x] 5. Walk test: fix scale, sightlines, gaps in barriers
- [x] 6. Replace blockouts with real models, one type at a time
- [x] 7. Loot, enemies, lighting

## Decisions
- Ramps lead onto both ships.
- East boat has one ramp only, on the west side of the east fence.
- Helipad is on the far (east) side of the east boat.
- Ground east of the east fence is scenery only (no player access).
- The whole east boat deck is playable, including the helipad past the fence line.
- Area north of the north fence (forest, highway) is playable.
- Customs Gate is open.
- Player spawns: highway, south boat (no helipad), or forest.
- Barriers are too high to climb.
- The quay is too high to climb from the water everywhere except at ladders, so swimming is undesirable.
- An invisible wall bounds the map (for now).
- The crashed train closes the gap between its south end and the water.
- The highway continues into the distance past the crashed cars.

- Both warehouses and the Collectors Base are enterable (answered for stage 3).
- Ramps: the south boat's is at sketch x 515 (the axis of the west cross street), the east boat's at x 1400. I chose both; edit RAMPS in layout.gd.
- The Collectors Base is the Collector's container fortress (see collectors_base.png), not the plain block the sketch shows.

## Open questions
None at the moment.

## Progress notes

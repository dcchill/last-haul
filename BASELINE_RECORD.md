# EIDOLON HEADQUARTERS BASEMENT — BASELINE RECORD (Phase One)

**Source scene:** `res://scenes/maps/eidolon/buildings/sub.tscn`
**Generator source:** `res://tools/maps/eidolon/specs.gd` (`_sub()` function)
**Building offset:** World position (32.4, 59.1) at y = -8 (one underground level)
**Total rooms:** 34
**Total objects:** 1089
**Total doors:** 74

---

## Room Inventory

| # | Room ID | Archetype (recipe) | Size (m) | World Origin (x,z) | Doors | Objects | Thermal |
|---|---------|-------------------|----------|-------------------|-------|---------|---------|
| 1 | L0CoolW | cooling | 64.0 x 44.4 | (86.0, 81.3) | 2 | 45 | — |
| 2 | L0CoolE | cooling | 64.0 x 44.4 | (150.0, 81.3) | 2 | 51 | — |
| 3 | L0WestCorr | flooded | 23.1 x 48.6 | (91.65, 127.8) | 2 | 13 | — |
| 4 | L0Cross | flooded | 42.9 x 21.3 | (101.55, 162.75) | 4 | 19 | — |
| 5 | L0Nook | storage | 26.1 x 21.3 | (67.05, 162.75) | 1 | 20 | storage |
| 6 | L0Crawl | crawlway | 1.8 x 25.5 | (88.3, 186.15) | 2 | 2 | — |
| 7 | L0DepotW | nest | 39.6 x 57.6 | (52.2, 227.7) | 1 | 48 | — |
| 8 | L0DepotE | nest | 40.2 x 57.6 | (92.1, 227.7) | 4 | 36 | — |
| 9 | L0NorthLeg | flooded | 15.9 x 22.5 | (74.55, 267.75) | 2 | 7 | — |
| 10 | L0Corner | flooded | 15.9 x 15.9 | (74.55, 286.95) | 2 | 6 | — |
| 11 | L0RampW | flooded | 63.5 x 15.9 | (114.25, 286.95) | 2 | 16 | — |
| 12 | L0RampE | service | 63.7 x 15.9 | (177.85, 286.95) | 1 | 17 | — |
| 13 | L0CoreW | core | 49.0 x 79.2 | (147.5, 157.2) | 2 | 301 | — |
| 14 | L0CoreMid | core | 62.0 x 79.2 | (203.0, 157.2) | 3 | 235 | — |
| 15 | L0CoreE | core | 38.1 x 79.2 | (253.05, 157.2) | 2 | 30 | — |
| 16 | L0Ne1 | service | 52.0 x 15.9 | (208.0, 86.55) | 2 | 11 | — |
| 17 | L0Ne2 | service | 52.8 x 15.9 | (260.4, 86.55) | 2 | 11 | — |
| 18 | L0NorthDown | service | 8.4 x 57.6 | (282.6, 123.3) | 2 | 11 | — |
| 19 | L0JunctionE | service | 22.2 x 21.3 | (283.2, 162.75) | 3 | 9 | — |
| 20 | L0RunA | service | 13.5 x 41.4 | (301.05, 131.4) | 2 | 9 | — |
| 21 | L0StairEntry | service | 21.3 x 12.3 | (301.35, 104.55) | 1 | 0 | — |
| 22 | L0RunB | service | 13.5 x 44.7 | (301.05, 174.45) | 4 | 8 | — |
| 23 | L0RunC | service | 13.5 x 42.6 | (301.05, 218.1) | 2 | 10 | — |
| 24 | L0Ante | office | 22.2 x 23.4 | (283.2, 185.1) | 2 | 15 | — |
| 25 | L0RunD | service | 13.5 x 17.1 | (301.05, 247.95) | 2 | 6 | — |
| 26 | L0Proto | lab | 65.7 x 42.6 | (261.45, 218.1) | 2 | 38 | — |
| 27 | L0SouthHall | service | 47.7 x 42.6 | (204.75, 218.1) | 2 | 25 | — |
| 28 | L0Cache | storage | 22.1 x 32.7 | (169.85, 213.15) | 1 | 26 | storage |
| 29 | L0Security | armory | 22.0 x 32.7 | (147.8, 213.15) | 1 | 23 | — |
| 30 | L0SecurityStub | service | 4.0 x 9.9 | (148.0, 234.45) | 2 | 1 | — |
| 31 | L0LaneW | flooded | 68.7 x 17.1 | (146.55, 247.95) | 4 | 14 | — |
| 32 | L0CacheStub | service | 4.0 x 9.9 | (170.0, 234.45) | 2 | 1 | — |
| 33 | L0LaneMid | service | 47.7 x 17.1 | (204.75, 247.95) | 3 | 11 | — |
| 34 | L0LaneE | service | 65.7 x 17.1 | (261.45, 247.95) | 3 | 14 | — |

---

## Corridor Connections (from specs.gd `_sub()` doors)

**Northwest (cooling):**
- L0CoolW ↔ L0CoolE (merge)
- L0CoolW ↔ L0WestCorr (wide, 6.0m)
- L0CoolE ↔ L0Ne1 (arch, 3.4m)

**West (dark, flooded):**
- L0WestCorr ↔ L0Cross (arch, 4.0m)
- L0Cross ↔ L0Nook (arch, 2.4m)
- L0Cross ↔ L0Crawl (merge)
- L0Crawl ↔ L0DepotE (merge)

**Depot (dark, flooded, infected nest):**
- L0DepotW ↔ L0DepotE (merge)
- L0DepotE ↔ L0LaneW (wide, 8.0m)
- L0DepotE ↔ L0NorthLeg (wide, 7.0m)
- L0NorthLeg ↔ L0Corner (merge)
- L0Corner ↔ L0RampW (merge)
- L0RampW ↔ L0RampE (merge)
- L0RampE ↔ Exterior (wide, 11.6m)

**AI Core (live, 6.2m high):**
- L0Cross ↔ L0CoreW (arch, 3.2m)
- L0CoreW ↔ L0CoreMid (merge)
- L0CoreMid ↔ L0CoreE (merge)
- L0CoreE ↔ L0JunctionE (arch, 3.2m)
- L0CoreMid ↔ L0SouthHall (wide, 20.0m)

**North/East service runs (flickering):**
- L0Ne1 ↔ L0Ne2 (merge)
- L0Ne2 ↔ L0NorthDown (merge)
- L0NorthDown ↔ L0JunctionE (arch, 4.0m)
- L0JunctionE ↔ L0RunB (arch, 3.4m)
- L0StairEntry ↔ L0RunA (wide, 8.0m)
- L0RunA ↔ L0RunB (merge)
- L0RunB ↔ L0RunC (merge)
- L0RunC ↔ L0RunD (merge)
- L0RunD ↔ L0LaneE (merge)
- L0LaneE ↔ L0LaneMid (merge)
- L0LaneMid ↔ L0LaneW (merge)
- L0SouthHall ↔ L0LaneMid (wide, 20.0m)

**South (keyed rooms, bottom lane):**
- L0Security ↔ L0SecurityStub (merge)
- L0SecurityStub ↔ L0LaneW (door, 1.8m, key_eidolon_security)
- L0Cache ↔ L0CacheStub (merge)
- L0CacheStub ↔ L0LaneW (door, 1.8m, key_eidolon_cache)
- L0Ante ↔ L0RunB (door, 1.8m, key_eidolon_proto)
- L0Ante ↔ L0Proto (door)
- L0Ante ↔ L0Proto (observe, 11.0m wide)
- L0Proto ↔ L0LaneE (door, 1.8m, key_eidolon_proto)

---

## Existing Furniture & Props by Room

**L0CoolW (cooling):** 5 generators, 6 compressor units, 6 pipe sections, 4 pressure vessels, 1 valve assembly, 2 chemical tanks, 1 industrial fan, electronics case, tool chest, boxes, cable spool, portable generator, 15 light fixtures

**L0CoolE (cooling):** 4 transformers, 6 water pumps, switchgear cabinets, pipe sections, battery banks, control console, terminal, electrical box, cable spool, tool trolley, server rack ("Cooling Controller"), lights

**L0WestCorr (flooded corridor):** pipe sections, barrels, boxes, metal crate, shelf metal, debris, sandbags

**L0Cross (flooded cross):** jersey, vehicle chassis, barrels, debris, metal crate, pallet stack, sandbags, body bag, shopping cart

**L0Nook (storage loot nook):** shelf metal runs, crate, duffel bag, supply stash, mattress, bedroll, improvised heater, makeshift stove, pallet stack

**L0Crawl (crawlway):** 2 light fixtures only

**L0DepotW (west depot):** rack pallets, forklifts, shipping containers, pallet stacks, high security container, military truck, garbage piles, body bags, metal crates, barrels, scrap metal heap

**L0DepotE (east depot):** delivery van, pickup truck, military truck, barrels, crate, rack pallets, shipping containers, pallet stacks, metal crates, forklift, military crate

**L0NorthLeg (flooded):** barrel, jersey, pallet stack, metal crate, pipe section

**L0Corner (flooded):** boxes, dumpster, barrel, sandbags, cable spool

**L0RampW (flooded ramp west):** truck box, jerseys, car burnt, pickup truck, pallet stack, metal crate, barrels, debris

**L0RampE (service ramp east):** jerseys, car rust, military truck, sandbags, ammo pallet, searchlight, metal crate, traffic cones, military crate

**L0CoreW (AI core west):** server racks (grid), battery banks, computer workstation, cable spools, tool trolleys, workbench, portable generator, electrical box, debris, server rack ("Core Rack"), electronics case ("Core Electronics")

**L0CoreMid (AI core center):** Server racks (auditorium rows + operations ring), control consoles, surveillance stations, chairs, research case, mattress, bedroll, desk, water cooler, makeshift stove, boxes, trash bags, whiteboard, jerseys, sandbags, tool trolley, battery banks, metal crates

**L0CoreE (AI core east):** computer workstations, control consoles, cable spool, tool trolley, boxes, metal crate, debris, battery bank, server rack ("Core Rack"), research case ("Training Set Archive")

**L0Ne1 (north service run 1):** pipe section, electrical box, cable spool, water pump, metal crate, barrel, shelf metal

**L0Ne2 (north service run 2):** jersey, tool chest, boxes, pipe section, compressor unit, pallet stack, battery bank

**L0NorthDown (stair run):** pipe sections, boxes, electrical box, barrel, pallet stack, metal crate

**L0JunctionE (east junction):** jersey, locker ("Junction Locker"), sandbags, metal crate, barrel

**L0StairEntry (stair entry):** empty (stairwell access)

**L0RunA (service run A):** electrical box, pipe sections, boxes, metal crate, barrel, cable spool

**L0RunB (service run B):** crate ("Landing Crate"), jersey, sandbags, pallet stack, water pump

**L0RunC (service run C):** barrel, dumpster, boxes, pipe section, metal crate, pallet stack, shelf metal

**L0RunD (service run D):** trash bags, garbage pile, jersey, barrel, body bag

**L0Ante (office - test observer):** 2 desks, 2 control consoles, filing cabinet, surveillance station, 2 server racks, locker

**L0Proto (lab - prototype):** lab benches, research cases, electronics case, high security container ("Prototype Vault"), surgical tables, vehicle chassis, debris, scrap metal heap, welding station, industrial lathe, control consoles, chemical tank, cable spool

**L0SouthHall (service - south hall):** guard desk, metal detectors, jerseys, sandbags, ammo pallet, military crate, metal crate, forklift, pallet stacks, shipping container, portable generator, searchlight

**L0Cache (storage - security cache):** high security container ("Security Cache"), wall safe, weapon case ("Cache Case"), supply stash, research case ("Sealed Research"), shelf metal runs, ammo pallet, metal crate, gun safe

**L0Security (armory - security room):** lockers ("Weapon Lockers"), gun safe ("Security Safe"), weapon racks, military crates ("Ammo Crate"), ammo pallet, weapon case ("Sidearm Case"), control consoles, surveillance stations, guard desk, ballistic shield, military locker, workbench

**L0SecurityStub (service):** light fixture

**L0LaneW (flooded - bottom lane west):** jerseys, barrels, boxes, metal crate, pallet stack, car burnt, sandbags

**L0CacheStub (service):** light fixture

**L0LaneMid (service - bottom lane mid):** jerseys, pallet stack, sandbags, metal crate, ammo pallet, barrel

**L0LaneE (service - bottom lane east):** jerseys, duffel bag ("Dropped Duffel"), sandbags, metal crate, pallet stack, forklift, shelf metal

---

## Existing Gameplay Features

**Keys:**
- `key_eidolon_security` — in L0Security (on guard desk) → unlocks L0SecurityStub door
- `key_eidolon_cache` — in HQ boardroom (surface) → unlocks L0CacheStub door
- `key_eidolon_proto` — in R&D prototype hall (surface) → unlocks L0Ante→L0RunB door and L0Proto→L0LaneE door

**Spawns:** Various infected spawns in cooling rooms, cross, depots, core, service runs, south hall, lanes

**Power states (from brief.md):**
- Western section: dark, flooded, no power, infected territory
- Eastern ring: flickering partial power, drone activity
- Central AI core: live, hostile, electrified floor sections, catwalks

**Notable landmarks (from underground plan):**
- Stair entry from garage (top right)
- Stair run along east edge
- AI core center (live, electrified)
- Security room + cache (south center, pink block)
- Bottom lane long sight line
- Depot (dark, flooded, infected nest)
- Crawlway flank route (1.5m wide, 1.9m high)

---

## Baseline Validation Results (Map Room Forge)

**All 34 rooms FAIL validation** with consistent issues:
- `NO_PURPOSE` — no one-sentence purpose defined
- `NO_ARCHETYPE` — recipes (cooling, flooded, nest, crawlway, core, service, office, armory, lab) don't match MRF archetypes
- `OUT_OF_BOUNDS` — existing furniture placed against walls (pre-existing greybox condition)
- `LOW_COVER` — far fewer cover pieces than needed (e.g., L0CoolW: 4 vs 203 needed)
- `NO_FULL_COVER` — most rooms lack standing-height cover
- `ENTRY_EXPOSED` — no cover within 5m of doors
- `DEAD_ZONE` — 0-11% of floor within 3m of cover
- `LONG_SIGHTLINE` — 16-70m clear sightlines from doors (max 12m)
- `DOOR_SEES_ALL` — doors see 97-100% of room
- `NO_LANDMARK` — no memorable callout feature
- `WEAK_PURPOSE` — storage rooms lack signature props
- `TOO_SQUARE` — props at perfect right angles

**Conclusion:** The basement is empty greybox. Every room needs architectural detailing, furniture, cover, environmental storytelling, and gameplay features. Floor plan is approved and must be preserved.

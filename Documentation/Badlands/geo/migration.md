# Badlands migration audit

The baseline is Git revision `892d230fea1c8036487282ecd1ea0ca43b81f2ea`. The [regional survey](../README.md), [raid report](../IMPLEMENTATION.md), [field records](../FIELD_RECORDS.md) and [airfield captures](../airfield/README.md) document earlier builds. Counts below come directly from that revision's terrain files. Earlier reports describe different navigation and furniture passes.

**Ellis AFB stays fictional.** The unit, command, evacuation, research and 2035 incident remain in Last Haul's history. The installation takes architectural cues from Hill. The new terrain replaces the Nevada crop, including its roads, skyline and water assumptions. No real installation is the scene of the outbreak.

## Migration decisions

Paths are relative to the repository. The map generator lives in `tools/maps/badlands`, the game scripts in `scripts/world/badlands`.

| Existing content | Source | Intended content | Impact | Decision |
|---|---|---|---|---|
| Active Badlands, dry desert, wind, West JCC | `scripts/raid/raid.gd`, `manifest.gd` | Keep availability, time and weather systems, Harlow and command identity | Operations and deployment stay compatible | KEEP |
| Lake Las Vegas survey, two 3DEP tiles, GeoWorld OSM crop | `survey.py`, `source/ellis.*`, `data/terrain/CREDITS.md` | New metric survey and original district network, archive old provenance | All previous world positions need review | REPLACE |
| Old boundary, horizon and relief | `build.py`, `chart.gd`, `atlas.py`, `zone.gd` | Rebuild terrain, cell offsets, map bounds, chart and wall from one survey | PlayLimit, aircraft and FIELD OS must agree on the line. The HQ planning table also uses the chart | REPLACE |
| Imported surface pools and drainage | `layout.py`, `works.py`, `ground.gdshader`, `districts.gd` | Local drainage and municipal treatment | Two physical treatment lagoons use WaterBody. A texture mask alone gives no submersion | REPLACE |
| Airfield lights, painted approaches, quarry bench and Mercy fabric | `layout.py`, `works.py`, `architecture.gd`, `ground.gdshader` | Anchor decoration, collision and grading to matching sites | Fixed world coordinates would leave equipment and markings behind | REPLACE |
| 14 ordered sites, 20 stop names | `layout.py`, `records.gd`, `districts.gd`, `grounds.py` | Move the sites together with their fitting plans and task equipment | Index selects loot, encounters and evidence. Stop name selects inventory | KEEP |
| Room order and finishes | `rooms.py`, `service.py`, `duty.py`, `facility.py`, `interiors.gd`, `addons/peds/published/badlands.res` | Preserve unit IDs and service access | 120 PEDS cladding paths include unit index and role. Rebuild through PEDS if those or local surfaces change | KEEP |
| Four `ellis_*` insertion IDs and `return_*` beacons | `manifest.gd`, `zone.gd`, `scripts/world/map/map_insertion.gd` | First four returns follow deployment order. Add fixed perimeter stations separately | Existing map labels and co-op choices remain stable | KEEP |
| Six SUV sites and one found helicopter pad | `data/vehicles.json`, `data/aircraft.json` | Move Badlands rows only | Preserve odds, site IDs, fuel, condition and altitude rules | REPLACE |
| Fielded aircraft stored in absolute metres | `scripts/aircraft/aircraft_hangar.gd`, `aircraft_spawner.gd` | Move a legacy Badlands recovery to a clear pad once | Preserve ownership, cargo, state and raids left. Stored vehicles have no comparable coordinates | REPLACE |
| Dispatches, quest tracking and Field Guide | `dispatch.gd`, `scripts/core/profile.gd`, `scripts/field_os/service.gd` | Keep `ellis_recoveries`, four task IDs and Ellis AFB guide keys | Physical cargo still requires successful extraction | KEEP |
| 16 papers and eight recordings at eight desks | `data/lore/evidence.json`, `scripts/lore/sites.gd`, `records.gd`, `assets/lore/radio/CREDITS.md` | Desk follows the first open building at each site | Preserve discovery IDs, related records, voice assets and FIELD OS copies | KEEP |
| Nine regional items and ten tables | `data/badlands_items.json`, `scripts/data/item_db.gd`, `tools/loot/badlands.py` | Preserve IDs, icons and found-in-raid behavior | No inventory conversion | KEEP |
| Drifter centers and faction assignments | `data/drifters.json`, `encounters.gd`, `watch.gd` | Reuse authored centers and relative patrols | Keep two West sentries, four Redline markers and 300 m Drifter standoff at command | KEEP |
| Scavenger road samples and navigation | `regions.py`, `works.py`, `data/scav_ai/maps/badlands.tres` | Regenerate the road graph and obstacle cuts | Generic ground probe starts at 120 m. Include high sites explicitly | REPLACE |
| Mojave plant grouping and old Operations image | `build.py`, `vegetation.gd`, `street.gd`, `districts.gd`, `assets/ui/press/badlands.jpg` | Six local plant and scree groups and the [western fan](terrain/fan.jpg) | Coordinated grouping, load ranges and Operations photograph | REPLACE |
| Legacy probe locations | `prove.gd`, `review.gd`, `tests/test_map_availability.gd`, `verify.py` | Probe the relocated hangar, lagoon, station, gate, edge and helipad | Retain positive and blocked paths. Recheck evidence, encounters and vehicle support | REPLACE |

See the [eight station matrix and live profile checks](expeditions.md) for post-migration coordinates, routes and verification. On the first authoritative Badlands aircraft deployment, the raid checks for a fielded Kestrel. An old recovery moves to X −185, Y 34.278, Z 269 on the west side of the command pad. The found aircraft parks 14 m east. The `badlands_owens_survey` profile flag prevents another move after saving. This migration relies on the existing one-aircraft ownership limit. The Last Chance parking bay moved clear of the fuel canopy after an initial ground probe landed on its roof.

Review any old hand-drawn FIELD OS notes before relying on them. User markings retain their coordinates. Translating an arbitrary line across the revised network could point a survivor to the wrong road.

## Baseline measurements

The old UTM 11N grid uses X east, Z south and Y up with 500 m subtracted. The playable polygon spans X −4107.84 to 4167.746 m and Z −2644.422 to 2644.422 m. The 8 m inner mesh has 959,865 faces. The 48 m visual backdrop has 80,651 faces. Gameplay terrain covers 30.670 km² and the backdrop adds 87.678 km². The three compressed streams total 31,660,668 bytes including 341,283 bytes for 35,148 navigation triangles.

The 24,741 m of roads and 10,224 m of tracks reach 11.07% peak grade. The median straight-line distance to the nearest other district is 958.5 m. The 124 accessible shells have 74 role labels, 124 fitted plans, 18 room styles, 7,144 fitting entries and 383 partition entries. There are 138 interior search positions and 20 roadside searches, or 5.15 searches/km². The 145 cover rows include 32 outcrops, 21 wrecks, 21 salvage groups, 19 dividers, eight ramparts and 44 other installations. Row counts alone cannot establish ballistic protection.

### All 147 old streaming cells

Each column advances 512 m east from X −4352 m. Row labels give Z at the cell center. Classification is exclusive, in descending priority. X marks four insertion or return cells. D marks 37 cells containing a site, building center or stop. C marks five further cells with a cover anchor. R marks 21 further cells intersecting a navigation triangle. A dot marks 80 cells with none of those features. Blank positions have no stream index. Dots can still carry sightlines, foot access, elevation and cordon cues. Preserve those functions when selecting shorter transitions.

```text
 -2816               . .     . . .
 -2304           . . . . . . . . . .
 -1792         . R D . . D D R . . . .
 -1280       . . D D D R D D R C D R .
  -768   . D C D D R R D D D D D D D . .
  -256 . . X D X D R . D R . R . . . . . .
   256 . . D D R D R R R R X R D X . . . .
   768   . D R D R D D D C D . . . . . .
  1280   . D D D R R . R D D . . . . . .
  1792   . . . . .   . . . C C . . . .
  2304                 . . . . . .
  2816                     . . .
```

### Old district-to-return estimates in minutes

These are planning estimates. Join the three edge midpoints of each triangle in `badlands_nav.gz`, connect each district and return to the three midpoints of its containing face, then take the shortest horizontal path at the 3.4 m/s walk speed in `scripts/dpm/dpm_config.gd`. All endpoints intersect the mesh. A midpoint graph exaggerates some detours and excludes shortcuts over open country, combat, slope and encumbrance. The longest cross-insertion estimate was 37.3 minutes between Mercy and Isolation.

| Index and district | Command | Filter | Isolation | Mercy | Route purpose |
|---|---:|---:|---:|---:|---|
| 0 Ellis AFB | 0.7 | 25.7 | 32.9 | 4.9 | Harlow's orders, watch, helipad |
| 1 Mercy Springs | 4.8 | 29.7 | 37.0 | 0.6 | Driver's suitcase in northwest cottage |
| 2 Orchard Exchange | 7.3 | 26.3 | 33.6 | 5.6 | Food and medical resupply |
| 3 Freight Depot | 8.5 | 17.9 | 25.2 | 12.2 | Haul routes and scavengers |
| 4 The Boneyard | 24.9 | 8.9 | 16.1 | 23.3 | Recorder salvage, aircraft stripping |
| 5 Sunfield | 18.9 | 16.1 | 16.0 | 22.6 | Relay, contested inverter yard |
| 6 Water Treatment | 26.0 | 0.6 | 7.6 | 29.7 | Filter access and treatment water |
| 7 Last Chance | 17.9 | 8.4 | 15.7 | 21.7 | Fuel and vehicle supplies |
| 8 Blackrock Quarry | 32.1 | 6.1 | 13.6 | 31.4 | Plans and survey evidence |
| 9 Eidolon Site 09 | 34.4 | 8.9 | 0.8 | 38.1 | Restricted intake and Redline |
| 10 Summit Relay | 37.8 | 20.0 | 20.0 | 41.5 | Electronics and ridge patrol |
| 11 Quarantine Processing | 26.2 | 8.6 | 8.5 | 30.0 | Screening and patient transport |
| 12 Proving Grounds | 22.0 | 13.9 | 13.8 | 25.7 | Range timing and prototype |
| 13 Camp Haven | 10.6 | 23.3 | 30.6 | 8.9 | Ward triage roll and passenger trail |

The [legacy performance table](../IMPLEMENTATION.md#rendering-cost) records an earlier 720p High Forward+ pass on Iris Xe. It is historical context only. Current baseline frame times, geometry-level lines of sight, bake time and resident memory were not measured in this audit.

# Project Eden campus: plan and build notes

Status: **Phases 6 (loot, encounters, contamination) and 7 (occluders and measurements) built, awaiting a playtest and measurements on target hardware.** The layout was approved at the greybox gate.

Placement authority: `../Everglades Addition.png`. Lore: `PROJECT_EDEN_LORE.md`.

## Where it is

World metres, x east, -z north. The ground is flat at y = 0.

| Part | Centre (x, z) | Size (m) |
|---|---|---|
| Main HQ | (-142.75, 111) | 71 x 30 building, 80 x 35.5 with court, entrance and service yard |
| Visitor Center | (-79.1, 124) | 27 x 31, plus a viewing deck north and canopy south (43 deep) |
| Conservatory | (-189, 168) | 30 x 30 |
| Parking | x -172 to -94, z 130 to 151 | access road below it, joining the highway at about (-10, 124) |
| Campus walk | x -98, z 69 to 130 | ends in a boardwalk over the south river |

## Headquarters

Two storeys of 4.24 m, with the atrium roof raised to 10.4 m. Plans: `greybox/plan_hq_ground.png`, `greybox/plan_hq_upper.png`.

**Clusters.** Laboratories along the river (north), with sample preparation and the cold store between them. Workshop and plant rooms along the south-west, next to the service yard. Public rooms by the entrance. The observation ward is in the north-east, with its own door to the campus walk. Upstairs, the operations center sits over the labs and the director's office cantilevers over the entrance side.

**Ways in:** main entrance (south), staff door through the lockers (south), loading dock and corridor end (west), upper corridor by the external stair (west), courtyard to the atrium, research lab and ward (north), ward and east stair doors (east).

**Vertical links:** open stair in the atrium, enclosed two-flight stair in the east wing, external concrete stair on the west face.

**Fights.** Longest interior lines are the 38 m corridor and the atrium (16 x 20 m, with a balcony on three sides). The corridor can be bypassed through the interconnected labs. The courtyard flanks the atrium from the research lab or the ward.

## Visitor Center

One storey. The exhibition hall is 6.2 m high with a clerestory; the rest is 4.24 m. Plan: `greybox/plan_visitor_center.png`.

Visitors enter from the south into the lobby, with the gift shop and children's room either side, then walk an S-shaped line between exhibit screens around a wetland model to the covered deck facing the river. Staff rooms run down the east side. Ways in: south entrance, west to the campus walk, two arches from the deck, gift shop, staff office and exhibit store doors.

## Conservatory

An octagonal palm house with a 10 m lantern, a gabled entry house, a fern and orchid house (east), a water house with a pool and a raised viewing deck (west), a propagation house and a brick gardener's store (south). Plan: `greybox/plan_conservatory.png`.

**Visitor route:** entry display, round the central palm bed, fern house, store and propagation, back through the palm house to the water house.
**Other ways in:** broken north-west pane wall, broken south wall of the water house, a gap in its west wall, the maintenance exit (east).

## Architecture (phase 3)

Reusable parts are in `tools/maps/eden/parts.gd`. Captures and plans of this state are in `phase3/`; `greybox/` keeps the approved massing.

- **Headquarters:** precast window surrounds with sun hoods, deep door portals, fins and slab bands, a lattice screen over the blind plant rooms, planting troughs, parapet coping and rainwater pipes. A pylon and a deep roof slab on blades mark the entrance; the director's office reads as one cantilevered box. Roof plant, stair head and radio mast. Inside: soffits and exposed beams, a coffered atrium, column heads, balcony fascias, door architraves, stair strings and soffits, corridor services.
- **Visitor Center:** the same precast kit, with timber sun louvres beside the entrance, roof beams run out over the low wings and framed clerestories.
- **Conservatory:** round-headed glazing, brick piers, cast-iron portal and gates, columns with curved brackets, dome purlins and lantern, ridge cresting and finials, gable bars and brick buttresses.

## Materials and lighting (phase 4)

All of it is in `tools/maps/eden/finish.gd`; captures are in `phase4/`.

- **Materials.** Every baked campus surface uses the PBR library. Outside: weathered precast, brick and rusted ironwork, with rain-streak decals below the copings. Inside: a finish per room (`ROOMS`, `FINISHES`) giving wall lining, dado, floor and ceiling. Walls carry the heavy grime; floors and soffits are only aged.
- **Lighting.** Every lamp has a visible fitting. A set share of each room's fittings still burns, some flicker, and the rest are dead. The atrium and exhibition hall hang theirs on rods. Amber exit lamps mark outside doors; both entrance canopies and four path bollards are lit. Nine rooms have reflection probes.
- **Doors** use the kit leaves on the old hinges and collision.
- **Still in the old look:** outdoor props (vehicles, palms, benches, streetlights), water and signs.

## Furnishing, story and planting (phase 5)

Captures are in `phase5/`.

- **Furniture** (`tools/maps/eden/dress.gd`). Every grey-box block that stood for furniture is now a model drawn inside the same footprint, with the same collision, so cover, doorways and routes are unchanged. Structure (columns, planter walls) is still plain blocks. Library furniture and kit props are used for chairs, beds, lockers, toilets, fridge, copier and microscopes; the rest is drawn.
- **Signs** (`story.gd`). Name plates beside the doors off circulation rooms, atrium wayfinding and slogan, exhibit headings, whiteboards, wall charts, evacuation notices and conservatory plaques.
- **Story.** Ordinary work (benches, exhibits, desks), early warnings (suspended surveys, full cold store, sick field teams in the ward), failed evacuation (luggage, blankets and tins in the atrium and visitor center).
- **Records.** Nine readable documents: visitor center (leaflet, evacuation list, child's note), headquarters (field journal, specimen log, nurse's notes, outgoing warning, Station Zero check-ins, director's draft). Station Zero's findings are deliberately left for Station Zero.
- **Planting.** Atrium garden, troughs and entrance upstand, courtyard pool, beds along the campus walk, weeds at the parking edges, pots and climbers in the conservatory. The legacy `bush` prop is no longer used on the campus (it reads as a dark blob under glass).

## Loot, infected and contamination (phase 6)

All placements are data in `tools/maps/eden/stakes.gd`; captures are in `phase6/`. Nothing adds a model or collision, so cover and routes are those of phase 5.

- **Search points (62).** `MapSearch` boxes over drawn furniture, left luggage and four parked vehicles. Mostly desks, benches, shelves and bags. The better ones: two research cases in the cold store, three server racks upstairs, and three locked ones (director's desk, security cabinet, equipment store instrument cases).
- **Infected (17 points, about 9 present at medium population).** Runners in the ward, atrium, corridors, visitor center and parking; stalkers in the cold store, labs, director's anteroom and fern house; a brute in the exhibition hall in under a third of raids. All are 35 m or more from every insertion. No scavengers were added.
- **Contaminated air.** Cold store (0.6 exposure a second), observation ward (0.25) and the water house pool (0.35). A runner's hit is 3. Drifting motes, seepage, growth and a warning sign mark them, and the HUD says when you enter and leave. Suppressants halve it as usual; the CBRN suit keeps out 85% (`contamination_protection` in `data/items.json`). It affects the player only.

Not covered: trader quests for research recovery and infected wildlife, which the lore lists as possible later features. Loot values, spawn chances and exposure rates are first guesses.

## Performance (phase 7)

`tools/maps/eden/perf.tscn` measures twelve ground-level views; the full runs are `phase7/before.csv` and `phase7/after.csv`.

- **Occluders** on the headquarters and visitor center, from their walls and floor plates (the conservatory is glass). In the twelve views, culling on and off differ in no more than 0.02% of pixels.
- **Machine.** Intel Iris Xe integrated graphics, 1920x1080, saved settings (render scale 1.0, haze on, shadows lowest, no SSAO). It is well below the minimum tier, and the editor and other work shared the GPU, so times are rough. Draw calls and triangles carry over.

| View | Draw calls before / after | Triangles after (M) | GPU ms after | GPU ms, campus hidden |
|---|---|---|---|---|
| highway approach | 1419 / 1416 | 2.4 | 19 | 15 |
| parking to hq | 1788 / 1668 | 2.2 | 19 | 14 |
| campus walk | 1604 / 1421 | 1.8 | 21 | 13 |
| sw insertion | 1573 / 1485 | 2.7 | 20 | 17 |
| atrium | 1348 / 1240 | 1.7 | 24 | 11 |
| lab corridor | 1245 / 1087 | 1.9 | 24 | 11 |
| water lab | 1326 / 1127 | 1.7 | 25 | 12 |
| operations | 1308 / 1272 | 1.8 | 27 | 13 |
| open office | 1131 / 1026 | 1.5 | 26 | 14 |
| ward | 1743 / 1665 | 2.1 | 28 | 15 |
| visitor hall | 1638 / 1445 | 1.8 | 25 | 13 |
| palm house | 370 / 370 | 2.0 | 23 | 12 |

- All views are within the proposed 2,500 draw calls and 3.5 million triangles, and video memory is about 0.9 GB.
- GPU time is over a 60 fps frame (16.6 ms) on this machine. Indoors the campus roughly doubles it.
- Indoors, the 95 campus lamps cost 4 to 8 ms, and render scale 0.67 (the Low preset) saves 20 to 45%. Probes, decals, signs, motes and haze did not stand out from the noise.
- Load to playable was 16 to 20 s, navmesh about 2 s.

**Still to do:** measure on the GTX 1660 minimum and the recommended tier; script and physics time with a full population. If indoor frames are short there, the first lever is the number and range of lit lamps, which changes the look and so needs approval.

## Choices to confirm

1. The HQ does not fill its drawn rectangle: the north side is notched into a courtyard and the west end is the service yard.
2. Loading is on the west, not the rear. The river bank is only a few metres from the north wall.
3. The Southwest Palm Grove insertion was 11 m from the HQ's west wall. It moved to (-205, 141).
4. One infected spawn was inside the HQ footprint. It moved to the woods south of the road, and the "South Palms" map label moved with it.
5. About 1,100 plants were cleared from under the campus.

## Checks

`LH_SUITES=eden` checks that every campus room is on the navmesh from the Southwest Grove, that all three extractions are still reachable, and walks the real player through the HQ (all three stairs), the Visitor Center and the Conservatory. The builder also warns if furniture stands in a doorway.

The `everglades`, `water` and `map_availability` suites pass. `map_scene`, `raid` (Perimeter scavenger count) and `layouts` (missing Everglades room props) have failures that also occur with the campus removed.

Phase 3 first-person captures are `phase3/fp_*.png`.

Phase 5: the suite also checks all nine records are placed and within reach. Map QA over the campus passes with `qa_waivers.json` (plants rooted in drawn soil or water, which has no collision). Draw calls rose 6-15% at five fixed views, to 1,794 at most.

## Not done yet

- Frame times on target hardware (see phase 7).

## Moving props by hand

Open `headquarters.tscn`, `visitor_center.tscn`, `conservatory.tscn` or `grounds.tscn` in `scenes/maps/everglades/eden/` (not `campus.tscn`, which only places them). Each prop is one node under `Furnishings`, `Props` or `Planting`; drag it and save. Its search box, record and lettering are its children and move with it. Walls, columns, planter walls and lamps are part of the building.

A rebuild keeps what you moved, turned or deleted, and copies you duplicated. Put props you add from scratch under a node named `Hand` at the scene root. Everything else is rewritten, and changing a prop's position in the data files replaces your edit of that prop. `LH_SUITES=eden` checks that search points and records can still be reached.

## Rebuilding

    <godot> --headless --path . res://tools/maps/eden/build.tscn            # campus scenes
    <godot> --path . res://tools/maps/eden/review.tscn -- <dir>             # plans

The layout is data in `tools/maps/eden/plan.gd`; the shells are in `build.gd`. Rebuilding overwrites `scenes/maps/everglades/eden/`. `--patch` re-applies the plant clearing and marker moves to the old district scenes. The Everglades world generator now keeps the campus when it runs.

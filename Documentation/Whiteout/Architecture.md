# Borealis • Architecture review

Apply the mandatory [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

[Whiteout](README.md) · [Interactive gallery](Architecture.html) · [Site scores](#site-review) · [Performance](#performance) · [Schedule](Schedule.md) · [Checklist](../AssetProduction/QUALITY_CHECKLIST.md) · [Station 07](../Woodlands/station07/README.md)

![Thermal hall from the cooling terrace, looking back along the mains](validation/borealis/D01_ridge.jpg)

Start with [A01 from the approach](Architecture.html#A01/front) and [D01 over the service road](Architecture.html#D01/quarter). Open the HTML file locally alongside its validation folder. Choose a viewpoint, then **Compare** and drag the divider to look across builds. The original working scene, design iterations, day, dusk, night and snow samples have separate controls. The camera list varies with the survey.

| Before | Revised in Godot |
|---|---|
| ![A01 old flat elevation](validation/borealis/before-A01_front.jpg) | ![A01 cantilever, recessed upper decks, service blade and independent canopy](validation/borealis/A01_front.jpg) |
| ![D01 before from above the mains](validation/borealis/before-D01_quarter.jpg) | ![D01 stacked heat rejection and branch lines](validation/borealis/D01_quarter.jpg) |
| ![Arrival corridor before](validation/borealis/before-A01_lobby.jpg) | ![A01 lined reception with transfer directory](validation/borealis/A01_lobby.jpg) |
| ![D01 vessel group before](validation/borealis/before-D01_nave.jpg) | ![Service connections, supporting steel and separate light at the working end](validation/borealis/D01_nave.jpg) |
| ![B3 original aisle](validation/borealis/before-B3_aisle.jpg) | ![B3 return side, drop trays and bulkhead](validation/borealis/B3_aisle.jpg) |

## Survey and priorities

14 December 2026. The baseline is the working map with the revised freight lift and H05 stair. The [camera schedule](../../tools/maps/whiteout/elevations.gd) produced 234 Godot frames before construction. All 36 surface sites have approach and elevated views. The main elevations use the building's local front and rear. A03 is underground. In the concept sheet the geographical key conflicts with the established schedule. Keep the schedule and use the artwork for form, scale cues, finishes and lighting.

1. A01 and D01 had the same thin canopy, flat slab, striping and centered vents. A mast and two chimneys did almost all the work of distinguishing them. The uphill street camera loses the A01 threshold behind the crest. Keep that difficult view and check the apron too. Rebuild the skyline and entrance in section. Tie the east mains to D01. Give the exchanger a legible service end and the boardroom an actual meeting in progress.
2. B01 lacked a silhouette distinct from the array. C01 and C02 read as one long shed, E01 as offices, F01 and F02 as identical office annexes. The G01 front had no freight scale. H01 barely acknowledged the headworks. Differentiate these before tuning surface details. The short sites need distinct roofs for wayfinding from above.
3. The exposed white roofs dwarfed the plant equipment. Dark side walls repeated a single sign and stripe. Small windows reflected the same sky with little sense of occupation. Read frost at edges, runoff under caps, contact wear at access points and snow over projecting surfaces.
4. Largest interior failures were empty upper walls, unarticulated ceilings, enormous gaps between islands of furniture and identical room lighting. The A01 entry led into a long blank slot. B3 had working returns but no distribution path above the aisles. Preserve clear circulation, credentials, sightlines, furniture footprints and every escape.
5. Use the existing mountain grade. Show what carries a projecting room and how a worker reaches the plant. Slow the transition from swept aprons to untouched snow. Recheck direct views, competing landmarks, doors, navigation and cost in the actual deployment.

## Design studies

Compare each option for a recognizable outline, credible load path and function, scale and contrast on the slope, closeness to the sheet, preserved routes and cost at distance. The last column gives the selected direction and the deciding tradeoff. Selection is a design decision, separate from render approval.

| Site | First study | Second study | Selected study |
|---|---|---|---|
| A01 | Two matching stair towers framing a court | A terraced plinth running the whole ridge | Offset service blade and a projecting boardroom over a low porte-cochère. Break symmetry and shelter the arrival without moving the director's floor |
| D01 | Twin stacks over a single boiler vault | A low fan deck parallel to D02 | Stepped bank of exhaust cells, outboard maintenance stair and a raised orange header. The long exposed run explains the connection across the road |
| B01 | Central radome | Pair of short lattice pylons | Tall offset trussed mast and smaller tracking reflector on separate equipment deck. Keeps a different scale from the three valley dishes |
| B02 | Enclosed radomes | Vertical phased array | Retain the open dishes. Deep radial backframes, trunnions and feed hardware give scale without disturbing their pads |
| C01 | Symmetric twin blocks | Single ribbed shed | Project a dark glazed research wing from the old hall, keep the high bridge clear and pull services onto the opposite roof |
| C02 | Repetitive isolated clean rooms | Sealed refrigerated bunker | Triangulated environmental enclosure beside a tall extraction spine. Unique skyline uphill of the link. Restricted arrival stays below |
| C03 | Blank casting bunker | Open crane yard | Sawtooth north lights over a framed transfer hall. Daylight and hoist scale distinguish fabrication from C01 |
| D02 | Continuous evaporative wall | Individual tapered chimneys | Low forced-draft cells with exposed fan rings, branch manifold and service steel. Preserve road clearance and descending stair |
| E01 | Solid perimeter wall | Twin gate cabins | Single raised watch room with broad slit windows and a short armored entry span. Leaves the central crossing open |
| F01 | Long Alpine chalet | Individual stacked pods | Three-storey housing with divided drying galleries and a common pitched ridge. Shelters the repeated twins |
| F02 | Paired townhouses | Dormitory with a pavilion | Low offset pent roof with a deep timber-lined terrace and glazed corner. Warmer, wider and less repetitive than F01 |
| F03 / F04 | Flat sheds | Matching gables | Broad communal roof over the dining hall, white sheltered ambulance brow and screened equipment at the clinic. Separate public and clinical identities |
| G01 | Open corrugated hangar | Symmetric barrel vault | Trussed loading canopy, numbered dock seals and monitor roof. Keep pedestrian entrance and search routes distinct |
| G03 / G04 | Matching rail sheds | Split freight yards | Customs overlook on G03, high sheave house and open cable frame on G04. Use the actual outbound line as the axis |
| H01 | Single dam wall | Isolated generator cylinders | Massive transverse crane hall with buttressed penstock end. Maintain the three independent water connections |
| H02 / H05 | Twin chimneys on both | Identical low control boxes | Exhaust bank and baffled intakes at generation, projecting observation room at control. Preserve H05's new internal return flight |
| H03 / H04 | Continuous metal screens | Shared enclosed machinery hall | Exposed horizontal banks on H03's plinths, coupled round receivers at H04. Keep the walk between islands open |
| Elevated lab link | Tunnel extension | Open walkway along a pipe rack | Enclose the existing rising crossing with an alternating steel truss and snow cap. Follow the two different floor levels |
| Hydro headworks | Continuous glazed switch room | Single solid retaining face | Three separate intake cheeks, a raised track for servicing the gates, narrow steel access above the pipe barrels. The water end remains identifiable from below |
| Station thresholds | Free-standing checkpoint | Flush folding shutter | Independent canopies, recessed telephone and scraper, wear rails and frost on the drip edge. Avoid new interactive devices |
| B3 | Uninterrupted black cabinets | Free-standing central monolith | Overhead service network with cold aisles and bright identification at row ends. Fits the existing liquid-cooled racks and observation route |
| Main exchanger | Open plate stack | Upright receiver battery | Saddle-mounted horizontal vessel with dished head, stud rings, paired branches, dial bank and isolator. Existing solid and aisle dictate its envelope |
| Boardroom | Sunken auditorium | Central standing console | Meeting suites facing the ridge, suspended light rails and briefing wall. Preserve both occupied table groups and open center |
| Lab workstations | Common wall of freezers | Islands of tall equipment | Bench-mounted instruments, framed glazing, segregated service routes. Keep worktops readable and access to the store clear |

## Visual references

The supplied Borealis sheet sets the dark apron below the overhangs, the scale of the corporate insignia and orange insulated runs, sheltered warm light and the silhouettes above the snow. The [revised doorway](../Woodlands/station07/after-door.jpg) and [office](../Woodlands/station07/after-office.jpg) set the scale of small hardware and evidence of use. These photographs were inspected for construction. No third-party image or mesh is included in the game.

* [Boston City Hall](https://commons.wikimedia.org/wiki/File:Boston_city_hall.jpg) for deep reveals, overhead mass and recessed public entrances. [Alpin Peaks](https://www.turracherhoehe.at/de/angebot/alpin-peaks-lifestyle-aparthotel-1) for deep continuous balconies and sheltered glazing.
* [Hellisheiði](https://iceland.for91days.com/the-hellisheidi-power-station/) for the scale of the fan throats over a continuous gallery. [Shell and tube equipment](https://www.aaronequipment.com/usedequipment/heat-exchangers/shell-and-tube-stainless/industrial-process-4st14-72-52046002) for studded flanges and steel saddles. [Fionnay](https://www.grande-dixence.ch/fr/amenagement/usines-de-production/fionnay-92/) for the contrast between massive waterways and thin access steel.
* [Goldstone bearing replacement](https://science.nasa.gov/photojournal/replacing-the-elevation-bearings/) for reflector support depth. [Arctic dome](https://localnews8.com/life/2021/11/05/10-gorgeous-homes-built-with-alternative-materials/) for the triangulated enclosure. [Dock shelters](https://industrial.doorhan.ru/objects/peregruzochnoe-oborudovanie-dlya-sklada-bytovoy-khimii/) for flexible side seals and buffer positions.
* [Enclosed benches](https://www.labconco.com/product/protector-double-stainless-steel-combination-glove-boxes) and [computer hall](https://www.energycomputecampus.com/) for the external proportions of inspection panels, service trays and cold aisles.

## Construction and revisions

**First pair** · [Projecting office](Architecture.html#A01/front/initial) and [exchanger](Architecture.html#D01/plant/initial). The first pass hid portions of the glazing and let the arrival canopy compete with the door. The vessels had no convincing service face. Recessing the upper gallery, extending the slab returns and separating the entry from the office above it opened the approach. The first pipe pass established separate insulated runs, steel saddles and a continuous route to the header. At player height the gauges were still blank and the plant had little depth above the snow. The second revision added dial faces, bolted heads, panel supports and a transverse line above the vessels. Roof outlets, drifting condensate and the external stair now lead the eye up from the service road.

| Site | Long view | Working distance |
|---|---|---|
| Executive | [Ridge](validation/borealis/A01_ridge.jpg) | [Arrival](validation/borealis/A01_arrival.jpg) · [Briefing](validation/borealis/A01_briefing.jpg) |
| Heat exchange | [Dusk apron](validation/borealis/D01_apron.jpg) | [Vessels](validation/borealis/D01_vessels.jpg) · [Dials](validation/borealis/D01_plant.jpg) |
| Communications and research | [Relay](validation/borealis/B01_ridge.jpg) · [Two lab wings](validation/borealis/C02_ridge.jpg) | [Return label](validation/borealis/C02_label.jpg) · [EIDOS chassis](validation/borealis/B3_row.jpg) |
| Valley | [Powerhouse](validation/borealis/H01_right.jpg) | [Staff terrace](validation/borealis/F02_terrace.jpg) · [Loading seal](validation/borealis/G01_dock.jpg) |

**Campus** · Compare [housing](Architecture.html#F01/quarter/campus1), [freight](Architecture.html#G01/freight/campus2) and [hydro](Architecture.html#H01/intake/campus4). The first roof studies left long, empty end walls. Split the circulation core from the dormitory, pulled the pent roof over the senior lounge, added a transfer truss and fitted the warehouse doors with deep seals. The second set of changes carried work around the ends of these buildings. It added bearings and service frames on the reflectors, the cable drive, a different pitch over the terrace, an offset clinic bay and dedicated return assemblies on the smaller stations. Further inspections exposed a pipe running across a fan, a tree in the intake approach and a largely featureless gate face. The revised branches, local tree clearance and crane over the three penstocks fix those views. The test hall gained two unequal north lights and a collector over the thermal and ceramics rooms.

**At arm’s length** · [First fit](Architecture.html#B3/aisle/workplaces1) · [Second fit](Architecture.html#B3/aisle/workplaces2) · [Finished aisle](Architecture.html#B3/aisle). The first fit put some signs behind the overhead services. The returns on the server cabinets still read as flat panels. Lifted and separated the rails, gave each row a service side, added supported drops, faceplates and patch leads, then revisited the transfer floors and aisle lighting. At the other end of the temperature range, the dining pendants hang over the two table runs. An interrupted briefing, final meal times, a diverted shipment, restricted transfer labels and a missed departure tell separate parts of the same shift. The ward has folding rails and privacy tracks. A workshop task light picks out the press and tool rack.

Inspecting [power control](Architecture.html#H05/room) revealed a pantry. The schedule matched the word “rations” inside “operations”. Five rooms now get the correct equipment, including the [director](Architecture.html#A01/director), [security office](Architecture.html#E01/operations) and [underground station](Architecture.html#B3-07/operations). Their original search container and loot pool are retained. The [room test](../../tests/test_whiteout.gd) covers both names.

**Ground and finish** · The survey, 1.2 × 1.2 km boundary, door schedule and traversable floors stayed in place. [Aprons](../../scripts/world/whiteout/apron.gd) follow measured drops and leave the roads, portals and intake clear. Piers extend to the lowest sampled corner. Drains, worn guide marks and packed snow at the threshold give way to drifted snow and exposed rock on steeper faces. Runoff follows panel seams, frost catches the glazing edges, and overhangs carry a snow lip. The window returns and external service volumes are modelled in depth. The weather system still controls the snow. The art is original procedural geometry and Whiteout materials with the project’s existing resources.

**Playable limits** · The new D01 stair and header walk have collision and a verified player route. Sealed loading shutters, roof equipment, glazed plant housings and maintenance ladders are dressing. The clinical equipment, displays and power consoles introduce no new controls. The distant ridge cameras use narrower fields of view where marked in the schedule. The deployment remains more spread out than the painting, with long traverses, shallower mountain silhouettes and some broad open snowfields. On foot the rise in front of A01 hides part of the entry. Some downhill views are obscured by trees or adjacent wings. The [apron](Architecture.html#A01/apron) and [door](Architecture.html#A01/door) supplement the original approach.

**Evidence limits** · Surveys retain full frames reduced to 768 × 432 for the local gallery. The larger JPEGs above are original viewport captures. Selected intermediate views are retained, including weak angles. Compare matching camera names for composition. Several obstructed side and rear elevations were reframed, particularly B01, C01, C02, F04 and G01. The comparison control does not register images spatially. The ten performance views keep the original camera positions and targets. The room survey samples all 60 enclosed plans. It does not inspect every wall in all 857 rooms.

## Site review

These are my visual judgments from the Godot views against the supplied sheet, the [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md) and the [Station 07 details](../Woodlands/station07/README.md). The target is 85. These scores have no independent sign-off. The open sites B02, D02, H03 and H04 use the nearest equipment view in place of an interior. B3 is assessed as one interior installation. The smaller outbuildings share the construction and inspection passes. Select the first link for massing and the second for a closer view.

| Site | Silhouette /20 | Authenticity /15 | Structure /15 | Concept /15 | Materials /10 | Setting /10 | Props /10 | Story /5 | Total | Observation |
|---|---|---|---|---|---|---|---|---|---|---|
| [A01 Executive](Architecture.html#A01/ridge) · [Detail](Architecture.html#A01/briefing) | 18 | 13 | 14 | 14 | 8 | 8 | 9 | 4 | **88** | The boardroom projects past the two recessed floors. The service blade anchors the end. The uphill crest hides the canopy from part of the road. |
| [D01 Exchange](Architecture.html#D01/ridge) · [Detail](Architecture.html#D01/flange) | 19 | 14 | 15 | 14 | 8 | 9 | 9 | 4 | **92** | Follow the paired runs from the cooling array through the stair frame to the vessel saddles. The ceiling loses contrast during the prescribed storm. |
| [B01 Relay](Architecture.html#B01/ridge) · [Detail](Architecture.html#B01/room) | 19 | 13 | 13 | 14 | 8 | 9 | 8 | 3 | **87** | The offset tower, roof dish and lower valley reflectors separate at distance. The radio desk shares the control-room finish. |
| [B02 Array](Architecture.html#B02/service) · [Detail](Architecture.html#B02/yoke) | 19 | 14 | 14 | 14 | 7 | 8 | 9 | 3 | **88** | Radial ribs terminate on deep pedestals beneath the feed frames. The three bases have similar snow coverage. |
| [C01 Computing](Architecture.html#C01/quarter) · [Detail](Architecture.html#C01/link) | 17 | 13 | 14 | 13 | 8 | 9 | 8 | 4 | **86** | The framed curtain wall returns over the older hall. The rising link reads from the valley. The quieter rear relies on the mechanical bays. |
| [C02 HELIX](Architecture.html#C02/ridge) · [Detail](Architecture.html#C02/label) | 19 | 13 | 14 | 14 | 8 | 8 | 8 | 4 | **88** | The faceted crown is distinct uphill of the link. Custody labels reward a close approach. The enclosure reads dark in flat light. |
| [C03 Materials](Architecture.html#C03/front) · [Detail](Architecture.html#C03/room) | 18 | 14 | 14 | 13 | 8 | 8 | 8 | 3 | **86** | Unequal north lights, twin exhaust outlets and the end hoist give the test rooms scale. From the slope the lower loading doors disappear. |
| [D02 Cooling](Architecture.html#D02/transfer) · [Detail](Architecture.html#D02/branch) | 18 | 14 | 13 | 13 | 8 | 9 | 8 | 3 | **86** | Fan throats, isolating frames and branch pipes step down to the lower terrace. The louvres dominate a standing view. |
| [E01 Security](Architecture.html#E01/tower) · [Detail](Architecture.html#E01/operations) | 18 | 13 | 13 | 14 | 8 | 8 | 8 | 4 | **86** | A heavy offset shaft carries a much wider observation floor. The office is occupied but the interview room remains spare. |
| [F01 Dormitory](Architecture.html#F01/quarter) · [Detail](Architecture.html#F01/room) | 17 | 14 | 13 | 13 | 8 | 8 | 8 | 4 | **85** | The vertical core interrupts the repeated bedrooms. Pitched cover, drying bays and small personal items distinguish the dorm. Long sightlines repeat. |
| [F02 Apartments](Architecture.html#F02/terrace) · [Detail](Architecture.html#F02/room) | 18 | 13 | 13 | 14 | 8 | 8 | 8 | 4 | **86** | A deep timber soffit reaches past the corner glazing. The end braces catch the light. The rear uses less joinery. |
| [F03 Cafeteria](Architecture.html#F03/street) · [Detail](Architecture.html#F03/dining) | 17 | 14 | 13 | 13 | 8 | 8 | 8 | 4 | **85** | The low ridge shelters a high band of dining windows. Warm pendants and the last meal notice localize both seating runs. The service end is quiet. |
| [F04 Clinic](Architecture.html#F04/front) · [Detail](Architecture.html#F04/room) | 17 | 14 | 13 | 13 | 8 | 8 | 9 | 4 | **86** | Suspension rods clear the transfer bay. The blue clerestory contrasts with the warm entrance. Ward rails and curtain carriers read better up close than from the corridor. |
| [G01 Warehouse](Architecture.html#G01/quarter) · [Detail](Architecture.html#G01/dock) | 18 | 14 | 14 | 14 | 8 | 8 | 9 | 4 | **89** | Five numbered dock seals stand under a truss with a monitor roof beyond. The service street puts the player off the main axis. |
| [G03 Freight](Architecture.html#G03/right) · [Detail](Architecture.html#G03/room) | 17 | 14 | 14 | 13 | 8 | 8 | 8 | 4 | **86** | The weighbridge span and corner dispatch room overlook three bays. The waybill boards identify the route. A tree masks part of the walk in. |
| [G04 Cable](Architecture.html#G04/quarter) · [Detail](Architecture.html#G04/sheaves) | 18 | 13 | 14 | 13 | 8 | 9 | 8 | 4 | **87** | The outbound line leads directly back to the paired wheels. Ticketing carries the last departure. The waiting area is sparse. |
| [H01 Hydro](Architecture.html#H01/right) · [Detail](Architecture.html#H01/headworks) | 19 | 14 | 14 | 14 | 8 | 9 | 9 | 3 | **90** | Three gate cheeks sit beneath a single lifting span. Rails give the barrels human scale. The retained reservoir is shallower than the painting suggests. |
| [H02 Standby](Architecture.html#H02/quarter) · [Detail](Architecture.html#H02/room) | 17 | 14 | 14 | 13 | 8 | 8 | 8 | 3 | **85** | The braced exhaust bank stands well above the snow. The separate intakes read best from the flank. Standard switchgear repeats inside. |
| [H03 Substation](Architecture.html#H03/quarter) · [Detail](Architecture.html#H03/transformer) | 17 | 14 | 14 | 13 | 8 | 8 | 9 | 3 | **86** | Terminations, insulator stacks and cable spans distinguish the rows from the nearby storage yard. Concrete bases remain very regular. |
| [H04 Storage](Architecture.html#H04/quarter) · [Detail](Architecture.html#H04/gallery) | 18 | 14 | 13 | 13 | 8 | 8 | 9 | 3 | **86** | Circular guardrails and a connecting gallery define the receiver group. Vertical runoff gives scale. The ground within the group is flat. |
| [H05 Control](Architecture.html#H05/left) · [Detail](Architecture.html#H05/room) | 17 | 14 | 13 | 13 | 8 | 8 | 9 | 4 | **86** | The projecting watch floor turns beside a smaller roof shelter. The operations desk faces paired readings between the windows. The shaft end is plain. |
| [B3 EIDOS](Architecture.html#B3/aisle) · [Detail](Architecture.html#B3/row) | 17 | 14 | 14 | 14 | 8 | 8 | 9 | 4 | **88** | Paired aisles, header drops and tray shadows lead to the row marker. The drawers have depth and the cables return to the rack. Repetition is strongest down the long axes. |

### Project checklist

| Grounded realism | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale | Cohesion | Performance |
|---|---|---|---|---|---|---|---|
| 1 | 2 | 1 | 1 | 1 | 2 | 2 | 1 |

On the [project scale](../AssetProduction/QUALITY_CHECKLIST.md), 1 marks a remaining issue. The dispersed siting, clean snow on secondary roofs, repeated office furnishings, the [D01 storm interior](Architecture.html#D01/nave/storm) and populated stalls keep those checks open. Scale uses metres, the player camera, doors, stairs, furniture and the actual movement capsule. No separate neutral studio turntables were made. Direct review covered approaches and representative close views. It cannot rule out every intersecting fixture, material seam, small sign obscured by furniture, reflection artifact or transition in motion. No new external asset credits are required.

## Performance

[Counter excerpts](validation/borealis/measurements.txt) · [Gameplay and regression checks](validation/borealis/checks.txt) · [Earlier lift review](Performance.md) · [Project targets](../ArtDirection/PERFORMANCE_STANDARDS.md#targets)

### Fixed cameras

Godot 4.7.2 stable, Vulkan Forward+, RTX 4090. Seed 13, clear at 10.00, 65° vertical field, High at native resolution except the Low check. Windowed, uncapped, VSync off, post effects on, grain, dithering, scanlines, sharpening and retro effects off. The [runner](../../tools/maps/whiteout/review.gd) settles for 90 frames and measures 150 successive post-draw intervals at each of ten streamed views. CPU and GPU columns are mean viewport render times in ms. Calls, primitives and memory are engine monitor readings at the end of each view. The time columns give elapsed ms. The link to the counter excerpts includes the original percentiles and memory at each camera.

| 3840 × 2160 | Mean original → final | p95 | p99 | Worst | CPU / GPU | Draw calls original → final | Primitives original → final |
|---|---|---|---|---|---|---|---|
| A01 street | 4.22 → 4.74 | 6.21 | 6.24 | 6.28 | 1.05 / 4.67 | 1,107 → 1,195 | 4,556,757 → 4,808,525 |
| B01 quarter | 3.43 → 3.74 | 5.61 | 5.63 | 5.65 | 0.85 / 3.62 | 786 → 808 | 1,995,422 → 2,115,754 |
| C02 street | 3.79 → 4.38 | 5.99 | 6.12 | 6.15 | 1.15 / 4.25 | 1,181 → 1,290 | 3,843,143 → 4,122,357 |
| D01 street | 3.24 → 3.84 | 5.67 | 5.73 | 5.79 | 1.01 / 3.75 | 1,128 → 1,187 | 2,004,106 → 2,496,624 |
| F01 street | 3.57 → 4.06 | 5.81 | 5.86 | 5.97 | 1.19 / 3.96 | 1,284 → 1,397 | 3,041,925 → 3,283,385 |
| G01 street | 3.11 → 3.51 | 5.45 | 5.48 | 5.50 | 0.94 / 3.39 | 1,029 → 1,141 | 2,233,549 → 2,430,297 |
| H01 quarter | 3.12 → 3.45 | 5.42 | 5.45 | 5.46 | 0.73 / 3.39 | 585 → 654 | 1,279,546 → 1,377,744 |
| D01 nave | 3.53 → 4.48 | 6.09 | 6.11 | 6.14 | 1.35 / 4.31 | 1,479 → 1,599 | 1,767,836 → 2,409,918 |
| B3 aisle | 2.91 → 3.23 | 5.30 | 5.36 | 5.38 | 0.43 / 3.07 | 273 → 286 | 1,250,130 → 1,085,066 |
| A01 room | 4.75 → 5.61 | 6.79 | 6.87 | 6.89 | 1.33 / 5.48 | 1,263 → 1,361 | 4,288,617 → 4,553,901 |

The following means give each camera equal weight. The percentile columns show the largest per-camera values, without pooling the samples. Memory is the largest observed graphics and texture reading in MiB. Load measures scene setup before moving to the first camera. It excludes engine startup and the subsequent ride.

| Output | Mean | Highest p95 | Highest p99 | Worst | Graphics / textures | Setup seconds |
|---|---|---|---|---|---|---|
| 1080p original | 2.12 | 4.58 | 4.85 | 6.87 | 1168 / 867 | 6.37 |
| 1080p new | 2.34 | 10.63 | 15.32 | 15.38 | 1247 / 872 | 7.93 |
| 1440p new | 2.07 | 5.37 | 5.57 | 7.24 | 1338 / 946 | 6.73 |
| 4K original | 3.57 | 6.30 | 8.04 | 9.44 | 1518 / 1150 | 6.81 |
| 4K final | 4.10 | 6.79 | 6.87 | 6.89 | 1597 / 1155 | 6.82 |
| 1080p Low, 0.67 scale | 1.79 | 4.25 | 4.52 | 4.54 | 1168 / 805 | 6.94 |
| 4K earlier run | 3.92 | 6.76 | 8.90 | 34.25 | 1597 / 1155 | 6.71 |

The new 4K scene costs about 0.53 ms per frame on average across those ten views and another 79 MiB at peak. The D01 hall adds roughly 642,000 submitted primitives. Separating the EIDOS chassis batches by chamber and omitting hidden caps brought the intermediate 2,042,790 in B3 down to 1,085,066, below the original 1,250,130. Exterior masses, access steel and hand-scale hardware have separate visibility ranges. Repeated equipment uses shared meshes and materials. Solid supports and the walkable stair use simple collision. Near detail follows the existing streamed furnishing groups. Navigation cache revision 21 includes the new physical features and corrected rooms.

The earlier 4K run includes a 34.25 ms frame at the D01 street camera. It did not recur in the final fixed survey. The 1080p and 1440p runs and that earlier 4K run precede the last C03 roof and work-light detail. The Low run overlapped the compile check. Single runs on this host are noisy, including an inversion between 1080p and 1440p. They cannot establish a scaling curve.

### Populated run at 3840 × 2160

**The 16.67 ms frame budget is still missed.** The live harness starts a seed 13 raid with weather, 15 humans, 70 infected, an invulnerable test player and the lift powered. It samples from the request through the opening at B3, then relocates the player to the B2 junction. The first 150 B2 frames include the discontinuity. The next 150 measure a standing player with 37 active infected. Rides 1–2 precede the last room correction. Rides 3–6 use navigation revision 21. Miss counts started with ride 3. The peak occurred at different car heights, from 56.12 to 87.46 m. These samples do not identify a single cause. The player stayed within 0.9 mm of the car across sampled render frames. All six rides reached B3 and retained their prepared landing.

| Ride | Ready seconds | Frames | Ride mean | p95 | p99 | Worst | Frames over budget | B2 transfer worst | B2 settled mean / worst |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 9.31 | 2395 | 7.19 | 10.62 | 13.10 | 46.70 | — | 25.27 | 7.55 / 23.33 |
| 2 | 9.49 | 2301 | 7.48 | 10.98 | 13.36 | 59.02 | — | 24.31 | 7.57 / 18.47 |
| 3 | 11.18 | 1725 | 9.98 | 14.84 | 17.58 | 20.92 | 30 | 30.91 | 9.90 / 23.98 |
| 4 | 9.49 | 2367 | 7.28 | 10.78 | 12.85 | 82.69 | 4 | 23.96 | 7.42 / 17.43 |
| 5 | 9.30 | 2422 | 7.12 | 10.43 | 12.90 | 56.32 | 1 | 24.23 | 7.50 / 21.66 |
| 6 | 9.29 | 2367 | 7.28 | 10.64 | 14.10 | 72.11 | 17 | 34.88 | 7.77 / 26.01 |

This review did not measure lower-tier hardware, a release export or a complete 50-minute raid. The fixed storm imposes haze and snow accumulation for comparison. The night sample uses Medium at 0.77 scale and post effects off. Those samples differ in more than lighting. Dense fog still spills into the D01 high bay. The shared weather, grade, thermal simulation and gameplay rules were left in place.

## Verification and reproduction

Godot compiled 428 scripts. The six targeted suites reported 1,880 checks with zero failures. A separate graphical art-direction pass returned 72 checks with zero failures. The asset catalogue reported 0 errors and 11 outstanding warnings. [Runner excerpts](validation/borealis/checks.txt) include the separate fit and active interaction counts.

* All 857 scheduled rooms received fixtures. The seed 13 fit logged 8,672 articles, 481 groups, 705 supported equipment sets and 319 active room searches. Commissioning counted 330 searchable objects overall, 939 moving leaves and 610 panes. Terminal, recovery, temperature, incident and archive checks passed across the four facility profiles and ten record stages.
* Navigation synchronized all 100 tiles with 426,675 polygons. All 886 local routes, 60 surface routes, 15 snaps, four actor routes, 106 shaft segments and 5,797 capsule probes passed. These include 1,006 openings, 124 flights and all room centers. Terrain checks covered 1,004 surface points and 1,204 scenery probes. There were 21 overlying hits. Godot still reported two edge errors during repeated navigation synchronization and a Jolt queue warning on some runs. These diagnostics also appear in the [previous review](Performance.md).
* The player controller traversed 616.02 m from D01 through B3 to E02, 33.39 m through the H05 return stair and 116.71 m up the exterior D01 stair and along the header walk. Four separate lift legs passed. The populated haul covered 363.34 m and retained the inspection drive through Lower Mountain Road after 141.25 simulated seconds. The harness invokes nearby interactions directly. It does not test every input prompt or departure route by hand.

### Repeat the survey

Use Godot 4.7.2 from the project root. In PowerShell, set `$godot` to the local console executable. Use a separate capture folder to preserve the originals. Run commands sequentially because the [scene](../../tools/maps/whiteout/review.tscn) uses one review profile.

```powershell
$review = 'res://tools/maps/whiteout/review.tscn'
$root = Join-Path (Get-Location) '.godot/borealis-check'
& $godot --path . --disable-vsync --resolution 1280x720 $review -- "$root/final" architecture quick all_sites
& $godot --path . --disable-vsync --resolution 1920x1080 $review -- "$root/final_dusk" architecture quick portfolio dusk
& $godot --path . --disable-vsync --resolution 1440x810 $review -- "$root/final_storm" architecture quick sample storm
& $godot --path . --disable-vsync --resolution 1440x810 $review -- "$root/final_night" architecture quick sample night plain medium
& $godot --path . --disable-vsync --resolution 3840x2160 $review -- "$root/profile" architecture sample
& $godot --path . --disable-vsync --resolution 3840x2160 $review -- "$root/ride" live weather populated dynamic
& $godot --path . --headless --fixed-fps 60 $review -- "$root/routes" live maintenance lift shafts walk hydro_stairs routes surface access
& $godot --path . --headless --fixed-fps 60 $review -- "$root/commission" live weather commission access
& $godot --path . --headless --fixed-fps 60 $review -- "$root/haul" live weather populated haul
& $godot --path . --headless --script res://tools/maps/whiteout/plates.gd -- $root "$root/validation/borealis" final final_dusk final_storm final_night
Copy-Item -LiteralPath Documentation/Whiteout/Architecture.html -Destination $root
```

The [packer](../../tools/maps/whiteout/plates.gd) arranges whole frames on 4 × 4 sheets and writes the lookup table. The included review set contains 234 originals, 468 intermediate images and 435 final views across 67 locations. Day covers all 36 surface sites from the front, rear, left, right, above and on the approach, plus 32 thresholds, 60 room cameras and additional details. Dusk covers 46 views. Storm and night each cover ten. Reproduction on the new map creates only the current surveys. Keep the original plates and index together for historical comparisons.

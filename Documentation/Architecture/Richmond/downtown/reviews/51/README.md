# Richmond district review including East Franklin

[Street and terrain survey](../../../Survey.md) · [Two independent pilots](../../../Qualification.md) · [Timing](../../performance/51/contact/README.md) · [Measured register](../../pilot-51.json)

Eleven East Franklin properties join the 40 buildings from Main and Cary. This test has 9 full, 19 partial, 9 conditional and 14 closed sites. The walkable program has 214 rooms and 100 search locations. The [site register](stage.json) and [placement report](lots.json) identify the lots, street import, sampled support and 47 neighboring pairs. All work here is a district test. The remaining 149 briefs and the detached wharf receive no credit.

## Corrections and comparisons

The reference pack's [43 images](../../../photos.csv) guide the local proportions and street details. Compare the [General Store](../../../../Benchmark/), [Woodlands Checkpoint B](../../../../../Environment/Photoreal/Woodlands/Pass/index.html) and [Station 07](../../../../../Woodlands/station07/README.md) at gameplay distance. The brick relief and wrought rails reference Shockoe Slip, with deeper basements where the USGS grades fall away from the street. The shop names, uses, entry points and interiors are original. The sampled streets have vacant stretches at both ends. Include these views in the next comparison.

| Finding | Earlier camera | Revised camera |
|---|---|---|
| The loft at Copper Pot needed a purpose. Union suppers now have a long dressed table and a separate group of tea tables. | [Empty stretch](before/franklin_pot/day/banquet.jpg) | [Tables](franklin_pot/day/banquet.jpg) · [Place settings](franklin_pot/day/place_setting.jpg) |
| The roof view struck the next property. Raise the camera to show the front and back runs together. | [Old height](before/franklin_pot/day/roof.jpg) | [Roof](franklin_pot/day/roof.jpg) |
| The cabinet doors crossed the service bars at Moss and Grist. Set the sill 302 mm higher and test hanging cupboards against openings. | [Moss](before/cary_moss/day/pantry.jpg) · [Grist](before/franklin_grist/day/pantry.jpg) | [Moss](cary_moss/day/pantry.jpg) · [Grist](franklin_grist/day/pantry.jpg) |
| Grain consignments of different weights were almost the same size. Scale the tied bags by the cube root of the marked weight. | [Weights](before/franklin_grist/day/allotments.jpg) | [New sizes](franklin_grist/day/allotments.jpg) |
| The cap of the wall below showed through the upper boards. Where there is continuous floor coverage, recess the finish 8 mm. Keep structural and collision geometry intact. | [Clark](before/franklin_clark/day/office.jpg) · [Readers](before/franklin_arcade/day/reading.jpg) | [Clark](franklin_clark/day/office.jpg) · [Readers](franklin_arcade/day/reading.jpg) |
| A steel desk blocked the path through Ives. Offset the workstation in the flat. A separate filtered navigation query hit the search limit at Juniper. Set the maximum polygons from the measured navigation graph. | The two failed runs preceded the completed gallery. | [Bedroom](franklin_ives/day/bedroom.jpg) · [Ives walk](runtime/franklin_ives.txt) · [Juniper walk](runtime/main_1785.txt) |

The [models that changed](changes.json) include the two service openings and [14 partition repairs](partition-heights.txt). A check independent of Blender found exposed plaster at the upper room plane on each of the 14 earlier models and none across the revised 51. The [Cary coordinates](plaster.json) distinguish these changes from the intentional steel thresholds.

## Evidence coverage

The [inspection register](inspected.json) pairs each site with its manifest, mesh, room IDs and SHA-256s of all 2,638 reviewed photographs. Daylight has 1,063 shots. Dusk, night and daytime fog have 525 each. Matching [camera records](joint_views.json) preserve the original and revised viewpoints, including the roof seams and walk-up approaches beside party walls. Every image was reviewed on sheets, with native image regions for room details and closer checks of suspect finishes. The comparisons below refer to this installation. The saved selection here preserves examples before the next district changes the neighboring views.

## Walking and operation

The [deployment](runtime/deployment.json) covers 54 primary runs, two unloading and return tests, one second admission and three weather settings. These used 99 navigation regions and 61,645 polygons. The main suite recorded **22,425 checks over 6,181.45 m** including the [east](runtime/main_east.txt) and [west](runtime/main_west.txt) routes and [coil assignment](runtime/coil_mission.txt). Fourteen closed starts refused admission. Nine conditional starts exercised both states. The [separate probe](downtown/barriers.json) covered 21,438 rays through closed street openings. [Off](runtime/weather/off.txt), [Low](runtime/weather/low.txt) and [Detail](runtime/weather/detail.txt) tested rain, shelter and sound when the door opened and after it closed.

The first three-worker run in parallel with image capture issued a Jolt job capacity warning at [Garnet](runtime/s13_garnet.txt). We excluded that run. A two-worker repeat completed all 54 routes without the warning. After a process interruption between phases, we checked all site transcripts against the expected outcomes, the edit times and the private copy's input digests before resuming [Deane](runtime/profiling/deane_repeat.txt), [Franklin](runtime/profiling/franklin_repeat.txt), [restart](runtime/profiling/coil_reentry.txt) and conditions. This does not establish safety under simultaneous physics and capture load. The Linux Flatpak has the previously documented optional upscaling and native scavenger extension diagnostics before engine startup.

The [population test](pressure.json) used a separate headless path with the director off, then medium and high. The latter started with 110 and 149 agents. All 5,830 and 7,897 position samples passed. The 95th percentile director cost was 1.894 and 2.841 ms respectively, above the 1.67 ms budget. The reported high peak was 14.951 ms. No population was lost. Fifty outdoor centers were usable. Garnet was excluded. The scarcity check covered all 100 compartments, selected 30 lots and supplied 66 units across 25 stocked lots for the test seed. This is separate from the single pursuit in the rendered mission.

## Rebuilding

[Source and physics checks](checks.txt) covered 153 identical rebuilt files, 25,895 bearing points on 53 floor sections and an [edit and restoration](downtown/retention.json) isolated to one building. The suite ran 358 tests including one skipped court case. The court test ran separately in the larger development project. The default architecture verifier is missing a historical perimeter file. The archive option at 0cb14b49 supplied 3,351 historical files and passed. The source audit counted 209 distinct assets, 5,237 placements, 31 shell and 62 fixture materials and 103 texture files. Keep the [credit and font checks](../../../Sources.md) with any regenerated run.

## Further corrections to test before infill

The [Basin register](cary_bonded/day/register.jpg) and [Canal register](s13_pantry/day/register.jpg) both display Millrace settlement slips from the common desk. [Copper Pot](franklin_pot/day/menu.jpg) and [Linden Tea](cary_linden/day/menu.jpg) have identical prices and dishes. At [Orchard](n18_102/day/office.jpg) the ceiling finish stops at openings and the [terminal](n18_102/day/terminal.jpg) is set up for a standing customer opposite a clerk's chair. Compare the revised cornice, two sides of the counter, order books and operator slips at these same poses. Keep the new designs on hold until rechecked.

## Franklin and the retained rooms

The original four General Store views, Station 07 desk and office, the service bay, pharmacy and evening bank at Woodlands Checkpoint B and the Shockoe Slip, HABS industrial, market and Financial District views were the comparisons. The 23 addresses reviewed here include both sides of Deane's corner, Cary, the conditional clerks and the new line of shops at Franklin. The brick district has harder edges and less ground cover than Woodlands. Its upper course shadows, recessed doors, working surfaces and entrances need to hold up to the same close inspection. The reserved blocks are still empty.

| Property | Review in this street |
|---|---|
| Deane Market | Dark green iron in front of formed glass, visible shelving and a working counter. The entrance plate reads across the brick and the lamp picks out the delivery bell. Below the parapets and loading gate, the shadows keep the service side legible at night. |
| Bell Bindery | The white van obscures most of the distant display. Walking in from Hale reveals the books and hand press through the glass. The cross grille and lock are clearest by day. The display is unlit at night. |
| Tidewater Mutual | Stone arches, deep reveals and two blue and gold windows catch the falling sun. The read point stays clear of the column. Freight rates, claim cards and a screened waiting bench explain the clerks' route. |
| Canal Cycle | The truing stand retains adjusting nuts, axle cradle and rim at counter height. The locked rear delivery bay shows its lamp and wheel storage. A lot of wall remains clear for the service run. |
| Ashby Outfitters | Reel spindles, wrapped paddles, suspended hull, repair slips and a vise face different routes. The revised floor at the landing and beneath the forward bench has no visible plaster stripe. |
| Fenwick Furnishings | The two numbered shade bays have separate brass pulls, a locked house entrance, lower shop return and meter bank. The lamps still read at night. Check the exposed edge when the adjacent block arrives. |
| Halyard Relief | Paired seats, an interview bench and clerks' lockers distinguish the relief counter. The broad return and upper office wall are plain. Side spill across the floor changes with the upper light. |
| Freshet | Check the three masonry piers below the high shutter and the change in grade against the deep plinth. The rollers and pattern sheet, bolted crank, spare workbench and bolt storage are readable. The dispatch floor and long plinth feel sparse. |
| Turner House | Projecting blade, brass bell pads, a transfer notice and bolted double leaf all read from the pavement. The return is a largely blind wall. |
| Porters’ Exchange | Handled time clock, numbered pegs, dispatch records and two different meeting layouts. Blank back where the next property closes against the lot. |
| Harlan | Glazed test equipment, lens jig, iron gallery and lit window cases behind the tree. The lock and return remain dimmer than the arcade. |
| Garnet & Coke | Worn assay bench, weight slips and dial establish the work between records and counter. The guard rail clears the reader. Watch the blank area by the lockers. |
| Canal Night Market | The gate and recessed loading court need their own near view. The cool sales hall reads through the door, with price boards on a small grain stall. A shared dispatch desk and carton racks remain similar to Cary. |
| Basin Dry Stores | The high stair, split storage and truss spans are exposed through the transoms. Paper rolls and bottles, spice and seed counters, box stacks and numbered cooler backs separate the stalls. Late sun reaches the central aisle. |
| Chandler Cartage | Barred receipt counter, individual drawer plates and platform scale distinguish it from Harbor Griddle. The street tree shades the fascia. The records run behind the scale remains lightly stocked. |
| Moss Dairy | Cartons and price strips read on both sides of the room. The first window cut into the cupboard. The revised high sill clears the door tops and keeps the glazed opening visible from the crate table. |
| Ferry | Guided by Columbian Block and the projecting clock. Baggage tickets, roller cases, keyed cubbies and the sheltered office counter are visible behind the narrow entry. The closed floors and bare party return remain in the inspection. |
| Pine Lamp Works | Projecting sign bracket and lit red and cream shades behind intact case glass. A lamp masks the wordmark straight on. Both street approaches still identify the shop. |
| Tidewater Grist | Iron sunshades on brackets, grain scales and assigned bags replace a second striped produce awning. The four sizes were too similar and the cupboard crossed the service window. The revised pantry has a clear strip over the cupboard. From the aisle the bags progress from 8 to 32 pounds, with larger bellies, wider shoulders and different tie heights. |
| Ives Drug | Medicine jars, secured dispensary, a separate flight to the flat and the revised bedroom desk. The living room remains open beside the stair discharge. The bedroom and passage now show uninterrupted boards. |
| Pear & Pine | Short produce shop with crates, basket and striped shade. Compare the deeper corner at Grist, metal canopy, milling history and rear workroom. The shared retail shelving and tills still belong to the same source. |
| Copper Pot | The early banquet room had too little furniture. The union table now has checked linen, settings and a book. Tea tables, a hutch and a menu stand opposite. Looking back from the stairs shows the added tables and undisturbed floor. The corrected roof view clears the hotel, with the neighboring roof still in the shot. |
| Reid House | Low domestic door beside Ives, simple casing, panelling and an arched light. A tree covers part of the formal front. The stoop clears the adjacent shop. A narrow gap separates the return from the adjacent wall. |

## East Main and the East Franklin shops at 51 properties

I compared the same seven Main Street properties, Clark Camera and Stagg Optical against their previous joined district views. The supplied photographs of the Mutual Building stairwell, Masons Hall archive and street side, Ellet, Todd and Lawrence, the Columbian Block and Richmond iron shopfronts inform the comparisons. I used the [General Store](../../../../Benchmark/), [Station 07 desk](../../../../../Woodlands/station07/after-desk.jpg) and [Checkpoint B lift](../../../../../Environment/Photoreal/Woodlands/Pass/after/motor_service_lift.jpg) as the in-game comparisons.

### Floor repairs

The plan, placement, contact data and camera positions match for the nine inspected buildings. Five of the building models changed. The most visible correction is at Clark Camera. In the previous office view a pale strip crossed the floor between the photographer's desk and the tripod. A plaster partition below reached the surface of the boards. It also broke through at the [head of the stair](franklin_clark/day/landing.jpg) and in the [repair aisle](franklin_clark/day/repair.jpg). The connected grain of the [office boards](franklin_clark/day/office.jpg) now shows past the stair post, beneath the chair and behind the printing bench. The dark strip directly between the door jambs is the threshold.

I compared native pixel details from the lower half of the 22 upstairs room views on the five replacement models, plus the close [portrait camera](franklin_clark/day/portrait.jpg) and [enlarger](franklin_clark/day/enlarger.jpg). For this comparison I selected the area of greatest local change. The room samples also include walls, door hardware or stairs where little floor is visible. Clark's five floor comparisons show the repair clearly. The four Main Street buildings have much smaller changes in the upstairs views. The optician, camera and process equipment represent fictional tenants. The neighboring lots shown here are those present in the 51-building district.

### Site observations

* **1783 Ward Four Hall.** The [lectern and benches](main_1783/day/assembly.jpg) face the numbered wall plaque. Relief and minute drawers, brass pulls and ledgers give the archive a clear purpose. The gallery and committee room are plain beyond the stair and table. Daylight reaches the reading chairs and the papers between them. Unbuilt land shows beside the west wall.
* **1785 Juniper Lunch.** The counter display, rounded coffee urn and checker tiles still read clearly from the entrance. The [paired basins](main_1785/day/basins.jpg) stand over the marked tile floor. The brass nosing and walnut handrails lead to an open banquet floor. The service alley faces an almost blank brick rear wall.
* **1787 Franklin Coil.** The service plate beside the open door names Juniper. The [winding station](main_1787/day/armature.jpg) shows the motor, copper reels and task lamp. The contracts room has a long open end. The generator, lockers and carton stock leave a wide aisle.
* **1789 The Linden.** The [clock case](main_1789/day/clock.jpg), open ironwork on the balcony, call panel and curtains read from the walk. The laundry cart remains in deep shade. These are exterior views of a closed property.
* **1791 Fennel Tea Rooms.** The [reading rug](main_1791/day/library.jpg), framed artwork and red stair runner distinguish the club. Juniper uses similar office furniture, kitchen equipment and basins. The rear windows face a narrow, enclosed brick court.
* **1793 Rowan Remedies.** The shop window bottles and [prescription drawers](main_1793/day/prescriptions.jpg) read at different scales. The wheelchair remains beside the counter with the aisle visible. The upstairs rug, hanging curtains and bathroom tile show no exposed partition cap in these views.
* **1795 Hale Watch Repair.** The hanging clock, twin cases and [open mechanism](main_1795/day/work.jpg) make the watch trade recognizable. A short stretch of the long repair bench contains tools. The high wall above it and the private room door are bare.
* **Clark Camera.** The brass lens, bellows and backdrop stand out against the bright windows. Developer trays, negative strips and order notices distinguish the workstations. Long stretches of the packing area, receiving room and repair wall still have little to look at.
* **Stagg Optical.** The [exam chair and instrument](franklin_view/day/exam.jpg) have a clear approach beside the desk. In the shop the clock, frame display and numbered drawers identify the [waiting bench](franklin_view/day/waiting.jpg). The shipping enclosure behind the office has one crate and a single rack.

### Later light and visibility

At dusk a window-shaped patch of sun reaches the Hall's reading chairs and coat bench. Franklin's desk and the front face of the counter catch the low light. The [tea shop's reading rug](main_1791/dusk/library.jpg) and Rowan's patterned blanket hold their colours well. A small lamp picks out Rowan's delivery door in the rear alley.

At night the [relief drawer label](main_1783/night/ledgers.jpg), Juniper's cup and cutlery and the stair fittings remain distinct. The Juniper address on the [Franklin service sign](main_1787/night/reader.jpg) is darker but still legible up close. Both projecting clocks have low contrast against dark skies and show fixed times. The [Linden cart](main_1789/night/laundry.jpg) is hard to distinguish from its surroundings at a distance. At native scale the frame and checked liner remain visible. I could distinguish the film speed markings on Clark's [stock cartons](franklin_clark/night/stock.jpg) at close range only. The spectacle rims beside the Stagg eye chart are also faint. The brighter service desks and the office lamps remain clear from the approach.

In fog the [crosswalk](main_1783/fog/street.jpg) and [Stagg frontage](franklin_view/fog/front.jpg) lose distant contrast. The doors, nearby lamp posts and canopies still separate from the masonry. The upper landing, office and repair boards at Clark show the same correction at fixed pixel positions across all four conditions. The service sign and clock hands are easier to see than at night. There was no newly obstructed view in these nine sets. Several exposed end walls and glimpses of empty parcels will change with further construction. This inspection does not settle the combined gameplay or performance checks.

## Measured coverage

| Property | Day | Dusk | Night | Fog | Room details |
| --- | ---: | ---: | ---: | ---: | ---: |
| main_1783 | 25 | 14 | 14 | 14 | 32 |
| main_1785 | 25 | 14 | 14 | 14 | 32 |
| main_1787 | 23 | 14 | 14 | 14 | 24 |
| main_1789 | 15 | 8 | 8 | 8 | 0 |
| main_1791 | 21 | 13 | 13 | 13 | 36 |
| main_1793 | 29 | 15 | 15 | 15 | 40 |
| main_1795 | 20 | 10 | 10 | 10 | 12 |
| franklin_clark | 22 | 12 | 12 | 12 | 28 |
| franklin_view | 16 | 8 | 8 | 8 | 12 |
| Total | 196 | 108 | 108 | 108 | 216 |

All 520 camera poses in the fourth gallery match the third gallery. 520 files have different SHA-256 digests. I reviewed all four sets again from overview sheets and native samples. The nine photo sets passed the district checks on capture conditions, plans, exported geometry, contacts, navigation, station coverage, matching poses and JPEGs at 1920 × 1080. The final column counts one native crop in each reachable room per lighting condition. A sample may fall on a jamb or wall, so I also used the complete views. Separately I checked 13 shop details, 24 daylight floor comparisons and nine matched samples of the Clark floors at dusk, at night and in fog. The five added camera and optician close views were shot only in daylight.

## Fourth Richmond review of Cary, South 13th, North 18th, North 19th and Readers Arcade

I inspected all 476 Godot images for these ten addresses in the 51-site district, including the four sealed shops from outside. I used comparison sheets for every angle and checked native pixel details from 96 of those views, covering all 42 reachable rooms by day and a detail at each property in dusk, night and fog. The additional side-by-side checks below include 18 images of three other properties. Counts in the table cover the ten primary addresses only.

I also opened nine full 1920 × 1080 views. These cover the reading and committee rooms, the repair rooms at Hicks and Clark, Clark’s office, the kitchen at Orchard Court, Riverbend’s drafting room and the two packing rooms at Moss and Grist.

The earlier gallery used the same 476 camera poses. 0 JPEG digests matched. The geometry matched for 24 of 40 property and lighting pairs. All four changed properties in this set received the upper floor correction. I compared the supplied Shockoe Slip 04 and 10 street elevations, Slip 03 timber and Ellet, Todd and Lawrence 01 masonry with the [General Store](../../../../Benchmark/), [Checkpoint B service bay](../../../../../Environment/Photoreal/Woodlands/Pass/after/motor_service_lift.jpg) and [Station 07 desk](../../../../../Woodlands/station07/after-desk.jpg).

| Address | Day | Dusk | Night | Fog | Native | Observations |
|---|---:|---:|---:|---:|---:|---|
| Ash Camera | 12 | 5 | 5 | 5 | 5 | The display camera clears the film lettering. The tree shades the upper windows at dusk. The entrance glows over the crossbar, and the steps remain visible beyond the hydrant. A long blind side wall faces open ground. |
| Cates Optical | 13 | 5 | 5 | 5 | 5 | Daylight catches the narrow spectacle rims. The rising masonry base shows the grille below the right display. A lamp singles out the locked entrance, though the west angle offers little beyond brick. |
| Hicks Paper | 18 | 12 | 12 | 12 | 11 | The upper landing meets a raised steel threshold. The repair bench and office sit on timber. At the packing bench the label is visible beside the tool roll. The ledger rack is very dark at night. |
| Overland Starter | 17 | 7 | 7 | 7 | 8 | The rails meet the sidewalk on either side of the flight. Brushes, wire and a work order sit by the rotor. The dispatch arrangement repeats at Exchange and both rows of cartons use similar labels. |
| Exchange Machine | 25 | 14 | 14 | 14 | 13 | The brace, paired bolts and reader are clear near the entrance. At the top of the stair the steel saddle follows the gallery doorway. The wide motor shutters lose lettering in shadow. |
| Harper Lenses | 11 | 5 | 5 | 5 | 5 | The single low step sits clear of the door bar. The display behind the glasses reads dark even by day. Cates and Ash share the brass handles and locking bar. |
| Orchard Court | 27 | 14 | 14 | 14 | 12 | At the stair return the window and radiator remain unobstructed. The apartment floor reaches the steel plate between tile and timber. The office chair faces the back of the display. A landscape repeats in the bedroom and lounge. The cream ceiling trim stops above each kitchen doorway. |
| Laurel Cleaners | 19 | 6 | 6 | 6 | 5 | The two washers remain behind the dark display. The brass number, padlock and garment tickets 170 to 173 are distinct. The delivery steps, rainwater pipe and balcony fit in the narrow rear gap. |
| Riverbend | 33 | 14 | 14 | 14 | 14 | The drafting room floor continues beneath the tables and rolls. The diagonal gray line across the former boards is gone. The dock lamp marks the steps and the pass reader remains visible. The loading floor still has broad empty areas. |
| Readers Arcade | 19 | 12 | 12 | 12 | 18 | The floorboards continue under the nearest lounge chair. Drawer fronts and book labels break up the aisle, while the near end panel fills much of the right edge. The new secretary desk and records frame the committee table. A street lamp partially obscures the sign head-on. |

The fog softens the house numbers at a distance. The iron rails and tread edges remain distinct in the Cates and Overland approach views. At Exchange the light over the crew door picks out the usable entrance across a row of dark shutters. At Riverbend dusk light reaches the loading floor through the monitor glazing.

### Corrected timber and window clearances

The third installation exposed gray plaster through the upper wood finish. The revised model ends the top of each affected partition 8 mm below the deck. The check compared 97 matching positions across 14 exported buildings. Each cap moved down 8 mm and all 14 physics records retained the same solids. The ten primary addresses include nine corrections at Hicks, six each at Orchard Court and Riverbend, and five at Readers Arcade.

I compared 50 native crops at matching positions, including the two corrected windows and the upper floor at Clark Camera. At Readers Arcade, timber is visible where the plaster patch lay beneath the chair. At Riverbend, that correction also clears the stripe beneath the drafting table. The long pale stripes across Clark's office and repair room have gone. Gray strips at four other openings align with the separate 12 mm raised steel thresholds. I checked the plates in the models, in the Orchard Court kitchen view and in landing views at Hicks, Riverbend and Exchange.

At Moss and Grist, the packing window sills now sit at 2.265 m above the floor, up from 1.963 m. The daytime pantry views show the cabinet top and the raised sill in the same frame. A strip of wall now separates the two. I checked the corresponding packing room views in all four conditions.

### Remaining observations

The long blind party walls, low contrast in the optical displays, repeated stock labels and shared furniture remain visible. The ceiling trim gap at Orchard Court corresponds to the end of each solid wall segment in the walkup generator. This inspection covers the recorded camera positions. It cannot establish what a player sees at each of the 97 model corrections. Navigation, interactions, performance and district admission have their own checks.

## Lunch rooms, rentals and caretaker flats

The two Cary lunch rooms had the only changed model digests among the nine sites I reviewed. Their upper decks sit above plaster partitions. In E3 the upper faces of some partitions occupied the same plane as the boards. In E4, Harbor’s plaster tops at the two cross walls dropped from 3.816 to 3.808 m. Linden’s top at the single cross wall dropped from 3.688 to 3.680 m. These are direct GLB measurements of the plaster primitive in `Shell`. Exactly 96 vertex records at 20 positions moved vertically at Harbor, 60 at 12 positions at Linden. No other plaster coordinates changed in either primitive. The 71 Harbor and 55 Linden collision records match E3 exactly. See [the plaster measurements](plaster.json). The fixed cameras show little difference to the eye in these areas. They cannot demonstrate the absence of shimmer during motion.

I reviewed all 488 captures in the fourth gallery against the third gallery. The set comprises 185 daylight and 101 each at dusk, night and fog. I opened contact sheets of each view and native sections of 45 reachable room cameras in all four conditions, 180 details. I took broader crops at the stair bottoms, lock, bell, ledger and wood finishes. The fog views retain clear entrance markers and soften the outer blocks. I saw no new obstruction or visible plaster stripe.

All 488 poses, weather settings, render presets, times and seeds match. The plans have identical parsed content. All JPEG digests differed from E3. [The comparison ledger](fittings.json) holds SHA-256 for each view and its E3 counterpart, the E4 manifest, building and receipt digests and corresponding room IDs. The numerical measure is mean absolute RGB difference on a 240 by 135 JPEG preview, on a 0–255 scale. It helps prioritize the side-by-side check. It does not establish visual quality. The largest differences per mode were day cary_wick/street (0.664), dusk n18_cafe/lock (0.543), night cary_wick/street (1.032), fog franklin_porter/street (0.803).

The original Shockoe Slip 03 and 04 shopfronts, 17th Street 30 and brickwork 35 from the supplied album informed the street and alley comparisons. The approved General Store and Station 07 dispatch views guided fixture contacts and handling details. No new site count, gameplay result or acceptance is implied.

| Site | Day | Dusk | Night | Fog | Rooms | Matched observations |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| cary_harbor, Harbor Griddle | 29 | 19 | 19 | 19 | 10 | Wood grain runs through the visible upper landing, long table, archive and ledger office. The kitchen checkerboard, wash tiles, stair newel, fluted service counter and upper room feet still sit where expected. The lone chair by the windows leaves much of that room empty. |
| cary_linden, Linden Tea | 27 | 17 | 17 | 17 | 8 | The boards at the landing and around the round table bases read continuously. No plaster bars cross the floor. The coat wall, wash floor, sofa and worn green counter remain aligned. The ledger desk and stock cartons still closely repeat Harbor. |
| cary_elm, Elm Alterations | 14 | 6 | 6 | 6 | 0 | Front stairs reach the pavement. The order card and form are visible from the threshold. Leaf cover masks the upper sign at the straight-on angle. Narrow iron strips on the treads lose definition at a distance. |
| cary_wick, Wick Lighting | 14 | 6 | 6 | 6 | 0 | Both closed entries retain separate stairs and the ramp belongs visibly to the next shop. The porch and lamp shade stay readable. The street lantern obscures part of the sign. |
| s13_finch, Finch House | 23 | 13 | 13 | 13 | 8 | The stamp, rent envelope, book and radio sit on the desktop. The chair remains drawn back on the floor. The sorting trays and keyboard sit on the service counter. Threshold and corridor remain lit. The terminal lettering still reads dimly at night. |
| franklin_porter, Hudson Lodge | 24 | 13 | 13 | 13 | 8 | The numbered call board, repair bench, coil leads, brass bell and case remain distinct. The stool, lounge and tool chest keep the central lane open. The beds, kitchenette and shelf cartons retain the same strong resemblance to Finch. |
| main_davis, Davis Rooms | 22 | 13 | 13 | 13 | 8 | The larger bank of boxes, return pipes, bedside book and reel differentiate this maintenance flat. The empty margin beyond its east wall remains conspicuous in low sun. |
| n18_cafe, Broadleaf Coffee | 17 | 8 | 8 | 8 | 3 | The machine, bar stools, back counter and wash stall stay in place. Dusk picks out the rear lettering. It remains faint at night. |
| n18_studio, Poe Studio | 15 | 6 | 6 | 6 | 0 | Both ends of the crossbar still anchor the closed doors. Camera, cable and collection drawers stay visible through the display. Tree cover and the spare rear alley remain familiar limitations. |


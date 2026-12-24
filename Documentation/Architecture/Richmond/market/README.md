# Millrace Market

**Phase B study only.** Three isolated Godot projects place different plans on the same surveyed East Main footprint, OpenStreetMap way 207703636. All three retain the `main_market` key and seed 176131. None of these three installations is counted. The later [independent exchange review](../studies/Trades.md) records the separate decision for compact halls before Cary. See [the survey](../Survey.md), [the design brief](../Programs.md), [the trial register](trials.json) and [the original issues](before/frames.json).

## How the buildings differ

| Study | Width × depth | Structure and circulation | Playable rooms | Fitted triangles | Walk checks | Walk length |
|---|---:|---|---:|---:|---:|---:|
| [Hall](hall/day/front.jpg) | 38.878 × 29.804 m | Steel trusses and a glazed ridge over four pairs of stalls. A separate side entrance serves two locked floors above the scale house. | 6 of 13 | 356,642 | 113 | 176.16 m |
| [Exchange](exchange/day/front.jpg) | 22 × 21.5 m | Bowstring trusses over paired longitudinal counters. Cart lane on the west, stair to a locked broker’s floor behind the service wall. | 4 of 7 | 168,732 | 92 | 90.60 m |
| [Narrow](narrow/day/front.jpg) | 19 × 18.5 m | A single transverse pair faces the windows. A back bench at each stand leaves the center aisle open to the wash room. | 4 of 7 | 134,527 | 92 | 81.01 m |

The hall at elevation 6.246 m spans a drop of 2.655 m under the footprint. The solid plinth extends 290 mm below the lowest sampled ground. Its front apron descends 145 mm in 1.5 m to the paving. The two shorter plans use their own ground and entrance samples. The [lot audit](../../../../tools/architecture/puas/lots.py) found no uncovered ground, road conflict, escaped footprint or failed entrance on any of the three final test assemblies. The route checks crossed the public opening, visited the reachable rooms, tested the closed doors, and inspected three searches in first and third person. A single food supply budget feeds the cartons, ledger and pantry. The public hall and admitted working rooms define partial access.

## Construction references

The [photo index](../photos.csv) retains owner-supplied filenames, sources, rights, dimensions and checksums. Ron Cogswell’s 17th Street Farmers Market photograph 30 informed the stall valances, shade and pavement edge. Adamiglehart’s Main Street Station photograph 55 informed the high glazing and repeated steel span. AboutMyTrip dotCom’s Cary and 14th photograph 02 informed the scale and stepped cornices of the side offices. The business, plan and story are fictional. No photo pixels enter the materials. The [approved barn aisle](../../../Environment/Photoreal/Woodlands/Pass/after/hay_barn_inside.jpg) provided the comparison for readable steelwork in shade. Compare [Station 07](../../../Woodlands/station07/after-door.jpg) for handle wear and threshold construction. See [source records](../Sources.md) for the palette and reused furnishings.

The terrain uses USGS 3DEP. Street and footprint data are © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). The boundary and source digests travel with the trial record.

## Reproduce

Run on an imported checkout from the repository root with the GIS dependencies in [requirements.txt](../../../../tools/geo/requirements.txt). Each invocation makes a new isolated project under `.godot`. Omit `--light` to run the compiler, placement check, navigation bake, source check and physical walk without a rendered view.

```sh
python -m unittest tools.architecture.puas.test_market_furnish
python -m tools.architecture.puas.city_study --key main_market --light day night fog
python -m tools.architecture.puas.market_hall_study exchange --light day night fog
python -m tools.architecture.puas.market_hall_study narrow --light day night fog
```

[The plan](../../../../tools/architecture/puas/market_hall.py) accepts only the reviewed detached site with a single level grade and a clear entrance. The [compact runner](../../../../tools/architecture/puas/market_hall_study.py) binds the actual survey frame and [camera list](../../../../scripts/world/puas/market_hall_poses.gd) inside its scratch copy. Source digests in the register refer to those copies. The low preset uses the same detailed property at 0.67 render scale with a 1920 × 1080 output. Short capture times in the frame records cannot establish sustained performance in a busy block.

## Corrections and retest

The first cart gate had two solids and an 8 mm gap on the center line. A continuous collision panel now backs the overlapping astragal. The original exterior ray test and the physical walk pass. A later pass also corrected the direction of the lettering so each side reads “KEEP CLEAR”.

| First view | Change | Repeat |
|---|---|---|
| [Truss](before/hall-truss.jpg) | Closed a daylight gap over the west arcade and tied the eave trim to the wall. In the exported GLB, projecting the western arcade triangles onto the wall between z −21.91 and −0.31 m and y 8.581 and 9.229 m reduced the exposed area from 13.9968 m² to zero. | [West bearing](hall/day/truss.jpg) |
| [Approach](before/hall-approach.jpg) and [jamb](before/hall-entry.jpg) | Extended both steel braces to the sloped soffit, added bearing plates and terminated the stone at the entrance shoes. | [Canopy](hall/day/approach.jpg) and [shoes](hall/day/entry.jpg) |
| [Back wall](before/hall-arcade.jpg) and [cold store](before/hall-cold.jpg) | Recessed the lower roof, added a fascia and returned service line. Changed the cold store boards to paving with a trapped floor channel. | [Arcade](hall/day/arcade.jpg) and [cold store](hall/day/cold.jpg) |
| [Scale house](before/hall-court.jpg), [stairs](before/hall-stairs.jpg) and [roof](before/hall-roof.jpg) | Inset the exposed wood slabs. Cut partitions back beneath the roof. Added belt courses, a side hood, stair skirts and rail returns, and condenser plant on the service roof. | [Court](hall/day/court.jpg), [steps](hall/day/stairs.jpg) and [roof](hall/day/roof.jpg) |
| [Exchange rear](before/exchange-rear.jpg), [narrow flank](before/narrow-west.jpg) and [aisle](before/narrow-market.jpg) | Kept the auction floor edges and soffit behind the enclosing masonry, redirected the return pipes away from the gate, removed duplicated sheet seams and added the service fascia. | [Rear](exchange/day/rear.jpg), [west](narrow/day/west.jpg) and [aisle](narrow/day/market.jpg) |
| [Dispatch](before/hall-dispatch.jpg) | Corrected the counter labels, unloaded scale indication and coffee sight glass. | [Till](hall/day/dispatch.jpg), [dial](hall/day/scale.jpg) and [urn](hall/day/coffee.jpg) |
| [Grilles](before/hall2-east.jpg) and [hood](before/hall2-stairs.jpg) | Moved the ventilation grilles away from the floor band and secured the stair hood. | [East](hall/day/east.jpg) and [stairs](hall/day/stairs.jpg) |
| [Loading apron](before/hall2-rear.jpg) | The raised center of the paving covered the ramp toe. Changed the drop and added a sloping steel lip. At the sealed rear gate, paving still cuts the toe unevenly near the center. Keep this joint open for review. | [Revised apron](hall/day/rear.jpg) |

The three baseline walks total 297 checks over 347.77 m. A separate test extended the route across both axes and included the other side of the sealed cart gate. The shorter plans initially covered only 75.54% and 71.67% of the frontage. Adding the far end of the customer aisle brought the lateral and longitudinal span above 85% in all three cases. The extended hall route passed 116 checks over 187.01 m. Exchange passed 96 over 105.59 m and Narrow passed 96 over 92.13 m. All three reached a terminal and completed six storage views apiece. The barrier checks passed 882, 378 and 324 rays respectively.

## Inspection scope

All 142 final images were inspected and matched to their file hashes. The 66 daytime frames include all 14 reachable room views across the three plans at 1920 × 1080. In all, 32 daytime frames were inspected at native resolution, including scale, coffee, pottery and bread close views. The other 34 were viewed at 556 pixels wide. Both adverse passes were checked at 420 pixels wide for approach, front, rear, street and all reachable rooms. Low repeats were checked at 660 pixels wide. See the individual `inspected` lists in the [register](trials.json).

The [long aisle](hall/day/market.jpg) and [reverse](hall/day/return.jpg) lead directly to the gate and windows. In the [shorter plan](narrow/day/entry.jpg) the customer turns before a bench. The exit route passed. The [new dial](exchange/low/scale.jpg) points to zero with the tray clear, and the [coffee glass](narrow/low/coffee.jpg) stays dark under the lamp. Bread shelves are nearly stripped, with [crumbs and boxed rye](narrow/day/bread.jpg) left beside the empty display. The small Mill Creek mark on the clock remains as a manufacturer's name. The point on the [shipping envelope](hall/low/ledger.jpg) is a torn edge.

The [night fascia](hall/night/front.jpg) is difficult to read at street distance. Thin lettering softens on Low. Floor contact shading under legs and carts is weak in these studies. The tables around the hall perimeter, repeated cases and the rear offices of the two shorter plans still look alike. The studies predate the later pilot contact treatment. The adjoining buildings, occupied-block performance, severe weather, repairs to the sealed loading joint and a second survey installation remain open.

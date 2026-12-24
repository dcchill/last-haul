# Moss Tea & Grocery

**Private Phase B study.** [The new corner](main_corner/day/street.jpg) sits on the East Franklin and North 19th survey at OpenStreetMap way 207696487. It uses a separate Godot project, the same roads, and an isolated navigation bake. The [trial register](trials.json) records the exact assembly and source files, lot and barrier tests, walk, and [camera](../../../../scripts/world/puas/corner_store_poses.gd) receipts. The pilot and the production count are unchanged.

## What the corner changes

The [survey](../Survey.md) fixes a working rectangle of 11.943 × 23.974 m, shifted 47 mm and set back 250 mm on edge 3. The floor at y 12.769 m stands 80 to 434 mm above the sampled ground. Its approach drops 247 mm in 3 m. The front road ray meets East Franklin Street. The exposed left return faces North 19th Street. Both [east](main_corner/day/east.jpg) and [rear](main_corner/day/rear.jpg) walls stay blind against ways 207696495 and 207696517.

[Deane](../downtown/main_1801/day/corner.jpg) uses a rounded right corner, deli and outside stair. Here a square transfer supports a [clipped upper corner](main_corner/day/facade.jpg). Studios and a shorter apartment share [a private stair](main_corner/day/gate.jpg) halfway along the left return. The upper windows stop above that stair and the lower [service roof](main_corner/day/roof.jpg) carries two condensers. Metal seams fall toward the street hoppers. Stock arrives at a separate [side door](main_corner/day/delivery.jpg). Inside, two transverse [grocery aisles](main_corner/day/return.jpg) lead to a tea bench, receiving room and accounts office. A clerk works the [register](main_corner/day/terminal.jpg) from the blind wall.

Compare Shockoe Slip photographs 01 and 05 with Columbian Block 01 and 02 in the [owner's index](../photos.csv). They informed the painted returns, battered corner piers, entrance scale and stacked openings. The business and work sequence are fictional. No reference pixels were used in the assets. The [approved store](../../Benchmark), [regional shop approach](../../../Environment/Photoreal/Woodlands/Pass/after/pharmacy_evening_west.jpg) and [Station 07](../../../Woodlands/station07/after-door.jpg) informed the handled goods, threshold wear and lighting. See [asset sources](../Sources.md). Elevations use USGS 3DEP. Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).

## Tests and repeat views

The [plan](../../../../tools/architecture/puas/corner_store.py) accepts the exact saved site frame and constrains the upper chamfer and floor height. The [fittings](../../../../tools/architecture/puas/corner_furnish.py) retain 16 low bays and two wall bays in contact atlas order. A single food supply budget serves pantry, stock and records. The doors to the loft stair and receiving platform remain physically closed.

Two early walks caught a failed return past the end shelf. Both runs moved inward to clear the west aisle. After a successful 78.95 m walk, the first image survey caught further defects. The corrected 79.35 m run passed 119 checks, two door transitions and six first and third person search views. All 576 barrier rays passed. The lot audit found no conflict. The isolated building has 188,682 exported triangles and four reachable rooms. Run with the GIS dependencies from the repository root on an imported checkout.

```sh
python -m unittest tools.architecture.puas.test_corner_store
python -m tools.architecture.puas.city_study --key main_corner --light day night fog
```

| First view | Correction verified in Godot | Repeat |
|---|---|---|
| [Threshold](before/threshold.jpg) | Set the west display sill back to clear the entry mat and turning space. Set tins and price boards on the internal ledges. | [Entrance](main_corner/day/threshold.jpg), [sales](main_corner/day/sales.jpg) |
| [Pantry](before/pantry.jpg) | Moved the coffee maker to the end of the existing lead. Added regressions for the sill and the appliance. | [Sink](main_corner/day/pantry.jpg), [tea bench](main_corner/day/tea.jpg) |
| [Gate](before/gate.jpg) and [loading door](before/delivery.jpg) | Added bar keepers, a shackle and jamb bolts. Moved the signs clear of the stone lintels. | [Gate](main_corner/day/gate.jpg), [loading door](main_corner/night/delivery.jpg) |
| [Inside the dock](before/receiving.jpg) | Braced the inside face with a crossbuck, return handle and through bolts. | [Receiving](main_corner/day/receiving.jpg) |

All 23 original daytime views were inspected at native resolution. All 60 repeat frames were inspected. The [sales](main_corner/day/sales.jpg), [blend](main_corner/day/blend.jpg), [receiving](main_corner/day/receiving.jpg) and [office](main_corner/day/office.jpg) rooms, entrance, sink, tea bench and both side closures were viewed at 1920 × 1080. Remaining repeat frames were checked at 608 pixels wide by day, 480 for night and fog and 688 for Low. The Low set retains the detailed building at 0.67 render scale. The [shelf](main_corner/low/aisle.jpg) and [ticket](main_corner/low/ticket.jpg) still show goods and prices on the right levels. Small text is soft. The delivery lamp still throws glare onto the center letters. Stock cartons repeat at the back and the sign is dim from [across Franklin at night](main_corner/night/front.jpg). Finish and performance in a populated block, both adjoining buildings, cold-weather variants and interior access to the private floors remain outside this study.

## Other candidate corners

These are [site frame](../../../../tools/architecture/puas/site_frame.py) measurements from the six proposed corner stores. The solver reports conservative rectangles, which can differ from a hand-fitted pilot. Each row needs its own frontage, blind-wall and circulation decision. A suitable rectangle alone cannot issue a building.

| Way | Working dimensions, m | Entrance offset, m | Return or constraint |
|---|---:|---:|---|
| 207706411 | 14.11 × 15.22 | +3.14 | Deane. Right to North 18th. West attached. |
| 207710039 | 12.25 × 11.82 | −5.11 | Shallow left corner at North 18th. Keep the side stair clear of a doorway just 1.02 m from that corner. |
| 207696487 | 11.94 × 23.97 | −4.95 | Moss. Deep footprint with both side service doors on North 19th. |
| 225586222 | 12.76 × 26.77 | +4.39 | South 15th return only 2.85 m from the street. Test a rear service entry to Lombardy Alley instead. |
| 225102302 | 11.19 × 22.72 | −4.57 | Held out on Cary. 1.044 m approach drop over 5 m and blind rear. |
| 225102317 | 5.10 × 14.62 | −0.22 | Narrow main rectangle. Resolve the secondary wing and stepped shared walls before placing a stair. |

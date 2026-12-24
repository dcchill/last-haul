# Counter shops on measured sites

These four fictional tenancies ran in a private project with Deane and Bell. They use the [USGS and OpenStreetMap survey](../Survey.md), © OpenStreetMap contributors, ODbL. Neither pilot supplied one of the four sites. Every result remains under review with zero production credit. The isolated street views show empty neighboring plots.

The [source register](../photos.csv) identifies the supplied Shockoe Slip commercial fronts 10 and 27 and Stearns Iron Front 01. The short and tall bays, glazed transoms and molded iron over stone plinths follow those observations. No photo supplied pixels for the models. The [General Store](../../Benchmark/), [Checkpoint B pharmacy](../../../Environment/Photoreal/Woodlands/Pass/after/pharmacy_evening_west.jpg), [Station 07 desk](../../../Woodlands/station07/after-desk.jpg) and [revised wear examples](../../../Loot/wear/near-pair.jpg) guided the lit entrance, letter trays, ticket printer, brass fittings and rubbed metal.

| Survey lot | Measured width × depth | Program and route result | Frames reviewed |
| --- | --- | --- | ---: |
| East Main way/365615569 | 6.15 × 24.21 m | [Peale Camera](east_image/study.json), barred display. Insertion rejected. | 21 |
| East Main way/365615564 | 5.17 × 16.64 m | [Lacy Papers](east_lace/study.json), open side stair to a book repair shop. 145 checks over 92.38 m. | 38 |
| East Franklin way/207703653 | 13.64 × 6.69 m | [Stagg Optical](franklin_view/study.json), one floor with a cross aisle through the office. 94 checks over 39.55 m. | 29 |
| East Main way/207696502 | 4.91 × 23.50 m | [Dunn Film](main_roll/study.json), reversed stair with separate packing and receiving. A collection slip from Deane's till admits the player. 201 checks over 217.21 m. | 44 |

## Corrections and recheck

* Peale's [old entrance](before/east_image_street.jpg) hung above grade. The two windows repeated the tripod. Six stone steps, paired iron rails and brick risers now bridge a nominal 1.011 m drop. Compare the [approach](east_image/day/street.jpg), [stoop](east_image/day/stoop.jpg), [crossbar](east_image/day/lock.jpg) and [camera](east_image/day/camera.jpg). The right window has a separate velvet platform. The shallow-case lettering still cuts across the tripod view.
* [Lacy](before/east_lace_sales.jpg) and [Dunn](before/main_roll_sales.jpg) lacked useful stock opposite the till. The new shallow cabinets leave the operator clear. Check [ledger stock](east_lace/day/stock.jpg), [sample cameras](main_roll/day/stock.jpg) and the [reader](main_roll/day/reader.jpg). The repeated shelf rhythm and sparse upper workshop walls remain visible.
* Stagg's [fitting table](before/franklin_view_sales.jpg) needed stronger identification. Its samples now sit clear of the rear rail, with a framed [chart and test pairs](franklin_view/day/stock.jpg). The [office](franklin_view/day/office.jpg) wall remains sparse.
* A placement check caught two exterior rain pipes crossing blind rear boundaries at Peale and Stagg. The [builder](../../../../tools/architecture/puas/counter_sites_build.py) now keeps the drain inside the masonry on these faces. Compare [Stagg's rear](franklin_view/day/rear.jpg) with [Dunn's court](main_roll/day/rear.jpg). The repeat reported no unresolved conflicts on six placements.

All 132 corrected day, night and fog files were opened and checked against the rendered hashes. Day review included every accessible room. The three sample shelves, Peale's camera and the stoop were also viewed at native resolution. Review of the rest used reduced images. The six-building bake contained 842,883 fitted and exterior triangles. All 1,404 barrier rays and the movement suite passed. This trial provides no whole-district performance result.

## Repeat

Run the [site trial](../../../../tools/architecture/puas/site_trial.py) with the GIS environment and the four [briefs](briefs/) named above, then run its render and publication checks against the returned private project. The [plan](../../../../tools/architecture/puas/counter_sites.py) consumes a fixed survey frame and an explicit tenancy. [Seven tests](../../../../tools/architecture/puas/test_counter_sites.py) covered 16 replayable non-pilot plans, both stair directions, the credential and rejected approaches. These tests leave way/225274637 open for undercroft review and way/225102315 open for a usable frame. Only the four rows above received these engine trials.

# Richmond apartment courts

Six isolated Godot studies cover the six surveyed outlines assigned to this family. The building names, residents and uses are fictional. They carry no production credit. The source reports under each study include its brief, survey signature, route evidence and cameras. The six were tested together with the same downtown terrain. The empty space around them still lacks most neighbors.

## Reference decisions

The [photo register](photos.csv) records the supplied images, credits and source URLs. Source bytes for each of the following images matched the register during review.

- East Cary at 14th, image 02, shows contrasting generations of brickwork across a narrow street. The laundry version uses projecting masonry jambs and a metal entrance hood. The parcel room version sets iron guards below the low windows.
- Image 39 of the John Tyler Building shows a taller central mass and lower shoulders, vertical window divisions and roof equipment. Here the concrete slabs terminate at the court, with raised vent stacks over the rear wings.
- Columbian Block 03 shows the change of material below a continuous course, tall sashes, a narrow entrance and local failures of finish. The brick piers and facing extend below the grade line. The long closed walls still need more variation in runoff, service work and local repairs.

The [General Store entrance](../Benchmark/03_approved_entrance.webp) sets the standard for depth, joins, visible supports and wear. Compare the divider and lamp in the [Woodlands farmhouse](../../Environment/Photoreal/Woodlands/Pass/after/farmhouse_inside.jpg) with the public waiting area. The mailbox keys, office keyboard, coin slides and entrance fittings are original geometry. Surface materials and props come from the project sources in [Fittings](Fittings.md) and [Sources](Sources.md). No photo pixels were applied to models.

## Three public ground floors

The [plan](../../../tools/architecture/puas/court_fit.py) fits a continuous gallery and two enclosed stair ends. The [room program](../../../tools/architecture/puas/court_rooms.py) supplies a public entrance, office, workshop or laundry, service store, directory, computer and two search positions. The [model](../../../tools/architecture/puas/court_fit_build.py) follows three separate plates from the base through the roof. Only the public ground-floor spaces can be entered. The enclosed stairs have reservations for returning flights. None provides an upper route.

| Site and report | Fit and observed evidence |
| --- | --- |
| [Dover Court](studies/grace_dover/study.json) on North 20th, way/371544514 | 38.64 × 19.94 m with a 244 mm rise on the 3 m approach. [Four washers](studies/grace_dover/day/laundry.jpg) sit opposite a service bench. The [controls and hinge](studies/grace_dover/day/machine.jpg) remain distinct at close range. Check the [rear base](studies/grace_dover/day/rear.jpg) again when adjoining paving is in place. |
| [Bolling Flats](studies/main_bolling/study.json) on East Main, way/225586242 | 50.92 × 16.92 m with a 761 mm rise on the 3 m approach. The east wall remains blind. [Parcel shelving](studies/main_bolling/day/parcels.jpg) and the separate [repair room](studies/main_bolling/night/repair.jpg) read distinctly. The [office](studies/main_bolling/day/terminal.jpg) has a moved mug, envelope and radio. The keyboard lead appears to meet the pencil cup from this angle. Check that joint at a second angle. |
| [Wade Court](studies/franklin_wade/study.json) on East Franklin, way/225586245 | The 24.72 × 34.34 m main frame uses a left entrance, three machines and separate galleries in [the long returns](studies/franklin_wade/day/roof.jpg). The [open ledger](studies/franklin_wade/day/terminal.jpg) replaces the envelope at the computer. The secondary mass outside the tested frame remains unresolved. |

The Dover and Wade laundry notices, service shelving, repeated carton positions and washer numbering need distinct treatment before deployment. The long public galleries have strong sight lines but need additional signs of use. The entrances [remain visible in fog](studies/grace_dover/fog/threshold.jpg). Each location passed its own walking, search and terminal checks.

## Three private blocks

The [private plan](../../../tools/architecture/puas/court_closed.py) records room adjacency, window ownership, gallery access and stair reservations. The [private model](../../../tools/architecture/puas/court_closed_build.py) uses optical rooms behind the sashes and closed entrances. Doors and stairs inside the private volumes are plan records. The player cannot enter them. No search or map position is issued.

| Site and report | Fit and observed evidence |
| --- | --- |
| [Clay Court](studies/grace_ridge/study.json) on East Grace, way/207771778 | The 39.85 × 66.71 m former mill has a western party wall, a crossbar under the [hood](studies/grace_ridge/day/steps.jpg) and an exposed base down to 5.56 m. The corrected [inner return](studies/grace_ridge/day/court.jpg) has windows toward the yard. The close lock view clips the bottom of the padlock. |
| [Bradley Gardens](studies/main_bradley/study.json) on East Main, way/207771807 | The 40.72 × 50.15 m wings have a [broader yard](studies/main_bradley/day/court.jpg) and low iron guards. The maximum base exposure is 3.82 m. The three [brass buttons](studies/main_bradley/day/lock.jpg) are distinct, though the apartment numbers have little space against them. |
| [Roan Exchange](studies/n19_roan/study.json) on North 19th, relation/11269673 | The 98.74 × 80.66 m bounding dimensions include an enclosed air well. The [overhead view](studies/n19_roan/day/roof.jpg) shows the stepped street wing and open center. The [turning stair](studies/n19_roan/day/steps.jpg) and [letter slot](studies/n19_roan/day/lock.jpg) distinguish its entrance. Maximum base exposure is 4.04 m. |

The [relation fitter](../../../tools/architecture/puas/court_ring.py) works from ten outer and four inner corners. It requires six plates per floor and checks their union against the fitted outline and its hole. The outer walls clear the edge projections by at least 623 mm and the opening clears the surveyed void by 783 mm. The private trial used additional checks for the contour in placement and collision review and drew individual floor plates on the terminal plan. This support needs integration and a fresh district test before use. The regular survey output is unchanged.

## Test record and holds

The first grouped review exposed a camera inside another property and an obstructed rear camera. Both were moved. Further inspection showed that the rear party-wall rule suppressed windows on two inner walls. The revised rule keeps the exposed cross wall and both inner returns separate from the rear boundary. The repeat also changed lock hardware, desk objects and key geometry. The [revised rear view](studies/n19_roan/day/rear.jpg) still includes an edge of the adjoining building.

The [tests](../../../tools/architecture/puas/test_court_fit.py) cover shallow and narrow fits, gallery and door connections, room and stair reservations, court subtraction, deterministic edits, hold points and rejection of changed input. Use the [survey environment](Survey.md) to run `python -m unittest tools.architecture.puas.test_court_fit`. The ring test needs the isolated relation dispatcher. Seven tests passed there. The six-property Godot run recorded 2,092 movement and interaction checks across the three public floors, rejected insertion into all three closed properties and checked 28,710 barrier rays across the batch. The ray count in each report is the batch total. The study review covered 87 day, 43 night and 43 fog views, with selected full-resolution crops of machine, terminal and door details.

The plate tests do not establish drainage or resolve the retaining walls. The vent positions use corner heights, with no working wall apertures. Check both edges of each vent against terrain, inspect property transitions and street traffic with neighbors installed, and test adverse weather, navigation and frame cost in the target district. Lighting and brick repetition on long elevations remain open art checks.

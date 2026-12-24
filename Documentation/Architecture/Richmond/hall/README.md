# North 19th Music Society

**Isolated Phase B study with partial access.** This third neighborhood hall uses the [surveyed intersection](n19_hall/day/street.jpg) of North 19th and East Franklin, way 207693028. A private Godot project holds the assembly, collision, navigation and cameras. It has no production credit. The [trial register](trials.json) ties the source and placement checks to the assembly and captures.

## Plan and references

The [program](../../../../tools/architecture/puas/music_hall.py) and [builder](../../../../tools/architecture/puas/music_hall_build.py) place a long gable over a double-height assembly room. Four iron posts carry the edge of an enclosed gallery beneath a lean-to. The ticket counter and stair occupy the right end of the frontage. A glazed committee room connects the top landing and the society's library. The attic and instrument room stay locked. The clerestory designation records the open volume over the seats. Compare [Ward Four](../downtown/main_1783/day/) with its full upper floor and west stair, and [Porters' Exchange](../downtown/n18_hall/day/) with its facing service benches.

The [reference index](../photos.csv) lists the owner's photograph 57 and both HABS Mason's Hall views. Compare the raised base on the return, lapped siding, shutter dogs, vent and narrow canopy supports. The business, handbills, lecterns, adjustable stands and acoustic panels are original work. No photograph pixels, music or score were used. The [General Store](../../Benchmark), [Woodlands chapel](../../../Environment/Photoreal/Woodlands/Pass/after/chapel_approach.jpg) and [Station 07 desk](../../../Woodlands/station07/after-desk.jpg) provided the gameplay comparisons. See [asset sources](../Sources.md). Terrain uses USGS 3DEP. Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).

The 17.544 × 18.264 m footprint sits 81 to 1,548 mm above the street surface with minimum foundation embedment of 364 mm. The east and rear walls stay blind toward ways 207693027 and 207693035. A 1.84 m wide apron drops 457 mm over 3 m toward North 19th. Its toe lies 22 to 81 mm below the pavement. The opposite [loading steps](n19_hall/day/dock.jpg) rise toward a sealed door. The lot audit reported no conflict.

## Failures and retest

| Early view | Correction and matched repeat |
|---|---|
| [Committee](before/first-committee.jpg) | The route stopped at x 2.808, z −10.825. Moving the table and eight chairs by 440 mm freed a clear [aisle](n19_hall/day/committee.jpg) wider than 1.13 m. All seven rooms then passed the walk. |
| [Assembly](before/first-assembly.jpg) and [stands](before/first-stand.jpg) | The bare stage and rolling office chairs lacked rehearsal equipment. Replaced the chairs and added [acoustic panels](n19_hall/day/assembly.jpg), [clipped folders](n19_hall/day/stand.jpg) and a [conductor's shelf](n19_hall/day/program.jpg). |
| [Curtain](before/second-stage.jpg) | The lower band crossed the folds. Rebuilt the braid on the folds and separated the backing after the exporter caught duplicate faces. See the [stage](n19_hall/day/stage.jpg). |
| [Loading trim](before/first-casework.jpg) | Reset the door casing and added retainers and a signed canopy. [Door](n19_hall/day/casework.jpg) and [night service stair](n19_hall/night/rear.jpg). |
| [Fascia](before/first-front.jpg) and [shutter](before/second-front.jpg) | Moved the downpipe twice to clear the sign and then the shutter. [Front](n19_hall/day/front.jpg). |
| [Canopy](before/first-approach.jpg) and [metal drip](before/second-approach.jpg) | Advanced the ticket sign a further 90 mm to clear the edge. [Approach](n19_hall/day/approach.jpg). |
| [Gallery sill](before/second-audition.jpg) | Retained the [original view](n19_hall/day/audition.jpg) and added an [oblique view](n19_hall/day/overlook.jpg). The upper gallery gives a partial view through glass. |

The completed walk covered 118.24 m and passed 126 checks including a terminal and six first and third person storage views. The office budget covers dispatch, coats and ledgers. The seven reachable rooms use open passages and one stair. The bake had 46,742 navigation polygons. All 342 barrier rays passed. The export had 353,804 static triangles and 146 shell solids. Run with the GIS dependencies from an imported checkout.

```sh
python -m unittest tools.architecture.puas.test_music_hall
python -m tools.architecture.puas.city_study --key n19_hall --light day night fog
```

Reviewed all 66 repeat views. Daytime [foyer](n19_hall/day/foyer.jpg), [dispatch](n19_hall/day/dispatch.jpg), [cloak](n19_hall/day/cloak.jpg), [assembly](n19_hall/day/assembly.jpg), [stair](n19_hall/day/stair.jpg), [landing](n19_hall/day/landing.jpg), [committee](n19_hall/day/committee.jpg), [library](n19_hall/day/library.jpg), stage, stand, program and loading trim were inspected at 1920 × 1080. The other 16 daytime frames were inspected at 592 pixels wide. Fourteen [night](n19_hall/night/street.jpg) and fourteen [fog](n19_hall/fog/street.jpg) frames were inspected at 456 pixels wide. Ten [Low](n19_hall/low/assembly.jpg) frames used a 0.67 render scale and were reviewed at 664 pixels wide. An X11 window grab failed on the first daytime capture attempt. A clean run supplied the final set.

**Still open.** A column partly obscures the [side view](n19_hall/day/aisle.jpg). Committee walls are sparse. The porch and stair remain legible at night, but the fascia and cloak hooks lose contrast. Thin board lines alias at Low, particularly beside the service door. The rear shot crops the gable. Other row counts and floor heights have plan tests only. The occupied block, neighboring returns, further weather and frame cost remain unverified.

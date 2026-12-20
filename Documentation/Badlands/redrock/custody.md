# Eidolon · Site 09

[Gallery](index.html#custody) · [Plan](custody.png) · [Measurements](custody.json) · [Layout](../../../tools/maps/badlands/custody.py) · [Building](../../../scripts/world/badlands/site_nine.gd)

[![Receiving office across the bridge](custody/front_dusk.jpg)](custody/front_dusk.jpg)

The [Tempe Biodesign C project](https://www.mccarthy.com/projects/asu-biodesign-institute-c-research-building) suggested a sun screen and sloping columns. The [Phoenix research building](https://www.tradelineinc.com/reports/2018-3/biomedical-sciences-partnership-building-bspb) informed the links between observation, equipment and records. See the [local reference notes](../FACILITIES.md) for how the earlier Badlands fittings were designed.

The transfer office receives the second convoy from the range. A single shaded entrance opens to two different levels of access. Cart handlers stay beside the glazed inspection gallery. Redline can watch the entrance and the receiving desks. The damaged cabinet has a failed seal, discarded glove and traces of growth. The rest of the wing still has backup lights. The cold holding room at the back has separate positions for the locked stores and the research courier crate. The archive keeps the [existing 09-41 paper and voice desk](custody/reader_day.jpg).

* The [first approach](before/custody_s1_approach_day.jpg) had brush in the drop-off and the [original mark](before/custody_s1_front_day.jpg) covered a letter. Added a [crossing and transfer apron](custody/approach_day.jpg), separated the lettering and set the guard's position back from the wall.
* The [first watch room](before/custody_s1_watch_day.jpg) gained [security monitors](custody/watch_dusk.jpg). The [isolated recorder bank](before/custody_s1_backup_day.jpg) now has [overhead power and data runs](custody/backup_day.jpg).
* The [route review](custody_phys.txt) passed 2,801 indoor and 1,132 exterior samples. The largest approach step was 164 mm. The review scene uses the printed evidence assembly and physical crates as scenery. Access, looting and FIELD OS are separate raid tests.
* Across [69 views](custody.txt), the median of the 120-frame means was 2.59 ms. The highest per-view 95th percentile was 4.08 ms. Calls ranged from 374 to 1,203 and peak reported renderer memory was 921,941,280 bytes for this building with the graded landscape.

Use the [launcher](README.md#reproduce-the-review) before repeating the review.

```powershell
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://site network custody all profile
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://site network custody physics
```

# Camp Haven · evacuation ward

[Gallery](index.html#haven) · [Floor plan](haven.png) · [Routes and fittings](haven.json) · [Planner](../../../tools/maps/badlands/haven.py) · [Building](../../../scripts/world/badlands/haven_ward.gd)

[![West ambulance entrance and check-in porch](haven/approach_dusk.jpg)](haven/approach_dusk.jpg)

The [Fort Worden hospital pavilion](https://irma.nps.gov/DataStore/FileSource/Get/2307441?filename=Fort+Worden+NHL_SecFinal_2024-12-13_508.pdf#page=70) informed the clapboard and continuous veranda. The [Pierce College evacuation photographs](https://www.thecorsaironline.com/corsair/2018/11/10/woolsey-fire-evacuees-find-safety-at-pierce-college) informed the close spacing of blankets and belongings at the cots. The hall is a fictional one-storey county building. The open crossing between the two loading doors keeps the ambulance crew out of the queue. The public porch protects the registration counter from the south sun. Linen has an independent return. One patient is screened off in the far room.

The [first sign](before/haven_h1_entrance_day.jpg) sat in shadow behind the gable. The [revised face](haven/entrance_dusk.jpg) projects between the porch columns. The [first ward](before/haven_h1_ward_day.jpg) lacked control of direct sunlight. [Gathered drapes](haven/ward_day.jpg) hang beside the numbered head units. A family bag sits on the first bed. The [original wash room](before/haven_h1_wash_day.jpg) needed fittings. [Handrails, mirror and dispenser](haven/wash_day.jpg) now surround the fixtures. The [chart wall](before/haven_h1_register_day.jpg) now carries [the working sheets](haven/receipt_dusk.jpg). The courier crate holds the patient list for the Ellis dispatch. Registration and the driver's suitcase in Mercy document different stages of the trip.

[Walking checks](haven_phys.txt) tested 2,021 points through nine spaces and 1,404 points on three approaches with no contacts or unsupported interior samples. The greatest step was 9 cm at the linen return. For [69 views](haven.txt), the median 120-frame mean was 3.06 ms. The highest per-view 95th percentile was 5.06 ms, with 475 to 1,355 calls and up to 930,500,768 reported video memory bytes on the review machine.

```powershell
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://ward network haven all profile
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://ward network haven physics
```

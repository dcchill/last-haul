# West JCC · Block Six

[Gallery](index.html#six) · [Dimensioned plan](quarters.png) · [Measurements](quarters.json) · [Layout](../../../tools/maps/badlands/quarters.py) · [Building](../../../scripts/world/badlands/block_six.gd)

[![The shaded entrance off Flight Service](quarters/entrance_day.jpg)](quarters/entrance_day.jpg)

[Hill's housing office](https://www.housing.af.mil/Home/Installations/Hill-AFB/) and [Edwards' dormitory account](https://www.hill.af.mil/News/Article-Display/Article/4453247/edwards-elevates-living-with-dorms-4-airmen-standard/) informed the shared domestic spaces. See also the [earlier regional research](../DUTY.md). These quarters house the five people covering tower and line duty in two wings with a single shaded common entrance. The single study belongs to the lead. A crew member on relief still has a bag packed. The laundry has a separate outside door for clean linen. The cross hall links both exits.

* The [first approach](before/quarters_b1_front_day.jpg) went through the scrub. There is now a [continuous footway](quarters/front_day.jpg) to Flight Service. The timber screen cuts glare on the [common porch](quarters/porch_day.jpg).
* The [first wash room](before/quarters_b1_showers_day.jpg) lacked practical fittings. The [revision](quarters/showers_day.jpg) adds tile, mirrors, rails and drains. The [lead's room](before/quarters_b1_lead_day.jpg) gained [personal storage and bedding](quarters/lead_dusk.jpg). A [roster](quarters/roster_day.jpg) identifies the duty assignments.
* [Collision checks](quarters_phys.txt) found zero contacts or missing floors across 2,208 interior positions and 2,750 approach samples. The largest sampled step was 150 mm.
* [63 views](quarters.txt) measured 2.61 ms median across 120-frame means. The maximum per-view 95th percentile was 3.46 ms. Calls ranged from 405 to 1,129 and the renderer reported 986,478,208 bytes. These measurements cover the graded landscape with Block Six alone. Navigation and performance with the occupied base remain separate checks.

Use the [launcher](README.md#reproduce-the-review) before repeating the review.

```powershell
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://west network quarters all profile
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://west network quarters physics
```

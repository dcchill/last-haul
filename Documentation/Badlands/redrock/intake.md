# Water Treatment · Lift 2

[Gallery](index.html#intake) · [Plan](intake.png) · [Measurements](intake.json) · [Layout](../../../tools/maps/badlands/intake.py) · [Building](../../../scripts/world/badlands/lift_two.gd)

[![The pump hall at shift change](intake/hall_dusk.jpg)](intake/hall_dusk.jpg)

The [Highline pumping plant photo index](https://tile.loc.gov/storage-services/master/pnp/habshaer/az/az0200/az0246/data/az0246cap.pdf#page=1) describes separate switchgear, below-grade manifolds and a standpipe. The [Moab mill history](https://www.energy.gov/sites/default/files/2022-08/2005aser.pdf#page=32) places pumping infrastructure in the local industrial landscape. Lift 2 has two vertical motors in a brick crane bay, a removable roof cap and an attached lower service building. The filter bench and meter desk are on the dry side. A field crew was checking loss of pressure at the river crossing. Their final reading is zero.

* [First elevation](before/intake_i1_front_day.jpg) lacked a truck pad or external supply. The [revision](intake/front_day.jpg) has a storage tank and tapered ramp. The [first pumps](before/intake_i1_hall_day.jpg) read as isolated pieces of equipment. [Cooling ribs, grouted studs](intake/flange_day.jpg), power drops, paired bypass valves and a [wall header](intake/transfer_day.jpg) now connect them to the building. The [filter shop](before/intake_i1_filters_day.jpg) gained [feeds and service gear](intake/filters_day.jpg).
* The front runway beam for the crane originally sat over a support that blocked the switch room. I moved the support against the front wall and shifted a tool chest. Extending the slab closed a gap at the east ramp. The [first meter log](before/intake_i3_reading_day.jpg) overlapped a door. The [new log](intake/reading_day.jpg) hangs between the bench and the side window.
* [Clearance](intake_phys.txt) passed 2,451 indoor and 950 exterior samples. The maximum step was 150 mm. [66 views](intake.txt) measured 2.69 ms median across 120-frame means and 3.28 ms highest per-view 95th percentile. Calls ranged from 320 to 920 with a peak 786,503,920 bytes. These figures cover the graded landscape and Lift 2. The pump mechanism and controls are scenery.

Use the [launcher](README.md#reproduce-the-review) before repeating the review.

```powershell
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://lift network intake all profile
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://lift network intake physics
```

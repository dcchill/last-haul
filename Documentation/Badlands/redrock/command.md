# Ellis · Harlow's duty building

[View in the gallery](index.html#court) · [Measured plan](command.png) · [Handover and furniture locations](command.json) · [Layout](../../../tools/maps/badlands/command.py) · [Construction](../../../scripts/world/badlands/command_court.gd)

[![West JCC from the command court](command/front_day.jpg)](command/front_day.jpg)

## From the public counter to the duty copy

The [Library of Congress survey of Hill Field](https://tile.loc.gov/storage-services/master/pnp/habshaer/ut/ut0500/ut0584/data/ut0584data.pdf#page=3) informed the red brick, symmetrical approach and central entrance. Ellis has a single occupied floor and its own circulation. The smaller clerical wing protects the papers from the sun. A service corridor keeps records intake away from the public counter. The watch floor shares an equipment wall with the radio closet. The commander takes meetings by the aide's door. Both staff wings have independent exits.

At the [notice board](command/notice_day.jpg), Harlow's instruction to keep the runway clear explains the water assignments. The clerk still has the carbon for [two separate movements](command/courier_dusk.jpg). The sealed wooden crate at the back of the room belongs to the duty copy dispatch. The [reader position](command/reader_day.jpg) is beside the file desk. These placements follow the [existing Ellis evidence](../../../data/lore/evidence.json) and [dispatch](../../../scripts/world/badlands/dispatch.gd). The [plan](command.json) reserves separate points for the crate, archive stores and FIELD OS reader. [Operations](deployment.md) replaces the preview props with the evidence desk and searchable containers.

## Visual and physical review

* The [first facade](before/command_q1_front_day.jpg) had an exposed break in the walk and little shade. Revised grading beds the front walk. [Recessed windows](command/side_day.jpg) have folded metal shades facing the court. The two cloth pennants are static.
* The [first watch floor](before/command_q1_watch_day.jpg) left the operators without a visible power feed. [The revision](command/watch_dusk.jpg) brings in floor outlets, file storage, the aerial and a standby supply in the adjacent room. Broad areas of paint and floor remain clear for sightlines and access.
* The [reused office counter](before/command_q1_counter_day.jpg) gained a [fastened front plate](command/counter_day.jpg) and a personnel notice board. The [generic crate corner](before/command_q1_courier_day.jpg) now has separate entries for the Haven ambulance and the range pickup.
* The [collision pass](command_phys.txt) exercised 4,158 interior capsule placements and 1,684 exterior samples including the front ramp. Initial exterior checks encountered a stair rail across the ramp and sub-centimetre gaps between paving slabs. One continuous support under the walk and a shorter rail cleared all five routes. Maximum step was 151 mm. The [hangar approach checks](repair_phys.txt) cover four additional paths. These tests examine clearances and floor support. They do not exercise the raid controller or AI.

The [first four-frame front sample](before/command_sample.txt) averaged 14.87 ms with nearly 199 million submitted primitives. Local ceiling lights were including landscape geometry in their shadow maps. The building now uses its own light mask. The [revised front sample](command.txt) averaged 2.65 ms with 16.0 million submitted primitives across 120 frames. The median per-view mean for all 75 revised observations was 2.86 ms. There were 464 to 1,118 calls per view. Peak reported renderer memory reached 946,171,488 bytes. These results cover one building and the graded landscape, with the review camera and graphics configuration.

Use the [launcher](README.md#reproduce-the-review) to build the local scene, then repeat the review with the following commands.

```powershell
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://command network command all profile
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://command network command physics
```

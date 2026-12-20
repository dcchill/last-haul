# West JCC · Repair 18

[Gallery](index.html#repair) · [Floor plan](hangar.png) · [Coordinates and paths](hangar.json) · [Planning script](../../../tools/maps/badlands/hangar.py) · [Construction](../../../scripts/world/badlands/repair18.gd)

[![Freighter on the apron tow line](hangar/bay_dusk.jpg)](hangar/bay_dusk.jpg)

The [Hill Air Force Base account of Hangar 225](https://www.hill.af.mil/News/Article-Display/Article/4109191/hangar-225-lands-on-national-register-of-historic-places/) informed the barrel vault. The [earlier aircraft maintenance references](../DUTY.md) informed the service platforms, mobile equipment and high lighting. The measured plan and placement on the east apron are fictional. The single-storey addition turns the ordinary parts deliveries away from aircraft traffic.

## Working line

The 36 × 30 m repair hall faces west. Seven tied trusses span the floor. The vault rises to 15.7 m. Opposing stacks of three sliding leaves frame a 26 × 8.4 m opening. Each leaf has a rail, folded sections, rollers' clearances and a glazed band. Flared yellow guards sit outside the tow path. The parked freighter fits through the opening with 4.59 m on each side when centred. The planned clear lane keeps 0.99 m at each wingtip. Staff disconnect the cart and remove stairs, chocks, lights, tools and pan before a tow. The [aircraft and hoist](../../../scripts/world/badlands/duty_flight.gd) are existing static game assets. This scene does not simulate towing.

The overhead hook waits over a stripped engine. The tag on the stand holds that assembly for inspection. Sumps and separate oil lines sit below and above the split case. The machinist has a second engine indoors beside the lathe. An issue window separates parts bins from technicians returning tools. Release staff can look past their radio, paperwork and flight status screen to the aircraft. The rear lane supplies all three rooms. The counter, release forms and aircraft remain scenery.

## Review

| Check | First issue | Revised view |
|---|---|---|
| Service approach | [Exposed edge under the stand and blank upper wall](before/hangar_r1_rear_day.jpg) | [Graded gravel edge, rooftop returns, exhaust banks and service identification](hangar/rear_day.jpg) |
| Release | [Bare desk and no work lights](before/hangar_r1_release_day.jpg) | [Watch board](hangar/release_day.jpg) · [Inspection copy](hangar/desk_dusk.jpg) |
| Parts | [Pegboard across the handoff](before/hangar_r2_issue_day.jpg) | [Half-open centre sash](hangar/parts_day.jpg) · [Low drawers and counter](hangar/issue_day.jpg) |
| Structure | [Door opening](before/hangar_rclay_front_day.jpg) · [Trusses](before/hangar_rclay_arches_day.jpg) | [Crane and service clearance](before/hangar_rclay_bay_day.jpg) · [Window return](before/hangar_rclay_issue_day.jpg) |

The [combined checks](combined.txt) include 4,448 Godot capsule placements along the planned service paths. No obstruction or unsupported step was detected. The test uses a 1.83 m high capsule of radius 0.34 m. The [63 captures](repair.txt) used the landscape review settings with shorter shadow splits for interiors and 120 timed frames per position. Median per-view mean interval was 1.99 ms. Draw calls ranged from 250 to 1,040. Peak renderer memory counter reached 846,377,344 bytes. These measurements include the landscape. They exclude the rest of the base and raid simulation.

The [flight view](hangar/flight_dusk.jpg) still has an isolated stand. See the [completed apron](deployment/circuit_day.jpg) with flight services, quarters and the command court. The flashlight cannot illuminate the outside of a building from the aerial position. Use [the service entrance](hangar/entrance_torch.jpg) for the night detail check.

Run [the launcher](README.md#reproduce-the-review) before repeating these captures.

```powershell
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://repair network repair all profile
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://structure network repair front bay arches issue day clay
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://repair network repair physics
```

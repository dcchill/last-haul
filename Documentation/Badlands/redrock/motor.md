# Ellis · Motor transport

[Gallery](index.html#motor) · [Plan](motor.png) · [Measurements](motor.json) · [Layout](../../../tools/maps/badlands/motor.py) · [Building](../../../scripts/world/badlands/motor_pool.gd)

[![Vehicle release at dusk](motor/through_dusk.jpg)](motor/through_dusk.jpg)

[Alpena's paired vehicle bays](https://www.alpenacrtc.ang.af.mil/Media/Photos/igphoto/2000207122/) informed the separate paths for heavy vehicles and lighter work. At Ellis a heavy truck can pass through. The mechanic has the light bay for the long strip-down. A forklift works between stores and a side door to the yard. The three north lights high above the equipment keep sun off the service floor. A glazed dispatch office looks into the through lane. The sign-out board still has five sets of keys.

* The [first entrance](before/motor_m1_front_day.jpg) lacked a drain and protection at the shutters. Added [guides](motor/front_day.jpg), a grated trench and bollards. The [truck lane](before/motor_m1_through_day.jpg) now has [wheel guides and a return sign](motor/through_day.jpg). The [first lift](before/motor_m1_hydraulic_day.jpg) missed the chassis rails. The [revision](motor/hydraulic_day.jpg) seats the existing rear blocks and extends both pairs of arms to the rails.
* [Collision checks](motor_phys.txt) originally found 12 unsupported points at two exits and a 210 mm step outside dispatch. Added landings and a lower approach. The last pass cleared 3,744 interior and 5,279 exterior samples with a maximum change of 185 mm. The heavy lane still needs a vehicle drive-through.
* Across [54 views](motor.txt), the median 120-frame mean was 2.56 ms. The largest per-view 95th percentile was 4.06 ms. Calls ranged from 278 to 965 with 888,356,928 bytes at peak on the renderer counter. The building was measured with the graded landscape.

```powershell
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://transport network motor all profile
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://transport network motor physics
```

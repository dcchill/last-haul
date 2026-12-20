# Mercy Springs · 417

[Room plan](cottage.png) · [Measured openings, paths and fittings](cottage.json) · [District context](districts.md) · [Review gallery](index.html#house)

[![The approach to the driver's house at dusk](cottage/approach_dusk.jpg)](cottage/approach_dusk.jpg)

## Occupants and circulation

The bus driver's family left the table set. A lantern was brought to the rear workshop where the last service records were checked. The room off the private hall still has the packed blue suitcase on the window side of the bed. The smaller bedroom contains the child's bag, study desk and narrow bed. The public entry and outdoor laundry door give two ways out. [Operations](deployment.md) puts the interactive desk behind the sofa and the courier suitcase beside the bed.

The [Nellis family plan](https://www.nellisfamilyhousing.com/floor-plans/landings-cgo-o1-o3e/unit-n-ada) informed the relationship between sheltered entry, connected meals and a separate utility room. The [regional housing studies](../DOMESTIC.md) informed the low roof, framed entry, woven accents and family objects. The [revised Station 07 interiors](../../Woodlands/station07/README.md) set the target for trim, useful work surfaces and the way the contents relate to whoever used the room.

![Dimensioned plan of the cottage, circulation and furniture](cottage.png)

The northwest wall centre is (741, 1395). Y is 21.21 m. This spot avoids the proposed county road and keeps the porch on the downhill side. The wall grid spans 14.6 × 10 m with a recessed front. The ceiling is 2.68 m high. Outer walls are 260 mm thick including returns. Interior partitions use 140 mm. Room dimensions on the sheet measure the nominal space inside the wall grid. Furniture clearances include existing collider extents. The plan generator runs before the [Godot builder](../../../scripts/world/badlands/mercy_driver.gd).

## Construction review

The first [front](cottage/first_front.jpg) left a wide grey façade. The revised entrance sits under the overhang, with timber braces, bolts, a screened western exposure, low stone courses, the number plate and a hose at the service tap. A folded roof covers exposed rafter tails. A high cooler has a raised plenum and banks of intake blades. The meter, switchgear, exterior feeds and gate-side hardware sit at hand height. Dirt settles against the bottom courses, below downpipes and under the screen tracks.

The [first hall](cottage/first_hall.jpg) exposed a tile return that extended into the doorway. The bath now has a short splash wall sized to the narrower room. The [first entrance](cottage/first_entry.jpg) needed a place to put things down. There is now a wall shelf, framed photograph and radio beside the passage. The last bus notice has a line through it. The child’s door swing, wardrobe and packed bag were moved after contact tests.

| View | Daylight | Dusk | Torch |
|---|---|---|---|
| Approach | [day](cottage/approach_day.jpg) | [dusk](cottage/approach_dusk.jpg) | [torch](cottage/approach_torch.jpg) |
| Front | [day](cottage/front_day.jpg) | [dusk](cottage/front_dusk.jpg) | [torch](cottage/front_torch.jpg) |
| Side | [day](cottage/side_day.jpg) | [dusk](cottage/side_dusk.jpg) | [torch](cottage/side_torch.jpg) |
| Rear | [day](cottage/rear_day.jpg) | [dusk](cottage/rear_dusk.jpg) | [torch](cottage/rear_torch.jpg) |
| Roof | [day](cottage/roof_day.jpg) | [dusk](cottage/roof_dusk.jpg) | [torch](cottage/roof_torch.jpg) |
| Porch | [day](cottage/porch_day.jpg) | [dusk](cottage/porch_dusk.jpg) | [torch](cottage/porch_torch.jpg) |
| Entry | [day](cottage/entry_day.jpg) | [dusk](cottage/entry_dusk.jpg) | [torch](cottage/entry_torch.jpg) |
| Lounge | [day](cottage/lounge_day.jpg) | [dusk](cottage/lounge_dusk.jpg) | [torch](cottage/lounge_torch.jpg) |
| Kitchen | [day](cottage/kitchen_day.jpg) | [dusk](cottage/kitchen_dusk.jpg) | [torch](cottage/kitchen_torch.jpg) |
| Laundry | [day](cottage/laundry_day.jpg) | [dusk](cottage/laundry_dusk.jpg) | [torch](cottage/laundry_torch.jpg) |
| Hall | [day](cottage/hall_day.jpg) | [dusk](cottage/hall_dusk.jpg) | [torch](cottage/hall_torch.jpg) |
| Driver | [day](cottage/driver_day.jpg) | [dusk](cottage/driver_dusk.jpg) | [torch](cottage/driver_torch.jpg) |
| Case | [day](cottage/case_day.jpg) | [dusk](cottage/case_dusk.jpg) | [torch](cottage/case_torch.jpg) |
| Bath | [day](cottage/bath_day.jpg) | [dusk](cottage/bath_dusk.jpg) | [torch](cottage/bath_torch.jpg) |
| Child | [day](cottage/child_day.jpg) | [dusk](cottage/child_dusk.jpg) | [torch](cottage/child_torch.jpg) |
| Stove | [day](cottage/stove_day.jpg) | [dusk](cottage/stove_dusk.jpg) | [torch](cottage/stove_torch.jpg) |

## Checks and limitations

The [plan validator](../../../tools/maps/badlands/cottage.py) tests all thirty placements for overlap, ten destination cells with a 340 mm radius clearance and seven explicit paths. The minimum centreline margin is 390 mm. The in-engine [capsule test](house_phys.txt) sampled 881 positions at intervals up to 50 mm. None hit an obstruction or lacked floor support. This checks open doors on one level. The [deployment tests](expeditions.txt) include evidence copies and the third-person search. Jumping, close vehicle approaches, enemy pursuit and the thermal envelope need manual playtesting.

The [capture log](house.txt) records short four-frame samples for composition checks. The viewer uses a local daylight approximation at windows. Shadow casting for these lights is limited to the house. Rendering the full terrain in the additional shadow passes had pushed the front view above 94 million submitted primitives. The revised pass uses about 31 million. Profile load and lighting again once neighbouring buildings and actual time-of-day controls are present. The bare parcel needs its street, approach, planting and yard connections. The other buildings remain outside this pilot.

The [focused regression run](regression.txt) exercised the existing game. There were 1,838 checks with zero assertion failures. Godot reported navigation quantisation warnings in the water suite, 23 leaked objects and three resources still in use at exit. For current results see [River Bend QA](deployment.md#what-the-tests-cover).

## Review commands

Run the [landscape build](README.md#reproduce-the-review) first. From the repository root use the installed console executable for `godot`.

```powershell
.\tools\geo\.venv\Scripts\python.exe -B tools/maps/badlands/cottage.py
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://house house explore
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://house house all
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://house house physics
```

The viewer starts on the porch. Use H to return, Tab to visit the canyon, T to cycle the four light settings, L for the torch, F to fly, WASD to move and Escape to exit.

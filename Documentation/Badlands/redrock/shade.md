# West JCC · Dispatch 24

[Gallery](index.html#shade) · [Layout](shade.png) · [Measurements](shade.json) · [Plan](../../../tools/maps/badlands/shade.py) · [Shelter](../../../scripts/world/badlands/dispatch_shade.gd)

[![Warming the freighter before a run](shade/entrance_dusk.jpg)](shade/entrance_dusk.jpg)

The [Ogden Air Logistics Complex account of AMARG](https://www.hill.af.mil/Home/Ogden-ALC/AMARG/pubDate/20250421/) describes moving shade structures on rails. Here the line crew can pull a transport straight through the open ends. Fabric sags between seven steel arches. End bracing, wheel bogies, rail stops and an electric cart define a parked shelter. The plant and aircraft are static.

The [first front view](before/shade_a1_front_day.jpg) showed a transport without engines. The [revision](shade/propulsion_day.jpg) includes both nacelles, selects a different tail number from Repair 18 and adds shaped roof collision. The [first rail](before/shade_a1_wheel_day.jpg) ended too close to the wheel. The [new end](shade/wheel_day.jpg) allows for movement and carries a painted stop.

[Checks](shade_phys.txt) cleared 1,850 interior and 1,215 approach samples. [36 views](shade.txt) gave a 2.34 ms median across 120-frame means. One per-view 95th percentile reached 9.49 ms. Draw calls spanned 127 to 845 and the renderer reported 727,549,968 bytes. This covers the stand with the landscape. Aircraft movement and physical towing were outside the test.

```powershell
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://line network shade all profile
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://line network shade physics
```

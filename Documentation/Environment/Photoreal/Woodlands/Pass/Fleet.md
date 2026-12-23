# Motor Service and Woodlands scenery vehicles

Motor Service occupies the existing 13 × 11 m two-bay garage in a 24 × 24 m graded yard at (3144, −576). The left bay receives engines and parts. The right bay has a sedan raised 0.49 m for brake work, clear of the floor jack. The bench faces the work aisle across the rear. Both bays open to the apron. High side lights, original beams, brickwork and the roof datum stay in place. The stepped parapet supports the sign lighting. Steel end brackets and rods support the two rain hoods. The roof drains to the rear corners. A separate exhaust and metered service run occupy the back wall.

## Studies and construction

- The municipal [Front Royal photo gallery](https://frontroyalva.com/PhotoGallery/Album/0/42) informed the projecting lights and fascia. A [two-post lift](https://www.asedeals.com/products/bendpak-10ap-pro-series-two-post-lift-10-000-lbs-capacity) and [working lift bay](https://lugnutz.ca/facility) informed the guide channels, arm pivots, hydraulic power pack and service access.
- The [1995 sedan](https://www.remarketspace.com/vehicles/104190/1995-ford-taurus-gl-sale-elk-river-minnesota) informed the wraparound lamps, gasket returns and door cuts. The [long-bed pickup](https://davidsclassiccars.com/ford/187942-1994-ford-f-150-regular-cab-8-cylinder-v8-50-liter-engine.html) and [box truck](https://www.classic.com/veh/1998-international-4700-custom-box-truck-1htscaal3wh522424-nOb9No4/) informed cab length, bed height and riveted body rails.
- All references are for study. The mesh and print layouts are original. The sheet uses Noto Sans and Noto Serif under the SIL Open Font License. Existing painted metal, concrete, rubber, rust and wear inputs retain their project [material credits](../../../../../assets/materials/CREDITS.md). No study photographs or font binaries are distributed.

## Source changes from the rejected pass

| Prior binding | Current source and placement |
| --- | --- |
| `fleet.py` body, opaque glazing and common block grille | `tools/maps/woodlands/fidelity/road_fleet.py` forms wheel openings, moulded tires, cabin glass, seating, dashboard and controls. `fleet.py` builds the open pickup bed, sliding van and box truck. The five non-drivable node IDs in `assets/terrain/cove/fleet.glb` still fit the same collision envelopes through `cove_building.prop`. The approved tractor retains its separate source and 91,488 triangles. |
| `cove_town._garage` flat fascia and bare forecourt, `_garage_fitout` box lift and generic shop props | Those functions now place `assets/terrain/cove/motor_service.glb` from `tools/maps/woodlands/motor_service.py`. The slab falls to grade across the drain. The suspended engine, compressor, shelving, trolley jack, lift and tool furniture use local collision. The manifold, task stock, letters, vents and service panels are decorative. No search, container, lock or raid budget change. |
| Generic vehicle finishes and car sill shader | `scripts/world/terrain/cove_fittings.gd` resolves `road_*` to the private fleet palette. `shaders/cove_motor.gdshader` applies low road film, chipped pressings, wear at the lift feet and oil in the work lane. `motor_print.png` supplies plates, enamel signage and product labels. Both GLBs use Godot-generated LODs. The print sheet uses mipmaps and VRAM compression. |

Run at the project root with Pillow, NumPy, the Noto TTFs in `/usr/share/fonts/noto`, Blender 5.3 and Godot 4.7.

```sh
python tools/maps/woodlands/motor_print.py
blender --background --factory-startup --python-exit-code 1 --python tools/maps/woodlands/fleet.py
blender --background --factory-startup --python-exit-code 1 --python tools/maps/woodlands/motor_service.py
godot --headless --import
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy res://tools/environment/regional.tscn -- /tmp/motor-review woodlands range select motor_service_approach motor_service_side motor_service_rear motor_service_roof motor_service_jamb motor_service_inside motor_service_reverse motor_service_detail motor_service_lift
```

## Checks

The first Godot sedan looked too narrow after fitting the mirrors. Shorter stalks gave the body more of its original envelope. The first shop inspection found a jack label spanning the rails, a lift pad too near a tire, stock overlap below the bench and a stripe crossing a van wheel. Added a formed jack cover, moved the pads inboard, spaced the bottles and raised the stripe. Added a compressor on the return wall and a bearing job on the bench.

The additional keys in the [Woodlands survey](../../../../../tools/environment/woodlands.gd) use the regional renderer and local metre frame. Request them individually with `range select` or replay the `extra` run in the [regional record](frames.json).

| Key | Eye → target |
| --- | --- |
| `motor_service_car`, `motor_service_nose` | (5.77,1.58,3.58) → (2.38,1.22,0), (3.15,1.61,−3.86) → (2.38,1.135,−1.87) |
| `motor_service_old`, `motor_service_gear`, `motor_service_crane` | (−3.483,1.53,12.317) → (−7.22,.81,8.67), (.86,1.57,−3.33) → (.81,1.247,−4.74), (−2.58,1.59,.061) → (−3.67,.949,−.67) |
| `hardware_pickup`, `barber_pickup` | (−4.19,1.64,12.249) → (0,.96,9.07), (4.126,1.59,11.81) → (0,.91,8.57) |
| `industrial_sawmill_pickup`, `drying_yard_pickup` | (−10.57,1.51,26.66) → (−15.23,.98,23.34), (13.53,1.56,12.49) → (9.81,.95,9.3) |
| `small_town_van`, `quarantine_zone_van` | (16.687,1.58,8.93) → (12.72,1.083,6), (8.92,1.61,17.517) → (12.24,.982,13.47) |
| `quarantine_zone_truck`, `quarantine_zone_liftgate` | (18.253,1.55,−15.711) → (15.32,1.43,−10), (19.2,1.58,−4.09) → (15.32,1.37,−10) |

Retested all nine matched garage cameras and the 13 extra views above in the deployed map. Eye, basis, FOV, hour, cloud, fog, sun, ambient, exposure, wetness and wind matched the nine pre-change frames. The raised stripe clears the wheel and the pads now sit ahead of the rear tires. The corrected bench stock, jack cover, signed approach and compressor were visible in the retest. A 60 Hz headless controller run reached all 18 grounded stops in 1,203 ticks with valid route endpoints. It entered the left bay, approached the rear bench, passed between the right post and the cabinet and exited over the drain. The run used both camera modes and registered Motor Service. The Linux checkout lacked native scav and upscaling extensions and reported four leaked objects and two resources in use on controller shutdown.

The five replacement bodies have 47,940–52,706 triangles each at full detail. The workshop library holds 99,772 triangles before reuse or LOD. The RTX 4090 preview at 1920 × 1080 recorded 1,782 → 1,905 calls and 4.24 → 4.79 ms GPU at the lift. Street approach recorded 2,497 → 3,095 calls and 3.87 → 4.16 ms GPU. These are four-frame samples of the entire view including the simultaneous landscape changes. They cannot isolate vehicle cost or establish target-hardware performance.

The pickup and van repeat their respective body colors and plate graphics. The static equipment has simplified collision and no working controls. The rear and Barber views fall in deep shade. Full traffic-distance LOD transitions, shipping-platform performance and multiplayer traversal remain unverified.

A second Blender 5.3.1 build in a separate folder matched every scene-node and material association, position, normal, UV and index in the two shipped GLBs. The maximum absolute tangent component difference was 0.000101 after rounding up. The exports differ at the byte level.

The [school yard](../../../../../scripts/world/terrain/school/campus.gd) uses the same pickup under a tensioned, marked canvas cover. The first school retest caught a red truck because the local repaint still selected the retired `fleet_red` slot. The campus now duplicates only the pickup and its `road_red` paint, retaining the shader and using the existing olive tint. Compare [school pickup and van](sheets/extra-03.jpg), [Hardware](sheets/extra-02.jpg) and [Barber](sheets/extra-01.jpg) in the repeated campus run. Civilian pickups remain red.

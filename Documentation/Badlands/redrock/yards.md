# From the flight line to the range

[Ellis and the valley](index.html#setting) · [Outlying yards](index.html#outside) · [Survey coordinates](yards.json) · [Planner](../../../tools/maps/badlands/yards.py) · [Equipment](../../../scripts/world/badlands/work_yard.gd)

[![Departure end of the strip at sunset](setting/numbers_sunset.jpg)](setting/numbers_sunset.jpg)

## Ellis

The [Hill sunset launch photographs](https://www.hill.af.mil/News/Article-Display/Article/1941184/photos-hill-f-35a-sunset-launch/) informed the space between ground equipment, the line of lights and the open stands. Ellis has a separate service drive, a ribbed shelter, wheeled boarding steps, mobile power and a windsock. The remaining fuel arrives at the paired [tanks and metering stand](setting/meters_day.jpg). Each tank has a weather lip, plate rings, ladder, safety rail, roof vent and low discharge flange. Only the cylinder is solid. The ladders are scenery.

The [first circuit](before/setting_mix2_circuit_day.jpg) left a long bare apron. The [new flight line](setting/circuit_day.jpg) keeps the central pavement open. The [first reel](before/setting_mix3_line_day.jpg) had no contact shadow. Restoring outdoor shadow casting and increasing the visibility distance on [line equipment](setting/line_day.jpg) also helped the [checkpoint](setting/roadblock_day.jpg). The [runway shader](../../../scripts/world/badlands/ellis_strip.gdshader) places 18 and 36 at opposite thresholds with flush, inset edge lamps. These are visual cues for the fictional strip.

## Work sites

| Site | Reference and interpretation | Review |
| --- | --- | --- |
| The Boneyard | [Davis-Monthan reclamation](https://www.dm.af.mil/Media/News/Article/716828/309th-amarg-americas-national-level-airpower-reservoir-celebrates-70th-annivers/) informed the separation of recovered parts from aircraft waiting to be stripped. The four existing transport assemblies show different stages of removal. | The [first raised slab](before/outside_o1_recovery_day.jpg) had no driveable threshold. The [new line](outside/recovery_day.jpg) uses the terrain itself. |
| Sunfield | [Photovoltaic system components](https://www.energy.gov/cmei/systems/solar-photovoltaic-system-design-basics) informed fixed tilt supports. Three grades step south with the valley. A rail with missing panels has exposed cables. | [Inverter](outside/inverter_day.jpg) and [module surface](outside/module_sunset.jpg) |
| Freight 04 | Two separate container rows leave a turn for the forklift. A shipping concern still has red boxes here. Replacement units use locking rods, cams, corner castings and folded ribs. | [Repetition](before/outside_o1_fork_day.jpg) and [revised fork lane](outside/fork_day.jpg) |
| Relay C | The truss rises from a bolted concrete plinth, with three dish supports and striped steelwork. The generator and fuel are on the opposite side from the electrical cabinets. | [Approach](outside/transmit_sunset.jpg) and [switches](outside/standby_day.jpg) |
| East screening | A tipped gurney interrupts the route from the ambulance to the tent. Two runs of concrete barriers keep the central inspection opening clear. | [Turn](outside/screening_day.jpg) and [ambulance](outside/ambulance_day.jpg) |
| Last Chance | [Herman's Garage](https://www.nps.gov/places/roy-t-hermans-garage-and-service-station.htm) informed the hip over an isolated pump island. Two columns carry a folded metal roof. The cases have recessed price wheels, weathered enamel, vents, hose cradles and slack lines. | [Measured island](island.png), [approach](outside/last_sunset.jpg), [canopy](outside/hip_day.jpg) and [pump](outside/pump_day.jpg) |
| Range control | A covered recorder faces the road. The metal locker behind it separates return traffic from the numbered timing line. | [First entrance](before/outside_o1_range_day.jpg), [regraded approach](outside/range_day.jpg) and [desk](outside/recorder_day.jpg) |
| Blackrock | The [processing plant photograph](https://tile.loc.gov/storage-services/master/gdc/gdcebookspublic/20/23/69/23/15/2023692315/2023692315.pdf#page=1) informed the ribbed hopper, belt return and conveyor. The first records position was above a cut for the haul road. The desk is now on the level eastern shoulder. | [Hopper](outside/crusher_day.jpg), [service walk](outside/conveyor_day.jpg) and [tool crib](outside/tool_crib_day.jpg) |

## Checks

The planner checks the 255 equipment footprints against one another, 12 clear lanes and the road, runway, insertion and extraction reservations. The first combined physics pass detected three contacts at the end of the headquarters walk. Shortening it by one bay cleared the traffic lane. [Ellis](settled.txt) and [outlying sites](yards_clear.txt) passed road and runway ray tests. These tests sample the pavement. They do not drive a vehicle.

For the [42 outside views](outside.txt), the median of the 120-frame means was 2.73 ms at 1280 × 720, High, on the RTX 4090. The largest per-view 95th percentile was 4.08 ms. Calls ranged from 399 to 1,921. The renderer reported up to 1,555,200,400 bytes of video memory. The construction viewer has no raid AI or active vehicles. Repetition in the compacted texture at altitude prompted a further variation pass after these images.

# River Bend · siting plan

[Landscape review](README.md) · [Surveyed coordinates, reservations, proposed centrelines and distances](districts.json) · [Planning script](../../../tools/maps/badlands/basin.py)

[![River Bend relief, proposed cordon, road grades, airfield and site reservations](districts.jpg)](districts.jpg)

The [towns and hills](towns.md) fill the lower basin. The proposed cordon encloses 15.973 km². The shaded relief is the graded terrain under the outcrops. Each gold rectangle reserves ground for buildings, circulation, drainage and services. Leave the two high plateaus largely wild. A northwestern branch follows the municipal water and freight corridor. The east bank takes the restricted convoy. The lower basin carries civilian traffic, flight operations and the evacuation route.

## Movement and infrastructure

* **West JCC** reserves a 1,980 × 46 m strip centred on (−1416, 520), with the wider 134 × 2,090 m rectangle kept clear. Survey elevations vary by 2.21 m along the strip. Two taxi connectors feed the east apron. Align wide hangar doors to the west, keep service access behind the bays and put flight operations between the two maintenance groups. Place the tower at the apron edge with direct sightlines to both thresholds. Keep Harlow’s public court east of the airside service road. Sleeping quarters face away from the apron. A screened loading lane connects stores, the motor pool and utilities. The eastern gate gives ambulances direct access without crossing a taxiway. Reserve the 52 m square Kestrel pad separately. The boneyard uses the southern tow road.
* **Mercy Springs** sits on a fan with 7.2 m of relief across the reserved blocks. Step the houses in small groups, with front stoops and parking along the contour. Keep the driver's cottage northwest of the crossroads. Orchard Exchange receives food from the lower valley. Two roads lead to Haven. One follows the bus route and the other cuts between the cold store and the camp's ambulance bay. Their different approaches matter if the road by the ward is occupied.
* **Power and water** share the western corridor. The intake at Filter Road faces the river. Freight unloads on the higher shelf upstream. The 359 m crossing includes raised approaches across the low banks. It carries the supply line to Sunfield, with a buried branch following the tow road past the aircraft salvage area and east toward Haven and the range. Keep the array's service track west of the clear strip.
* **The canyon** narrows at the broken yellow line. The northern 3.216 km of the trial road survives. The southern test tail gives way to a fork at Last Chance. Use the inspection turn for the processing queue, with a clear through lane. The second bridge crosses obliquely for 195 m. Beyond it, the intake court follows the downstream bench and the tower track climbs north to the relay. Keep the road open at the outer bank with rock cuts and short retaining sections. Place culverts at fan crossings.
* **Quarry and range** share the southeast industrial route. Keep the crusher on the quarry side of the haul loop. The tool crib and weigh office overlook the truck entrance. Route witnesses from the range desk through quarantine to the restricted receiving office. A proposed 4.45 km line patrol climbs the plateau between the quarry and processing. The road alternative is 6.16 km. The patrol reaches 258 m above local datum. Twenty-five samples cross terrain steeper than 59%. Inspect the northern scramble and southern shoulder for stair or ledge work before opening this route.

## Protected relationships

Keep the four deployment keys and their matching return stations in the existing order. The four local returns sit 10 m west of their insertions. Wash Crossing is the southern drainage bypass, North Freight lies behind the depot, Relay Spur lies beyond the antenna yard and South Haul follows the displaced bus convoy. Preserve the first four vehicle-capable returns plus South Haul. Each stop retains its existing search key. The [record mapping](../../../scripts/world/badlands/records.gd) and [dispatch list](../../../scripts/world/badlands/dispatch.gd) own the item, encounter and desk relationships.

| Dispatch | Physical evidence and location |
|---|---|
| The duty copy | Harlow's courier crate at headquarters |
| Seats on the last bus | Driver's suitcase beside the bed in Mercy and courier crate in Haven's ward |
| A break in custody | Recorder at range control, matching file at Site 09 intake |
| The third circuit | Inverter relay from Sunfield, plans from the quarry tool crib and recorder from aircraft recovery |

## Built routes

[Compare 12 views at midday and sunset](index.html#routes) / [Ground checks](lanes.txt) / [Frame samples](network.txt)

The review world includes both crossings, the 36 joined road sections, runway, taxi lane, two connecting exits, eastern apron and Kestrel pad. The [US 191 Colorado River bridge](https://www.figgbridge.com/us-191-colorado-river-bridge) informed the shallow box girder silhouette. The fictional spans use paired flared supports, caps and separate deck rails. Across the water the supports break up the long fascia. At the wheel the yellow dashes continue past the joints and the raised walkway ends at the shoulder. At sunset the gravel turnoff uphill from Custody becomes hard to distinguish from the verge. Compare the empty apron to the [working flight line](deployment/circuit_day.jpg).

The first Godot pass caught 41 obstructions near the abutments. The revision moves earth at the tie-ins and smooths pavement through intersections. The [expanded network](finish/newnet.txt) reports zero obstructions at 79,896 road samples and 1,975 runway samples. Short local slopes reach 16.5% on Transfer Road, above the design profile. Drive the crests and test loaded braking, approach camber and bridge rail contacts before release sign-off. The clearance probes do not exercise vehicle suspension.

Across the 24 views before buildings, the median of the 120-frame mean intervals was 2.28 ms, with per-view 95th percentiles from 1.72 to 2.96 ms on the review machine. Draw calls ranged from 322 to 1,257. To reproduce after [building the scene](README.md#reproduce-the-review) run `godot --path . res://tools/maps/badlands/bend_review.tscn -- user://crossings network all profile`.

## What the plan tests

Run `tools/maps/badlands/basin.py` in GeoWorld's Python environment. It checks 45 linked road sections against the boundary and runway reserve, shared junction heights, sampled profiles, bridge clearance above the water, lot sampling and the 182 directed site pairs. The 26.608 km of roads include the bridge approaches. The 9.2% design limit applies to the proposed profiles. Actual cuts still need shoulder and outlet checks. Bridge fill values describe deck height above the bed. No fill is proposed in the wetted channel.

The distances use a connected planar centreline graph. The patrol uses a separate slope-weighted survey graph. Both omit structures, foliage, outcrops, gameplay collision and navmesh clearance. The diagram cannot certify launch, extraction, convoy or traversal behaviour. See the [deployed route tests](deployment.md#what-the-tests-cover) for paths on the actual navigation mesh.

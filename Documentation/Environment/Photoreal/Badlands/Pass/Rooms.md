# River Bend street interiors

Start at the [Mercy front table](rooms/after/150_frontrow.jpg), [parts counter aisle](rooms/after/149_ticket.jpg) and [adobe living room](rooms/after/163_parlor.jpg). These changes cover 579 fixed pieces across 139 of the 235 street blocks in the [live plan](../../../../../data/terrain/river_bend.json). They leave the door openings, moving fronts, floor plan and registered loot in that plan.

## Reference and placement

The [four approved views](../../../../Architecture/Benchmark/) set the required detail from the street through to the shelf edge. The close references were the [Station 07 desktop](../../../../Woodlands/station07/after-desk.jpg), and the approved Woodlands [lunch table](../../Woodlands/Pass/after/cove_diner_table.jpg), [chemist](../../Woodlands/Pass/after/pharmacy_stock.jpg), [cabin](../../Woodlands/Pass/after/meadow_cabin_table.jpg) and [farmhouse](../../Woodlands/Pass/after/farmhouse_inside.jpg).

The [photo index](../../references.csv) identifies the study images. In `bodie_store.jpg` stock is clustered where the clerk can reach it. In `supermarket_shelves.jpg` the tickets and perforated backing become prominent as stock runs out. The short kitchen runs in `california_kitchen.jpg` and the window and upholstery spacing in `manufactured_home_interior.jpg` informed where diners can sit and what the player sees behind the seating. No photographic material from those studies was imported.

| Site | Initial check and correction | Retest |
| --- | --- | --- |
| Mercy Coffee & Pie, 150 | The [same plank set](rooms/before/150_frontrow.jpg) served kitchens and restaurants. The [new table](rooms/after/150_frontrow.jpg) has two cast pedestals, a continuously rolled fluted edge and a washable 765 mm top. Tubular chairs, a wire cruet, a pencil, dried rings and a guest check distinguish a paid table from [fresh service at Haven](rooms/after/214_backrow.jpg). | [Dining room before](rooms/before/150_dining.jpg) and [after](rooms/after/150_dining.jpg). Repeated at Haven, 214, [before](rooms/before/214_seat.jpg) and [after](rooms/after/214_seat.jpg). |
| Raised pass, 150 | The [blank stub and dispenser](rooms/before/150_counter.jpg) gave little indication of use. The [first fitting](rooms/pilot/150_counter.jpg) left the takeaway stack in shade. Returned dishes now sit behind the raised sill. A short throw from the existing strip lights the order and folded menus. | [Corrected pass](rooms/after/150_counter.jpg), [after dark](rooms/after/night_150_counter.jpg) and [second installation](rooms/after/214_counter.jpg). |
| Mercy Market, 151 | [Blurred generic cartons](rooms/before/151_ticket.jpg) obscured the type of shop. Two pairs of steel bays fit the original 2.4 × 0.9 m footprint. Punched backs, slotted standards and price channels stay visible in depleted runs. Cereal cartons, tins, bags and bottles are spaced by their measured widths and depths. A suspended two-tube fitting lights the working aisle. | [Approach before](rooms/before/151_aisle.jpg), [after](rooms/after/151_aisle.jpg), [ticket rail](rooms/after/151_ticket.jpg) and [second market](rooms/after/206_ticket.jpg). |
| Parts 149, pharmacy 157, outfitter 158 and tire shop 160 | [Parts](rooms/before/149_ticket.jpg) and [pharmacy](rooms/before/157_ticket.jpg) used the same worn food boxes. Local printing now identifies [fuses, relays and seals](rooms/after/149_ticket.jpg). The [pharmacy](rooms/after/157_ticket.jpg) groups wrapped dressings, lens supplies and jars. | [Outfitter provisions](rooms/after/158_aisle.jpg), [tire repair stock](rooms/after/160_ticket.jpg) and [pharmacy repeat](rooms/after/260_ticket.jpg). |
| Ranch 162, adobe 163 and bungalow 164 | The [square sofa and side chair](rooms/before/163_parlor.jpg) became fitted upholstery and a bent timber frame. The [first sofa](rooms/pilot/163_parlor.jpg) was hard to read under the high windows. Selected existing reading lamps now light the rolled arms. A turned-leg table keeps the radio and chipped mug at 426 mm. | [Ranch](rooms/after/162_parlor.jpg), [adobe lamp](rooms/after/163_parlor.jpg), [bungalow](rooms/after/164_parlor.jpg). Compare the kitchen [before](rooms/before/164_handle_surface.jpg) and [after](rooms/after/164_handle_surface.jpg). Plates and the pot leave the original 300 × 260 mm pickup clear. |
| Service and public rooms | Rechecked the secondary uses of these furniture families. The mess keeps its service mugs, cutlery and active table pickup clear of the new bowls. The lounge, clinic, motel and barber retain their existing chair and table centers. | [Mess 114](rooms/after/114_hall-24.jpg), [day room 132](rooms/after/132_library6_2.jpg), [clinic 111](rooms/after/111_library6_3.jpg), [motel 154](rooms/after/154_chair11_5.jpg) and [barber 155](rooms/after/155_chair-3_1.jpg). |

## Source and checks

[Room assembly](../../../../../scripts/world/badlands/street_interiors.gd) uses [local mesh batches](../../../../../scripts/world/badlands/river_fittings.gd), the [cast table and counter](../../../../../scripts/world/badlands/diner.gd), and [lamp fittings](../../../../../scripts/world/badlands/domestic.gd). The [Woodlands library](../../../../../scripts/world/terrain/cove_fittings.gd) supplies the chairs, table linen, ceramics, upholstery, shelving and packaging. The [print generator](../../../../../tools/maps/badlands/counter_print.py) produces the River Bend menu, check, bottle wraps, price tickets and Mesa Auto packaging. Materials are duplicated locally. Shared imports and the General Store are unchanged. Repeated meshes are grouped per building. The rooms retain the imported levels of detail and the local 56 m residential or 95 m public furniture range.

[Collision comparison](../../../../../tools/maps/badlands/river_fittings_check.tscn) in headless Godot matched all 579 boxes at 139 addresses, including transforms, dimensions, collision filters and surface metadata. The count covers 170 dining sets, 115 coffee tables, 169 armchairs, 110 sofas and 15 gondolas.

[Restaurant route check](../../../../../tools/maps/badlands/diner_check.tscn) passed 201 checks with no failures. The test walked six restaurants, checked 22 service bays and entered 58 other shops and adobe homes. It checked serving seats, moving doors, inventory transfer, loose pickups, extraction and save reload. On this Linux installation Godot logged a missing latency upscaling extension at startup. The headless route check reported retained objects and rendering resources at shutdown. The separate collision comparison did not reproduce those shutdown warnings.

## Replay

Copy either the [day positions](rooms/day.json) or [night positions](rooms/night.json) to an empty output directory as `cameras.json`. Use the [Badlands review scene](../../../../../tools/maps/badlands/review.tscn) with `-- OUTPUT_DIRECTORY rooms` for day, adding `night` for 23:00. Each row gives eye XYZ followed by target XYZ in raid coordinates. The retained views are unedited Godot gameplay-distance captures with a 65° field of view and an isolated review profile. Only selected frames are kept in this folder.

I reviewed 354 day views across all 139 affected blocks and eight matched night positions. The [market aisle](rooms/after/night_151_aisle.jpg) and [parlor](rooms/after/night_163_parlor.jpg) retain local highlights at night. Some unlit motel rooms and waiting areas remain dim. Recurring floor plans and the unchanged stockroom racks are still visible. Owner acceptance, full combat load and lower graphics settings remain open.

### Performance sample

Godot 4.7.2, Vulkan Forward+, High, 1280 × 720 on an RTX 4090. The review scene had population disabled. A local copy sampled 120 frames at each of four positions and switched to night for the final eight cameras. The before and after draw counts include the whole visible scene. Other district work and concurrent capture runs prevent assigning these changes solely to furniture.

| Position | Earlier draws | Final draws | Final p95 frame time |
| --- | ---: | ---: | ---: |
| Mess 114 | — | 5,318 | 8.67 ms |
| Table 150 | 10,124 | 11,127 | 12.37 ms |
| Ticket rail 151 | 7,288 | 8,483 | 8.88 ms |
| Parlor 163 | 4,617 | 5,048 | 9.81 ms |

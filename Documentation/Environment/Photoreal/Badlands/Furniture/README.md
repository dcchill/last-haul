# River Bend furniture

[Three neighboring homes before and after](rooms.jpg) · [Chairs](chairs.jpg) · [Finish corrections](wear.jpg) · [Night](night.jpg) · [Flashlight](torch.jpg)

The street plan at `6cc729e2` placed one sofa design 110 times, one armchair 169 times and one low table 115 times. The [eight new models](../../../../../assets/terrain/bend/CREDITS.md#parlor-furniture) occupy 224 of those positions in 110 buildings. All 394 positions across 115 buildings are in the [placement ledger](placements.csv). Each row identifies the exact plan slot and the sheet with the previous view on the left and current view on the right.

[Home 162](162_17_sofa.jpg) has a narrow wooden daybed, a quilt over the back and a leather swivel chair beside the window. [Home 163](163_17_sofa.jpg) pairs a brown buttoned sofa with a worn painted table. In [home 164](164_19_coffee_table.jpg), the open paperback and pencil rest on the inlaid table. The book replaces a closed one in 15 homes with no photo or radio on that side.

## Placement and finish

The [four approved views](../../../../Architecture/Benchmark/), [Station 07 desk](../../../../Woodlands/station07/after-desk.jpg), [near wear comparison](../../../../Loot/wear/near-pair.jpg) and [farmhouse](../../Woodlands/Pass/after/farmhouse_inside.jpg) set the working distance. The [regional photos](../../references.csv) of the manufactured home and California kitchen informed the gaps beside windows, service routes and table settings. The [previous room check](../Pass/Rooms.md) remains available.

The seven pilot buildings were 105, 132, 154, 155, 162, 163 and 164. In the first Godot pass the button wells disappeared in the day room and the red upholstery in the bungalow looked evenly dyed. The [finish bake](../../../../../tools/maps/badlands/parlor.py) uses the original UVs and seat geometry to place hand and clothing wear. It lifts the leather toward brown, keeps recessed buttons dark and changes roughness at the cushion lip and frequently used seat. The ten pilot views were repeated before the district pass.

| Piece | First and second settings | What to inspect |
| --- | --- | --- |
| Buttoned sofa | 132, 163 | Shallow scalloped apron, separate seat and dimples under side light |
| Carved settee | 164, 175 | Worn front edges, shoulder fading, exposed timber and central foot |
| Quilted daybed | 162, 170 | Pillow, compressed cover and space to reach the reading lamp |
| Swivel chair | 154, 155 | Leather creases, plywood shell and feet on tile |
| Wooden rocker | 162, 165 | Arm spindles, curved runner contact and space behind the back |
| Oval chair | 163, 170 | Carved crest, fabric inset and room beside the bookshelf |
| Painted table | 163, 169 | Rubbed color near the edge, worn relief and radio support |
| Inlaid table | 105, 111 | Continuous stone surface, angled timber joints and open ends |

[Room choices](../../../../../scripts/world/badlands/river_fittings.gd) depend on the address and use. The 102 houses have 40 different living room combinations, or 62 when the ranch bedroom chair counts separately. Motel rooms within one building keep matching chairs. Both table tops fit the existing 1.10 × 0.60 m footprint at 426 mm. The rocker and swivel are fixed props. The painted table has a decorative front and no search prompt. These objects have no inventory state.

## Field checks

- Replayed the [day cameras](cameras.json) at 1.62 m with the [review scene](../../../../../tools/maps/badlands/review.tscn) on Godot 4.7.2, High, Forward+, 1280 × 720. All 394 pairs matched. The closest camera had 459 mm of clearance to plan furniture or walls. Of the original frames, 89 came from the same prior room poses and 305 were newly captured. The district capture resumed for the last 237 positions after an interrupted run.
- Repeated [30 camera entries](night.json) including all eight earlier night checks. A fast cut initially put the torch between rooms. Repeated both lighting runs at fixed 60 fps. Dark corners in unlit bedrooms and motels still need a light. The review torch simulates a flashlight with a camera spotlight and can wash out pale surfaces.
- On an RTX 4090 the 305 newly matched views gave median frame times of 4.32 ms before and 4.37 ms after, with 4,186 and 4,166 median draw calls. Each sample averaged four frames. These are short empty-raid measurements. The eight new sources add 10.0 MiB before Godot import. Other hardware, a populated raid and packaged builds remain open.
- [Fixture check](../../../../../tools/maps/badlands/river_fittings_check.tscn) matched 579 collision boxes at 139 addresses and checked each of the 394 visible slots for floor contact and size. The [raid route](../../../../../tools/maps/badlands/diner_check.tscn) passed 201 checks, with resource warnings at shutdown. Architecture and Badlands encounters passed 900 checks. The shared material test reports seven failures on Redline clothing and Rook ammunition. The Linux build lacks the optional latency upscaling extension.
- For replay, place the chosen camera file in an output directory as `cameras.json`. Run the review scene with `-- OUTPUT_DIR rooms`. For the two dark passes add `--fixed-fps 60` before the scene path and append `night` or `torch` after `rooms`. The architecture ledger uses `python tools/architecture/verify.py --phase2-from 0cb14b49` to read missing historical evidence. Owner review remains open.

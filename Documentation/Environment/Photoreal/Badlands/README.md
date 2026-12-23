# River Bend roadside properties

For the current Badlands work, start with the [River Bend comparison](Pass/index.html), [field checks](Pass/README.md) and [furniture comparisons](Furniture/README.md). The historical survey below covers 86 placements. The work uses the working tree based on bdd54b433b5373115221bba5dce3bdf185a764fe. The architecture skill used here has SHA-256 `8138e4f178604b2be2465cc20629e2a5d979253af31bb9a4e6af30d9d4595b0b`.

## Existing property and decision

Operations → Badlands is a raid. [The live zone](../../../../scenes/maps/badlands/badlands.tscn) uses River Bend, distinct from the old Owens Valley build. [Town plans](../../../../tools/maps/badlands/towns.py) and [fit-out](../../../../tools/maps/badlands/fitout.py) feed the [deployed plan](../../../../data/terrain/river_bend.json). The frame and interior builders dress its measured openings, floor obstacles and search sockets at load.

Quarry grade at Mercy Springs, `block_150`, is a 12.82 × 11.66 m short-order restaurant with 1.82 m projecting glazed bays. It faces local +Z at −14.134° from (828.203, 21.9004, 1448.131). A short apron crosses the 130 mm rise from the forecourt. The customer route runs from the central recessed entrance past a till to the right and a lunch counter to the left. Deliveries approach from the opposite side, 225 mm below the floor. The cook works on the left between the cold store, range and pass. The stock shelves and staff washroom are on the right. Preserve the continuous through route, separate washroom, five search positions, original food allocation, parking, step or ramp variant and chart. The 3.68 m ceiling steps up over the dining room. Keep the continuous masonry piers and high lights. A drive-through addition would encroach on neighboring access. Instead, use the original side glazing and front returns for suspended shade, with no new supports on the walk.

The illustrated guide flags counter height in 150. [Current chairs](before/150_pass.jpg) are too low for the pass. [The second café](before/214_dining.jpg) shows the same issue. The [front](before/150_front.jpg) has a shallow visor and bare entry, the [side](before/150_side.jpg) little protection from direct sun. [Rear](before/150_rear.jpg) services stop at the electrical panel, [prep](before/150_prep.jpg) lacks staging between range and customers. [180](before/180_dining.jpg), [181](before/181_dining.jpg), [229](before/229_dining.jpg) and [268](before/268_dining.jpg) expose the occasional double pendant. Aim for the traces of a meal service interrupted in a still-maintained business. Leave the adjacent open ground and road sightlines intact.

### Reference evidence

Read against the supplied archive's photographic and architectural inspection guides and manifests. Study only. All new geometry is original, using project [materials](../../../../assets/materials/CREDITS.md) and procedural MeshKit construction.

| Source | Physical cues |
|---|---|
| `photographs/badlands/route66_service_station.jpg`, Sukuru, CC BY-SA 3.0 | Thin canopy with a deep shadow, folded paint trim and rooftop mechanical equipment. Project the eave past the glass but retain the open road frontage. |
| `photographs/badlands/bluewater_motel.jpg` and `encino_motel.jpg` | Long low shade lines, exposed business identification, open verge and sun-bleached fascia. |
| `photographs/props/california_gas_meters.jpg` | Meter casing, coupled supply risers, unions, isolation and stand-off from wall. |
| `photographs/props/california_kitchen.jpg`, Stilfehler, CC BY-SA 4.0 | Recessed kick, short metal reflections at pulls and changes from work surface to cabinet front. |
| [Station 07 desk](../../../Woodlands/station07/after-desk.jpg), [entrance](../../../Woodlands/station07/after-door.jpg), [worn hard goods](../../../Loot/wear/goods-pair.jpg) | Bevels and hardware at hand scale, dust collecting below brackets, contact polish at grips and foot rails. |

## Further sites

All 22 civilian sheds carried a [wall-wide RECEIVING sign and large serial](extra_before/184_receiving.jpg), including garages and rescue units. Inspect the original number and handling route before reducing these. Leave all faction identification untouched. The [commercial strip](homes_before/151_trade.jpg) repeats oversized boards over open holes, including bare office entries, while the numbered [home entrance](homes_before/163_porch.jpg) legitimately serves visitors. Keep business and address information where people use it. Study `prior_environment/references/photos/two_guns_service.jpg` for broad shelter, `vickery_phillips_66_station.jpg` for door panels and trimmed glazing, and the layered shop fixtures in `photographs/props/bodie_store.jpg`.

The 30 earth-rendered houses share a front court. In the [163 approach](homes_before/163_house.jpg) glare reaches the projecting window right below a very short shade. The rear cistern, tapered buttresses and division into quiet sleeping space, washroom and shared living room already work as a coherent plan. Extend timber shade over a usable court instead of closing in the room. Support it on the existing wall and align the back with the 2.24 m projecting bay, allowing for houses where only one side projects. Keep the opposite court open.

## Deployed work

The [placement list](placements.csv) records the two sets of camera paths, the address, local grade, orientation and eligibility of every updated block. All 86 are constructed by [street_block.gd](../../../../scripts/world/badlands/street_block.gd), [street_frame.gd](../../../../scripts/world/badlands/street_frame.gd) and [street_interiors.gd](../../../../scripts/world/badlands/street_interiors.gd). The map-local [diner components](../../../../scripts/world/badlands/diner.gd) are built from the production plan on every load. No map export, model replacement at capture time or duplicated site scene is required.

### Architecture

| Family and quantity | First view | Second placement | Change and remaining review |
|---|---|---|---|
| Six restaurants, twelve front projections, twelve side shades | [Mercy](before/150_approach.jpg) → [revision](after/150_approach.jpg) | [Haven](extra_before/214_shade.jpg) → [revision](after/214_shade.jpg) | Replace flat visors with standing seams and folded fascia. Attach tension rods to the masonry above the glass. An open lower screen on each side intercepts low sun. Check lateral shade where road orientation changes. |
| 34 two-leaf entrances, including the cafés and six base shops | [Recess](before/150_entry.jpg) → [framed opening](after/150_entry.jpg) | [Shop](homes_before/155_trade.jpg) → [recess and pole](homes_after/155_trade.jpg) | Broken-in mat below the glazed leaves. Pins, kick plates and opposing push bars on both. Fixed open with clearance for the player. The front step variants and rear exits remain available. |
| 30 covered home courts | [163](homes_before/163_house.jpg) → [ramada](court/163_house.jpg) | [167](homes_before/167_house.jpg) → [opposite return](court/167_house.jpg) | Tapered posts on the existing cap with bolted shoes, timber knees, head beam, six round vigas and an open split-wood screen. Use the west bay when there are two. Compare [roof](court/163_roof.jpg) and [second roof](court/167_roof.jpg). |
| 29 low courts and one retained guarded flight | [Buried run](homes_after/163_house.jpg) → [short pitch](court/163_house.jpg) | [167](court/167_threshold.jpg) and [286](court/286_threshold.jpg) | A second review exposed strips of tread appearing through grade. The 4.84 m run used the drop to the far yard across a much flatter terrace. Sampled the shipped 8 m terrain triangles along each walk. At 163 the first 1.8 m of court drop only 146–153 mm along the high edge. Kept a 1.65 m pitched walk and buried its toe, moving the solid with the visible plane. Retained the handrails and flight at the 1.368 m fall. |

Walk the sequence from [outer road](after/150_front.jpg) via [covered entrance](after/150_entry.jpg) to [service](after/150_dining.jpg), [kitchen](after/150_prep.jpg), [stock](after/150_stock.jpg), [separate washroom](after/150_wash.jpg) and [delivery side](after/150_rear.jpg). The [roof](after/150_roof.jpg) puts the extraction flue over the burner line and keeps the high dining lights. The cooking window partially overlaps the flue in projection. It is physically behind it. The plan keeps the original partition openings, platform levels and north-south path in local coordinates. Reorganization is concentrated on the two faces of the pass, the walls of the receiving room and the window seating. This avoids a new floor obstacle in the service aisle.

The house survey also checked ranch and bungalow controls 162, 164, 165, 166 and 293. Inspect [door](homes_after/163_porch.jpg), [cooking](homes_after/163_lounge.jpg), [sitting](homes_after/163_kitchen.jpg), [sleeping](homes_after/163_bedroom.jpg) and [cistern](homes_after/163_utility.jpg). Camera suffixes reflect the nominal direction. Some plans mirror the kitchen and sitting area. The [side](homes_after/163_side.jpg) is inside the adjacent house and the [bath view](homes_after/163_bath.jpg) is partly behind a curtain. These are retained as failed camera placements. The [167 side](homes_after/167_side.jpg) shows the alternate elevation. The rear cistern connections, adjacent drives and vegetation around the low wall need individual detail review.

### Furnishing and props

| Change | Construction and use | Inspection |
|---|---|---|
| 18 pass seats and six service shelves | Turned pedestal, fasteners, continuous sprung cover, metal foot ring and broad floor shoe. Seat crown about 716 mm, ring 274 mm, counter 1,024 mm. The cook now has a separate deep return behind the serving lip. Keep each cashier's low chair. | [Old reach](extra_before/150_bar.jpg) → [new reach](after/150_bar.jpg) and [214](extra_before/214_bar.jpg) → [new reach](after/214_bar.jpg) |
| 24 window seats | Rebuild the old bench with a crowned seat, three individually tapered backs, welt and recessed frame. A parcel rack between the feet sets bags clear of the tile. Conditioning varies with the site and replacement panels. | [Old bench](before/150_window.jpg) → [new seat](after/150_window.jpg), [214](before/214_window.jpg) → [new seat](after/214_window.jpg) |
| Six hot lines and back counters | Supply cord to the socket, glazed upstand, handled pans on a rail, underhood task light, flue couplings, stacked plates and a lidded pot on selected ranges. Keep the fridge door and cupboard swing clear. | [Prep](before/150_prep.jpg) → [revision](after/150_prep.jpg), [stove](extra_before/214_stove.jpg) → [revision](after/214_stove.jpg) |
| Six interrupted shifts | Ticket stub and spring napkin dispenser, condiment racks, used dishes and tray return. Add a paper cutter and work apron at the receiving table under the rear window. Leave its radio and active items reachable. | [Pass](after/150_pass.jpg), [receiving](after/150_receipts.jpg), [trays](after/214_trays.jpg), [second room](after/214_dining.jpg) |
| Six service meters | Hand valve, stepped supply, stand-offs and small dials under an enamel bezel. Clamp the feed to the rear service wall and keep it off the ramp. | [Bare](extra_before/150_meter.jpg) → [installed](after/150_meter.jpg) and [second](after/214_meter.jpg) |

All added small items are fixed dressing. They do not register pickups or new inventories. Reused the project's aged and dirty finishes. Contact metal differs from the painted frame. Dirt under the seats, below the meter and along the cooking position follows use. The generator keeps detailed interior meshes on the existing distance limits. Large roofs and house shade frames stay visible across the street.

### Signage

The affected text is emitted by the street builder using `stencil` and physical meshes. No new world labels are needed. The delivery and customer paths were reviewed separately.

* **Service bays** — 22 civilian sheds. Removed 14 generic RECEIVING banners in maintenance and rescue bays. Reduced the eight remaining stores and feed deliveries to a 1.61 × 0.36 m dark plate. The bay number moves beside the door below the steel conduit. Compare [184 before](extra_before/184_receiving.jpg) and [after](after/184_receiving.jpg) with [185 before](extra_before/185_receiving.jpg) and [after](after/185_receiving.jpg). Retained the markings in 18 base sheds.
* **Shops** — 19 civilian fascias reduced, three generic office titles on tenant plates in the entrance, two of the 19 with a fixed painted barber pole. [Office](homes_before/153_trade.jpg) → [revision](tenant/153_trade.jpg) and [market](homes_before/151_trade.jpg) → [revision](homes_after/151_trade.jpg). The six JCC shop inscriptions retain their original format. The restaurants retain their roadside names and price boards. Street wayfinding, addresses, extraction, hazard and faction labels remain in service.
* **Other uses** — The sample includes airlift 103, records 142, chapel 161, ranch 218, garage frontage 295 and bungalow 322 as context. The garage has an interior change. No claim of universal clearance for the airbase, vehicle lettering or text baked into remote assets.

### Iteration record

The first fit doubled the existing cabinet pulls, produced a hot spot over the sink, placed condiments over a plate and left thin hanging pan handles. Compare [first sink](trial/150_sink.jpg), [table](trial/150_seat.jpg), [hood](trial/150_stove.jpg) and [side supports](trial/150_shade.jpg) with the [sink](after/150_sink.jpg), [table](after/150_seat.jpg), [hood](after/150_stove.jpg) and [shade](after/150_shade.jpg). Kept the working cupboard pulls, adjusted the lamp and ties, thickened grips, moved condiments to the end of the table and prevented secondary clinic dressing from adding a second pendant. The first seat treatment still read as a park bench under a slipcover. Replaced its frame and seating surfaces in the next pass. Home grading corrections are recorded above.

At [office 153](after/153_hinges.jpg) an open door hid one end of the plate. Raised it to the lintel and checked [153](tenant/153_hinges.jpg), [182](tenant/182_hinges.jpg), [231](tenant/231_hinges.jpg) and [the neighboring outfitter](tenant/158_hinges.jpg). Both striped poles sit close to the return and clear the doors at [155](after/155_hinges.jpg) and [259](after/259_hinges.jpg). Inspected the inside and delivery side of all 22 sheds, including the [garage](after/184_lamp.jpg) and [receiving point](after/185_lamp.jpg).

In the active raid the cupboard search exposed a divider through the sink at [180](walk/block_180_kitchen_counter.jpg) and [268](walk/block_268_kitchen_counter.jpg). The [generator](../../../../tools/revamp/assets/kitchen.py) specifies a 715 mm top under the basin. The published counter still has 870 mm. For these six kitchens the map now derives a local ArrayMesh from the published surface once per pose. It checks the original shader and atlas, the two ends and bevel of the 18 mm upright, the 28 top vertices and the absence of a correction before lowering that edge 155 mm. Correct exports pass through. This preserves the catalogue, pivots, collision, materials and original meshes used elsewhere.

The [first correction](divider/block_180_kitchen_counter.jpg) removed the wood but left a dark stripe. The occlusion channel at x = 600 mm, z = 20 mm on the bottom of the bowl measured 14/255 versus 153/255 at x = 570 mm. The bowl uses the clean half of its own steel UV island on both sides, with tangent and handedness reflected. This is confined to the five inner rings on the known surface. The flange, drain and other surfaces retain their mapping. A future shared model and texture bake with the shorter divider can replace this workaround.

### Reproduce and inspect

The [archive index](../references.csv) lists original filenames, use terms and credits. The visual baseline is the in-place build before each family change. The home and shop survey began after the initial café fit. A separate set of project-wide comparisons uses the preserved revision. Local trials and the final profile ran alongside other map work. Source tracing and restart tests used the same deployed `river_bend.json`. Keep the three edited street scripts and the new diner component together for rollout or reversion. Restoring those three files from the baseline and removing the new component restores the original assembly. The scoped test would then no longer apply. No profile migration or collision cache invalidation is required.

Use the project root and a scratch directory. `review.tscn` reads each listed eye XYZ followed by aim XYZ from [cameras.json](after/cameras.json), focuses terrain collision, takes two physics steps, snaps exposure and gives the scene five rendered frames before recording. The comparison uses FOV 65°, 1280 × 720, High, Forward+ Vulkan, Godot 4.7.2 stable Flatpak on Linux with RTX 4090, uncapped and vsync off. Raid roll 1 selects Ellis Apron at 09:42 clear. Population is suppressed, the clock paused and the inspection camera is detached. The room mode turns off PSX, grain, scanlines, dither, frame counter and upscaling. The separate movement scene uses the active player camera. [Per-frame position, rotation, FOV and hour](walk/cameras.json) are from the live run.

```bash
scratch=$(mktemp -d)
proof="$PWD/Documentation/Environment/Photoreal/Badlands"
cp "$proof/after/cameras.json" "$scratch/cameras.json"
flatpak run --env=XDG_DATA_HOME="$scratch/profile" org.godotengine.Godot \
  --path "$PWD" --position -5000,-5000 --resolution 1280x720 --disable-vsync \
  res://tools/maps/badlands/review.tscn -- "$scratch" rooms profile
flatpak run --env=XDG_DATA_HOME="$scratch/profile" org.godotengine.Godot \
  --headless --fixed-fps 60 --path "$PWD" res://tools/maps/badlands/diner_check.tscn
flatpak run --env=XDG_DATA_HOME="$scratch/profile" org.godotengine.Godot \
  --fixed-fps 60 --path "$PWD" --position -5000,-5000 --resolution 1280x720 --disable-vsync \
  res://tools/maps/badlands/diner_check.tscn -- "$scratch/walk"
flatpak run --env=XDG_DATA_HOME="$scratch/profile" org.godotengine.Godot \
  --fixed-fps 60 --path "$PWD" --position -5000,-5000 --resolution 1280x720 --disable-vsync \
  res://tools/maps/badlands/diner_check.tscn -- "$scratch/counter" counters
```

Each review folder retains its own camera file. Run the room command with the corresponding camera file and omit `profile` for quick survey views. For night and diffuse checks replace `profile` with `night` or `overcast`. At 23:00 the normal lights follow the map's hour. The diffuse check sets full atmospheric cover for visual review only. The walk scene uses the normal raid, player, interactions and extraction with no AI population. It holds interact and tests entry from the yard through the main aisle. Movement is continuous within each café route. The harness repositions the player between lots, at the recorded search witnesses and on the radio approach. It fast-forwards the departure countdown.

### Gameplay checks

* The [before](before/badlands.json) and [after](after/badlands.json) live architecture surveys are byte-identical at seed 145389254. SHA-256 `67d37466bb7bde410eb6edc3dcd86b1feb4f15ebad4d609d05696cc29b843e04`. They cover 268 buildings, four starts, eight exits, 1,078 containers, 45 loose items and 549 stacks. The survey completed 1,082 reach and line-of-sight probes with no occlusion or duplicate identity errors.
* The [new check](../../../../tools/maps/badlands/diner_check.gd) ran twice with [185 successful headless checks](checks.txt). The six cafés each passed nine sequential movement points and all four actual storage searches. The chosen supply fixture differs across lots. The till at 180 uses the third-person search path. The two sampled restaurants transferred items and reopened storage. The four live surface pickups were each attempted twice, then checked for a single acquisition. A new isolated profile extracted at Ellis Command Court with final totals of six water, five rations and two canned food after reload. Those totals include existing supplies. Walked in from 5.27 m beyond each frontage at the remaining 28 storefronts and all 30 adobe homes. The 22 service bays were checked for the correct conditional legend.
* The original navigation cuts and item support data remain in use. The new canopy supports bear on existing wall footprints. Bench and stool solids follow the planned positions, including backrests. The short court pitches use the same transform for the visible surface and walkable solid. The fixed glazed leaves stay clear of the center line. No new search triggers, save keys or global kit changes.
* [Mercy entry](walk/block_150_00.jpg), [dining room](walk/block_150_01.jpg), [pass side](walk/block_150_03.jpg), [prep route](walk/block_150_07.jpg), [delivery exit](walk/block_150_08.jpg), [refrigerator](walk/block_150_fridge.jpg), [till](walk/block_150_checkout.jpg). [Haven entry](walk/block_214_00.jpg), [kitchen](walk/block_214_07.jpg), [exit](walk/block_214_08.jpg) and [shelf](walk/block_214_shelf_metal.jpg). The nine route frames preserve ordinary walls and turn points, including views that look directly at the partition.

#### Search retest and profile isolation

The [first rendered walk](walk/checks.txt) completed 126 checks. After the [first geometry pass](divider/checks.txt) and the UV correction, [a fresh rendered raid](counter/checks.txt) completed 62 checks. See the four fixed counters at [150](counter/block_150_closed.jpg), [181](counter/block_181_closed.jpg), [214](counter/block_214_closed.jpg) and [229](counter/block_229_closed.jpg), plus the prompts and open states at [180 closed](counter/block_180_closed.jpg), [180 open](counter/block_180_kitchen_counter.jpg), [268 closed](counter/block_268_closed.jpg) and [268 open](counter/block_268_kitchen_counter.jpg). The wood and occlusion stripe are gone. Each state retained all surface material references. Exactly 28 positions changed by −155 mm and 154 UVs reflected on surface zero. The active collider and handle come from the same catalogue entry.

Two simultaneous Flatpak processes reported PID 3. Their dedicated test save names coincided despite different XDG data overrides. The cupboard run logged a stale owner check and [the parallel walk](parallel-failure.txt) failed its reload check. The tool now includes microsecond time and PID in each test name. Two simultaneous retests with separate save and lock files passed [201 full route and storage checks](final-checks.txt) including reload and [62 focused checks](counter/parallel.txt). The normal player profile path is never used for these runs. Run the older review scene serially since it uses a fixed review filename.

Linux reports unavailable latency upscaling and native scav extensions at startup in both versions. Some headless sessions printed resource warnings at shutdown, including eight objects and four resources after [one survey](after/survey.txt) and ten objects and five resources after the full parallel route. The verbose repeat exited without that warning and wrote the same data. The project-wide `python tools/architecture/verify.py` stopped on absent historical fixture `Documentation/Architecture/phase2/before/perimeter.json` in this checkout. The matched live surveys above cover Badlands only. The [combined retest](../checks/architecture-retest.txt) passed with historical fixtures from Git.

### Runtime observations

[The matched sample](performance.csv) contains the first 50 camera positions in order on both runs, 120 post-draw intervals each. The shorter extra views do not contribute to the comparison. The p95 and p99 rows average the per-view percentiles. These measurements cover the complete rendered scene including ongoing terrain and foliage edits. Cache warmth, parallel CPU work and run order differ. A shorter observed time cannot establish a performance improvement.

| Metric | Before | Revised |
|---|---:|---:|
| Scene load, ms | 28,313 | 27,540 |
| Mean frame, ms | 4.47 | 3.60 |
| Mean p95, ms | 7.73 | 4.36 |
| Mean p99, ms | 10.37 | 4.91 |
| Highest observed interval, ms | 33.61 | 15.10 |
| Average frame draw calls | 4,592 | 4,635 |
| Average submitted primitives, millions | 22.18 | 22.52 |
| Peak Godot static memory, decimal GB | 2.326 | 2.383 |
| Peak video memory, decimal GB | 2.721 | 2.752 |
| Peak texture memory, decimal GB | 1.130 | 1.137 |

The repeated geometry has a measurable cost. The Mercy dining pass added 40 scene draw calls at this angle. These stationary high-end samples predate the three plate moves and the local cupboard mesh copies. They do not measure crowded raids, low-end performance or traversal spikes.

### Open visual review

* **Architecture, V8 and GA33–35**. The paired shades and returning screens now protect the occupied bays at the [first restaurant](after/150_shade.jpg) and [the second](after/214_shade.jpg). The local buildings still share conspicuously regular glazing, planter walls and fascia joints. Review alternate elevations, the transitions into adjoining drives and the raised 286 approach on foot in more conditions. The [214 straight view](after/214_front.jpg) retains an intervening pole. See the oblique views for the actual front.
* **Props, V9 and GA36–37**. The new counter height, dish staging and handled equipment work in the higher light of [150](overcast/150_pass.jpg) and [214](overcast/214_stove.jpg). The repeated place settings, menu treatments and boot wear, sparse secondary rooms and the open cupboard leaf close to the player's boots still need review. Small painted details and soft goods remain visibly synthetic. Wider institutional stock, signage and imported furniture are outside this sample.
* **Light and motion**. At night, [Mercy service](night/150_pass.jpg) and [Haven cooking](night/214_stove.jpg) remain legible, but the [booth](night/150_bench.jpg), [rear](night/214_rear.jpg) and [garage](night/184_receiving.jpg) lose surface information. The same positions under atmospheric cover retain shape and dull the metal highlights. Each set includes 36 frames with the first corrected office plates. Review real weather changes, lower graphics tiers and motion through distance transitions. The stills cannot establish stability.
* **Gameplay and reuse, GA38–40**. These checks cover particular starts, searches and routes in an isolated profile. No populated firefight, remote peer, arbitrary inventory, other platform or complete replay of every tenant task was exercised here. Architecture and prop acceptance remain separate at the other properties and throughout the base.

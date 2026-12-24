# Main, Cary and Franklin · playable downtown review

See the [Woodlands integration review](woodlands/sites/README.md) for the transferred register, preserved center, exclusion boundary and measured results.

The launcher now opens [Eastern Downtown](east/README.md), a 30.01 ha playable area with 49 buildings. The 51-building survey, gallery and rebuild instructions below cover the preserved original scene.

The original [downtown scene](../../../scenes/puas/downtown.tscn) uses the cut from 9th to 21st between East Broad and the East Canal corridor. Follow [the boundary](Survey.md) to see the southern continuation and estimated widths. The owner’s USGS one-metre tile supplies the grades. Street and outline data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0. The scene uses the imported road graph and local metres. Business names, replacement structures, street addresses and occupations are fictional.

The [district inspection](downtown/reviews/51/README.md) covers 51 buildings across 12 families. There are 9 full, 19 partial, 9 conditional and 14 closed sites. The 37 enterable buildings have 214 reachable rooms and 100 searchable compartments. The [first pilot](downtown/reviews/20/README.md), [independent second pilot](downtown/reviews/40/README.md) and [district timing](downtown/performance/51/contact/README.md) preserve the earlier comparisons. [Open the interactive inspection sheet](downtown/index.html) to select a site, compare its early and revised construction or switch lighting without changing the camera. Production acceptance remains 0 of 200. See the [review register](../../../data/puas/richmond/stage.json). [Wick & Vale](README.md) is a separate detached study. The [allocation sheet](proposal.csv) reserves 200 briefs and no production IDs.

[![Market at 18th](downtown/main_1801/day/corner.jpg)](downtown/main_1801/day/corner.jpg)

## Start a session

From the imported project root, run [the district launcher](../../../tools/architecture/puas/play_downtown.sh) with `./tools/architecture/puas/play_downtown.sh`. It starts at Deane Market. The equivalent command and an alternate start at Juniper Lunch are below.

```sh
flatpak run org.godotengine.Godot --path . res://scenes/puas/east.tscn -- puas-detail city-stream
flatpak run org.godotengine.Godot --path . res://scenes/puas/east.tscn -- puas-detail city-start=main_1785
```

The first command starts outside Deane Market. The second starts at Juniper Lunch for stair and room inspection. Both run a disposable practice raid. Open **F2 → Operations** at Deane. Inspect the field radio left of the entrance, then follow the storefronts toward Juniper Lunch. Use **Network** at Juniper’s register for the service pass. Return to Franklin Coil, release its reader and open the door. Copy both plans at dispatch. Keep both files and the pass. Signal at Deane’s radio and remain inside the circle for ten seconds. Watch for a stalker. See [walking instructions and evidence](Runtime.md) for the assignment, patrols and alternate doors. Use **Pause → Abandon raid** to leave early.

The first launch loads furniture and shelf stock as the player approaches each site. Doors, collision, search state and the player’s inventory stay in place. See the [forced return tests](Runtime.md#interior-streaming). The second launch keeps all the interiors loaded for comparison. Campaign registration, permanent progression and wider population remain open. The remaining downtown blocks have ground and streets. Large areas outside this sample are still empty.

### Reading the gallery

Choose a footprint or a title. Use the arrow keys to step through the cameras. The Day, Dusk, Night and Fog controls preserve the camera position when a match exists. Open the photograph for the native frame. Use First pass for available defect comparisons. Choose reference folder accepts the supplied photo pack or its references directory. The gallery reads matching JPEGs locally, verifies their hashes against the [43-file register](photos.csv) and marks each family’s studies with stars. To keep the owner’s files separate, no pack image is copied into the game or the gallery.

[West along Main](downtown/main_1801/day/row_west.jpg) · [East along Main](downtown/main_1801/day/row_east.jpg) · [18th crossing](downtown/main_1801/day/crossing.jpg) · [Toward Franklin](downtown/main_1801/day/north.jpg) · [Return toward Main](downtown/main_1801/day/south.jpg) · [Raised overview](downtown/main_1801/day/block.jpg). The gallery uses a hidden inspection observer to request a real credential, operate the powered reader and swing the door before photographing a conditional building. The independent route suite carries a player along the streets for the same transaction.

## Placement and comparison ledger

Read the close inspection notes for [shops](downtown/Shops.md), [flats and dining rooms](downtown/Interiors.md), [workshops and lodging](downtown/Workshops.md) and [halls, offices and textile works](downtown/Civic.md). The repeat inspection covers [shops and workshops](downtown/StreetChecks.md), [dining rooms and flats](downtown/InteriorChecks.md) and [lodging, halls, insurance and cloth](downtown/CivicChecks.md). The [additional family trials](studies/README.md) have separate scenes and survey IDs. They do not change the installed count.

Compare the [four approved General Store views](../Benchmark/), [Checkpoint B](../../Environment/Photoreal/Woodlands/Pass/index.html), the [diner](../../Environment/Photoreal/Woodlands/Pass/after/cove_diner_inside.jpg), [Station 07](../../Woodlands/station07/README.md) and the [43 supplied references](photos.csv). The [art bible](../../ArtDirection/LAST_HAUL_ART_BIBLE.md) and [architecture standard](../../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) govern every property. These are Godot views on actual lots. Elevation and roof inspection cameras can stand beyond the playable approaches.

| Building | Construction and references | Problems and retest |
|---|---|---|
| [Deane Market](downtown/main_1801/day/) · way/207706411 · partial | Shockoe Slip 01 and 05, Columbian Block 01–02. Lime finish, rounded iron return, four bent glass lights, awning battens, steel transfer girders, two gated loft levels. 09 and 27 informed curbside trees and parked vehicles. | [Bare corner](downtown/before/front.jpg), [exposed slab ends](downtown/before/west.jpg) and [uniform floor](downtown/before/floor.jpg). Recessed the slabs, installed service conduits, water limit notice, directional wear, actual street furniture and branches. [Front](downtown/main_1801/day/front.jpg) · [sales](downtown/main_1801/day/floor.jpg) · [prep](downtown/main_1801/day/prep.jpg) · [receiving](downtown/main_1801/day/receiving.jpg) · [office](downtown/main_1801/day/office.jpg) · [night](downtown/main_1801/night/) · [fog](downtown/main_1801/fog/). |
| [Bell Bindery](downtown/main_1799/day/) · way/207703626 · inaccessible | Shockoe Slip 10 and 27, Stearns 01. Recessed gate, bound ledgers and working-depth bench press behind the vitrine. Shared wall against Deane, lower north-lit pressroom. | [Original rear court](downtown/before/bell.jpg) ended at a large drop. Rebuilt the loading dock and sloped the yard. [Stairs](downtown/main_1799/day/court.jpg) · [grille](downtown/main_1799/day/lock.jpg) · [press](downtown/main_1799/day/ledgers.jpg) · [night](downtown/main_1799/night/) · [fog](downtown/main_1799/fog/). A parked van masks part of the front, so retain the [closer view](downtown/main_1799/day/facade.jpg). No stash or accessible upper rooms. |
| [Juniper Lunch](downtown/main_1785/day/) · way/207703630 · full | Shockoe Slip 03, 09 and 27, Mutual Building stairwell 46, Columbian Block 04–05. Retained cast columns, pressed cornice, nosing strips and scrollwork. Eight spaces include both landings. | [First street view](downtown/before/juniper.jpg) showed floating pipe straps above the roofline. The common roof now fits the strap count to the actual fall and uses internal drains on a rear party line. Adjusted sink power, booth menus, washroom and wayfinding. [Roof](downtown/main_1785/day/roof.jpg) · [stair](downtown/main_1785/day/hall.jpg) · [hall](downtown/main_1785/day/banquet.jpg) · [ground](downtown/main_1785/day/dining.jpg) · [back of house](downtown/main_1785/day/kitchen.jpg). |
| [Ward Four Hall](downtown/main_1783/day/) · way/207703642 · partial | Mason’s Hall 01–02 and 57. A raised porch and glazed lantern light the relief committee’s public hall. | Reworked [entrance](downtown/before/porch.jpg) and lantern sightline. [Retest](downtown/main_1783/day/entry.jpg) · [rows](downtown/main_1783/day/rows.jpg) · [committee](downtown/main_1783/day/committee.jpg). |
| [Franklin Coil](downtown/main_1787/day/) · way/207703625 · conditional | Ellet-Todd-Lawrence 01–03 and 07. Obtain a service pass at Juniper. A winding bench, parts bins and a generator occupy the former loading bay. | Corrected the [firewood notice](downtown/before/board.jpg) to [winding orders](downtown/main_1787/day/desk.jpg). Thickened the shutter’s navigation barrier. [Reader](downtown/main_1787/day/reader.jpg) · [plant](downtown/main_1787/day/plant.jpg). |
| [The Linden](downtown/main_1789/day/) · way/207703632 · inaccessible | Columbian Block 01, 04, 07, mounted clock 08 and Mutual 46. A call panel serves the lodging rooms. | The iron joint extended 4.8 mm into Franklin’s envelope. Inset it and moved the [clock](downtown/before/clock.jpg). [Front](downtown/main_1789/day/clock.jpg) · [laundry](downtown/main_1789/day/laundry.jpg). |
| [Rowan Remedies](downtown/main_1793/day/) · way/207703631 · partial | Columbian Block 04–05 and Shockoe 04, 27. A domestic stair and a late pharmacy window share a narrow frontage. | Pulled the blind backing inside the lease line and lettered the [show jars](downtown/before/jars.jpg). [Retest](downtown/main_1793/day/jars.jpg) · [parlor](downtown/main_1793/day/living.jpg). |
| [Tidewater Mutual](downtown/main_1813/day/) · way/207696512 · conditional | Virginia Fire & Marine 01–03, American National Bank 38 and Mutual entrance 45. Deane issues the freight office pass. | A [post](downtown/before/terminal.jpg) masked the [terminal](downtown/main_1813/day/desk.jpg). An [archive door](downtown/before/adjuster.jpg) obstructed a search. [Revised station](downtown/main_1813/day/ledger.jpg). |
| [Orchard Court](downtown/n18_102/day/) · way/207696496 · partial | Columbian Block 02 and 04, Mutual 46. Two flights turn around an open well between the tenant office and flat. | Restored [missing masonry](downtown/before/cut.jpg) beyond the last opening on each run. Removed [opaque backing](downtown/before/wash.jpg) in habitable rooms. [Return](downtown/n18_102/day/east.jpg) · [bath](downtown/n18_102/day/bath.jpg) · [landing](downtown/n18_102/day/landing.jpg). |
| [Harlan Optical](downtown/n18_arcade/day/) · way/207706410 · inaccessible | Shockoe 03 and Stearns 01–02. A roofed arcade shelters a repair counter and a separate testing room. | Lit the cases, relocated the lettering and fitted a small repair jig. [Glasses](downtown/n18_arcade/day/glasses.jpg) · [gate](downtown/n18_arcade/day/lock.jpg). |
| [Poe Studio](downtown/n18_studio/day/) · way/207710034 · inaccessible | Shockoe 10 and 27. Two unequal bays separate portrait work and collection. | Added a glass plate, sample landscapes and roof traces at the exposed party wall. [Camera](downtown/n18_studio/day/camera.jpg) · [orders](downtown/n18_studio/day/orders.jpg). |
| [Riverbend Pattern Works](downtown/n19_101/day/) · way/207696517 · conditional | Leaf storage 03, Ellet-Todd-Lawrence 03, Columbian Block 07 and 35. Deane issues the works pass. A daylight loft overlooks dispatch and the cloth shed. | Sealed four doors to closed leases and corrected two unrecognized storage types. Refitted roll supports and the rear hoist. [Press](downtown/n19_101/day/press.jpg) · [dock](downtown/n19_101/day/dock.jpg) · [drafting](downtown/n19_101/day/draft.jpg). |
| [Fennel Tea Rooms](downtown/main_1791/day/) · way/207703627 · full | Shockoe 03, 09, 27. An iron front carries the supper club over a public tasting room. The enclosed eastern stair discharges between the library and the dining room. | Recut the [kitchen window](downtown/before/kitchen.jpg) to clear upper cabinets, returned the [bookcase](downtown/before/folios.jpg) inside its wall and moved a hidden clock. [Kitchen](downtown/main_1791/day/bake.jpg) · [library](downtown/main_1791/day/library.jpg) · [shelves](downtown/main_1791/day/folios.jpg). |
| [Broadleaf Coffee](downtown/n18_cafe/day/) · way/207710033 · partial | Shockoe 03, 09, 27. Canvas valances and ribbed piers distinguish this short counter and communal table from the two-storey dining houses on Main. | Moved glazing from the eastern party wall to the exposed west stair and kitchen. Identified filled openings on the [plain rear](downtown/before/cafe.jpg). [Counter](downtown/n18_cafe/day/bar.jpg) · [service range](downtown/n18_cafe/day/kitchen.jpg) · [return](downtown/n18_cafe/day/rear.jpg). |
| [Hale Watch Repair](downtown/main_1795/day/) · way/207703629 · partial | Ellet-Todd-Lawrence 01–03, 07, 08. A small rail watch bench sits behind the clock window. The upstairs leases stay closed. | The [curb tree](downtown/before/tree.jpg) obstructed the direct approach. Moved the trunk and grate together. The [iron hood](downtown/before/casing.jpg) covered the dial, so the revised dial sits forward. [Street](downtown/main_1795/day/street.jpg) · [clock](downtown/main_1795/day/casing.jpg) · [bench](downtown/main_1795/day/work.jpg). |
| [Canal Cycle Works](downtown/main_1809/day/) · way/207696506 · partial | Ellet-Todd-Lawrence 01–03, 07. Broad wheel window, working truing stand, rear courier lane and enclosed club above. | Moved the roof camera clear of Tidewater and revised the task light. The [original dispatch view](downtown/before/dispatch.jpg) missed the room boundary. [Lane](downtown/main_1809/day/lane.jpg) · [truing stand](downtown/main_1809/day/truing.jpg) · [dispatch](downtown/main_1809/day/dispatch.jpg). |
| [Ashby Outfitters](downtown/main_1821/day/) · way/207696505 · full | Shockoe 10, 27 and Stearns 01. Rental desk, bent canoe hull and tackle downstairs with repair space and rental accounts above. | The first delivery route crossed retained way/207696510. Moved it to the [North 18th flank](downtown/main_1821/day/delivery.jpg), 7.30 m from the road. [Hull](downtown/main_1821/day/canoe.jpg) · [ledger](downtown/main_1821/day/ledger.jpg). |
| [Porters’ Exchange](downtown/n18_hall/day/) · way/207696494 · conditional | Mason’s Hall 01–02 and 57. Twin pediments, a timber lodge over brick hiring rooms, turned stair rail and covered pass reader. Deane holds the hall pass. | The clerk’s chair narrowed the ledger route to 0.63 m. Parked it at the end of the desk. The pass walk reached the [register](downtown/n18_hall/day/vestibule.jpg) and [ledgers](downtown/n18_hall/day/dispatch.jpg). [Shift keys](downtown/n18_hall/day/keys.jpg) · [punch clock](downtown/n18_hall/day/punch.jpg). |
| [Laurel Cleaners](downtown/n18_116/day/) · way/207710041 · inaccessible | Columbian Block 04–05, Shockoe 04, 27. Steam laundry with a separate domestic entry, pressing machinery, boxed returns and two flats. | Checked paired closures from both storefronts and the rear service court. [Machines](downtown/n18_116/day/drums.jpg) · [upper domestic rooms](downtown/n18_116/day/upper.jpg) · [rear](downtown/n18_116/day/delivery.jpg). |
| [Fenwick Furnishings](downtown/main_1891/day/) · way/207696513 · inaccessible | Columbian Block 04–05, Shockoe 04, 27. Raised domestic stair and a wide lamp showroom. The high assembly shed changes the rear profile. | Two storeys over the front, one over the shed. The three-storey proposal was reduced to keep the former owner’s flat and lower service wing legible. [Shades](downtown/main_1891/day/shades.jpg) · [stair](downtown/main_1891/day/porch.jpg) · [service wing](downtown/main_1891/day/returns.jpg). |

See [additional family trials](studies/README.md), [fittings and reference evidence](Fittings.md) and [the ground and bridge survey](Streets.md). The first joint inspection found gaps under Poe and Riverbend. Rebuilding shared edges left one outer ring and no unmatched interior edges. The [placement report](../../../data/puas/richmond/lots.json) checks slab support, geometry, signals, neighboring premises and the complete path from each entry to its road.

### Shopfront and kitchen corrections

The old red lunch counter was repeated in [Fennel](downtown/before/red_counter.jpg) and Broadleaf. Fennel now has an oak worktop over painted panels and two stools. Broadleaf has a brass foot rail, a working side for the barista and an espresso machine. Compare [the tea room](downtown/main_1791/day/tea.jpg), [service side](downtown/main_1791/day/service.jpg), [coffee counter](downtown/n18_cafe/day/bar.jpg), [espresso controls](downtown/n18_cafe/day/espresso.jpg) and [worktop](downtown/n18_cafe/day/bar_top.jpg). Three menu layouts, occasion-specific bills, paper sleeves and individual work orders distinguish the uses. No displayed goods add inventory.

A 2.018 m print extended into a kitchen doorway by about 203 mm. A ticket sat across a light and three towel dispensers intersected overhead cabinets. [Chart](downtown/before/galley.jpg) · [Window](downtown/before/window_ticket.jpg) · [Cabinet](downtown/before/cupboard.jpg) · [Revised kitchen](downtown/n18_cafe/day/kitchen.jpg). The [mount check](../../../tools/architecture/puas/city_wallfit.py) uses asset bounds, opening casings and the cupboard’s lower edge at 1.448 m. It checks the ends of partitions and overlap with other paper or equipment. The [regressions](../../../tools/architecture/puas/test_city_sample.py) deliberately put the chart, ticket and towel back in bad positions.

## Runtime and source

The [city compiler](../../../tools/architecture/puas/city_compile.py) builds each registered design with one Blender thread and stages GLB imports in a temporary project. The [runtime](../../../scripts/world/puas/city_runtime.gd) creates transformed lots, solid fittings, working search compartments and moving doors before play. Floor charts, route tiles, thermal room volumes and shell wear retain the same site transform. The street scene has 62 terrain tiles, nine elevated ways and 84 piers. [Survey receipt](../../../data/puas/richmond/streets.json) · [collision audit](../../../data/puas/richmond/streets_audit.json). Parking marks are inferred. Street width, safety of every ramp, vehicle clearance and longer AI routes still need review.

Existing Woodlands library assets and local license evidence are listed in [Sources](Sources.md). The floor also uses [Tiles107](../../../assets/materials/CREDITS.md) from ambientCG, CC0. The new geometry, cornices, joinery and signs are project source. No photographic textures from the pack were installed. Keep source exceptions in Sources open through the family review.

```sh
python -m tools.architecture.puas.city_compile --jobs 3 --replay
python -m tools.architecture.puas.city_sources --fonts
python -m tools.architecture.puas.city_barriers
python -m tools.architecture.puas.city_evidence
python -m tools.architecture.puas.city_sample
python -m tools.architecture.puas.check
python tools/architecture/verify.py
python tools/architecture/verify.py --phase2-from 0cb14b49
```

### Author, regenerate and inspect

Run from the root after importing the project. Use the [survey preparation](Streets.md) if the local GeoWorld package and verified street buffers are absent. Blender runs each property in its own single-threaded job. Set `GODOT` for a different Godot executable. The defaults here use the Linux Flatpak. The GIS commands below run in the pinned project environment.

For one isolated example use the first command. It copies the plan compiler and runtime into a private project under `.godot`, builds both levels at Fennel, verifies the footprint on the actual road and terrain data, bakes routes, walks the rooms and saves photographs under the printed project’s `temp/review`. The second command runs a separate two-model experiment. Harlan’s [author edit](../../../data/puas/richmond/overrides/n18_arcade.json) increased the protected waiting strip from 1.44 to 1.58 m in the trial. Only Harlan rebuilt. Poe’s three files were unchanged. The next unchanged pass rebuilt nothing, a replay matched all six files and restoring the original edit recovered the installed bytes. [Retention report](downtown/retention.json).

```sh
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m tools.architecture.puas.city_study --key main_1791 --light day night fog
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m tools.architecture.puas.city_study --retention --write
```

For a new design, retain the immutable survey ID and use the [site frame](../../../tools/architecture/puas/site_frame.py) to check its real edge, seams, grade, blind walls and landing. Start in the study register. Derive both sides of each opening from the same [storey and cut](../../../tools/architecture/puas/city_plan.py). Give each room, portal, fixture and search a stable local ID. Add the assembly in the matching Blender module, identify its sources and author eye-level poses. A conditional entry also needs a real powered portal and a reachable issuer in the [access table](../../../scripts/world/puas/city_access.gd). Recheck its locked state before collecting the pass and returning on foot. A sealed study includes a second, usable site for insertion. Reject a design if the lot, construction, interaction, source or route checks fail. The [sample register](downtown/sample.json) reports candidate structures separately from city credit.

For an existing address, change only an allowed parameter in its site-edit file. Give each edit a value and a reason. The compiler rejects identity, family and type changes. Re-run the following sequence after an intended revision. The first command checks all registered neighbors and regenerates missing or stale outputs. Pass a property ID after the flags for a single-address edit. A changed common source requires checking the full register. The last complete replay matched all 60 installed plans, assemblies and GLBs.

```sh
python -m tools.architecture.puas.city_compile --jobs 3 --changed
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m tools.architecture.puas.lots --write
flatpak run org.godotengine.Godot --path . --headless res://scenes/puas/downtown.tscn -- city-bake city-cache
python -m tools.architecture.puas.city_check --coverage
python -m tools.architecture.puas.city_barriers --write
python -m tools.architecture.puas.route_suite --jobs 2 --traverse --mission
python -m tools.architecture.puas.route_suite --cycle
python -m tools.architecture.puas.route_suite --reentry
python -m tools.architecture.puas.city_gallery --write
```

Keep the last verified inputs, imports, navigation, wear resources, support scenes and evidence together. Restore the source and its original author edits and rerun the sequence to roll back a rejected trial. Inspect `compile.log`, `placement.log`, `bake.log` and `walk.log` in a private study for the failing lot or portal. A changed saved ID needs an explicit migration and a restored-profile test before integration. The [aperture proof](downtown/barriers.json) covers 421 closed exterior openings. Nine points per opening were tested in both directions against the installed Godot bodies. This samples glass, leaves and panel seams. The movement suite separately tests released doors.

The first navigation bake exposed overlapping edges and an insertion race. The revised baker checks each tile, resamples ambiguous edges and waits for the actual insertion region. The two-storey run traversed 95 m and both levels. The first market route traversed 92 m, exercised both doors and transferred goods from three compartments. See the [runtime tests](Runtime.md) for the connected pilot, repeated admissions and settlement. The ordinary architecture command encounters an absent legacy Phase 2 capture set. The documented archive run supplies 3,351 missing files from 0cb14b49 with live files taking precedence. The Linux checkout also reports missing native scav and latency upscaling builds.


## Twenty-building timing and floor checks

The [matched runs and walking results](downtown/performance/20/README.md) compare day, night, fog, streamed fittings, reduced shadow distances, the extraction assignment and a multi-floor walk. The [floor study](studies/README.md#floor-contact) tests a separate change after that timing sample. The [repeat timings](downtown/performance/20/contact/) include the new contacts.

## Twelve-building performance sample

These fixed-camera runs preceded the paving seam repairs and the latest changes at Riverbend, Harlan and Poe. The [High](downtown/performance/high/frames.json) and [Low](downtown/performance/low/frames.json) logs retain the terrain, registry, geometry and navigation hashes. Godot 4.7.2 debug, Forward+, Linux, i7-14700K, RTX 4090, 1920 × 1080, clear afternoon, no actors, VSync disabled. High ran at native scale with a 9.54 s launch. Low used 67% scale and took 8.65 s. Each pose discards 190 frames and records 600. Times are milliseconds. CPU is rendering only. Heap and video values are engine estimates. The shots do not benchmark sustained traversal, combat, the complete map or lower-spec hardware. Draw submission at the intersection and inside the shop warrants attention before wider rollout.

| Setting and view | Mean | P95 | P99 | Max | Render CPU | GPU | Draws | Heap MiB | Video MiB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| high · main | 7.13 | 16.23 | 18.77 | 21.91 | 3.93 | 2.70 | 6985 | 745 | 1367 |
| high · corner | 6.29 | 10.14 | 15.60 | 21.47 | 3.54 | 3.37 | 10054 | 747 | 1384 |
| high · threshold | 6.89 | 16.16 | 20.34 | 21.91 | 3.89 | 3.61 | 9105 | 748 | 1384 |
| high · floor | 6.06 | 11.16 | 18.10 | 23.52 | 3.48 | 3.55 | 10023 | 749 | 1384 |
| high · receiving | 3.04 | 4.00 | 4.39 | 7.05 | 1.73 | 2.73 | 5189 | 749 | 1384 |
| high · roof | 4.95 | 6.75 | 8.76 | 11.81 | 2.81 | 2.95 | 8740 | 749 | 1384 |
| high · survey | 2.24 | 2.79 | 3.61 | 4.47 | 1.14 | 2.01 | 2029 | 749 | 1384 |
| low · main | 4.93 | 12.17 | 13.78 | 16.25 | 2.75 | 1.73 | 4486 | 739 | 1132 |
| low · corner | 4.73 | 8.89 | 14.90 | 17.46 | 2.66 | 1.96 | 6510 | 742 | 1134 |
| low · threshold | 7.44 | 16.10 | 18.27 | 21.52 | 4.17 | 2.38 | 6940 | 743 | 1134 |
| low · floor | 6.89 | 16.17 | 18.56 | 20.84 | 3.93 | 2.31 | 7153 | 743 | 1135 |
| low · receiving | 4.59 | 11.04 | 13.46 | 14.53 | 2.59 | 1.80 | 3686 | 743 | 1135 |
| low · roof | 3.34 | 4.53 | 5.32 | 7.62 | 1.89 | 1.55 | 4469 | 743 | 1135 |
| low · survey | 3.42 | 8.27 | 10.76 | 12.50 | 1.77 | 1.13 | 1457 | 744 | 1135 |

## Infill checkpoint

[Foundation correction and local batch checks](studies/meridian-repair/README.md) cover the private Aldermen Hall retest and the remaining 149 designs. The district register remains unchanged.

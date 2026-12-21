# Architecture and environmental loot review

The [Phase 2 review](phase2/README.md) tracks later work against the baseline below. The original gallery, measurements and results on this page describe the first pass.

[Open the local comparison gallery](index.html) · [Mandatory standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) · [Coverage](coverage.csv) · [Run excerpts](checks.txt) · [Frame measurements](performance.csv)

The gallery works from disk. Open `index.html` in a browser, choose a map and use the slider on paired views. Select either side to inspect its original capture. The 339 Godot images include 31 pairs. Original views are in [before](before), the corresponding cameras and regional inspections in [after](after). River Bend has a [daylight camera list](day/cameras.json) and smaller [sunset](evening/cameras.json) and [night](night/cameras.json) sets. The [bunker](bunker) has a fixed lighting scheme.

## What changed

The original [towns archive](../Badlands/redrock/towns.zip) contained 22 numbered inspection sets plus wider views and diagnostics. It helped isolate repeated porch, back wall, furniture and hall compositions. The live River Bend path starts at [Badlands](../../scenes/maps/badlands/badlands.tscn). An earlier Owens deployment also exists. Its source and legacy fixtures are recorded separately.

The former street drawing placed a single `stores` holder at a property point. A second system created district cargo. At the 102 residential addresses the first holder was a duffel at 72 and a suitcase at 30. A generic placement substitute in the Whiteout fitout and a luggage rule in the retired district path needed separate fixes. Several hand-built maps already used room schedules and had no comparable building-wide roll.

### Map register

| World | Records | Refitted | Retained or protected | Search locations before → after | Loose stacks before → after | Item units in either run |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Badlands | 268 | 245 | 23 | 286 → 1,078 | 0 → 45 | 1,230 |
| Everglades | 15 | 10 | 5 | 194 → 194 | 0 → 4 | 1,222 |
| Outbreak Perimeter | 43 | 34 | 9 | 728 → 728 | 72 → 74 | 3,167 |
| Shipping Terminal | 5 | 5 | 0 | 102 → 102 | 95 → 97 | 1,668 |
| Eidolon | 60 | 7 | 53 | 157 → 157 | 8 → 14 | 1,206 |
| Whiteout | 60 | 60 | 0 | 332 → 332 | 0 → 0 | 1,031 |
| Woodlands | 50 | 36 | 13 plus one chart alias | 0 → 0 | 0 → 0 | 0 |
| Bunker hub | 27 | 0 | 27 | Persistent inventory | — | — |

[Summary](summary.csv) records the expanded seed, insertions, exits and new aim checks. The [instance ledger](coverage.csv) lists programs, authority, location, prior holders, installed furniture, access, locks and disposition. Its 528 records include building groups, component sectors, yards, porches, service markers and one alias. A refit can change structure, a door or window treatment, fittings or placement. The 397 refit records cover these different levels of work. Protected services and an enclosing building's dependent sectors are counted separately. No row is left unclassified. Unit totals include stack quantities across each whole map. World items outside registered buildings are listed in each JSON survey's `exterior` array.

- [Archetype register](archetypes.csv) groups by regional use or authored identity. The categories include purpose-built POIs. They are not a count of independent geometry templates. The suggested library quotas were not used as acceptance counts.
- [Scene register](scenes.csv) lists the 172 map scenes and six tool previews, with direct authored node counts. Runtime and instanced children are in the live surveys. `scenes/main.tscn` hosts the application. Frozen maps retained their Operations state and ran through the same scene factory in review.
- [Structure register](structures.csv) adds docks, boats, yard groups, survey posts and roadside stops. These can occur within the parent records. [Owens](retired_owens.csv) covers 124 retired drawings including 21 households. A primary carrier remains independent of household fittings. The old path is not a playable eighth expedition.
- The [source register](../../tools/architecture/catalog.json) tracks generators and overrides by map. The [instruction register](../../tools/architecture/instructions.txt) lists repository policies checked by the gate. No external skill changes were needed.

### River Bend benchmark

[Street plans](../../tools/maps/badlands/towns.py), [furniture](../../tools/maps/badlands/fitout.py) and [occupied extensions](../../tools/maps/badlands/properties.py) produce the wall segments, openings, navigation footprints, mounting positions, circulation and searches together. [Deployment](../../tools/maps/badlands/deployment.py) combines these with the existing surveyed network, fixed POIs and frontages. [River Raid](../../scripts/world/badlands/river_raid.gd) consumes [the plan](../../data/terrain/river_bend.json) and [navigation](../../data/terrain/river_bend_nav.gz). The [shell](../../scripts/world/badlands/street_block.gd) and [interior](../../scripts/world/badlands/street_interiors.gd) share the same dimensions.

The 235 street properties cover 49 uses in seven families. There are 102 houses, 34 storefronts, 34 suite buildings, seven assembly buildings, 40 workshops, 14 depots and four large hangars. The plan includes 126 straight fronts, 77 single returns and 32 double returns. Each extension gets a room, independent enclosure, glazing, floor and roof connection. Together with the 12 bespoke sites the bake contains 835 room volumes. The 21 service yards and 20 roadside stops keep their field functions. The retained parcels include 78 driveway connections. The original street, pad, footpath, vehicle, radio, helipad and extraction data were compared against the earlier build. Two Mercy patrol samples, district 1 keys `65,0` and `67,0`, moved 0.53 m and 1.06 m respectively to remain on the navigable apron.

| Inspection | Reference and saved-image assessment |
| --- | --- |
| [162 ranch](day/162_street.jpg) · [163 adobe](day/163_oblique.jpg) · [164 bungalow](day/164_front.jpg) | Compare the [Phoenix residential survey](https://www.phoenix.gov/content/dam/phoenix/pddsite/documents/hp/pre-1950%20historic%20residential%20resources%20reconnaissance%20survey%20including%20inventory%20forms%20%281990%29.pdf#page=71). A low parallel ridge, a stepped parapet around the sheltered entry and a timber gable distinguish the adjacent addresses. Roofs cast real shadows on the porch posts. The side and rear views show raised glazing, drainage and service boxes. |
| [150 café](day/150_oblique.jpg) · [seat bay](day/150_return1.jpg) | The [NPS storefront study](https://www.nps.gov/orgs/1739/upload/its-13-missing-altered-storefronts.pdf#page=1) informed the recessed approach between display bays. Glass lines up with window seating. The back service door and stock space face away from the public frontage. A road sign crosses part of the direct front photo. The angled view shows the entrance clear of it. |
| [161 chapel before](before/approach_161.jpg) · [after](after/approach_161.jpg) · [nave](day/161_nave.jpg) | The [Ranchos de Taos mission record](https://npgallery.nps.gov/NRHP/GetAsset/19725c86-61c6-4419-b711-97ae2eda3c86/#page=17) informed the depth of the masonry return and tower. The projecting arched entrance, round light and bell frame break the former hall profile. Repeated tall side lights follow the pews. |
| [103 aircraft bay](day/103_front.jpg) · [roof](day/103_roof.jpg) · [trusses](day/103_truss.jpg) | Compare the [Williams Air Force Base documentation](https://npgallery.nps.gov/NRHP/GetAsset/NRHP/64500053_text#page=12). The bow roof spans a large clear door. The slider hardware, high side lights, apron and unobstructed handling lane explain the shed proportions. |
| [108 records](day/108_aisle.jpg) · [counter](day/108_suite2.jpg) · [reading room](day/108_suite4.jpg) | The straight through route serves the four suites. Public counter, records shelves and work surfaces follow the role of the suite. The institutional block remains a low, economical commercial building with a controlled entrance. |

The gallery also covers 177, 293, 301, 305, 318 and 335. Initial comparisons still showed the same noticeboard, kitchen side and bed orientation. The revised layouts vary the service partition, reverse public furniture independently of the private side, move the bedside lamp with the bed, and fit a study or breakfast space to the matching window bay. The review caught blocked approaches, low glass behind turned beds and study chairs near the jamb. The final drawings passed the clearance audit. Housing stock still shares local construction details and repeated plumbing runs.

### Other regions

- [Perimeter](after/perimeter_approach.jpg), [Everglades](after/everglades_approach.jpg), [Terminal](after/terminal_rear.jpg) and [Eidolon](after/eidolon_front.jpg) enter through [Zone](../../scripts/world/zone.gd). [Property fitting](../../scripts/world/map/property_fit.gd) reads the actual door transforms and opening geometry. It batches trim, seals, brackets, kick guards, head flashing, regional hoods and applicable light housings. Birch Court retains its timber porch and residential fittings. Wetland buildings keep raised porches and weathered roofs. The freight barracks keep the service alley, metal fittings and clear working apron. The research campus retains its deep floor plates, sealed doors, existing windows and operational sectors. Five campus parents own the door works and two sectors received tabletop stock. Other sectors, parking and skybridge retain their authored programs. The survey now assigns nested rooms to the nearest building, correcting earlier duplicate campus counts.
- [Everglades exceptions](../../tools/maps/everglades/fixtures.gd) are applied by the shell builder and carried into five scenes. Eight obstructing objects were moved. Repairs include lodge bathrooms, bed service, privacy screening and cooking equipment. The room check fell from 23 findings to zero. Authored grass projection runs on the main thread in this zone to avoid a demonstrated worker shutdown stall on raid unload.
- [Whiteout](after/whiteout_front.jpg) uses its own snow roofs, campus connectors, service bays, credentials and below-grade structures. [Programs](../../scripts/world/whiteout/program.gd) and [fitout](../../scripts/world/whiteout/fitout.gd) select a department fixture with a viable working side. The current revision keeps the room allocation and fixed credentials. The fit report covers 857 rooms, 7,759 articles and 321 ordinary searches. Clothing and personal luggage can still occur in staff accommodation. [Laundry](after/whiteout_laundry.jpg) shows the operating room behind the matched doorway view.
- [Woodlands](after/woodlands_front.jpg) keeps the approved [local reference set](../Woodlands/README.md). The [valley building kit](../../scripts/world/terrain/cove_building.gd) has continuous gables, framed weather hoods, roof drainage and supported porch rafters. Ten enterable settlement buildings, 24 closed shells and two ruins share the kit. The school, Station 07, market, mill, motor service, quarantine, intake, relay, bunker and crossings keep their own site logic. Covered Market duplicates the Small Town chart location. The 25 reserved furniture supports are dormant. Exploration has no raid rolls or extractions.
- [Bunker](bunker/HallEntrance.jpg) keeps 11 open and 16 reserved service or expansion markers. Its physical shops and quarters use the player's persistent services. [Runtime batching](../../scripts/world/bunker_finishes.gd) groups 5,115 anonymous static parts into 320 sections by parent, material, floor, shadow mode and eight-metre cell before tree entry. Detaching retired meshes before freeing them avoids exhausting the instance shader buffer. The editable scene and project-wide shader limits stay intact. The [floor views](bunker/captures.json) and [shop checks](bunker/fronts.json) use the first-person controller in the unstaffed inspection scene. The production hub tests separately exercise the traders.

All new geometry uses project meshes, materials and procedural primitives. Weathered finishes follow existing material and PEDS rules. No reference photos, third-party models or new texture licenses were introduced.

## Search, economy and persistence

[Environmental loot](../../scripts/world/environmental_loot.gd) packs the original supply table into its original grid once. The new [empty-grid preparation](../../scripts/world/loot_container.gd) keeps search time, locks and inventory interaction. A newly created empty drawer consumes no randomness. Sites retain their contextual table and rarity multiplier. `quick_bag` can therefore still be a table ID. It does not require a visible bag. The fixture name, room and former physical holder are separate fields in [coverage](coverage.csv).

The allocation scores eligible storage by purpose and existing occupation. It moves the original stack through the grid, respecting fitting capacity. Small loose items must fit a designated clear top at their measured visual bounds. A rejected loose placement can use a legitimate compartment. An unplaceable ordinary stack reports the failure without a replacement roll. Mandatory credentials and evidence stay on explicit paths. Existing openable props use their searched mesh. Other fixed fittings expose a grouped compartment with existing timing and FIELD OS feedback. Decorative cabinet fronts do not each open independently.

| Address, seed 1 | Before | After |
| --- | --- | --- |
| [164 bungalow](day/164_lounge.jpg) | One duffel containing all three stacks | [Bookshelf](day/164_handle_personal.jpg) holds a fieldcraft book, [dresser](day/164_handle_linen.jpg) holds seven rounds of 9 mm and [vanity](day/164_handle_health.jpg) holds two bandages. Fridge and laundry are empty. |
| [163 adobe](day/163_kitchen.jpg) | One suitcase holding the household roll | [Fridge](day/163_handle_provisions.jpg) holds one can, the shelf a flashlight and the vanity one bandage. Dresser and laundry are empty. |
| [293 bungalow](day/293_street.jpg) | One ordinary household source | One radio in the nightstand and a flashlight on the dining table. |

Each household has five individual searches and a reserved surface. The seed placed loose items in 33 of the 102 homes. The two others in the example demonstrate that an eligible surface need not be filled. Independent couriers, eight field desks, a locked isolation case, outside caches and the stripped dispatch shade keep their existing rules. The one travel bag in Eidolon substructure sector `S0_4_4` is one local source in a larger facility. The [before](before/badlands.json) and [after](after/badlands.json) inventories include the exact quantities for each property. All seven surveys used `Raid.roll_conditions` for raid 1. The verifier compares whole-map and per-property counts by item, protected sources, insertions, exits and identities.

## Validation and cost

See [engine output](checks.txt) for individual runs. The test suite selections overlap. Counts below refer to their own runs.

- [Drawing audit](../../tools/maps/badlands/audit_interiors.py) found zero issues in source and deployment. It evaluated 6,088 furniture placements, 586 mounts, 355 surface details, 1,001 openings and 2,029 windows. It generated eye positions for all 835 room volumes. The gallery samples representative buildings and their rooms. It does not contain 835 room photographs.
- [Map survey](../../tools/architecture/survey.gd) checked 1,082 new Badlands aims, 321 Whiteout approaches and 14 added regional pickups using sight, trigger and distance queries. [Room inspection](../../tools/architecture/placements.gd) passed 883 Perimeter, 18 Terminal, 128 Eidolon and 126 Everglades room checks. Existing navigation tests check the rest of the authored containers against walkable floor. The scene regression now identifies Perimeter by class, tests Blackwater sand for position writes and recognizes terrain-following natural vegetation under Wilds. No sand shader, spawn count or wetland relief was changed.
- [Budget replay](../../tools/architecture/allocations.gd) ran 32 seeds per property across four rarity multipliers. All 7,840 comparisons passed. There were 14,379 top-level stacks, 1,460 loose placements, no duplicate IDs, no lost or extra contents and no changed next random draw. Each replay called installation twice.
- [Deployment proof](../../tools/maps/badlands/prove.gd) passed 1,718 checks with 60,639 navigation polygons, 1,078 trigger locations, 204 configured patrol regions, 42 patrol legs and 478 scavenger regions. [Expeditions](../../tools/maps/badlands/expeditions.gd) passed 453 checks across four routes including dusk and fog. The harness uses sampled routes and scripted repositioning as well as actual player input, floor contact, inventory, evidence, radios, extraction and profile reloading. The reported walking times are route estimates. At 163 it held interact until the fridge opened, transferred the can and checked the empty fridge on return. It also attempted a tabletop pickup twice, verified the saved wire and food once each, and searched a distinct courier suitcase in third person.
- The two-process Everglades run verified a contested drop, trade, extraction and saved quantities on both peers. Tests use isolated profiles. Bunker review captures are stationary. Hub tests cover service reach and persistence.
- Compiler and catalog runs reported 657 scripts with zero compile failures and zero catalog errors with 16 warnings. Python mutation tests cover missing metadata, an unsupported table, invalid approaches, a one-holder plan, a duplicate fixture, a cloned layout and cargo preservation. The Godot runner includes [runtime storage checks](../../tests/test_architecture.gd).

### Performance

[Performance CSV](performance.csv) contains nine matched camera pairs on an RTX 4090, Godot 4.7.2 Forward+, High at 1280 × 720, VSync off and 120 frames per view after settling. Each column below is the median across views, except load time and the slowest frame. Draw calls and primitives are the final frame counters from each view.

| Measurement | Before | After |
| --- | ---: | ---: |
| Mean frame time | 7.18 ms | 5.59 ms |
| 95th percentile | 7.98 ms | 6.41 ms |
| 99th percentile | 8.67 ms | 6.79 ms |
| Slowest observed frame | 15.03 ms | 16.09 ms |
| Draw calls | 7,700 | 7,986 |
| Rendered primitives | 25,330,453 | 26,482,561 |
| Engine static memory | 2.35 GB | 2.15 GB |
| Reported video memory | 2.50 GB | 2.45 GB |
| Load | 35.83 s | 28.34 s |

The added detail increased draw calls by 3.7% and primitives by 4.5% at the median. Loads, memory and timing vary with cache warmth, other work and streaming. This single comparison does not establish a speedup. Bunker capture reports use a separate 3840 × 2160 viewport. The earlier unbatched run exhausted the shader buffer. Final renders on both floors had no allocation errors.

## Reproduce and extend

Use the repository root, Godot 4.7.2 and the existing GeoWorld environment. Set `$gd` to the installed console executable. The verifier and its unit tests also run on standard Python 3.10 or later. The drawing audit and terrain bake use the project GIS dependencies.

```powershell
$py = ".\tools\geo\.venv\Scripts\python.exe"
$gd = (Get-Command godot).Source
& $py tools/architecture/verify.py
& $py -m unittest discover -s tools/architecture
& $py tools/maps/badlands/test_interiors.py
& $py tools/maps/badlands/audit_interiors.py --source
& $py tools/maps/badlands/audit_interiors.py --cameras .tmp/architecture-views
& $gd --headless --path . --script res://tests/check_compile.gd
& $gd --headless --path . res://tools/architecture/placements.tscn -- perimeter terminal eidolon everglades
& $gd --headless --path . res://tools/architecture/allocations.tscn
& $gd --headless --path . res://tools/maps/badlands/prove.tscn
& $gd --headless --path . res://tools/maps/badlands/expeditions.tscn
& $py tests/coop/run.py --godot $gd 2 --raid --trade
& $py tests/coop/run.py --godot $gd 2 --raid --trade --badlands
& $gd --headless --path . res://tests/coop/checks.tscn
& $gd --headless --path . res://tests/check_finishes.tscn
& $py tools/assets/check_catalog.py
$env:LH_SUITES = "architecture,badlands_encounters,bunker_hub,map_scene,everglades,eden,layouts"
& $gd --headless --path . --max-fps 90 res://tests/test_runner.tscn
```

[Engine output](checks.txt) lists further suite groups. Use the [terrain workflow](../Badlands/redrock/deployment.md) for district network changes. With survey inputs and terrain chunks present, `& $py tools/maps/badlands/deployment.py --reuse` rebuilds the drawings and navigation against the approved ground. Review the source audit before baking and repeat the deployed audit after. The historical baseline should stay fixed.

```powershell
& $gd --headless --path . res://tools/architecture/survey.tscn -- after
& $py tools/architecture/cameras.py
$areas = "perimeter","terminal","eidolon","woodlands","whiteout","everglades"
$review = "res://tools/maps/badlands/review.tscn"
$report = "res://Documentation/Architecture"
& $gd --path . --disable-vsync $review -- "$report/day" rooms
& $gd --path . --disable-vsync $review -- "$report/evening" rooms evening
& $gd --path . --disable-vsync $review -- "$report/night" rooms night
& $gd --path . --disable-vsync $review -- "$report/after" profile approach_103 approach_150 approach_161 approach_162 approach_163 approach_164 door_163 inside_108 inside_162 sleep_162 bath_163 galley_163 inside_161 inside_150 corner_103 corner_150 corner_161 corner_162
& $gd --path . --disable-vsync res://tools/architecture/survey.tscn -- after photos extended @areas
& $gd --path . --disable-vsync res://tools/architecture/survey.tscn -- evening photos evening @areas
& $gd --path . --disable-vsync res://tools/architecture/survey.tscn -- night photos night @areas
& $gd --path . --disable-vsync res://tools/bunker/review.tscn -- "$report/bunker" capture_only --aisle --jpg --views
& $gd --path . --disable-vsync res://tools/bunker/review.tscn -- "$report/bunker" capture_only --aisle --jpg --fronts
& $py tools/architecture/verify.py --write
& $py tools/architecture/verify.py
```

Use the write option after inspecting the changed captures and comparing the surveys. It updates the ledgers and gallery manifest. Timing data and selected test excerpts come from the run logs. Record a migration and update the source register for legitimate changes to the reference set. Fresh camera images and in-game checks remain necessary after changing a generator.

## Network evidence, exceptions and limits

The [two-process harness](../../tests/coop/run.py) now has an opt-in Badlands path. The first run found a host indexing the water at 211 while the guest chose 310. The JSON transport decoded integer seeds as floats. Placement now normalizes the seed exactly as the raid does. The [session](../../scripts/coop/session.gd) also includes the host's world rarity multiplier in deployment and resume conditions. [Raid setup](../../scripts/raid/raid.gd) uses that value for the shared world, with the usual character setting for solo play. No tables, trait values, quest grants or enemy multipliers changed.

In the final run the host had personal rarity 1 and the guest had one-third. Both peers reported the same 45 world keys and the same inventory fingerprint. Competing claims at 211 gave the host one water. Both peers observed removal, extracted, completed the separate trade and checked their on-disk inventories. The main network regression also passed again on Everglades. The new case exercises two local processes. Larger squads, impaired links, disconnect or cold restart during the household search, and a networked guest operating every drawer were not exercised. There is no new mid-raid save format or container destruction feature.

### Open findings

- The general co-op checks report one failure in 111. [Population scaling](../../scripts/coop/balance.gd) does not define a Badlands squad increase. Its existing test requires a positive increase on every map. The architecture pass preserved enemy tuning. Both live trade tests passed independently.
- The separate item finish audit reports missing sewing or wear data for `cloth_redline_cap`, `cloth_redline_wrap`, `cloth_redline_gloves` and `ammo_rook`. The audit also emitted weapon attachment texture UID warnings. These assets are outside the property changes.
- The combined coastal run emitted navigation voxel-rounding warnings and 21 two-edge synchronization warnings. Tested layout reachability, EDEN traversal, swimming, scoped collisions and extractions passed. Region seams outside those probes remain unverified. The architectural catalog's deliberate unknown-component rejection appears in the negative test log.
- Dark unpowered rooms remain dark at night. In the matched Whiteout room photo the doorway dominates the view. Use the four operating-room views of F06 to inspect the layout. Fog reduces contrast on the research campus roof. The gallery uses the authored weather and light. No exposure boost was applied.
- The review covers representative approaches and rooms under the indicated conditions. Automated sweeps do not amount to hand inspection of every angle, item roll or navigation cell. The full test repository, all weather combinations, exports, minimum-spec hardware and long-duration memory behavior were not verified.

# Richmond review decisions

[Play the current build](Downtown.md) · [Inspect the Godot views](downtown/index.html) · [Follow the walk](Runtime.md) · [Review the survey](Survey.md)

The decision here covers the named review installations at this scale. Production admission and the final census are separate. The owner’s regional approval applies to Woodlands Checkpoint B at `44f92dde`. This Richmond review is a development self-assessment. No approval for other maps changes.

## Site, tools and sources

The starting project is `c6b74936` with local Richmond additions. Use the [survey and attribution](Survey.md), [boundary drawing](boundary.svg) and [street evidence](Streets.md) together. The supplied TIFF provides elevation. The import supplies roads and mapped outlines. The 662,268.72 m² review area uses estimated street edges. Beyond the east end of Canal the southern limit continues to Cary at 21st. This leaves a smaller area than extending Canal due east. The connector has no invented road surface. Mapped building outlines constrain replacement designs. They do not establish legal lot lines.

The [photo register](photos.csv) identifies 43 supplied images by credit, filename and digest. The [programs](Programs.md) relate the target streets to specific features and site constraints. The two preselected samples have different sites. The [Cary survey](cary_frames.json) predates the second design pass. The separate [pharmacy study](README.md#wick--vale--south-19th-street) and [family studies](studies/README.md) have no census credit.

The source check on the East Main installation resolved 2,120 placements from 201 asset IDs, 31 shell and 62 fitting materials and 103 texture files. The [source record](Sources.md) documents the commercial-use evidence, replacement transfer lettering, local security door assembly and Pine Bark comparison. Keep the USGS and OpenStreetMap credits with the deployment and the database terms with the source data. None of the 43 photographs is distributed as game art.

## First family review

Use the [construction ledger](Downtown.md#placement-and-comparison-ledger) with the four [General Store](../Benchmark/) views, [Checkpoint B](../../Environment/Photoreal/Woodlands/Pass/index.html) and [Station 07](../../Woodlands/station07/README.md). The General Store establishes the depth and visibility of the display and the working space behind the counter. Richmond's taller street walls, outward-facing upper windows, iron returns, stepped rear ranges and divided tenancies derive from the local evidence.

| Version | Anchor in the street | Test of the same design problem |
|---|---|---|
| corner_store/1 | [Deane](downtown/main_1801/day/corner.jpg) | [Packet](studies/main_packet/day/oriel.jpg) puts the entrance on a longer wall, moves meal service and uses an oriel. |
| counter_shop/1 | [Bell](downtown/main_1799/day/shopfront.jpg) | Harlan's inset arcade, Poe’s narrow portrait bay and the two-floor [boat rental and repair shop](downtown/main_1821/day/canoe.jpg). |
| lunch_room/1 | [Juniper](downtown/main_1785/day/dining.jpg) | Fennel's supper club and enclosed stair versus [Broadleaf’s shared table and service counter](downtown/n18_cafe/day/bar.jpg). |
| workshop/1 | [Franklin](downtown/main_1787/day/armature.jpg) | Two storeys with field access versus Hale’s watch bench and the lower truing and repair floor at [Canal](downtown/main_1809/day/truing.jpg). |
| boarding_house/1 | [The Linden](downtown/main_1789/day/call.jpg) | [Cypress](studies/rail_hotel/day/threshold.jpg) has one public entrance. [Lee Court](studies/n19_residence/day/threshold.jpg) has paired landings. |
| counting_house/1 | [Tidewater](downtown/main_1813/day/reader.jpg) | [Wage windows](studies/e20_trust/day/teller.jpg), [claims office](studies/slip_records/day/ledger.jpg) and [three registered studies](studies/Offices.md) with separate issuance and redemption. |
| neighborhood_hall/1 | [Ward Four](downtown/main_1783/day/assembly.jpg) | The smaller [Porters’ Exchange](downtown/n18_hall/day/shift.jpg) combines hiring and accounts under twin gables with a controlled stair. |
| shop_flat/1 | [Rowan](downtown/main_1793/day/dispense.jpg) | Separate laundry and apartment entrances at Laurel, the lower service shed at [Fenwick](downtown/main_1891/day/returns.jpg) and Rowan's working stair. |
| walkup/1 | [Orchard](downtown/n18_102/day/vestibule.jpg) | [East Veranda](studies/east_veranda/study.json) and [Grace Court](studies/grace_court/study.json) vary the upper leases and street section. |
| loft_conversion/1 | [Riverbend](downtown/n19_101/day/workroom.jpg) | [Cask](studies/franklin_cask/study.json) and [Colter](studies/cary_colter/study.json) vary span, services and industrial occupation. |

The individual trial versions establish construction and placement alternatives. They do not all use the same compiler entry point. Each new tenancy still requires a measured frame, tested plan, assembly, furnishing and camera set. No detached model, vacant window, unopened upper floor or closed property supplies a free loot roll.

### Construction and gameplay checks

* The [compiler](../../../tools/architecture/puas/city_compile.py) reads explicit registrations and applies a named edit before generating the openings, assembly and import. A full replay matched all 60 files for East Main. The [retention test](downtown/retention.json) changed the Harlan recess, left Poe alone, persisted the edit, rebuilt nothing on repeat and restored all six files byte for byte.
* [Negative cases](../../../tools/architecture/puas/test_city.py) change the site ring, bounds, cut axis, passage width, duplicate signature, sealed objective or search and bypass state. [Source tests](../../../tools/architecture/puas/test_furnish.py) change a licence and request an unknown model. The full survey-environment run at this revision passed 275 tests. The [batch tests](../../../tools/architecture/puas/test_city_batch.py) separately reject repeated IDs, parcels, seeds and names, absent credentials, unreviewed families, altered rosters and excess allocations.
* The final 20-building audit reported 3,896,237 exterior and fitted triangles. [Placements](../../../data/puas/richmond/lots.json) use lot-local transforms, surveyed grades and door rays. [Contact checks](studies/README.md#floor-contact) sampled 11,585 bearing points on 22 sections. [Barriers](downtown/barriers.json) received 7,578 physics rays through 421 closed exterior openings from both sides. These samples supplement movement and visual checks.
* The ordinary source verifier still encounters a missing historical Phase 2 perimeter file. The documented `python tools/architecture/verify.py --phase2-from 0cb14b49` run passed with live files taking priority. Linux native scav and latency extensions were absent at startup. Keep platform coverage and a release export open.

## Main at 18th

The [measured group](downtown/sample.json) has 20 real sites. The distribution is 3 full, 7 partial, 4 conditional and 6 inaccessible. Fourteen buildings have 88 reachable rooms with 39 registered searches. The published 1,098 images divide into 438 daylight and 220 each at dusk, night and in fog. The album includes approaches, close details, all intended rooms, elevations, roofs, locked thresholds, released rooms and the wider row. Side views against a neighbor often show the shared wall itself. Empty ground outside the first group remains visible from several windows.

The repeat reviews cover [seven shops and workshops](downtown/StreetChecks.md), [seven restaurants, shops and flats](downtown/InteriorChecks.md) and [six offices, halls, lodging and textile sites](downtown/CivicChecks.md). All views were inspected on sheets. Selected details received separate full-size comparisons. A second pass examined the central 640 × 456 pixels at native scale for the daylight room camera in every reachable room. Examples include the tabletop place settings, watch stand, roll supports, washroom locks, handrail returns and stock heights. This does not imply every corner of every photograph received a full-size check.

The old [projecting dial](downtown/before/workshops/main_1795/dial.jpg) printed the quarters twice. The revised [case](downtown/main_1795/day/casing.jpg) adds only the intermediate numbers. Repeated all 304 cameras across Hale and its four affected neighbors. On Main the street trees and van obscure parts of the shopfronts. The closer stationary views make the lettering and hardware readable. The stairs have related nosings and globe sconces but the directions, windows, stair heads and room connections vary. The stores use the same commercial desk, cartons and kitchen equipment. Rowan and Orchard share furniture including a patterned rug, sofa and table. Their plans, outlook, stair sequence, finish and occupation differ. Avoid carrying these same combinations into the next leases. Revisit the desks, both flats, the sparse Franklin accounts room and the exposed backs after adjacent infill.

The [route suite](Runtime.md#gameplay-run-on-20-properties) tested the 14 allowed starts, denied all six sealed starts, crossed both ends of Main and [completed the assignment](runtime/coil_mission.txt). The 17 successful walks total 5,018 checks and 3,717.88 m. The 14 individual walks include 48 door transitions and 78 storage views. The patrol reached 0.69 m during the fixed-step extraction. The [second admission](runtime/profiling/coil_reentry.txt) exercised ticket renewal, refusal of replay and restoration of the disposable profile. A prior shutdown intermittently left playback resources after extraction. Repeat the teardown explicitly after the longer route changes. The [weather tests](Runtime.md#cold-rain-at-deane-market) include the open, shut and reclosed hearing cases. None of this grants permanent campaign progress.


### Decision for the independent pilot

**Proceed to the independent 20-site review.** I accept the ten named East Main versions as local exemplars and the installed sample for this stage. The [review packet](downtown/reviews/20/README.md) and [evidence checks](downtown/pilot-20.json) cover this configuration. The varied entrances and service sections hold up at approach distance. All intended rooms have a use, interaction clearances and measured routes. Shared equipment is still conspicuous across the rooms mentioned above. Test new housing and office combinations separately and keep the already inspected rooms in the next comparison.

The [15 timing runs](downtown/performance/20/contact/README.md) confirm that these interactions and stream returns complete in real time with the same navigation. The small lamp shadow trial improved the ordinary street return from 102.76 to 119.83 FPS on the test machine, with 14 and 3 frames over 33.33 ms respectively. This remains an optional setting. The worst measured mission frame took 186.31 ms. Repeat under greater density and investigate extreme frames before accepting the district. No release performance or full-city AI claim follows from the pilot.

The decision permits the next isolated group and the consequent regression of Main at 18th. The census remains open. Every additional family requires its own exemplar evidence. The detached wharf, isolated leases and unbuilt briefs remain excluded.

### Market expansion before Cary

Admit the compact exchange of market_hall/1 to the next review. The [three structural studies](market/README.md) and [two further independent installations](studies/Trades.md) show the trading and service routes, a revised dispatch arrangement and the separate closed office wing. The detached wide hall remains outside this decision. Require an actual built and walked test of any new arrival or party-wall solution at the independent pilot.

## Decision for the Franklin district test

**Proceed to the 51-site district test.** This decision admits the second independent sample and the common regression to a larger isolated review. The two groups share 11 families. The new covered exchange has a scale house, receiving aisle, truss roof and individual stalls. See the [trade studies](studies/Trades.md), the [operating boarding houses](studies/Lodgings.md), the [placement and image review](downtown/reviews/40/README.md) and [verified evidence register](downtown/pilot-40.json). Keep the already reviewed fronts and room sets in each district comparison.

Both real samples meet the 3 full, 7 partial, 4 conditional and 6 inaccessible requirement. The second adds 75 reachable rooms and 37 searchable locations. The joint tests cover entry, the service pass, two plan transfers, FIELD OS, room transitions, collision, adversarial openings, street patrol, extraction and renewed admission. The 40 installed properties and 160 outstanding proposals leave 24 full, 56 partial, 32 conditional and 48 inaccessible to fit. Isolated leases count zero. No production promotion follows from this check.

### Limits and next tests

The [timing runs](downtown/performance/40/contact/README.md) expose a regression that a stationary benchmark misses. The 261.27 m mission succeeded with 554 pursuit ticks and a nearest approach of 5.52 m. It averaged 48.67 FPS, with the time in Franklin down to 26.54 FPS from 97.19 in the first pilot. The street walk without query probes averaged 107.81 FPS. Proximity shadows raised that to 115.36 FPS, with a 281 ms extreme on the pavement. These observations do not identify the cause of the mission slowdown. Log the timing of individual slow presents, physics ticks, route requests and cell work in the larger installation. Hold the citywide rollout until the district can sustain the mission.

The comparison found repeat office equipment, common stock and some thin rails at distance. The four neighboring stairs, the clerks' work and the dining groups now differ by construction and use. Leave surrounding blocks, canopy continuity, distant street walls and density under review as Franklin arrives. The coverage ledger retains the individual sites and their review status. A source check using the archived perimeter passed. The missing checkout baseline remains a separate open issue.

### Row houses on Franklin

The two [row house studies](studies/Houses.md) qualify the house family for the district review alongside the eleven families in the pilots. The side and middle stair, deep and shallow kitchens, opening patterns and the corrected bathroom fittings survived the independent build, walks and barrier probes. Their plaster walls and repeated hall lamps need another comparison in context. Reid is a closed installation. Check its stoop, approach, weathered exterior, shutters, visible depth and secured openings before retaining it. The two isolated studies contribute no buildings to the district.

## East Franklin district and remaining families

The [fourth district build](downtown/reviews/51/README.md) combines the two independently selected pilots with eleven surveyed East Franklin sites. The work included correcting an unreachable bedchamber, an exhausted route query, an empty dining loft, stock crossing two pantry openings and visible wall tops on fourteen upper floors. See the [checked register](downtown/pilot-51.json), [placements](downtown/reviews/51/lots.json), [barriers](downtown/reviews/51/downtown/barriers.json), [walking results](downtown/reviews/51/runtime/deployment.json) and [fifteen timings](downtown/performance/51/contact/README.md). The current review mix leaves 21 full, 51 partial, 31 conditional and 46 closed designs to integrate.

The 261.27 m rendered mission completed at 85.40 FPS, averaging 90.96 FPS inside Franklin Coil. The outer street still had an interval of 119.79 ms. A startup diagnostic previously sampled the full navigation graph hundreds of times in one tick. Reducing that to the candidate tiles and distributing the work did not change the 360 probe results. The separate population test exposes expensive director ticks even with the 51-site installation. Keep the ordinary street walk and the scripted pursuit in the full-map comparison. Review the roaming population separately from the exercise.

### Additional family evidence

| Family | Evidence for a combined installation | Preserve in the next inspection |
|---|---|---|
| market_hall | [Scale house and loading floor](studies/Trades.md) and [Canal interior](downtown/s13_pantry/day/) | Separate incoming consignments and register slips for every business |
| row_house | [Keene and Wells](studies/Houses.md) and [Franklin Reid](downtown/franklin_reid/day/) | Narrow side returns, bath rails, walk behind the rear kitchen |
| court_flats | [Six court trials](Court.md) | All six plates around Roan, gallery height, laundry occupation and retaining walls |
| iron_druggist/1 | [Valence Drugs on the working survey](studies/Practitioners.md) | Glazed display depth, cold storage, printing entrance, adjacent grades |
| civic_chambers | [Six civic interiors and service fronts](studies/service_and_civic/README.md) | Docket foundation, hearing desk, sealed elevators and records |
| office_slab | [Byrd and the business towers](studies/Financial.md) | Public core under upper offices, top terminations, screen wall |
| parking_deck | [South Tenth garage](studies/Service.md) | Exposed levels, supports and perimeter security |
| fire_house | [Grace Engine](studies/Service.md) and [revised access](studies/hill/README.md) | Resolve pass at Marigold and exercise the return from the engine floor |
| freight_depot | [Quay Transfer](studies/Service.md) and [revised access](studies/hill/README.md) | Verify loading doors, carts and the new dispatcher |
| hospital_annex | [Two clinic trials](studies/Service.md) | Examine glazing, equipment, the approach gradient and closed service wings |

These studies join the ten original families above. Earlier receipts apply to their own versions. The [later trial logs](studies/hill/README.md) include pass changes at two properties. All sites need review in their connected setting. The wharf, one-off alternatives and reserved footprints have no independent credit.

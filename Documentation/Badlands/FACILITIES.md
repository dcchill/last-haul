# Badlands care, research, shelter and commerce

## Photographic references

The photographs inform materials, scale and work habits. These are links to the creators and publishers. The Ellis plans, wayfinding, fittings and room assignments are fictional. No outside photographic material, logos or real facility plans are embedded in the game. No reuse permission is assumed from public access.

| Category and source | What the photographs show | Application at Ellis and in the Badlands |
|---|---|---|
| Research entrance · [ASU Biodesign C in Tempe](https://www.mccarthy.com/projects/asu-biodesign-institute-c-research-building) · McCarthy portfolio, no redistribution licence identified | Deep shade below a warm metal second skin. Canted supports frame the path to recessed glazing. A change in paving and sunlight marks the threshold. | B097 carries its canopy from the existing portal piers. Dark soffit ribs, angled metal fins, two strip lenses and bracing shelter the transfer entrance. The drive stays open beneath it. |
| Bench services · [Biodesign lab photograph](https://architizer.com/idea/2634509/) · ZGF on Architizer, portfolio rights retained | Long bright light runs above two levels of storage. Small bottles and instruments leave space for the worker, their stool and their hands. | B098 separates under-shelf work lights from ceiling lights. Vessels sit on the high shelf behind a rail. A ruled sheet, scope and sample rack sit on the bench. |
| Observation and support spaces · [Biomedical Sciences Partnership Building, Phoenix](https://www.tradelineinc.com/reports/2018-3/biomedical-sciences-partnership-building-bspb) · Bill Timmerman via Tradeline, no reuse licence identified | Glazed boundaries preserve views across instrument rows. Staff desks, work benches and utility areas form distinct groups. | Site 09 places paperwork and observation behind glazed screens with a separate approach to the damaged hood. Staff can see the transfer carts from the inspection desks. |
| Emergency medicine · [UMC treatment facilities, Las Vegas](https://www.lasvegasemr.com/training-sites.html) · Las Vegas Emergency Medicine programme, no reuse licence identified | Monitor and IV pole within reach of the stretcher, light linens, red supply accents and a protected lower wall. Overhead lights leave room for wheeled equipment. | B003 groups the patient monitor, instrument tray, oxygen rack and mobile cart around the table. The ceiling arm has two separately angled heads. B118 keeps similar geometry with failed lights and emergency tripods. |
| Temporary registration · [Fort Campbell shelter exercise](https://www.army.mil/article/201221/blanchfield_partners_with_post_to_test_emergency_shelter_plan) · Maria Yager, U.S. Army, reference only | Signed tables with forms and staffed work positions separate arrival from assessment. Temporary furniture leaves a clear path to the next station. | B121 separates paperwork, wristbands and passes. Waiting benches, a wheelchair, bag carts and a screened examination area indicate the direction of travel. |
| Emergency accommodation · [Pierce College evacuation shelter](https://www.thecorsaironline.com/corsair/2018/11/10/woolsey-fire-evacuees-find-safety-at-pierce-college) · Zane Meyer-Thornton, The Corsair, editorial rights retained | Blankets on narrow folding cots break up the scale of the converted hall. Belongings and pets stay close to sleeping places. | Haven pairs cot rows with bound throws, bags, cases and a pet carrier. The collection point uses a luggage trolley and bus tags. |
| Retail checkout · [Nellis Exchange and commissary](https://www.nellis.af.mil/News/Article/2127720/covid-19-heroes-exchange-commissary-rise-to-challenge/) · Stephanie Gelardo, U.S. Air Force, reference only | Stock and notices near a compact checkout, space for bagging and a clear distinction between circulation and staff operations. | B052 has a cross-aisle, angled carts, counter stock, price rails, strapping and a paper list beside the register. One checkout and a nearby aisle marker retain backup lights. |
| Military dining · [Crosswinds Inn, Nellis](https://www.dvidshub.net/news/101559/nellis-dining-facilities-compete-hennessey-award) · Monet Villacorte via DVIDS. Story listed as public domain. Photo reuse unverified. | Stainless serving surfaces, portions set out at the pass and stacks of dishes. Light catches the edge of the service equipment. | B006 and B053 use a service line facing the diners. The pass has braced glass, dishes and inset pans. A screened galley behind it groups cooking, refrigeration and counter work. |

## Construction and inventory

The [planner](../../tools/maps/badlands/facility.py) extends the [room layouts](../../tools/maps/badlands/rooms.py) before the navigation bake. It tests rotated furniture footprints against reserved container access, existing walls, other fittings and the through route. [Facility fittings](../../scripts/world/badlands/facility.gd) build from those local transforms. Signs, task lights, documents and the loose tabletop pieces have no gameplay inventory. The arrival canopy has a metal collision box above the entrance. The original portal and approach remain in place.

Use the [Station 07 office](../Woodlands/station07/after-office.jpg), [desk](../Woodlands/station07/after-desk.jpg) and [threshold](../Woodlands/station07/after-door.jpg) to judge the amount of construction visible at arm's length. Compare handled surfaces to the lower [worn goods image](../Loot/wear/goods-pair.jpg).

| Area | Original procedural work | Existing components used |
|---|---|---|
| Intake and staff areas | Finned shade and boxed soffit, channel-edged suspended signs, capped transoms, wayfinding bands, registration forms with hardboard backs, spring clips and pens | Glazed partitions, lockers, terminals, benches, reception and nursing counters, waiting and accessibility equipment |
| Research | Two-link desk lamp with cable and tapered shade, under-shelf services, numbered station fascias, bottle shoulders and caps, duct collars, broken seal, warning light and residue concentrated at one breach | Bench, damaged and standard hoods, [Poly Haven microscope adaptation](../PHASE2_REPORT.md), balance, sample trays, pipette stand, wash bottles, timers, racks, spill kit, refrigerated cabinets |
| Clinical care | Ceiling-mounted examination arms with tipped lens clusters and adjustment handles, bedhead number strips, gas connections, utility sockets, drains, dispenser backboards and task lighting | Patient beds, privacy screens, instrument tray, surgical table, IV stand, patient monitor, gurneys, oxygen rack, dispensers, handwash equipment |
| Shelter and evacuation | Braced tent frame and fabric returns, folding-table fronts, tray assignments, water cartons with shaped bottles, luggage tags, folded cloth with bound edges and stitching | Cots, tripods, folding furniture, wristbands, luggage carts, dry bags, cases, radios, child bags, carrier, wheelchairs |
| Shops, exchange and cold stores | Checkout strips with battery packs, numbered departments, shelf guards and price cards, cartons and straps, dispatch sign, ringed tins | Checkout, display cases, food shelving, shopping carts, desk, refrigeration, pallet loads and handling equipment |
| Dining | Suspended enamel shades, extraction hood with angled filter, pot and lid, glass service guards, stacked dishes and inset pans with handles | Counter, stove, fridge, coffee machine, rack, diners' tables, booths, mugs, cutlery and discarded food packaging |

New geometry uses the project's physically based material library. Brushed steel and galvanised channels meet chipped painted edges, dirty rubber at the cart line and stained paper. The weathered name strips on the reception counters use only the lower portion of the existing [Haven](../../assets/lore/props/bl_haven.png) and [Site 09](../../assets/lore/props/bl_site09.png) art. The full records stay with their existing interactive locations.

## Gameplay-camera review

| Location and baseline | Finding and revision |
|---|---|
| [B003 West treatment room](fieldwork/before/treatment.jpg) | Spaced-out equipment gave little indication of a working procedure. The glazed bay, two articulated heads, screen, tray and cart now group around the patient. A second review prompted an additional screened transfer position behind the desk. |
| [B097 approach](fieldwork/before/arrival.jpg) and [intake](fieldwork/before/intake.jpg) | The former broad entrance needed depth at player height. The shade, braced portal, glazed staff work area and separate desk now mark the route into the complex. |
| [B098 research floor](fieldwork/before/lab.jpg) and [bench](fieldwork/before/hood.jpg) | The first revision left a large gap between the bench and the observation bay. The second pass added two inspection islands with task lamps, chairs and transfer carts. A close look at the broken hood prompted a torn seal and additional residue inside the sash. |
| [B118 evacuation ward](fieldwork/before/ward.jpg) and [examination](fieldwork/before/exam.jpg) | The cart stood alone and the tipped stretcher was nearly end-on. Reorienting it exposed the wheels and interrupted the transfer line. Temporary lights connect the abandoned luggage, gurney and screened bay to the reception desk. |
| [B121 intake](fieldwork/before/checkin.jpg) and [queue](fieldwork/before/queue.jpg) | Added benches, carts, pet carrier, supply table, water and screen groups to the initial station. Close review showed repeated table contents. Each position now has a different paperwork or equipment arrangement. |
| [B052 checkout](fieldwork/before/counter.jpg) and [B053 café](fieldwork/before/cafe.jpg) | Early versions left the middle distance dark and bare. Checkout and aisle lighting, the serving pass, tables, carts and display cases establish a sequence. The second capture revealed a coarse planter obscuring the counter, which was removed. |

The 43 room candidates were exercised through the planner, including two Site 09 support buildings handled by the common industrial kit. No reserved rectangles overlapped by more than 5 mm in both dimensions in that check. This tests horizontal clearance. It cannot establish full gameplay traversal, cover quality or surface contact at every angle. The long runs of similar benches, cabinet modules and some remaining broad aisles deserve further variation. A rendered view covers its visible area only.

## Cost during visual review

The before and revised pilot captures used matching daylight viewpoints in Godot 4.7.2 on Intel Iris Xe, Vulkan Forward+. Frame times below are short samples from the review tool. They include surrounding buildings, exterior changes and other work in the same scene. They cannot isolate the cost of one fixture or predict performance throughout a live raid.

| Camera | Baseline draw calls | Revised draw calls | Baseline ms | Revised ms |
|---|---:|---:|---:|---:|
| B003 hold | 466 | 3,937 | 18.40 | 35.59 |
| B052 market | 369 | 809 | 15.02 | 20.51 |
| B053 cafe | 403 | 1,023 | 16.19 | 21.19 |
| B098 lab | 243 | 2,340 | 17.63 | 33.73 |
| B118 ward | 239 | 1,171 | 17.27 | 21.75 |

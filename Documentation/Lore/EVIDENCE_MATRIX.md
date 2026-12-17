# Quarantine War evidence matrix

**Author reference with spoilers.** The [canon](Last_Haul_Quarantine_War_Canon.md), [dictionary](Last_Haul_Lore_Dictionary.md) and [timeline](Last_Haul_Master_Timeline.md) govern history. Characters can be wrong. Keep the conclusions and editorial notes on this page out of player-facing text.

The [raid roster](../../scripts/raid/raid.gd) determines availability. Woodlands is exploration only. Blackwater Everglades and Whiteout support extraction. The bunker is the hub. Terminal, Eidolon HQ and Perimeter are frozen.

Each site key identifies a [placement](../../scripts/lore/sites.gd) and a [prop assembly](../../assets/lore/props/manifest.json). The paper and radio columns give stable IDs in the [catalogue](../../data/lore/evidence.json). The abbreviations in those columns omit the shared `qw_` prefix. Entries tagged **current** date to September 2036. All other radio entries are archived.

Inspecting a [station](../../scripts/lore/field_station.gd) copies its papers and transcripts together. The [receiver](../../scripts/lore/receiver.gd) can play public recordings nearby. Internal and restricted material requires intentional playback. The radio column lists all available scripts, including those a player can hear only through the archive. Voice availability and capture results are separate from this narrative inventory.

## Woodlands · A valley waiting for a truck

The [Woodlands scene](../../scenes/maps/woodlands/woodlands.tscn) builds the [valley installations](../../scripts/world/terrain/cove_plan.gd) and [farm and town lots](../../scripts/world/terrain/cove_settlements.gd) against the terrain. The [valley survey](../Woodlands/cove/README.md) shows the approach roads. No extraction or encounter is required to follow Etta's notes.

| Place and original use | Issuer, phase and aftermath | Paper | Physical clue | Radio | What the player can infer |
|---|---|---|---|---|---|
| Quarantine Zone · `intake` · roadside field ward | JCC Safeguard, Nov 2033. A volunteer desk becomes a missing-person board during the winter emergency. | `intake`, `mittens` | Yellow mittens dangle on a length of yarn below a split ticket pad. | `relocation` | A name on a list proves registration. Etta still has no proof that June boarded. |
| Industrial Sawmill · `mill` · timber processing | Lifeline, Jan 2035. A clinic borrows the mill truck. Dispatch closes L-82 while its cargo waits. | `filters`, `mill_truck` | Six strapped cases occupy a handcart. Each has a single red loading stroke. | `freight_call` | An empty weight passed for a receipt. A useful vehicle could serve only one of two urgent needs. |
| Relay Station · `relay` · valley communications | JCC Bastion, Aug 2034. Voss freezes registration. Reyes keeps meals available. By November the station is repeating stale instructions. | `limit`, `exception` | A pair of orders share a clamp beside a coiled receiver lead. | `relay_loop`, `dc` | Bed and meal policies diverged. People could hear a familiar voice long after the kitchen closed. |
| Cove Farm · `farm` · farmhouse | Local kitchen, Feb 2035 to Sep 2036. Water carriers fill the gap left by L-82. A family now sends letters with the produce. | `kitchen`, `ribbon` | A blue bow marks the neck of each fruit jar. Several lids are missing. | `jars` **current** | Etta has found a community and is still searching for June. |
| [Woodlands Elementary](../Woodlands/school/README.md) · `school_desk` · visitor reception | School office, Oct 2033. Eastern duty clerk, Sep 2036. | `east_roster`, `school_closed` | The office saved a closure notice beside today's assignment slips. | `relocation` relayed | The hall once routed families to the library. The paperwork leaves the outcome open. |
| Bus apron · `school_aid` · issue canopy | Eastern stores, Apr and Sep 2036. | `east_stores`, `east_transfer` | Claim checks at the relief table, sealed cases in the gym. | `jars` **current**, relayed | Relief distribution and military issue use separate ledgers. |
| School clinic · `school_clinic` · nurse's office | Park and Fox, Aug and Sep 2036. | `east_clinic`, `school_fern` | The chalkboard in 105 still lists watering duty. The fern has moved to the library. | `dc` relayed | Someone kept the old rota going after the school closed. |

The three school receivers rebroadcast existing public Woodlands audio. The school stations copy only their own papers. Find the original receiver to save each transcript.

The historic street's diner is Etta's first return address. The pharmacy, shops, chapel, small town cooperative, motor service, cabins and other homesteads retain their civilian furnishings. The [Station 07 office and survey posts](../../scripts/world/terrain/cove_station.gd) and the [Eidolon bunker](../../scripts/world/terrain/cove_bunker.gd) keep their own equipment. These sites have no additional paper or broadcast in this pass. A working lamp or a desk in the hillside vault cannot establish a present-day Redline deployment.

## Blackwater Everglades · Two versions of the first week

The [coastal scene](../../scenes/maps/everglades/everglades.tscn) contains the [EDEN campus](../../scenes/maps/everglades/eden/campus.tscn) and a separate fishing community. Existing [records](../../scripts/world/record.gd) include a bus list, ward notes and a director's draft. Their accounts remain distinct from the new papers.

| Place and original use | Issuer, phase and aftermath | Paper | Physical clue | Radio | What the player can infer |
|---|---|---|---|---|---|
| [Visitor center](../../scenes/maps/everglades/eden/visitor_center.tscn) · `visitor` · restoration education | EDEN, Apr 2033. Breakwater takes over on Aug 17. Tour cards become a head count for children. | `egrets`, `tour_card` | A bird-count lectern sits among exhibits and abandoned visitor belongings. | `visitors` | The restoration work served schools. Reception had to improvise a reunion point. |
| [Headquarters](../../scenes/maps/everglades/eden/headquarters.tscn) · `headquarters` · administration | Eidolon, Jun–Sep 2033. The medical director disputes the press line. Federal clerks inherit only part of the archive in Mar 2034. | `divergence`, `seizure` | An open file and inventory envelope preserve signs of an unfinished transfer. | `interview`, `press` | Consent was publicly contested before the incident. Keene reports a discrepancy. Shaw was evacuated, destination unknown. |
| [Conservatory](../../scenes/maps/everglades/eden/conservatory.tscn) · `conservatory` · nursery and surveys | EDEN, Jul–Aug 2033. Field observations cease matching office copies as staff prepare for a school visit. | `census`, `rain_line` | Tagged palms wilt on a nursery trolley above the school return bins. | `carbon` | The original weather card disagrees with the copy. The heron's behavior and the copying error have no established common cause. |
| [Bait & Tackle Marina Store](../../scenes/maps/everglades/buildings/bait_marina.tscn) · `marina` · rentals | Local boat crews, Aug 2033. Borrowed gear supported improvised departures. By 2036 a vest ledger has become a false casualty list. | `boatbook`, `shore` | Orange flotation vests hang on a return rack. | `tide` **current** | Sal can contradict his own reported death. Other passengers' fates remain uncertain. |

The [coastal markers](../../scenes/maps/everglades/districts/markers.tscn) locate Gulf Cold Storage, North Camp, East Camp, Heron Island, the ranger station and South Palms. Existing piers, cabins, wrecked sheds and fishing stores explain how families reached the water. The marina is the new source for that route. The islands, cypress stands and lakes keep their ambient sound. There is no new scripted announcement at the highway roadblocks or airboat landing that could be mistaken for an exit cue.

## Whiteout · Who owns a winter's work

The [Borealis scene](../../scenes/maps/whiteout/whiteout.tscn) retains the [physical archive chain](../../scripts/world/whiteout/archive.gd). Its ten existing records advance through extraction. These four sites add independent observations. They neither award those records nor reveal the inspector's conclusion.

| Place and original use | Issuer, phase and aftermath | Paper | Physical clue | Radio | What the player can infer |
|---|---|---|---|---|---|
| [G04](../../scenes/maps/whiteout/buildings/g04.tscn) · `cable` · passenger and freight car | Lifeline, Sep 2034. Parts take priority on the uphill trip. By November the linen order has stalled. | `blankets`, `stubs` | A row of unused ticket blocks hangs above one strapped bundle of bedding. | `cable_call` | A timetable can still show passenger departures while the freight service has stopped. |
| [F01](../../scenes/maps/whiteout/buildings/f01.tscn) · `housing` · employee dormitory | Borealis payroll, Jun 2033. A separate study invitation reached outdoor crews. By Nov 2034 staff share clothes. | `wages`, `pairs` | Mismatched wool socks hang in pairs on a drying rail. | `hearing` | A foreman's signature secured cold duty pay. The hearing raises a separate question about consent. The laundry worker helped Vera at G04. |
| [C02](../../scenes/maps/whiteout/buildings/c02.tscn) · `research` · HELIX research | Eidolon Seizure, Mar 2034. Staff retain interviews as charts leave. Redline's Jan 2035 receipt remains open in Sep 2036. | `c02`, `receipt` | A recent Redline case carries the R-16 reference. | `ledger` **current** | The defense sponsor valued performance. Redline knows a second set of records exists. Its client stays unidentified. |
| [H01](../../scenes/maps/whiteout/buildings/h01.tscn) · `plant` · hydroelectric supply | Lifeline, Sep 2034 to Jan 2035. The bearings reach the plant. Power and water service fail unevenly below it. | `glove`, `pump` | A split glove lies beside the bearings on a banded shipping skid. | `lights` | The sacrifice at G04 delivered something useful. The school can have water again while the clinic line is still down. |

Elsewhere, executive headquarters, reception, communications and the observatory retain their existing assignments. Computational research, materials engineering, the annex, thermal plant, security offices, checkpoints and underground levels keep their access rules. The [facility plan](../../data/terrain/whiteout_plans.json) also covers staff services, warehouse, workshop, freight terminal and utility buildings. Their existing functions support the housing and supply stories. No new broadcast issues power instructions or substitutes for a survey, cable status check or storm cue.

## Bunker · What stayed useful

The [hub](../../scripts/world/bunker_hub.gd) uses the [bunker interior](../../scenes/maps/bunker/bunker_greybox.tscn). A recovered directive and rail stores suggest continuity heritage. Their presence alone cannot prove who originally owned the building.

| Place and use | Issuer, phase and aftermath | Paper | Physical clue | Radio | What the player can infer |
|---|---|---|---|---|---|
| Operations · `operations` · coordination | Mercer, Oct 2034. A civilian admission directive survives the Fracture. Jo repairs the receiver in 2036. | `continuity`, `splice` | Archive reels and their sleeves sit beside a repaired receiver. | `last` · Feb 17, 2035 | Multiple dates may represent replays of one authenticated broadcast. No verified successor establishes what happened in Washington. |
| Garage · `garage` · vehicle and utility service | Rourke's Lifeline stores, May 2034. Survivors repurpose rail stock to repair a laundry pump. | `gaskets`, `rings` | Spare pump seals line up with their paper sleeves on a mobile cabinet. | `north`, `bench` **current** | Domestic relief sometimes arrived. Canadian services continue under restrictions on American traffic. |
| Living quarters · `quarters` · accommodation | Local residents, Feb–Jun 2036. A donated shirt pocket returns a family keepsake. | `patches`, `names` | A folded slip of paper peeks out of a pocket sewn into the quilt. | `south` | People rebuild local ties. Family tracing continues in Mexico despite suspended ordinary mail. |

Trading stalls, garage bays, player construction space, reserved rooms and expedition controls retain their existing jobs. The garage articles imply material reuse only. They create no working train service.

## Frozen scenes

The [Shipping Terminal](../../scenes/maps/shipping_terminal/shipping_terminal.tscn) has three internal review sites. These records are excluded from the playable totals. The [warehouse and port-authority layout](../../scenes/maps/shipping_terminal/districts/buildings.tscn) keeps the Collector's territory, barracks and workshop separate.

| Place and use | Issuer, phase and aftermath | Paper | Physical clue | Radio | What the player can infer |
|---|---|---|---|---|---|
| Freight Station B · `dispatch` · rail scheduling | Rourke's office, Feb 2035. Crews retain past arrivals while national service fails. | `dispatch`, `chair` | A dispatch board remains set to hold. | `delay` | A local relay operator may explain the repeated chair sound described in Jo's log. |
| Customs Warehouse A · `freight` · bonded storage | Lifeline, May–Jun 2034. Pump seals leave inland. A canceled sailing strands produce. | `tally`, `glass` | Returned jars fill space on a freight cart. | `berth` | Lot six reached the supply network while commercial shipping was already faltering. |
| Customs Gate · `platform` · freight approach | Rail workshop, Jan 2035. A damaged train waits as crews repair a pump. A local cobbler later salvages rubber. | `switch`, `boots` | A single right boot waits for its mate. | `stall` | The crew was accounted for. The absence of repair staff had a civilian cause. |

The [derailed train](../../scenes/maps/shipping_terminal/districts/barriers.tscn), docked freighters and highway remain part of the original geography. The key `platform` refers to freight staging at the gate.

| Other scene | Existing evidence and limits |
|---|---|
| [Eidolon regional HQ](../../scenes/maps/eidolon/eidolon.tscn) | The campus, R&D hall, security compound, vehicle garage and submerged service areas retain their evacuation and lockdown evidence. A working core cannot establish that all unrelated systems share a controller. No new entry, voice or date was assigned. |
| [MedTac Perimeter](../../scenes/maps/outbreak_perimeter/outbreak_perimeter.tscn) | Hospital intake, pharmacy, utility yard, fenced homes, police substation, office park and avenue barriers retain the legacy medical, police and survivor accounts. The MedTac research text remains a separate legacy source, with corporate relationships unresolved. No additional history or broadcast was assigned. |

## Reading the records in 2036

[One Nation](ONE_NATION.md) gives the historical threads a present-day audience. Preserve the original issuer, date, testimony and discovery rule.

| Evidence | Current interest | What it cannot establish |
|---|---|---|
| Woodlands relay · `qw_limit` and `qw_exception` | Voss restricts the roll and Reyes accepts the cost of meals. The same Reyes now leads Central. | Rowan's involvement, a cause for the East–West split or an exception to infection policy |
| EDEN · `qw_divergence` and `qw_press` | East investigates the discrepancy between a medical objection and the public account. | Who deliberately caused the incident |
| Whiteout · `qw_receipt` and `qw_ledger` | West wants the chain of custody. Redline's 2036 intercept keeps a 2035 claim open. | A permanent Western garrison, a sponsor identity or access to the gated archive |
| Bunker · `qw_last` and the valley's `qw_dc` | Compare a verified broadcast with a news report about the sealed capital. | A living or dead president, national successor or new authenticated instructions |
| Terminal and the mill · Lifeline records | Central can trace where distribution broke down. | Rourke's fate or a new deployment destination |

## Author review

The strongest checks on a record come from a different witness or object. The second loading stroke is missing from all six L-82 cases, and Ruth still needs jars. The hanging mittens suggest a connection with June without identifying their owner. The food amendment distinguishes two competing regional priorities within the JCC. Sal's false casualty listing demonstrates how a sound count acquired a false meaning.

The press statement and Keene's objection conflict deliberately. Keene has firsthand observations, while the spokesperson qualifies the statement by the summaries received. A disputed weather sheet alone establishes no sabotage. The authorial reason for the release belongs to the gated Whiteout conclusion. Neither the new press line nor Redline's missing interviews confirm it. The relay's cabinet report remains unverified. The Last Transmission is authenticated, and the supposed later order is hearsay.

## Future reuse only

| Concept | Reusable material | Proposed setting and boundary |
|---|---|---|
| Cold Line | Family desk frame, paired notices, paper ticket stock, G04 bedding, Canadian bulletin `qw_north` | An American lakeside shelter could post incompatible waiting lists under a repaired roof. Contrast its empty desk with distant maintained lights. Keep any playable return on the American side. |
| Sunline | Lifeline cart, jar returns, pump sleeves, family tracing bulletin `qw_south` | Show canceled commercial loads beside a shaded American freight office. Distant functioning Mexican services would contrast with the dusty yard. Review any new Spanish copy before use. |

Neither proposal adds a destination, access procedure, hostile nationality or evidence of infection abroad.

# Ellis and the valley towns

Use the mandatory [architecture and environmental loot standard](../../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md). The [current River Bend review](../../Architecture/README.md) supersedes earlier building and search counts below.

[Compare finishes](index.html#finishes) · [Explore the nine streets](index.html#neighborhoods) · [Compare 22 viewpoints](index.html#towns) · [Step into a building](index.html#doors) · [Districts](districts.md) · [Deployment](deployment.md)

[![Mercy Springs looking east towards the quarry](towns/mainstreet_day.jpg)](index.html#towns)

## First trips

* **Mercy Commons** starts just west of the town centre. Walk uphill to the pharmacy and post office on Quarry Grade. Follow the loop south to the chapel, bungalow porches and ranch houses. The old two-house cluster on the north side still holds the driver’s suitcase.
* **Ellis Command Court** looks across to a water tower beside the billets. Cross Parade Avenue to Medical Row, then carry on west past the workshops and the hangars. The taxiway and runway keep their full clearance. There is a separate route around the south fuel stand.
* **Orchard** has a market street and homes on the uphill side of the exchange. **Haven** has a residential terrace above the evacuation ward and a second row of relief services beyond the cut. The northwest bank has workshops around Mill Street. The rest of the settlements follow the existing district names, records and jobs.
* East of the field, cross Haven Road for the central dunes. The southern hills break the previous flat sightline between the base, salvage and evacuation roads. The underlying canyon survey, reservations, channels, radio and vehicle sites stay in the same coordinate frame.

## Neighborhood streets

The nine connections add 2.2 km to the survey. Sixty-five new buildings and eight relocated ones face the new streets. Two more addresses moved along their original roads to make room for crossings. All previous street numbers still refer to the same tenants. The six vehicle positions and the Kestrel pad retain their surveyed elevations.

| District | Route | Addresses on these streets |
|---|---|---:|
| [Mercy Springs](finish/juniperair_day.jpg) | Take Juniper Drive around the north side of South Window or cut across on Schoolhouse Lane. [Mesa Circle](finish/mesaair_day.jpg) connects the east end to Quarry Grade. | 33 |
| [Orchard](finish/orchardloop_day.jpg) | Cider Street joins Old Fuel Road to Orchard Lane. Turn toward the market and chapel on Packinghouse Lane. | 9 |
| [Haven](finish/cottonair_day.jpg) | Cottonwood Road runs north of the ward. School Court returns to Basin Terrace. | 11 |
| [Ellis AFB](finish/rowair_day.jpg) | From Parade Avenue follow Officers Row past family housing. South Quarters connects Billet Street to Haven Road. | 20 |

The [street signs](finish/blades_day.jpg) mount to the utility poles. The [street survey](../../../tools/maps/badlands/basin.py) ties each end to a sampled junction on another road. [Footways](../../../tools/maps/badlands/frontages.py) leave gaps for crossing traffic.

## Materials

Compare [Ranch 162](finish/corner_162_day.jpg), [Adobe 163](finish/corner_163_day.jpg) and [Bungalow 164](finish/corner_164_day.jpg) near the Mercy water tower. These houses have 177 mm lap siding, worn earth render and fired brick respectively. View the [original landmarks](index.html#landmarks) from the road and close to the entrance. Commercial and service buildings use tile, masonry, vertical boarding or pressed steel according to their use.

The [palette](../../../scripts/world/badlands/building_palette.gd) assigns finishes once per address. The [shader](../../../scripts/world/badlands/building_finish.gdshader) projects the existing [material library](../../../assets/materials/CREDITS.md) in local metres with separate normal and roughness response. Dirt gathers above the plinth, rust starts at sheet folds and sun breaks down the paint on the timber. Window returns, corner flashing and the interior face use independent surfaces. The gable vents and gutter connections follow the eaves. The original [Station 07 detail reference](../../Woodlands/station07/README.md) and [worn finishes](../../Loot/wear/goods-pair.jpg) informed the close review.

[Wood wainscoting](finish/inside_162_day.jpg), [clay floors](finish/inside_163_day.jpg), [printed paper](finish/inside_164_day.jpg) and [counter tile](finish/inside_150_day.jpg) use different wear patterns. The finishes change independently of the floor plan. Shops and homes still reuse layouts and furniture placements.

## Construction

The [parcel and floor plans](../../../tools/maps/badlands/towns.py) add 235 enterable buildings including 79 in the Ellis district. The present [survey](../../Architecture/summary.csv) counts 247 occupied structures including the 12 bespoke sites, 835 room volumes and 1,078 searchable locations. The deployment reports below describe the earlier build. There are 102 homes, 34 storefronts, 34 buildings with a central hall, seven assembly halls, 40 workshops, 14 depots and four additional aircraft hangars. The [lot schedule](parcels.json) records the facing, anchor, size and pad level per address. The baked survey carries the finished slab elevations, wall openings, furniture, obstacles and access routes.

The [street buildings](../../../scripts/world/badlands/street_block.gd) share seven construction families. Shops use recessed glazing, painted fascias and a mix of striped and solid awnings. Household entrances open onto a timber porch and a living kitchen, with a private bedroom and a bathroom behind. Service bays have parked sliding doors, gear along the walls and an open handling aisle. Aircraft hangars use arched roof sheets, suspended lights, trusses and separate apron slabs. The rear landing at each through door follows the local grade. Household and store layouts recur. Shops, wards and the big handling bays are less individually dressed than the original twelve landmarks.

The first street pass left empty dirt between the businesses and the highway. Compare [that pass](towns/unfurnished.jpg) with the [current block](towns/mainstreet_day.jpg). The [frontage plan](../../../tools/maps/badlands/frontages.py) and [Godot construction](../../../scripts/world/badlands/frontage.gd) add footways, streetlights, feeders and overhead lines, 202 shade trees, four water towers and 277 fixtures and parked vehicles. These parked props are scenery. The six existing vehicle spawns and the Kestrel pad retain their surveyed heights.

The new relief lifts 1.86 km² of the survey by at least one metre. Nine areas of wind-shaped sand use asymmetric slopes, sparse scrub and fine ripples. The first daylight pass pushed the sand [too close to white](towns/palesand.jpg). The [revised material](towns/sands_day.jpg) shares the surrounding iron colour and falls away on steep rock.

## Road checks

The [street survey](../../../tools/maps/badlands/basin.py) has 45 linked sections over 26.608 km. The Site 09 approach previously tightened to roughly 7 m radius. The tightest measured curve within any individual section is now about 31 m with a three-metre sample interval. Turning across an intersection can still be tighter. The [builder](../../../tools/maps/badlands/engineering.py) rounds road ends, blends intersecting shoulders, beds the exposed edges at every terrain triangle crossing and leaves the two structural bridge decks clear of the channel. The [road shader](../../../scripts/world/badlands/bend_road.gdshader) keeps the gravel opaque.

Run `tools/maps/badlands/road_check.py` with the GeoWorld interpreter after the [normal rebuild](deployment.md#rebuild-and-verify). The check examines the baked triangles, excluding the supported deck spans. [All 18 street ends](finish/roadjoins.txt) share horizontal position and height with the connecting road. Across 35,565 boundary edges, all 383,001 off-deck samples met the ground with at least 4.2 cm of overlap. Godot’s [network review](finish/newnet.txt) passed 79,896 lane probes, 1,975 runway probes and 757 bridge samples. The peak short local grade was 16.5% on Transfer Road. Test that crest with a loaded vehicle. The centreline profile limit is measured over longer chords.

The [SUV checks](finish/newdrive.txt) use throttle and steering on the delivered terrain. The 17 runs cover all nine neighborhood streets and steep or curved sections of Transfer Road, Intake Road, Medical Row, Flight Service, Freight Bridge, Inspection Turn, Canyon Highway and Quarry Grade. All finished without an airborne frame. Peak speeds were 36.5–37.1 km/h. The largest centreline deviation was 20 cm. This is a terrain-only test with an unloaded vehicle.

## Live checks and cost

| Review | Godot result |
|---|---|
| [Arrivals](finish/streetarrivals.txt) and [player views](index.html#starts) | All four insertions settled on the ground. The live review took 25.0 seconds to load. |
| [Interiors and navigation](finish/finishprobe.txt) | 16,260 player-width samples at 235 street buildings. The largest step was 12.6 cm. All 561 routes passed, including the radios, desks, thresholds and 286 search targets. |
| [Movement and patrols](finish/finishprove.txt) | 639 checks passed. The 58,302-triangle navigation mesh serves 204 configured regions and 42 patrol legs. The live scavenger graph had 478 regions, 1,322 links and no reported issues. |
| [Recovery trips](finish/newtrips2.txt) | 441 checks passed across four isolated expeditions. These follow navigation paths with repositioning between interactions. |
| [Exterior materials](finish/finishprobe.txt) and [weathering](finish/paletteweather.txt) | 38 distinct exterior finishes across the street buildings, including 12 for homes. The check validates the active wall, lining, floor and roof materials and source maps. Both PEDS tiers and rollback passed on all nine original receivers. |
| [Project material suite](finish/materials.txt) | Nine of 26,315 checks failed on inventory assets. Three Redline garments lack sewing maps and wear materials. Rook ammunition, the HR70 rocket and the airframe kit lack wear materials. Godot also logged weapon attachment UID warnings. This map change leaves those items alone. |

The [previous street build](finish/pretex.txt) and [neighborhood build](finish/finishday.txt) used the same 22 outdoor stations, 120 frames per station at 1280 × 720 in Godot 4.7.2 Forward+ on an RTX 4090. The review used High settings with screen effects, population and HUD off. The median of the per-view means was 3.07 ms before and 3.02 ms after. Peak draw calls across the 22 views rose from 4,992 to 6,944 and peak triangle count rose from 27.68 to 28.88 million. Peak reported video memory for the full runs rose from 2.07 to 2.16 GB. The runs included different extra interior views and other local checks ran concurrently. The small timing difference is within run-to-run variation.

Additional captures cover [daylight](finish/daystreet.txt), [sunset](finish/sunstreet.txt), [night](finish/nightstreet.txt) and [interiors at sunset](finish/finishevening.txt). To repeat the matched views, use the [review scene](../../../tools/maps/badlands/review.tscn) with `-- user://finishes plain peds profile corner_162 corner_163 corner_164 inside_162 inside_163 inside_164 juniper mesa`. The [deployment guide](deployment.md#rebuild-and-verify) covers rebuilding the network and checking the shipped map.

Still open are lower-end hardware, sustained co-op, high-speed or loaded handling, packaged export and loot balance across the expanded streets. Use **Operations → Badlands** for the complete raid. The standalone construction scene shows the original landmark study.

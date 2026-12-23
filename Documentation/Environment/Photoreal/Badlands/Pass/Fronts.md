# River Bend street fronts

This review covers the street builder for 235 surveyed blocks. The [plan](../../../../../data/terrain/river_bend.json) fixes the positive Z street face, wall cuts, columns, clear spans, vestibules, address and business names. Keep the service road and both door swings open. The [street builder](../../../../../scripts/world/badlands/street_block.gd) and [fittings](../../../../../scripts/world/badlands/street_finish.gd) use the existing shell batches for rooflines and signs. The opening hardware follows the envelope or hardware batch. Window solids retain their surveyed size and centre. The letter boxes and porch lamps are static scenery.

## Matched observations

The [local photo list](../README.md#reference-evidence) and [prior survey](../../../../Architecture/phase2/badlands/README.md) identify the sites and sources. The four [approved views](../../../../Architecture/Benchmark), [Woodlands pass](../../Woodlands/Pass/README.md), [Station 07 threshold](../../../../Woodlands/station07/after-door.jpg) and [hardware finish](../../../../Loot/wear/goods-pair.jpg) set the detail target. The photographs informed construction only.

| Matched address and issue | Design and nearest check |
| --- | --- |
| 150 Mercy Coffee & Pie and 154 Motor Court shared the same thin board as the shops. The motel gable above the 23.51 m gallery was empty. | The Whiting Brothers station and Bluewater and Encino motels informed the long low shade line, canted sign profile and plated rim. Mount dimensional lettering on the diner canopy frame and high on the motel gable. Check the backstay seats from the side. Keep the ribbed apron below the dining room windows, clear of high kitchen lights and rear services. |
| 151 Market and 155 Barber repeated the same hard hem and square grid. | The [National Park Service study, page 2](https://www.nps.gov/orgs/1739/upload/its-13-missing-altered-storefronts.pdf#page=2) shows the effect of transom height on display glass. Use an upper band of lights and deep lower panes with a kick rail. Inspect folded sheet and gooseneck shades on 151, and the sewn valance on its round spar at 155. The office keeps its door plate. |
| 103 Airlift, 110 Reserve, 139 Tools and 134 Garage had shallow parked leaves or a fascia hidden behind the open fold. | Keep the high industrial daylight from the [machine shop study](https://tile.loc.gov/storage-services/master/pnp/habshaer/mi/mi0600/mi0669/data/mi0669data.pdf). Three overlapping leaves park at each side of 103’s 36.21 m opening. Inspect the tracks, leading seals, carriage pins, pulls and inspection lights. The garage fascia hangs forward on a pair of steel trusses. No new post enters the apron. |
| 108 Records, 161 Chapel and the homes had uniform returns and large stretches of repeated masonry. | Carry scanned brick courses across separate cuts. Weather the base of the render with a finer second scale of aggregate. Reuse the project’s brick and cracked concrete surface sets in the [local shader](../../../../../scripts/world/badlands/street_masonry.gdshader). Retain the chapel’s tall frosted lights. Inspect shade blades over the side and rear office windows and the raised name above the arcade. |
| 162 Ranch, 163 Adobe, 164 Bungalow shared a bare entry. | The [Phoenix survey, page 71](https://www.phoenix.gov/content/dam/phoenix/pddsite/documents/hp/pre-1950%20historic%20residential%20resources%20reconnaissance%20survey%20including%20inventory%20forms%20%281990%29.pdf#page=71) and [Santa Fe guide, page 2](https://santafenm.gov/document_center/document/2949#page=2) informed horizontal ranch glazing with angled shutters and adobe lintels on short timber corbels. Check divided top lights under the bungalow truss, rain lips over letter slots, latch-side bell and caged shaded lamp. |

## Staged checks

[Fixed camera positions](fronts/cameras.json) use the same eye point and aim at each stage.

| Location | Before | First installation | Full deployment |
| --- | --- | --- | --- |
| JCC 134 Garage | [Recessed fascia](fronts/before/134_front.jpg) | [Forward carrier](fronts/gated/134_front.jpg) | [Retest](fronts/after/134_front.jpg) |
| Mercy 154 Motor Court | [Gallery sign](fronts/before/154_front.jpg) | [Gable cabinets](fronts/gated/154_front.jpg) | [Retest](fronts/after/154_front.jpg) |
| Mercy 163 Adobe | [Bare portal](fronts/before/163_entry.jpg) | [Visitor fittings](fronts/gated/163_entry.jpg) | [Retest](fronts/after/163_entry.jpg) |

Use the [fixed local cameras](../../../../../tools/architecture/cameras.py) with the [Badlands review scene](../../../../../tools/maps/badlands/review.tscn) in rooms mode. Local working captures are under `.godot/bend-front/`. The matched `before` and restricted `trial` runs cover front, oblique, entry, flank, rear and roof on 103, 108, 110, 134, 139, 150, 151, 154, 155 and 161 through 164. A separate `sign` run checked sign carriers and masonry before the full assemblies. The first entry samples still showed bare jambs and no visitor hardware. The next trial isolated the door fittings at 150, 155 and 162 through 164. A plan check also found that a JCC plaque could overwrite the width of the valance. Both hem ends now follow the actual bay limits.

The 78 matched daytime views showed clear folded-door lettering on 134, a full-width unobstructed aircraft opening on 103, and shallow transoms over the larger display panes at 151. The 150 rear view exposed red apron panels running up to the high kitchen windows. The corrected diner install limits the apron to lower dining windows. The 15-view `door` retest covered front, oblique and entry. Check 155 for lamp clearance above the barber pole and 162–164 for legible address plates and clear landings. These runs logged the unavailable Linux latency extension. No GDScript or shader errors appeared in the two restricted assembly runs.

Across the 78 matched views, median reported draw calls changed from 4,841 to 4,854 and median rendered primitives from 23.84 M to 23.88 M. Scene load changed from 28.04 s to 30.15 s. Short frame samples and concurrent map work prevent attributing those changes to the exteriors alone. The ordinary architecture verifier stopped at missing historical `perimeter.json`. The supported `--phase2-from 0cb14b49` retry reached a stale coverage ledger before the coordinated refresh.

The plan cross-check counted 1,995 exterior glass openings. Every one of the 41 sliding-door plans has at least 0.36 m spare between the parked stack and the outer corner. All 80 shop and dining aprons have at least 0.159 m of height below the glass. The latch-side wall box on each of the 102 houses clears the next rough opening by at least 0.51 m. These are dimensional checks.

## Full deployment

The regional review produced 872 camera views. The review covered all 235 daytime lot images and all 71 opposite approaches as contact sheets. Enlarged views covered the service, store and housing examples. Trees fill several original lot views, including 150, 180, 214 and 268. The corresponding opposite views show the entrance and sign. At 107 a surveyed pole hides the centre of the front view. The oblique view exposes both the shade and the pharmacy identification. The final 150 rear view confirms that the high kitchen lights and gas service remain clear. The second installations include Orchard 181 on steps, the barber at 259 and the gabled bungalow at 175.

Across the same 78 camera keys in the combined deployment, median reported draw calls were 4,934 and rendered primitives 24.42 M. Whole-map load was 50.70 s in this run. These short camera samples include the other regional changes and different loading conditions. Keep the repeated motel and hangar profiles, sightlines through tree crowns and the separate adverse-condition and gameplay checks open for review.


### Intake court follow-up

The [242 and 243 lot views](sheets/blocks-38.jpg) put white stripes close to the stairs. Projecting all four corners of the 2.63 m steps, including 23 mm of nosing beyond the last tread, into the [parking frame](../../../../../scripts/world/badlands/parking.gd) resolves the overlap question. At Records the stairs span −1.479 to 1.256 m inside a −2.094 to 2.000 m gap. At Pathology they span 33.695 to 36.375 m inside a 32.906 to 37.000 m gap. Nearest line clearances are 0.615 and 0.625 m. The existing paint stays in place.

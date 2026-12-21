# Woodlands backcountry field review

21 December 2026 • Godot 4.7.2 • Seed 1 • Exploration only

The route from Creek Cabin crosses a timber footbridge, follows the wetter edge of the meadow and wades a second stream to meet the road. On the opposite side of the valley a hunter’s trail leaves the shack and opens onto a view between the trees. The southeast start has a stream to follow by ear. These are quiet discoveries. The four starts, empty raid loot and extraction lists, existing points of interest and population rules stay in place.

[Original terrain survey](survey.jpg) · [Revised routes](routes.jpg) · [60-sector terrain ledger](sectors.csv) · [Original register](../before/woodlands.json)

![Regional relief, roads and drainage with three enlarged study areas](routes.jpg)

## Reading the survey

The [atlas](../../../tools/maps/woodlands/backcountry_atlas.py) reads the working 4 m digital elevation model, road and river polylines, terrain feature masks, original building register and authored paths. The 9.884 × 5.980 km play area is split into kilometre cells for review, with shorter cells at the east and south edges. Rows A–F run south, columns 1–10 east. Elevation in the ledger is game Y, 300 m below the source datum. Mean grade is a percentage. Green expresses forest potential from slope and altitude. The chart omits individual trees, reservations and later stages of ground cover. White dots locate 50 original register entries, which can include groups or parts of properties. The new footbridge also appears as a sealed yard in the automated register, bringing the count to 51.

The density choices follow access and drainage. The working farms and streets already concentrate in the valley. Steep unroaded flanks remain forest, the meadows hold long sightlines and the old road remains the main east–west connection. The open western stream pair lacked a visible crossing between two existing holdings. The northern trace previously ended in cover. The eastern ravine had a smooth strip of water with little reason to follow it uphill. Four surveyed cells received backcountry work. The other 56 have a data survey only in this record. They still need comprehensive ground and vehicle review before a whole-map quality decision.

| Area and local scene name under Backcountry | Placement in game metres X, Z | Purpose and constraints |
| --- | --- | --- |
| A · E2 · Creek Footbridge and Bridge Revetments | −2711, 1096 | Approach from the closed Creek Cabin. Two bearings carry the deck clear of the lower channel. The armoured corners leave the entrances open. |
| A · E2 to D2 · Meadow Ford | −2684, 840 | An open wade across the shallower stream. Gravel, saplings and low regrowth frame both exits. The final dry leg meets the road south of Meadow Cabin. |
| B · A7 · Ridge Lookout | 1634, −2609 | A 199 m track from the Hunting Shack near the northeast start. Retain the canopy on either flank, thin downhill through the saddle and leave rock at the edge. |
| C · F7 · Headwater Steps | 2347, 2219 | About 40 m from the southeast start. Follow the west shoulder. The east bank has a break in the larger exposures for the reverse view. |

The 539 m western route comprises 80, 264 and 159 m of worn ground, an 18 m bridge and an 18 m ford. Its dry sections and the ridge track use the existing terrain lane and FIELD OS chart shapes. A deck rectangle crosses the first channel. The wade remains visible as a gap. No vehicle road, loot, exit, quest flag or detection marker was added. The hunters’ clearing and replacement planks are static local history. They imply no recent simulated activity.

## References and construction

| Study | What to examine | Adaptation and close check |
| --- | --- | --- |
| [Alluvial Fan bridge, NPS](https://www.nps.gov/romo/planyourvisit/alluvial-fan-wedding-site.htm) and [Florida Trail footbridge, NPS](https://www.nps.gov/places/000/florida-trail-stop-3.htm) | Supporting knees, connections at the bank, transverse boards and interrupted grain | A 12 m main span, twin steel girders, bearing pads and 3 m sloping end panels. The 2.04 m deck has 96 boards, open seams, through bolts, posts, braces and chamfered cap rails. Compare [bank](after/creek_bank.jpg) and [hand height](after/creek_guard.jpg). |
| [Station 07 verge](../../Woodlands/station07/after-verge.jpg) and [lower wear example](../../Loot/wear/near-pair.jpg) | Ground contact, sun-faded edges, handled areas and dirt retained in sheltered joints | Grain follows the stock. Lighter replacements interrupt older material. The rail top and middle walking line are smoother. Board ends catch grime. Inspect [dry](after/creek_guard.jpg) and [wet](rain/creek_guard.jpg). |
| [Yosemite Falls, NPS](https://www.nps.gov/places/000/yosemite-falls.htm) and [approved Woodlands water](../../Woodlands/after/water.jpg) | Changes in water speed around exposed rock and the transition from turbulent water to calmer banks | Small ledges on an existing sloping Appalachian tributary. Fractured, dipping crowns emerge from the streambed. Rock stays darker near water. Compare [upstream](after/steps.jpg) with [across the channel](after/gorge.jpg). |
| [Woodlands understory](../../Woodlands/after/understory.jpg) and [ridge](../../Woodlands/after/ridge.jpg) | Compressed trail, layered understory, open view through irregular stand edges | Ferns and young growth favour damp banks. Pine cover frames the break in the upper canopy. Compare [trail](after/ridge_trail.jpg) with [view](after/lookout.jpg). |

The photos are study references only. The new meshes and shaders are authored in the project. [Existing CC0 surfaces](../../../assets/materials/CREDITS.md) supply Planks023A, Gravel023, Concrete034, Metal032, Rust009 and the existing wear mask. The water uses two moving normal samples from [Forest Ground 04](../../../assets/terrain/cove/CREDITS.md) and gravel colour for the shallow edge. [Terrain provenance](../../../data/terrain/CREDITS.md) covers the relief. The generated atlas uses system type rasterised for documentation.

## Render and correction log

All twelve matched views use the [review camera coordinates](../../../tools/maps/woodlands/review.gd), 65° field of view, High, native 1280 × 720, clear sky at 09:30, a temporary profile and no population. Open either image for the full frame. Gameplay captures below use the player camera.

| View | Baseline | Revised |
| --- | --- | --- |
| Creek approach | [![Original Creek approach](before/creek_west.jpg)](before/creek_west.jpg) | [![Revised Creek approach](after/creek_west.jpg)](after/creek_west.jpg) |
| Reverse approach | [![Original Reverse approach](before/creek_east.jpg)](before/creek_east.jpg) | [![Revised Reverse approach](after/creek_east.jpg)](after/creek_east.jpg) |
| Bank and bearings | [![Original Bank and bearings](before/creek_bank.jpg)](before/creek_bank.jpg) | [![Revised Bank and bearings](after/creek_bank.jpg)](after/creek_bank.jpg) |
| Deck and handrail | [![Original Deck and handrail](before/creek_guard.jpg)](before/creek_guard.jpg) | [![Revised Deck and handrail](after/creek_guard.jpg)](after/creek_guard.jpg) |
| Drainage from 21 m | [![Original Drainage from 21 m](before/creek_aerial.jpg)](before/creek_aerial.jpg) | [![Revised Drainage from 21 m](after/creek_aerial.jpg)](after/creek_aerial.jpg) |
| Ford and far bank | [![Original Ford and far bank](before/creek_ford.jpg)](before/creek_ford.jpg) | [![Revised Ford and far bank](after/creek_ford.jpg)](after/creek_ford.jpg) |
| Tributary approach | [![Original Tributary approach](before/headwater.jpg)](before/headwater.jpg) | [![Revised Tributary approach](after/headwater.jpg)](after/headwater.jpg) |
| Stepped reach | [![Original Stepped reach](before/steps.jpg)](before/steps.jpg) | [![Revised Stepped reach](after/steps.jpg)](after/steps.jpg) |
| East bank shoulder | [![Original East bank shoulder](before/gorge.jpg)](before/gorge.jpg) | [![Revised East bank shoulder](after/gorge.jpg)](after/gorge.jpg) |
| Last turn | [![Original Last turn](before/ridge_trail.jpg)](before/ridge_trail.jpg) | [![Revised Last turn](after/ridge_trail.jpg)](after/ridge_trail.jpg) |
| Valley opening | [![Original Valley opening](before/lookout.jpg)](before/lookout.jpg) | [![Revised Valley opening](after/lookout.jpg)](after/lookout.jpg) |
| Return to trees | [![Original Return to trees](before/ridge_return.jpg)](before/ridge_return.jpg) | [![Revised Return to trees](after/ridge_return.jpg)](after/ridge_return.jpg) |

| Failed check | Correction | Retest and remaining work |
| --- | --- | --- |
| Camera cuts across kilometres caught remote ground under the new geometry in the [first stream review](iteration1/steps.jpg). | The backcountry camera now waits for the local ground job and checks its centre before saving. | [Revised approach](after/headwater.jpg) shows contact on the bank. The guard fails the run after a bounded wait. A separate live streaming crash is still open below. |
| [Ridge cover](before/lookout.jpg) obstructed the intended view. The [first clearing](iteration1/lookout.jpg) had uniform rounded edges and a smooth floor. | Reserve a widening fan for the canopy and a narrower footprint for the walking surface. Keep trees to the sides, break up the rock and restore a littered surface. | [Crest](after/lookout.jpg) and [reverse](after/ridge_return.jpg) show the next ridgeline and a return path. |
| [Trial rock wall](iteration2/gorge.jpg) enclosed the shoulder. [Trial stream](iteration2/steps.jpg) showed repeated rounded forms, stretched side shading and too much foam. | Reduce the east bank mass, vary fractures and dip, open the bench, map three axes and restrict foam to grade and current. A first triplanar shader failed on mismatched sampler hints. The revised sampler declarations compiled on Vulkan. | [Side](after/gorge.jpg) and [frontal](after/steps.jpg) views show breaks and calmer edges. Rock and foam remain procedural approximations. |
| The original level deck caused foot probe rotation errors where a sloping approach met the long span in the HUD walk. | Match plank, girder, bearing and collision heights along a continuous 1.58% drainage grade across the span. | [HUD walk log](live/log.txt) shows grounded crossings and no errors. The shared foot solver was left intact. Further terrain and character combinations remain open. |

The rain case fixes precipitation at 0.75 at deployment. Dusk and night lock the existing cycle at 18:00 and 22:00. The final deck changes were rerendered at all three light and weather settings. The additional logs cover the [rain](rain/bridge_log.txt), [dusk](dusk/bridge_log.txt) and [night](night/bridge_log.txt) retests.

| Setting | West approach | Bank | Handrail | Ford | Tributary | Steps | Gorge | Trail | Crest |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| [Rain](rain/log.txt) | [View](rain/creek_west.jpg) | [View](rain/creek_bank.jpg) | [View](rain/creek_guard.jpg) | [View](rain/creek_ford.jpg) | [View](rain/headwater.jpg) | [View](rain/steps.jpg) | [View](rain/gorge.jpg) | [View](rain/ridge_trail.jpg) | [View](rain/lookout.jpg) |
| [Dusk](dusk/log.txt) | [View](dusk/creek_west.jpg) | [View](dusk/creek_bank.jpg) | [View](dusk/creek_guard.jpg) | [View](dusk/creek_ford.jpg) | [View](dusk/headwater.jpg) | [View](dusk/steps.jpg) | [View](dusk/gorge.jpg) | [View](dusk/ridge_trail.jpg) | [View](dusk/lookout.jpg) |
| [Night](night/log.txt) | [View](night/creek_west.jpg) | [View](night/creek_bank.jpg) | [View](night/creek_guard.jpg) | [View](night/creek_ford.jpg) | [View](night/headwater.jpg) | [View](night/steps.jpg) | [View](night/gorge.jpg) | [View](night/ridge_trail.jpg) | [View](night/lookout.jpg) |

| Player camera | Approach | On the route | Arrival |
| --- | --- | --- | --- |
| Footbridge | [West bank](live/bridge_approach.jpg) | [On deck](live/bridge_crossing.jpg) | [East turn](live/bridge_arrival.jpg) |
| Ford | [South approach](live/ford_approach.jpg) | [Wading](live/ford_crossing.jpg) | [North trail](live/ford_arrival.jpg) |

## Runtime integration

[Site placement](../../../scripts/world/terrain/cove_backcountry.gd) runs before terrain priming. It uses local seeds for rock and vegetation and respects the existing parcel masks. [Bridge stock](../../../scripts/world/terrain/cove_footbridge.gd) uses the existing yard batching and close bolt range. [Outcrops](../../../scripts/world/terrain/cove_outcrop.gd) split into 245 m substantial rocks with static collision and 86 m small, shadowless cobbles. [Water](../../../scripts/world/terrain/cove_riffles.gd) replaces only three named survey reaches. Signed distance advances texture coordinates downhill. A rain rate of 0.75 adds up to 4.4 cm of visual rise at the centre and changes roughness and flow. The authority for walking and wading remains the original height and water data. The surface is opaque with a shallow gravel treatment. There is no hydraulic simulation, live flood transition or change to the swimming model.

Two nearby [CC0 sound sources](../../../assets/audio/CREDITS.md) use the Ambience bus. Kresiek The Furry’s rain loop pitched to 0.76 approximates rushing water within 46 m of the headwater steps. Independent.nu’s dripping water plays within 13 m below the wet bridge. Existing bird and forest wind transitions still use forest cover. A dedicated creek recording, listening review, habitat-driven wildlife movement, responsive HELIX changes and authority-backed survivor traces remain open.

## Frame measurements

The [baseline log](before/log.txt) and [revised log](after/log.txt) use Vulkan Forward+ on an RTX 4090, VSync off. Each static camera settles 190 frames before measuring 150 frames. The revised capture also waits for the ground after large cuts. Times are in milliseconds. Calls and rendered primitives are viewport counters, memory is in MiB. Values are baseline → revised.

| Camera | Mean | p95 | CPU | GPU | Calls | Primitives | Video | Textures |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| West approach | 1.72 → 1.78 | 2.25 → 2.37 | 0.57 → 0.65 | 1.18 → 1.32 | 675 → 697 | 951516 → 1047348 | 550 → 554 | 357 → 357 |
| Handrail | 1.44 → 1.79 | 1.52 → 2.26 | 0.56 → 0.67 | 0.90 → 0.91 | 672 → 699 | 903266 → 1007544 | 551 → 554 | 357 → 357 |
| Steps | 1.57 → 2.46 | 1.71 → 2.70 | 0.65 → 0.62 | 1.07 → 2.34 | 946 → 954 | 877276 → 982922 | 547 → 550 | 357 → 357 |
| Lookout | 1.78 → 2.90 | 1.88 → 5.66 | 0.81 → 1.22 | 1.07 → 1.04 | 1374 → 1346 | 1124316 → 1142651 | 549 → 552 | 357 → 357 |

Deployment took 7.810 s and 10.478 s. The HUD walk took 8.872 s to deploy and measured a maximum of 15.437 ms across its sampled blocks. These are single runs on a shared machine. Other captures ran concurrently and the final night launch took 46.404 s. Do not infer an isolated load-time cost or a lower-spec budget from them. The first live retest crashed in Vulkan with signal 11 while streaming grass after camera relocation. The repeat succeeded. The cause and reproducibility remain open. Long sessions, continuous vehicle traversal, other hardware and forced memory pressure need separate testing.

## Reproduction and rollback

[The route test](../../../tests/test_woodlands_features.gd) creates a raid with rain at 0.75. It checks both directions across the bridge and ford, the complete 539 m route in one walk, the climb from the shack, the first stretch from the southeast start, chart geometry, downhill UV direction, bridge drip, four starts, empty loot and extraction lists and the published Meadow Cabin PEDS High receiver. The [64 route checks](routes.txt) passed. The subsequent [80-check run](lanes.txt) also walked a continuous 227 m loop from the west delivery lane along Main Street and back by the east lane in the same rain. The earlier [four-suite run](isolated.txt) passed 580 checks before adding continuous traversal and five chart checks. The HUD walk independently crosses the bridge and ford with repositioning between them. Its timing log includes deployment.

The [regression excerpts](regression.txt) show 674 scripts compiled with zero failures. Including map availability yielded 1,886 checks with zero failures in the early pass. The later combined run reached 684 checks with one failure during concurrent rendering. Badlands exceeded its 30 s staging deadline and skipped the rest of that test. Both runs logged 18 ObjectDB instances and four resources remaining at exit. The smaller count reflects skipped coverage. An isolated rerun is needed to diagnose the timeout.

Run from the project root with Godot 4.7.2 on the path. Use separate output directories to retain each pass. Append rain, dusk or night to the static command to change conditions. The atlas requires Python 3, Pillow and NumPy.

```powershell
py tools/maps/woodlands/backcountry_atlas.py
godot --path . --disable-vsync --resolution 1280x720 res://tools/maps/woodlands/review.tscn -- "$PWD/temp/woods_clear" 1280x720 static cove backcountry
godot --path . --disable-vsync --resolution 1280x720 res://tools/maps/woodlands/review.tscn -- "$PWD/temp/woods_hud" 1280x720 live peds backcountry
$env:LH_SUITES = "woodlands_features"
$env:LH_TESTS = "backcountry"
godot --headless --path . --fixed-fps 60 res://tests/test_runner.tscn
$env:LH_TESTS = ""
$env:LH_SUITES = "woodlands_features,roads,day_cycle,field_os,map_availability"
godot --headless --path . --fixed-fps 60 res://tests/test_runner.tscn
```

Rollback is local. Remove the backcountry build call in [ZoneWoodlands](../../../scripts/world/zone_woodlands.gd) and the reach dispatch in [DemTerrain](../../../scripts/world/terrain/dem_terrain.gd). Revert the backcountry tests and review options together with their four site scripts, three shaders and associated UIDs. This returns the original channel rendering and backcountry cover without editing the survey data or saved games. Regenerate the register to remove the bridge entry.

The [quality checklist](../../AssetProduction/QUALITY_CHECKLIST.md) remains open for full regional review, wildlife and dynamic state coverage, additional hardware, co-op and streaming reliability. The separate distance_fade suite failed one of 22 checks on the first material of the shared chair. No shared chair, fade routine, protected scene or player animation was edited by this work.

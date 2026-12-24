# Walking the East Main review

The [downtown scene](../../../scenes/puas/downtown.tscn) starts a standalone practice raid on the [surveyed streets](Streets.md). The [review register](../../../data/puas/richmond/stage.json) controls which real lots are present. The [placement review](Downtown.md) records the design references and building comparisons. The production city and campaign links remain open.

## Play the assignment

Run the first command below with the imported project and its matching baked routes. The scene starts outside Deane Market. Progress lasts for one practice raid.

1. Open **FIELD OS → Operations** (F2 by default) to read the job. **Navigation** (M) shows the extraction point. The status stays unconfirmed until you inspect the radio to the left of Deane’s front entrance.
2. Head left along the shops, past Bell Bindery and Franklin Coil to Juniper Lunch. Stand behind the register, then use **Network** to download the Franklin service pass.
3. Return to Franklin. Send the release command from **Network** at the reader. Open the door by hand. At the dispatch terminal, copy the ground floor and loft plans.
4. Keep both files and the pass. Return to Deane. Hold the interaction key at the field radio, then stay in the painted circle for ten seconds. Watch for a stalker. Leaving the circle cancels departure. The radio can signal again.

The [assignment](../../../scripts/world/puas/city_mission.gd) uses a standing radio from the [existing foot extraction kit](../../../scripts/world/badlands/call_post.gd). The radio sits against the shopfront on a concrete base. The circular marks follow the grade of the brick pavement. The trigger, countdown, map entry and sounds come from the normal extraction point. The radio cabinet blocks movement and the navigation bake reserves its footprint. One ordinary stalker begins inside Deane Market. The practice session applies its result to the temporary profile, displays a recovery notice and closes. **Pause → Abandon raid** leaves early.

| Operations at insertion | Navigation before inspecting the radio |
|---|---|
| [![Briefing](runtime/mission/briefing.jpg)](runtime/mission/briefing.jpg) | [![Deane on the street map](runtime/mission/departure_map.jpg)](runtime/mission/departure_map.jpg) |

[Early signal refused](runtime/mission/radio_locked.jpg) · [Return instructions](runtime/mission/assignment_copied.jpg) · [Radio call](runtime/mission/radio_live.jpg) · [Holding the zone](runtime/mission/holding.jpg)

The [headless exercise](runtime/coil_mission.txt) covered 261.27 m and passed 414 checks. It confirmed that deleting the loft plan through the tablet locks the radio again. Copying a replacement from Franklin restored permission. The earlier [1920 × 1080 Forward+ run](runtime/mission/graphical.txt) on a GeForce RTX 4090 passed 453 checks including image writes. The stalker targeted the player, came within 5.52 m during departure and survived. The player stayed in the circle through the countdown. The two files changed from local to recovered after the raid. The log records the encounter distance. The two radio views show the player’s departure and HUD.

## Re-enter after settlement

Run `python -m tools.architecture.puas.route_suite --reentry` for the isolated two-raid exercise. The [first and second walks](runtime/profiling/coil_reentry.txt) passed 415 and 398 checks over 261.27 and 225.70 m. These 813 checks are separate from the main suite. Both raids start outside Deane. The normal practice launch still ends after one raid.

The [test harness](../../../scripts/world/puas/city_reentry.gd) saved the first result through Profile, removed that scene and its scratch files and restored the exact bytes into a second disposable file. It started a new physics space and navigation map. Reusing the previous map in an earlier trial stalled while Godot was publishing the detached regions. Keeping a reference to the previous world until the viewport accepted its replacement cleared a renderer error on teardown.

On the second admission, the old settlement had no effect. The service pass, two recovered sheets, Plan reader, chart and carried quantities survived the reload. Searches were fresh. The workshop was locked, its dispatch terminal unpowered and the market radio unavailable. The player used the recovered pass directly at Franklin, opened the door manually, deleted one sheet with confirmation and copied a replacement at dispatch. That fresh copy allowed another departure. The final reload showed two admissions and two extractions, with no second trip to Juniper.

The headless stalker used global random draws for its patrol and ambush. It sometimes remained too far from the radio in [one raid](runtime/before/guard.txt) and [on return](runtime/before/return_guard.txt). Looking away and walking extra steps at insertion did not produce a reliable approach. Seeding that regression with the local raid seed 1801 reproduced a [shove out of the circle](runtime/before/shove.txt) three times. The radio reverted to available. Both headless exercises now use normal movement to hold the circle and can signal again after an interruption. The retest recorded 0.69 m on the original visit and 10.72 m on return. Manual sessions and real-time timing runs retain their ordinary randomness. The recorded pair completed on the first call each time. The ordinary timing route still stands its ground. Real-time checks require the stalker to target the player and stalk or attack during the radio signal. Headless checks retain the 12 m close approach requirement. Both report closest range. The exercise grants no persistent access outside its disposable files.

## Reproduce a walk

Start from the repository root. The second command starts the same assignment outside Franklin Coil. The headless commands run individual checks.

```sh
flatpak run org.godotengine.Godot --path . res://scenes/puas/downtown.tscn -- puas-detail
flatpak run org.godotengine.Godot --path . res://scenes/puas/downtown.tscn -- city-start=main_1787 puas-detail
flatpak run org.godotengine.Godot --path . --headless --fixed-fps 60 --quit-after 17000 res://scenes/puas/downtown.tscn -- city-test city-street puas-detail
flatpak run org.godotengine.Godot --path . --headless --fixed-fps 60 --quit-after 17000 res://scenes/puas/downtown.tscn -- city-test city-start=main_1785 puas-detail
flatpak run org.godotengine.Godot --path . --headless --fixed-fps 60 --quit-after 17000 res://scenes/puas/downtown.tscn -- city-test city-start=main_1787 puas-detail
```

Replace the insertion ID to test another reachable entrance. `city-street` starts at Deane Market, walks the pavement past the shops, crosses the next navigation tile and returns to the market. `city-program` selects the [plan-driven route](../../../scripts/world/puas/city_route.gd) in place of the first three individually written walks. Subsequent properties use the plan-driven route by default. `puas-off`, `puas-low` and `puas-detail` select the PEDS tier.

Run the [route suite](../../../tools/architecture/puas/route_suite.py) on Linux to exercise every registered start and reject sealed addresses. It writes reports under `.godot`, isolates each run in a temporary user directory and verifies that a pre-existing profile file stays untouched. It rejects failed scripts, unmatched doors or storage views, and changes to the installed stage during a run.

```sh
python -m tools.architecture.puas.route_suite --jobs 3 --traverse --mission
python -m tools.architecture.puas.route_suite --tier puas-low main_1783 main_1793
```

For the graphical mission walk, use a fresh output directory and the same controls as the player. The test starts the mission at Deane and identifies Franklin as its target in the result.

```sh
flatpak run org.godotengine.Godot --path . --borderless --resolution 1920x1080 --position -5000,-5000 --fixed-fps 60 --disable-vsync --audio-driver Dummy --quit-after 22000 res://scenes/puas/downtown.tscn -- city-test city-mission city-start=main_1801 puas-detail "city-route=$PWD/.godot/deane-mission"
```

An admitted walk requires **CITY WALK PASS** and no script or route errors. For a sealed lot, the suite requires a single rejection for the requested address and no player registration. A frame limit alone can exit the engine without finishing a test. The Linux checkout reports missing optional native scav and latency upscaling libraries before the engine banner. Saved route excerpts start with the banner.

[The standalone raid](../../../scripts/world/puas/city_runtime.gd) refuses nested sessions. It starts a temporary profile, retains the original in-memory profile and restores the original destination during teardown. Interior test runs add a test beacon at the return point, apply the result twice and reload the temporary file to check single settlement. The market walk also inserts a test patrol. The mission test follows the full assignment to Deane and uses the same radio and encounter as manual play.

## Gameplay run on 20 properties

Godot 4.7.2 registered 88 reachable rooms, 39 search handles and 99 navigation tiles with 52,232 polygons. The 14 player routes covered 2,183.15 m and passed 4,101 checks. Six sealed starts refused admission. Headless synchronization took 127–173 ms on these runs. The count and timing change with the installed stage. These are startup measurements. Campaign integration and production frame times remain unverified. The two street walks and the assignment added 917 checks. The complete headless run passed 5,018 checks across 3,717.88 m of player movement, plus the six rejected starts.

| Walk | Distance | Checks | Coverage |
|---|---:|---:|---|
| [Deane Market and public pavement](runtime/main_1801.txt) | 219.18 m | 381 | 127.24 m pavement circuit, office, pantry, receiving, both door leaves, test patrol and return |
| [Juniper Lunch](runtime/main_1785.txt) | 95.01 m | 288 | Counter, both charts, eight rooms, ascent and descent, private office, kitchen and stock |
| [Franklin Coil](runtime/main_1787.txt) | 168.01 m | 365 | Denial, pass pickup, local release, reclosure, dispatch, winding bench, parts shelving, stairs and loft |
| [Ward Four Hall](runtime/main_1783.txt) | 88.82 m | 261 | Porch, cloakroom, hall, committee, archive, alternate route around the closed catalogue door and positioning module |
| [Rowan Remedies](runtime/main_1793.txt) | 110.09 m | 300 | Ten rooms across two floors, medicines, accounts, bathroom and 147.39 m detour around closed delivery |
| [Tidewater Mutual](runtime/main_1813.txt) | 207.46 m | 252 | Claims pass from Deane Market, ramp, lobby, operable archive door, two timed searches and return |
| [Orchard Court](runtime/n18_102.txt) | 118.17 m | 343 | Both stair flights and landings, living area, kitchen, bath, bedroom, office, repair room and four patrols |
| [Riverbend Pattern Works](runtime/n19_101.txt) | 484.69 m | 340 | Lease pass from Deane Market, reader, nine rooms over two floors, store cage, office, three searches and reclosure |
| [Fennel Tea Rooms](runtime/main_1791.txt) | 108.10 m | 270 | Tea room, public stair, club library, office, kitchen, washroom and stores |
| [Broadleaf Coffee](runtime/n18_cafe.txt) | 45.98 m | 210 | Coffee bar, kitchen, washroom, two searches and a sealed upper lease |
| [Ashby Outfitters](runtime/main_1821.txt) | 129.24 m | 279 | Loft workbench, tool storage, private office and west delivery door |
| [Hale Watch Repair](runtime/main_1795.txt) | 51.49 m | 218 | Front leaf, display and repair, timing room and three searches |
| [Canal Cycle Works](runtime/main_1809.txt) | 63.08 m | 248 | Workshop, machine room, receiving, three searches, rear lane and street leaves |
| [Porters’ Exchange](runtime/n18_hall.txt) | 293.83 m | 346 | Market pass, porch reader, public chamber, coat storage, offices and ledger archive |

The walks also check the [Bell Bindery](runtime/main_1799.txt), [Linden](runtime/main_1789.txt), [Harlan Optical](runtime/n18_arcade.txt), [Poe Studio](runtime/n18_studio.txt), [Laurel Cleaners](runtime/n18_116.txt) and [Fenwick Furnishings](runtime/main_1891.txt) closures. Each refuses insertion and has no registered till or inventory allocation. Across the 20 properties the player tests cast rays from outside 30 sealed entrances and check the centres of 85 blocked rooms for indoor shelter and nearby navigation surfaces. Full perimeter collision, all ballistic paths and all AI behaviours still need review.

The 14 walks cover 48 door transitions and 78 storage openings. Each source gets its ordinary table roll distributed among its search handles. The desk loot table can roll zero. It did so at Tidewater and Orchard Court. Their handles still required the normal search time. Reopening in third person never produced an additional stack. Other properties transferred the stacks listed in their individual logs.

## Separate Millrace Market trial

The first [private hall walk](runtime/profiling/millrace_gap.txt) exposed an 8 mm gap in the centre of the sealed double gate. The panel now has a weather strip and a continuous collider. The [repeat](runtime/profiling/millrace.txt) reached the market floor, stock, cart room, wash, dispatch and cold room. It passed 113 checks over 176.16 m with the upper leases closed. All three search points opened in both camera modes. The register supplied the floor plan.

Run `python -m tools.architecture.puas.city_study --key main_market`. In the study directory it prints, run `python -m tools.architecture.puas.route_suite --span main_market`. The optional [extended walk](runtime/profiling/millrace_span.txt) approaches a sealed service door from inside as well as probing from outside. For this test the player must reach at least 85% of the footprint along each axis. The 27 interior stops spanned 34.67 m by 27.18 m, or 89.17% and 91.18%. The full walk passed 116 checks over 187.01 m. One run on two low-priority CPU cores reported a Jolt worker backlog. The suite rejected that run and a second run completed cleanly.

The first compact trials found that a short search loop missed the far side of the front aisle. The span test now visits that end of the aisle if the route would otherwise fall short of 85%. The [compact plan](runtime/profiling/millrace_compact.txt) passed 96 checks over 105.59 m, covering 89.13% of the width and 87.93% of the depth. The [narrow plan](runtime/profiling/millrace_narrow.txt) passed 96 checks over 92.13 m, covering 87.42% and 85.98%. Each trial loaded its own building, support scene and navigation bake. Their checks are separate from the 20-lot totals.

## Cold rain at Deane Market

Add `city-rain` to the downtown launch to enter during a cold front. Run `python -m tools.architecture.puas.route_suite --conditions` for the [isolated rehearsal](runtime/weather/walk.txt). To repeat the six [player views](runtime/weather/gpu.txt), use a new output directory.

```sh
flatpak run org.godotengine.Godot --path . --borderless --resolution 1920x1080 --position -5000,-5000 --disable-vsync --fixed-fps 60 --audio-driver Dummy res://scenes/puas/downtown.tscn -- city-test city-start=main_1801 city-stream city-rain city-conditions puas-detail "city-route=$PWD/.godot/rain-views"
```

The [first test](runtime/weather/uncovered.txt) found enough exposure at all 88 room centres to emit rain. Sales received 0.028 against an emitter threshold of 0.02. The [local weather adapter](../../../scripts/world/puas/city_rain.gd) now distinguishes roof cover from air exchange. It also clips falling particles against the rooms and stairwells. The corrected run sampled 88 dry room centres, eight dry stairwells and full rain at 14 street insertions. These are point samples. The player walked 69.01 m at Deane.

| Player view | Air °C | Rain | Rain loop dB |
|---|---:|---:|---:|
| [Street](runtime/weather/street.jpg) | 3.24 | 0.70 | −17.1 |
| [Sales](runtime/weather/sales.jpg) | 5.85 | 0 | −26.1 |
| [Office](runtime/weather/office.jpg) | 5.85 | 0 | −26.1 |
| [Receiving, door closed](runtime/weather/service_closed.jpg) | 5.25 | 0 | −26.1 |
| [Receiving, door open](runtime/weather/service_open.jpg) | 5.25 | 0 | −26.1 |
| [Delivery apron](runtime/weather/apron.jpg) | 3.25 | 0.70 | −17.1 |

The first render showed a [square breath particle](runtime/weather/breath_before.jpg) in front of the open door. A radial opacity mask softens the same particle in the repeat. Opening the staff door lowered the target office temperature by 0.25 °C. The air itself cooled by less than 0.001 °C in the first reading. Closing the door reversed the target change. Wetness rose outdoors and fell under cover.

Four operations of the staff and service doors each played one spatial cue and changed the navigation link and air exchange. An infected listener in the office investigated the staff door both times. For the quieter test, a fresh listener stayed still while the player published a single crouch footstep using the normal surface and load calculation. At 3.71–3.76 m within a 5.70 m hearing radius, the listener responded only while the staff door was open. The adjacent wall blocked the sight ray throughout.

The graphical run checked live emitters and loop settings with dummy audio. It does not establish a listening mix. Player audio still uses the existing spatial attenuation and shared reverb. AI occlusion is a separate weak-signal check. Per-material transmission and room-specific reverb remain unverified. The player rain emitter stops indoors, including when looking outward through a door. Snow, long storms, roof edges and all entrances in motion remain open checks.

## PEDS weather and impacts

The [first contact test](runtime/weather/contact_before.txt) showed a collision on the shop masonry with a zero shader impact. Each static wall body is a sibling of the weather mesh. Walking up its parent chain missed the receiver. The [parcel binding](../../../scripts/world/puas/city_bindings.gd) now assigns the masonry body to the same shell targets. The [repeat](runtime/weather/contact_after.txt) reported the point in world metres and a weight of one. The shared add-on, colliders and hit resolution are unchanged.

Run `python -m tools.architecture.puas.route_suite --conditions --tier puas-detail` and repeat with each tier below. The suite adds `city-contact` to the wet walk. After returning to the street the player test fires one game projectile at Deane's brick plinth. Actor damage is disabled. The live contact point must reach only Deane's material and rain must reach all enabled receivers. A disabled receiver must leave the collision intact. These checks read shader inputs and the emitted impact. The damage mark's appearance still needs visual review.

| Tier | Checks | Receivers | Wet material bindings | Contact | Shells marked |
|---|---:|---:|---:|---:|---:|
| [puas-detail](runtime/weather/detail.txt) | 342 | 20 | 47 | 1 | 1 |
| [puas-low](runtime/weather/low.txt) | 342 | 20 | 47 | 1 | 1 |
| [puas-off](runtime/weather/off.txt) | 275 | 0 | 0 | 1 | 0 |

The suite rejected two CPU-restricted runs with a [Jolt worker warning](runtime/weather/jolt.txt). The linked repeats completed cleanly. These were functional trials. Frame time, impact persistence across reload and cumulative surface damage remain separate checks.

## Across East Main

`--traverse` adds two pedestrian runs. Both start outside Deane and walk to the North 18th Street junction. From there they follow the surveyed road line to the last sampled point at least six metres inside each cordon. The player walks by normal input and checks the ground, route and outdoor state along the way. These walks do not enter a shop or signal extraction.

| Direction | Distance | Checks | Tiles sampled | Elevations | Final distance inside |
|---|---:|---:|---:|---:|---:|
| [West](runtime/main_west.txt) | 977.67 m | 322 | 16 | 5.63–31.05 m | 8.93 m |
| [East](runtime/main_east.txt) | 295.79 m | 181 | 4 | 8.79–15.41 m | 23.73 m |

Both runs include the same approach to the junction. This checks continuous travel over the street grade. Undeveloped lots along the route remain open work.

## Street and stair patrols

Run the Orchard Court test with `city-patrol` to add four normal stalkers. The suite includes it. The patrols receive a pair of goals. They use the raid's ordinary movement and route queries. The Juniper-to-Deane leg covered 62.49 m. Deane to Tidewater and back ran as two independent patrols of 63.19 m and 62.94 m. All three crossed a 96 m tile boundary and reached their destination within a metre. The indoor actor completed a 24.42 m round trip between the two floors, crossing the half landing twice. The longest displacement was 97 mm in one physics tick. The checks cover these four routes without combat or an alert.

For an instrumented repeat, run the command below. The [timed stalkers](../../../scripts/world/puas/city_actor.gd) use the same patrols and call the original behaviour. The ordinary suite leaves those timers off.

```sh
flatpak run org.godotengine.Godot --path . --headless --fixed-fps 60 --quit-after 17000 res://scenes/puas/downtown.tscn -- city-test city-start=n18_102 city-patrol city-ai-profile puas-detail
```

The four actors together averaged 0.270 ms per physics tick and 0.191 ms for poses per process frame across [3,391 ticks](runtime/profiling/patrols.txt). Physics included 0.070 ms for route updates and 0.015 ms for perception. The profiler recorded 381 route updates, with median times of 517–611 µs per actor. The log lists the call count, total, median, 95th percentile and maximum. All time values are in microseconds. These headless samples ran during other route tests. GPU costs and larger groups of alerted actors remain unmeasured.

## Obtain service access

The separate Franklin route starts without a briefing. At Franklin Coil, try the locked door and read the entrance hint. Enter **FIELD OS → Network** near the reader. The release command points to Juniper Lunch. Walk next door and go behind the service counter on the left. In Network, download **Franklin Coil / Service pass**. Return to the Franklin reader, send the release command, close FIELD OS and use the physical door.

| Locked | Opened with the transferred pass |
|---|---|
| [![Locked threshold](runtime/franklin/locked_threshold.jpg)](runtime/franklin/locked_threshold.jpg) | [![Same camera after release and manual opening](runtime/franklin/open_threshold.jpg)](runtime/franklin/open_threshold.jpg) |

[Denied command](runtime/franklin/reader_denied.jpg) · [Public register](runtime/franklin/service_pass.jpg) · [Accepted command](runtime/franklin/reader_release.jpg) · [Reader](runtime/franklin/open_reader.jpg) · [Player view](runtime/franklin/entry_opened.jpg)

The [access rules](../../../scripts/world/puas/city_access.gd) use the normal FIELD OS credential level, station, sector, range, power and delayed command checks. Releasing the latch leaves the leaf shut. Manual opening moves the collider, emits the door stimulus, changes air exchange and enables the navigation link when the panel clears. The release lasts for this raid. Closing the door leaves the latch released so an occupant can get out. A new standalone run starts locked and offers the pass again.

The till at Deane Market issues the other three passes for Tidewater Mutual, Riverbend Pattern Works and Porters’ Exchange. The player walks check denial, travel to the assigned till, download, return, release and physical access. A separate [gallery helper](../../../scripts/world/puas/plate_access.gd) moves the hidden observer between the same register and reader to photograph an open entrance. It requires a disposable capture session and restores the observer afterwards.

The [issuer trial](runtime/credentials/README.md) moved the claims pass to Canal Cycle in an isolated two-building project and repeated all four original routes on a copy of the 20-lot stage. The practice assignment and deployed passes remain unchanged.

[Dispatch](runtime/franklin/open_intake.jpg) · [Winding bench](runtime/franklin/open_armature.jpg) · [Parts](runtime/franklin/open_parts.jpg) · [Contracts](runtime/franklin/open_contracts.jpg) · [Search](runtime/franklin/winding_search.jpg) · [Third-person reopen](runtime/franklin/winding_reopen.jpg)

The player can download the Plan reader and surveyed sheets at the dispatch terminal after release. Compare the [street map](runtime/franklin/street_map.jpg), [ground floor](runtime/franklin/register_plan.jpg) and [shorter loft](runtime/franklin/register_loft.jpg). A station fix belongs to its own storey and requires a compatible positioning module. The test uses the starter equipment.

After the service pass arrives, open **FIELD OS → Operations**. The [local assignment](runtime/franklin/assignment_open.jpg) can be tracked. The red banner records the earlier denied command at the locked reader. At dispatch, copy both sheets. [Operations shows 2/2](runtime/franklin/assignment_copied.jpg) and the known location. In the [twelve-property graphical repeat](runtime/franklin/assignment.txt) the files changed from local copies to recovered after test extraction and profile reload. The 303 checks cover the assignment, access, searches and return. The assignment reads the files held by FIELD OS. There is no campaign reward or permanent unlock.

The [earlier graphical walk](runtime/franklin/gameplay.txt) passed 278 checks on a GeForce RTX 4090 using Forward+ at 1920 × 1080. Supply a fresh absolute output directory to repeat it. The matched inspection views hide the HUD and freeze the player at the threshold. The walk resumes from the same stance. FIELD OS and storage images use the gameplay cameras.

```sh
flatpak run org.godotengine.Godot --path . --borderless --resolution 1920x1080 --position -5000,-5000 --fixed-fps 60 --disable-vsync --audio-driver Dummy --quit-after 17000 res://scenes/puas/downtown.tscn -- city-test city-start=main_1787 puas-detail "city-route=$PWD/.godot/coil-walk"
```

## Corrections observed in play

- A 52 mm shutter stopped the player while the 200 mm navigation raster left a path through the bay. The baker now cuts the full sealed threshold. The approach stayed disconnected until the service door opened.
- Tidewater's archive door swung over the initial search position. The second shelf provided usable clearance. A 160 mm partition also fell between grid samples, so the navigation baker now preserves a continuous projected barrier across oblique walls.
- The first closing stance sat inside the 1.35 m leaf's sweep. Moving clear of the arc allowed both closures without displacing the player.
- The shortest navigation path grazed the counter at Juniper. The automatic walk now checks a standing capsule against live furniture and door panels while steering between portal and storage positions.
- Height-limited room volumes lost shelter inside the stair flight. The stairwell now continues the lower enclosure only within the stair opening. Tests check floor contact and shelter during ascent and descent.
- At Orchard Court, a door check sometimes saw the previous route while Godot published the changed navigation map. It now waits for a new map iteration before checking the connection. A stalker also turned too early and caught on the rail. Extra navigation clearance at the newels kept its turn on the half landing in both directions.
- Riverbend originally marked doors on the blocked floors as operable and used two unsupported storage roles. The new schedule seals those openings and uses existing loot roles. The bake now rejects invalid search plans before compiling sheets or routes. The closing test aims closer to the hinge so the wide open panel is within reach.
- Continuous slabs left isolated navigation surfaces in seven closed rooms. The baker now cuts out the blocked areas at their own floor height and leaves playable rooms above and below intact. The player tests check every blocked room centre.
- A street tree caught the player on the way from Porters’ Exchange to Deane Market. The pass walk now joins the centreline opposite the entrance and follows the surveyed junction on both legs. A long shortcut still caught the curb after a change to the navigation mesh. Sampling the centreline every four metres kept the walk on the intended route. Inside the Exchange, moving the clerk's chair to the back cleared the passage to the ledger cabinet.
- An automatic route from Deane to Tidewater caught a streetlight. A wider projected clearance around narrow sidewalk posts corrected the route. One stalker still stopped at a 90 mm curb. Only during contact with an inclined street edge, the capsule now accepts up to 54° in place of its usual 46°. The map's walkable slope and indoor actors retain their ordinary settings.

## Interior streaming

With matching support scenes installed, run `python -m tools.architecture.puas.route_suite --cycle --jobs 2`. This selects `city-test city-stream city-profile city-cycle` on two dedicated walks. The [return check](../../../scripts/world/puas/city_cycle.gd) moves an inspection camera to the west end of East Main. The player remains outside the shop. The camera returns to the same player after all the current interior layers unload.

| Walk | Visible nodes restored at the shop | Loaded interiors before / away / back | Longest update on forced return | Checks |
|---|---:|---:|---:|---:|
| [Deane](runtime/profiling/deane_repeat.txt) | 113 | 14 / 0 / 13 | 144.87 ms | 384 |
| [Franklin](runtime/profiling/franklin_repeat.txt) | 66 | 12 / 0 / 9 | 92.05 ms | 421 |

The new layers had the original transforms, visibility and bounds. Across the district, the identities of 494 solid bodies, 62 interaction targets with their colliders, 39 storage objects, 23 doors and 18 FIELD OS stations were unchanged. Both players retained their stacks, files and private raid admission. The player reopened Deane’s office and Franklin’s released gate, searched the respective ledger and winding drawers again and closed the doors. Neither empty drawer charged search time or generated more loot. Each use opened exactly one inventory.

The first [Deane](runtime/profiling/deane_stream.txt) and [Franklin](runtime/profiling/franklin_stream.txt) trials also passed. The timings include immediate construction of all nearby layers when the camera jumped back. Both cases ran in parallel with the main headless suite during the repeat. Normal streaming starts farther away and works across multiple frames. An abrupt camera jump could still cause a visible pause. These figures do not establish a frame budget for walking or driving.

[Exterior streaming](runtime/Skyline.md) adds an optional local cache and a 6 m/s return to those two walks. The study includes 20 matched camera pairs, mesh memory counts and an unresolved pause on abrupt camera jumps.

## Performance checks

Use `python -m tools.architecture.puas.route_suite --profile main_1801` for isolated timings. [The 17-property run](runtime/profiling/paths.txt) used 48 calls per query at each door state. The same receiving-to-sales endpoints were also tested against an unindexed copy of the game's route helper. The public street sample runs from Tidewater to Juniper. Times are medians in microseconds. The log includes the 95th percentiles.

| Deane office | Nearest point | Receiving | Full map | Street | Focus ray | Visited | Thermal |
|---|---:|---:|---:|---:|---:|---:|---:|
| Shut | 37 | 286 | 3,060 | 485 | 5 | 2 | 2 |
| Open | 35 | 293 | 3,103 | 496 | 4 | 2 | 2 |
| Shut again | 37 | 283 | 3,075 | 482 | 5 | 2 | 2 |

Changing a link invalidated the original tile lookup. The downtown adapter refreshes the lookup after publication. Filtering by region alone could miss the short path through an open delivery entrance. Where a live link could shorten the route, the adapter rechecks it on the full map. Opening the delivery leaf produced a 1.89 m crossing. Closing it restored the 33.96 m street detour.

With 20 properties, [opening Deane’s office](runtime/profiling/deane_stream.txt) raised the median cross-street query time from 588 to 2,204 µs. The office has a single doorway, so the extra search for a shortcut through it could never succeed. The [route adapter](../../../scripts/world/puas/city_nav.gd) now checks connected rooms, stairs and street openings before scheduling that extra search. It keeps the door itself available to the pathfinder. The [repeat](runtime/profiling/deane_return.txt) measured 701 µs closed, 711 µs open and 1,022 µs closed again under concurrent test load. All 92 points on the route matched the full map within 50 mm in each state. Opening the delivery entrance shortened the 35.06 m detour to 1.90 m. Closing it restored the detour.

The 17-property process reached the player in 3.378 s, including 113 ms of navigation setup. The 99 tiles, 3,058 collision shapes, rooms and storage stayed resident. The renderer culls the detailed fittings by distance. These timings do not establish a memory budget or prove streaming at 200 buildings.

The [20-property shadow study](runtime/Shadows.md) separates visible geometry from local shadow work after a survey camera returns to street level. It includes matched daylight views and the optional `city-near-shadows` test.

Two earlier rendering comparisons use the same camera, time and High preset for each pair. Neither experiment runs by default.

* Fifteen properties with [ordinary rendering](runtime/profiling/masonry_off.json) and [`city-occlusion`](runtime/profiling/masonry_on.json). The latter adds one occluder per lot from inset portions of the opaque concrete wall and slab shapes. Six of seven views issued fewer calls. The survey stayed even. These short 12-frame samples showed higher rendering CPU cost with the extra geometry. No sustained improvement was established.
* Seventeen properties with [ordinary lamps](runtime/profiling/lamps_off.json) and [`city-light-range`](runtime/profiling/lamps_on.json). The latter fades nearby lamps at a distance, keeping their normal range at close quarters. With 600 frames per view, the corner and shop floor means fell from 8.56 and 7.31 ms to 7.71 and 6.87 ms. Receiving rose from 4.09 to 5.81 ms. Draw calls and primitive counts stayed identical. This does not show a consistent gain.

## Isolated gameplay studies

The [scarcity study](runtime/Scarcity.md) compares River Bend stock with the Richmond proposal and walks both a stocked and a withheld allocation. The [emergency release study](runtime/Backup.md) tests a local backup circuit and a credential fallback after fuel exhaustion. These opt-in studies preserve the installed inventory and entry routes.

## East Franklin regression

See the [54 route records and additional checks](downtown/reviews/51/runtime/deployment.json), [credential at Garnet](downtown/reviews/51/runtime/s13_garnet.txt), [coil assignment](downtown/reviews/51/runtime/coil_mission.txt), [reloaded assignment](downtown/reviews/51/runtime/profiling/coil_reentry.txt) and [pressure test](downtown/reviews/51/pressure.json). The [measured frame intervals](downtown/performance/51/contact/README.md) separate the scripted pursuit from the free street walk and from the fixed views.

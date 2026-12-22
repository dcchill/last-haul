# Raid world events

The [raid](../../scripts/raid/raid.gd) starts one host [director](../../scripts/events/director.gd) after insertion on Woodlands, Everglades, Whiteout and Badlands. Empty raids and cleared Whiteout skip it. Headless fixtures opt in with `conditions.world_events = true`. The [deployment report](../Replayability/Events.md) covers FIELD OS leads, regional memory and career settlement.

## Authoring and reproduction

The [pool](../../data/world_events.json) contains 56 definitions. Each row selects an operation, intensity, lifetime in seconds, cooldown in seconds, map weights in the declared map order, and a live site requirement. A zero weight excludes that map. Each tier specifies its selection probability, concurrent cost and cooldown. The ambient, minor, major and exceptional probabilities are 57%, 31%, 10.5% and 1.5% before filtering. The first attempt falls between 22 and 74 seconds. Later attempts are spaced 33 to 83 seconds apart. A 31 percent quiet roll, cooldowns, unmet requirements and resource limits can all leave the world quiet. One raid has up to four simultaneous events and eight cost units. Personnel, security units, helicopter deployments and convoys have separate finite budgets.

The director draws a spread of up to twelve regions across the map plus active regions and recent evidence. It refreshes participating regions during a job. Debug inspection can scan the entire map. The native AI owns group utility, travel, morale, abstract encounters and item choice. The director offers temporary objectives through the [native group scorer](../../native/src/core/groups.cpp). Other decisions can win. Drifter events use [existing slots and horde memory](../../scripts/ai/drifters/population.gd). Groups can split or merge. Death removes the slot from live membership. The raid retains damage, bodies and transferred inventory after the originating event expires.

Use the existing developer console. Region numbers are native region IDs for the current raid. Manual starts bypass the pacing timer and repeat cooldown, keeping geographic, resource, dependency and safety checks.

| Command | Use |
| --- | --- |
| `playevent` | Start a flyover ahead of the player. Close the debug console with the backtick key to resume time |
| `playevent insert` or `events play insert` | Try nearby landing sites in distance order. The console reports the location and distance |
| `events play flare 15` | Limit the test to region 15. All normal map, budget and safety checks still apply |
| `events list` | Check map weights, requirements, cooldowns and eligible site counts |
| `events reports` | Inspect regional pressure, issued reports, eligible draws, automatic starts and outcomes in this deployment |
| `events regions` | Look up site names, positions and stable IDs |
| `events inspect containment_strike` | Inspect dependency and eligible region IDs |
| `events start insert` | Ask for a validated landing site |
| `events start sweep 15` | Request a specific region, if eligible |
| `events status` | Inspect the seed, roll count, costs, populations, members, representations, recent resolutions and Redline assessment |
| `events stop 2` | Interrupt a job by serial number |
| `events disable exceptional`, `events enable exceptional` | Change a tier or category for future rolls |
| `events tune formation 2 420` | Change the current map weight and cooldown for future starts |
| `events seed 351` | Reset the director random stream for subsequent draws |

For a replay start with the same map, raid conditions, population, raid seed and simulation inputs. The console seed does not rewind elapsed time, prior costs, combat, player movement or engine physics. [Operations](../../scripts/events/operations.gd), [flights](../../scripts/events/flights.gd) and [weather and effects](../../scripts/events/effects.gd) contain the behavior for each family. Additional behaviors need a handler as well as a pool entry.

## World rules

* Woodlands has streamed terrain. A road graph uses the graded splines to connect abstract groups. Three small scav groups can join at deployment away from the insertion. The physical path fallback samples local ground and rejects steep or wet segments. It can stall on obstacles. The convoy follows road splines and releases vehicles to normal physics on stopping. The escort deploys at the halt. There is no traffic planner or seated crew animation. Scavs can search an accessible vehicle but cannot drive it away.
* Everglades uses the existing navigable building and yard records. Whiteout uses its installed security controllers and their secondary shutters, retaining gate obstruction checks. The SD-4 and wheeled rover deploy out of sight, have finite health, and stay in the raid when disabled. Whiteout has no event helicopters, road convoys or strikes.
* [Redline's campaign stance](../Lore/JCC_AND_REDLINE.md#redline) is hostile to outsiders at every HELIX level. The following describes the **current build** pending [migration](../Lore/JCC_INTEGRATION.md#implementation-sequence).
* A Redline observation depends on visible symptoms, short-range thermal evidence, an audible cough or a witnessed restricted-area intrusion. A player can back away before the hostile threshold. Direct aggression sets a raid-wide alert shared by the native simulation, legacy operators and aircraft. This is a shared faction decision. Individuals still use their own perception and memory.
* A containment strike requires a live concentration. Other strike variants need a battle or a compromised facility. An approach triggers a local siren and urgent FIELD traffic. The operation rechecks the danger area, warning duration and underlying conditions before impact. [Explosion](../../scripts/combat/explosion.gd) handles physical victims. Only abstract records are processed separately. Smoke decays and a scorch remains. There are no event reward containers.
* Event helicopters and fixed-wing aircraft follow controlled trajectories. Reconnaissance support shares contacts. A landing creates the squad through the raid's ordinary inventory and activation paths. A successful medical pickup retires the evacuated identity. An interrupted withdrawal leaves survivors in the simulation. The director never adds replacement Drifters.

## Aircraft and sound sources

The [exporter](../../tools/events/export_falcon.py) expects the player-supplied `Sketchfab_2022_02_28_12_38_46.blend` in the source directory beside the textures directory. Run Blender in the project root with factory startup, auto-execution disabled and the source opened in background mode. Pass the exporter with `-P`. The optional review flag expects the Blender expert audit and review modules on the Python path.

The [import](../../assets/events/redline.glb) uses the supplied panels, pilot and normal texture. A matte seat replaces the missing seat map. The airframe was centered, joined and scaled to 15 m long, 9.58 m wide and 4.64 m high. The canopy is smoked, and a muted red fin identifies the faction. Five coincident reverse faces were removed. The Blender delivery audit passed at 4,499 triangles with warnings about eight folded seam edges, 164 shared edges and four touching faces. Godot imports tangents, LODs and a shadow mesh. The source folder supplied no license record. Verify redistribution rights before shipping this asset.

[Speech generation](../../tools/events/audio.ps1) uses the project's offline System.Speech workflow and [radio catalogue](../../data/radio.json). [Turbine and siren](../../tools/events/sounds.py) use synthesized audio. The rover has a bevelled orange service cover, recessed optics, vent slots and individual tread blocks. The service edges and lower chassis are the handling and dirt contact areas. Its finish uses the existing Eidolon material palette. No new inventory item or pickup uses these visuals.

## Verification

Run `python -m SCons -j12 target=template_debug core_tests=yes` in the native directory after the existing godot-cpp bootstrap. Rebuild the extension for each shipping target. The repository includes the Windows debug binary. Open Godot 4.7.2 or run its headless import before the first test.

* [Event suite](../../tests/test_world_events.gd) runs with `LH_SUITES=world_events` and `res://tests/test_runner.tscn`. It covers actual raid insertion, seeded selection and budget rejection, weather, patrols, landing and departure, cancellation and impact, map exclusions, security and Redline assessment. Flight time is advanced for phase tests. A test-only horde at a chosen location exercises the exceptional dependency.
* [Encounter fixture](../../tools/events/encounter.tscn) runs headless at fixed 60 Hz. It relocates a live horde in a disposable raid and checks for casualties and ownership continuity.
* [Visual review](../../tools/events/review.tscn) uses a Vulkan window. The camera is staged, the player mesh hidden, and the robot closeups use a fill light. It saves the captures and fixed-view performance samples to `.tmp`. These views do not change gameplay cameras.

## Godot review on 16 December 2026

Godot 4.7.2, Forward+ Vulkan, Intel Iris Xe, 1280 × 720, VSync off. Each row has 40 frames of warm-up and 90 sampled frame intervals. Draw calls and primitives are viewport totals at capture. Click through for the original frames.

| Woodlands view | Median ms | p95 ms | Calls | Primitives |
| --- | ---: | ---: | ---: | ---: |
| [Sky before formation](baseline.jpg) | 12.87 | 15.02 | 522 | 245,108 |
| [Approaching formation](approach.jpg) | 13.36 | 14.83 | 527 | 250,160 |
| [Redline fin and panels](airframe.jpg) | 9.40 | 11.46 | 723 | 222,898 |
| [Passing below the wing](underside.jpg) | 8.72 | 11.28 | 578 | 169,413 |
| [Rover on approach](Rover-approach.jpg) | 13.32 | 14.34 | 609 | 383,940 |
| [Rover close view](Rover.jpg) | 13.55 | 15.26 | 559 | 343,146 |
| [SD-4 on approach](SD-4-approach.jpg) | 13.47 | 16.36 | 627 | 379,768 |
| [SD-4 close view](SD-4.jpg) | 13.36 | 14.04 | 585 | 340,324 |
| [Road before touchdown](road.jpg) | 12.18 | 34.67 | 874 | 287,588 |
| [Touchdown with two passengers deployed](landing.jpg) | 12.80 | 15.29 | 1,043 | 347,076 |

The formation added five draws and about 0.49 ms to the median in the sky view. The road gained 169 draws and 0.62 ms at the median after landing. Moving the observer across the valley triggered an initial 35.69 ms median and 47.19 ms p95 while streaming. Even the subsequent empty-road sample had a long tail. Scene streaming, ongoing simulation and other tests on this host make the differences approximate. These samples do not establish sustained performance in a complete raid. The review uses Woodlands as an asset stage for the machines. Their live deployments are restricted to Everglades and Whiteout.

## Simulation review

The pool permits 38 definitions in Woodlands, 47 in Everglades and 32 in Whiteout before checking site conditions and budgets. Each map produced at least two independently selected operations during the accelerated seeded run. Woodlands retains its exploration-only traversal rules.

The latest high-population fixture ran 900 fixed physics ticks with 205 existing Drifters in 25 groups, six scavs and two inserted operators. An overrun and low pass could overlap the insertion. The budget refused another flare. Eight Drifters died and the ordered list of all 205 identities stayed intact. Surviving participants kept the same inventory objects and health through physical activation and return to abstract simulation. A scav respected a locked container and moved the original watch when unlocked. FIELD OS accepted an urgent message and rejected the immediate duplicate. The ordinary raid result builder counted carried loot on extraction and omitted it on death.

The headless median, p95 and p99 physics intervals were 7.57, 11.00 and 15.56 ms. The most expensive sampled director update was 1.40 ms, excluding per-frame flight, patrol and rendering costs. Earlier runs with concurrent workloads had p95 physics intervals up to 33.47 ms. These numbers cover a short forced encounter. The isolated native scheduler test simulated 200 records for 30 minutes, with a 0.036 ms median and a 0.394 ms p99 on its last run. It excludes the scene, navigation queries and rendering.

| Active region refresh, 30 samples | Median ms | p95 ms | Maximum ms |
| --- | ---: | ---: | ---: |
| Woodlands | 0.191 | 0.397 | 0.437 |
| Everglades | 0.383 | 0.518 | 0.549 |
| Whiteout | 0.480 | 0.787 | 1.038 |

The Windows debug run compiled 518 game and test scripts. The combined world events, Redline, developer console and rocket run passed 342 checks. The final native core run passed 1,997 checks. The later door-placement adjustment was verified in the rendered landing and encounter fixture. The latest encounter run also included the concurrent aircraft-noise changes to Drifters. The combined suite had already started when these changes landed.

An earlier broad regression run stopped after four movement and foot-placement assertions in three scav tests failed under native AI. Those tests exercise legacy AI state. The three tests and the extraction/death flow passed 22 checks with `LH_LEGACY_SCAVS=1`. The full regression suite has not passed under native AI. The existing navigation mesh generation still emits edge merge warnings. Longer live raids, rare combinations, radio intelligibility, release builds and other hardware remain unverified.

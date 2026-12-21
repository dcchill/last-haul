# Drifter production ledger

[EHIS implementation, benchmark results and rollout status](EHIS/README.md)

[144 decisions](decisions.md) / [Quality gate](../AssetProduction/QUALITY_CHECKLIST.md)

## Phase 0

Working tree at 268f0921 with pre-existing scav, loot, UI and Woodlands edits. Godot 4.7.2 Forward+, Jolt. Compare two raid 1 deployments per map at day 09:30, High 1080p native, VSync off, insertion view, 120 warm physics ticks, 300 post-draw intervals, shared gunshot at frame 30. Use the full HUD, machines, native scav director and default vehicle eligibility. The project goal is 16.67 ms. The first Perimeter sample on Iris Xe was GPU bound at 25.11 ms mean and 26.52 ms p95. Aim for less than 1.67 ms mean incremental horde CPU per physics tick and report p95 drift over 10% separately. Never reduce population to pass.

Raid owns insertion, navigation sync and teardown. Keep the special infected on their existing AI. The native director reads Raid.infected and publishes offscreen gunshots through Stimuli. Route pool retirement through its actor map. Reuse Infected hitboxes, skin and ragdoll, DamageInfo, PlayerCondition, Vehicle.take_melee, DPM, ItemStack and specimen harvesting. Keep bio_adrenal and career credit. Use the existing map spawn markers and extracts. Woodlands has DEM collision and no baked mesh, extracts or prior population. Keep map selection intact. Existing overlapping nav edges logged before changes. See also [historical failures](../Woodlands/station07/README.md#checks).

## Implementation status

This is a playable development build. Of 144 decisions, 52 have direct verification, 80 have an implementation with checks outstanding and 12 have known acceptance gaps. All 12 deployment samples conserved their initialized populations. The 1.67 ms mean manager budget held at insertion on all six maps. Dense crowds and the 16.67 ms frame goal still miss. See the [144 decisions](decisions.md), [paired measurements](measurements.md), [asset provenance](../../assets/infected/drifter/CREDITS.md) and [tuning data](../../data/drifters.json).

| Phase | Evidence | Remaining work |
|---|---|---|
| 1. Authority | [Logic harness](../../tools/drifters/logic.gd) exercises singletons, callback rejection, chain unions, spatial splits, memory timeout, sealing, repeat death, resets and all four counts. | Longer raids with heavy simultaneous event traffic. |
| 2. Travel and representation | Packed state, four tiers, shared paths, simplified ray and injury round trip. | Validate thin doors, stairs, separated floors, tail path recovery, repeated mesh invalidation, high-speed turns and scope reveals on every map. |
| 3. Contact | [Field checks](measurements/checks.txt) include armor wear, grab cancellation, a grounded attack, car door and glass, exposure, pressure, two death paths, settlement, search and expiry. | The test explicitly places subjects, triggers some contacts, sets tiers and advances the clock. It does not prove naturally timed contacts in a moving crowd. Submersion and a wall interrupt were checked. Driving and native inventory transfer need longer play. |
| 4. Ecology | Six data profiles. Paired deployments on all six maps. Seeded placement uses settlement regions, migration areas and extracts. | Terminal and Eidolon have deployment checks only. Woodlands is a terrain survey with no navigation bake or extracts. |
| 5. Performance | See [measurements](measurements.md). Repeated counts, real insertions and a separate visible crowd sweep. | Frame and manager budget misses, main-thread profiling and a long leak test. |
| 6. Presentation | Eight generated skinned outfits and eight simplified counterparts, shader wear, timed gait and pose overrides, recorded cue variants, three revised field notes. | Close details, outfit repetition, injury transitions, varied lighting and audio mix require review. |
| 7. Regression | Godot ran the project and fixtures on Windows. Build and suite results below. | No installed Windows debug or release templates and no custom template in the preset. A standalone executable was not certified. |

## Where to make changes

- [Raid](../../scripts/raid/raid.gd) creates a director after authored special enemies and scav priming. It still consumes the historical marker selection and facing draws. The existing zone selector, weather generation and special brains are unchanged. The public infected list is a list of physical actors. Use the population for living counts.
- [Population](../../scripts/ai/drifters/population.gd) keeps immutable, raid-local IDs derived from the seed and a serial. A killed slot becomes a tombstone for the rest of the deployment. Group ID zero means dead. No method accepts a new member once initialization seals. Group membership, health, appearance seed, injury and timers stay outside the bodies.
- [Director](../../scripts/ai/drifters/director.gd) owns the fixed-step schedule, conversion queue, performance counters, voice pool, impact and corpse lifetime. Each horde has a target, up to five recent observations, a 16-second confidence scale and local clusters. Cell size is 2.5 m, contact radius 2.4 m. Connected pairs union by ascending group ID. A split moves whole clusters and defers further splits briefly. Replay the same placement with the same map data and raid seed. Worker completion and physics do not promise bit-identical combat.
- [Habitat](../../scripts/ai/drifters/habitat.gd) uses the available scav region graph and [routes](../../scripts/ai/drifters/routes.gd) coalesces asynchronous NavigationServer queries by horde and generation. Teardown joins workers. Main-thread obstruction and contact tests remain. Terrain-only travel relies on height and collision checks. Navigation quality varies with the bake.
- [Encounters](../../scripts/ai/drifters/encounters.gd) receives world sounds, rotates group sight checks and checks physical contact before damage. Only live player and scav targets qualify. The native director keeps control of scav inventory and death. Distant record exchanges are approximate. Brutes and Stalkers still respond to existing stimuli independently.
- [Full body](../../scripts/ai/drifters/proxy.gd) and [distant body](../../scripts/ai/drifters/distant.gd) expose normal hit APIs. No standalone Drifter decision loop runs on a proxy. Switches rebind by slot. Dormant, visibly wounded and fallen individuals retain articulation while physical. A missing limb hides at the joint and loses its query layer. One local impact is retained. Further hits can replace that mark.
- Gameplay changes are confined to the existing armor helper, a shared scav health constant, scav target cleanup, stable vehicle contact IDs and player pressure and grab modifiers. Search uses the existing harvest interaction. Each death has a deterministic occupational item roll in addition to specimen recovery. Expiration cancels an in-progress hold. Remote deaths keep a tombstone and can appear as a settled body during the same lifetime.
- Forty-three map scenes, MapSpawn defaults, Whiteout population and affected authoring scripts use drifter. Old runner markers resolve to the same habitat. [HELIX progression](../../scripts/helix/helix_progression.gd) reads both kill keys and keeps the old save intact. Existing specimen IDs, original recordings and old isolated Runner test yards remain valid. An active raid spawn request can only select an initialized nearby identity. Actor-isolation fixtures clear both managers before using the old standalone APIs. No save schema change or new native extension is required.

## Crowd simulation

[DrifterGrid](../../native/src/godot/drifter_grid.cpp) is part of the existing scav extension. Each physics tick it reads the packed positions and group IDs, updating sorted cell membership only on crossings, arrivals and deaths. It handles nearby pairs, separation and steering direction. Godot still checks obstacles and routes before merging. Group summaries rotate over 12 ticks and contact checks over 36 ticks. Bulk relocation still calls `reindex()`.

The director reports `native_grid` and the cumulative number of movement `sweeps`. Without the class, the population uses its GDScript implementation. Rebuild from `native/` with `python -m SCons target=template_debug` or `target=template_release` as appropriate and restart Godot. Use the logic command below with `-- --require-native` to verify registration or `-- --fallback` to benchmark the script path.

Simple and standard bodies check the next movement interval once, then advance the logical position, model and hit zones together every physics step. At 60 Hz a moving standard body normally sweeps every four ticks, or six under load. Stationary bodies skip movement queries. Full bodies retain per-step physics.

## Tuning and map authoring

Copy a profile in [drifters.json](../../data/drifters.json) under the exact raid zone ID. Use the editor's MapSpawn nodes with drifter in kinds. Add patrol points at traversable gathering sites, rest markers in actual shelter and named landmark keys to centers. For large terrain include local X/Z pairs in yards. Extracts are available as destinations, excluded as direct source points. The region graph contributes authored points and sheltered interiors. Avoid placing isolated marker islands. A minimum 22 m player clearance, occupancy checks and slope filters can reject points. Compare requested and initial in metrics after generation. Do not fill shortages during play.

| Setting | Initial choice and reason |
|---|---|
| range, sizes, rare | Base population scaled by the existing raid population multiplier. Sizes mix solitary origins and groups. The rare first group requests 55 percent of the total. Crowded sites can break this up during placement. No merge ceiling. |
| jobs, outdoor, radius | Relative civilian, industrial, research and military weights. Outdoor probability and placement radius vary by settlement. Industrial Terminal and research-heavy Eidolon differ from rural Woodlands. |
| gather, pace | Higher congregation weight for settlements and shelter. Pace multiplies the 1.12 m/s shamble. A 3.65 m/s burst lasts 0.55 to 1.65 seconds with 4 to 11 seconds before reconsideration. |
| full, standard, simple | Nominal ranges 19, 60 and 125 m with prediction, zoom, frustum, interaction and hysteresis adjustments. Six near bodies prewarm. Three conversions and two active paths normally, throttled under load. Nearby collision takes precedence. |
| budget_us | 1,670 microseconds. Steering periods in seconds are 0.85 / 0.15 / 0.067 / 0.033, relaxed to 1.5 / 0.25 / 0.1 / 0.05 under load. Physics contacts continue at the fixed step. |
| sight, reach, cooldown | 29 m base sight, 1.48 m contact and 1.6 to 3.2 seconds between attempts. Bite, scratch, grab and strike damage are 14, 9, 4 and 12 before strength and protection. Bite and scratch exposure use 6 and 1.5 units of the existing infection model. |
| grip, grab_s, push | A 1.3 s grip scales speed to 58 percent once. A crowd can push at up to 1.55 m/s using the player's collision sweep without accumulating velocity. |
| disable, sever, fall | 11, 23 and 28 after applicable protection. These distinguish limb damage, visible loss and powerful knockdown against 50 base HP. Four dynamic ragdolls, authored collapse beyond that, settlement after 2.2 s and expiry at 100 s. |
| loot, voices | Occupational lists supply one possible extra item for two residues out of five. Twelve shared 3D voices bound playback. Detection uses the world event bus independently. |

## Developer checks

In debug builds enable the existing AI display with F3, then F8 for the horde panel. F9 freezes, F10 advances one tick, F11 cycles forced detail and automatic detail, F12 emits a disturbance. Forced abstraction is destructive to active contact for inspection. Turn off debug before gameplay. The panel shows group evidence, objective, outstanding routes, grid, bodies, budget and queue. Near labels include slot, group, state and tier. Benchmark fixtures accept drifter_count and drifter_seed in debug raid conditions only. Runtime actors cannot be replenished.

Use the bundled console executable as godot from the repository root. The following runs use process-specific test profiles where applicable.

```
godot --headless --path . --script res://tests/check_compile.gd
godot --headless --path . --script res://tools/drifters/logic.gd
godot --headless --path . res://tools/drifters/field.tscn
godot --path . --resolution 1280x720 res://tools/drifters/field.tscn -- C:/temp/drifter-review
godot --path . --resolution 1280x720 --fixed-fps 60 res://tools/drifters/stress.tscn
godot --path . --resolution 1920x1080 res://tools/drifters/raid_profile.tscn -- perimeter everglades woodlands whiteout
$env:LH_SUITES='raid,ai'
godot --headless --path . res://tests/test_runner.tscn
```

The benchmark launches full raids with the same seed, player view and settings as the recorded baseline. To obtain a historical comparison, run only the profiler on a matching pre-change tree. Do not compare the forced field scene with a normal insertion. Capture records prefixed RAID, LOGIC, SWEEP and CHECK. Check engine diagnostics as well as the harness result. PowerShell may treat engine warnings on stderr as native command errors.

## Visual review

Compare the [approved capture collection](../Woodlands/README.md), [Station 07 detail](../Woodlands/station07/README.md), [art direction](../ArtDirection/LAST_HAUL_ART_BIBLE.md) and [checklist](../AssetProduction/QUALITY_CHECKLIST.md). The field harness deliberately arranges a cohort at the Perimeter ballfield. This arrangement is for camera repeatability. Actual raids scatter by region and use local steering. The [grey study](grey/approach.jpg) and [first wardrobe pass](first/contact.jpg) are historical checks. The original grey contact subject died before the shot. Use the current [approach](final/approach.jpg) and [nearest playable view](final/contact.jpg) for the current body review.

The captures show human scale, clothing silhouettes, varying stance and localized injury detail. The face reads too angular at contact and several silhouettes repeat in a crowd. The flat ballfield cannot qualify uneven terrain foot contact or interior lighting. No claim of a complete realism pass, seamless camera swaps or a balanced audio mix.

## Regression notes

The final project scan compiled 479 scripts with zero failures. The rendered field fixture passed 43 checks including four captures. Thirty logical trials and both 30-trial rendered visibility sweeps conserved all identities. Every measured frustum count matched the request. The final field run averaged 6.19 ms per manager tick with 50 close subjects during the live segment. Its forced stage arrangement is different from the insertion workload.

The [filtered engine results](measurements/checks.txt) preserve check names, manager summaries and failing assertions. See [performance qualification](measurements.md) for per-run data. The full suite was interrupted when older fixtures repeatedly freed scene bodies while managers still had references. The first sandbox run also could not write temporary profile data. The rerun with profile access passed those save checks. Updated isolated tests and still-scene tools now retire the director and clear appropriate native records. Perimeter's neighborhood scene has 13 guaranteed scav markers. The test verifies both that authored count and the total number of records instead of counting nearby bodies.

The focused raid and AI rerun passed 293 of 295 checks without script errors. Two checks failed. A scav wing did not acquire the expected target after a call to the legacy targeting method. A Brute went from chase to attack without entering charge at the fixture distance. A control ran those two tests again using the spawn methods from revision 268f0921 in a temporary Raid subclass. It translated the renamed marker back to runner and used the same current fixtures and teardown. The same two checks failed out of 20. That isolates the spawn path only. It is not a clean historical checkout or proof that every other changed system is unrelated. No special brain was adjusted to satisfy a fixture.

The final six-map sequence reported seven leaked texture RIDs at shutdown. The baseline, grey and first four-map comparison runs, isolated field runs and both visibility sweeps did not report this. The second Eidolon startup took 191.954 seconds. Neither the ownership of those textures nor the reason for the long startup has been isolated.

The baseline also logged navigation edge overlap and a missing bag_sling resource. The sandboxed compile check logged a Windows certificate-store read error. The compiler count and scene harness results are separate from those diagnostics. No complete post-change green suite or extended leak test is claimed.

### Capture and profiler scope

The [simplified crowd](final/distant.jpg) was inspected over the ballfield and [ground contact](final/ground.jpg) was checked beside the player. The fixture supplies controlled poses and interrupts, so it cannot qualify moving contact on stairs or uneven embankments. The camera checks include a downward view after the two overlapping attacks. Forced tier cycling intentionally ignores the conversion budget for inspection. The field's manager time includes an initial forced arrangement and 52 live ticks. Its end-of-test counters also contain later forced swaps. Use the independent sweeps to evaluate steady distant cost.

### Remaining acceptance work

- Exercise abrupt scope and vehicle reveals, multiple entrances and tightly packed interiors. A new line of sight can still reveal queued proxies. Coarse steering has no general solution for an impassable DEM crossing.
- Run full-raid moving combat and long reset cycles with traced memory. The frame goal and crowded CPU goal remain open. Recheck mixed native record and body encounters around transitions.
- Review articulation and injury edge cases at foot level. Improve close facial detail and outfit diversity. Audition breathing, grouped movement, obstruction and alert mix on actual speakers. The current material pass, reuse of the existing recordings and generated gait library do not constitute final art or audio approval.
- Verify a packaged game when matching templates are available. The desktop preset includes JSON, has no custom template and excludes the development fixtures.

# Emergent Horde Intelligence System

**Development candidate. Rollout held.** The normal rollout switch remains off because the rendered frame budget and stress criteria failed. EHIS runs through the same raid insertion, damage, vehicle and event paths as the existing Drifter director. No map population, special brain, faction balance, weapon, model or project graphics default changed.

[Qualification and limitations](qualification.md) · [Rendered comparison](matched/README.md) · [Stress sweep](sweep/README.md) · [Headless raid records](maps.json) · [Check transcript](checks.txt)

## Run or roll back

Set `$godot` to the Godot 4.7.2 Windows console executable. From the project root, run the first command for normal gameplay with EHIS. The second selects the original director behavior. A new raid reads the switch once. Do not switch inside a deployment.

```powershell
& $godot --path . -- --ehis
& $godot --path . -- --legacy-drifters
```

The [configuration](../../../data/drifters.json) key `tuning.ehis.enabled` selects the build default. A debug raid can supply an `ehis` condition. Debug command-line flags take precedence. The legacy flag wins if both are specified. Revert the setting to false and redeploy for rollback. Existing profiles and saves need no migration. Reverting the whole change also requires restoring the matching native library and scripts together with the engine closed.

The Windows debug library is tracked. Restart an open editor after replacing it. For other targets build the extension from [native](../../../native/SConstruct) with the project-pinned Godot C++ checkout and appropriate compiler. Missing new grid methods select bounded script sampling. The scav director still has its own native dependencies.

```powershell
py -3.10 native/tools/bootstrap.py
Push-Location native
py -3.10 -m SCons -j8 target=template_debug core_tests=yes
./build/core_tests.exe
py -3.10 -m SCons -j8 target=template_release
Pop-Location
```

## Audit and ownership

The starting revision was `9e4e9064`. The [production ledger](../README.md) describes the inherited compact population, four tiers, native grid, pooled actors, shared group corridors, injury ledger, contact rules, bounded emitters and corpse settlement. Those systems already owned the appropriate state. The principal defects were dense cell enumeration, leader-like propagation of a group's exact target, unbounded sound work, missing sharing between compatible routes, host-only contact selection and per-actor pose evaluation.

| Owner | Responsibility and changes |
|---|---|
| [Raid](../../../scripts/raid/raid.gd) and [habitat](../../../scripts/ai/drifters/habitat.gd) | The authority initializes the sealed population from each existing zone profile and the raid seed. Marker, shelter, extract, scav region graph, mission and co-op scaling rules stay in force. Brutes and Stalkers use their own brains. |
| [Population](../../../scripts/ai/drifters/population.gd) | A stable raid serial maps to one slot. Death leaves a tombstone. Reindexing, splits, joins and representation changes preserve slots. Cross-group contacts require obstruction and connectivity checks. EHIS limits candidate validation to eight pairs per slice. A persistent gap can split a group after four seconds. Competing cues can separate clusters. A three-second cooldown suppresses immediate rejoining. Sheltered groups can return to rest. |
| [Swarm](../../../scripts/ai/drifters/swarm.gd) and [grid](../../../native/src/godot/drifter_grid.cpp) | A batch covers due slots. Nine horizontal cells contribute at most six rotating samples each by default. Vertical separation excludes peers beyond 0.85 m. Short-range separation is geometric. A line-of-sight test gates the representative used for alignment, weak cohesion and relay. Congestion, slope and obstruction reduce flocking. Beyond the ray budget an agent retains separation and retries social sampling on its next decision. |
| [Encounters](../../../scripts/ai/drifters/encounters.gd) | Existing Stimuli inputs include gunshots, screams and aircraft. A 12 m listener grid, finite event queue, expiry and work limit spread sound response out. The oldest queued sound can be evicted under load. A witness keeps its observation and shares an approximate waypoint. A relay transmits no actor ID, loses confidence, gains positional error, incurs variable latency and retains the original deadline. A pending or active memory cannot be refreshed by a relay. Fresh direct evidence can supersede it. |
| [Routes](../../../scripts/ai/drifters/routes.gd) | The existing region graph selects the next portal. Immutable query parameters and private results go to [Godot's worker pool](https://docs.godotengine.org/en/4.7/classes/class_workerthreadpool.html). Only completed jobs are collected in play. Teardown joins outstanding jobs. Age and proximity affect scheduling. Generation, navigation iteration and deadline reject stale results. A per-map Drifter cache uses metre-scale 3D endpoints, revision, a start obstruction check and expiry. Shared per-tick cell waypoints reuse valid corridor directions. |
| [Director](../../../scripts/ai/drifters/director.gd) | The host owns simulation time, promotions, water, motion, damage and corpse handling. Live route revisions discard stale surface data. A spatial triangle index checks whether candidate positions project to walkable polygons at the correct height. Initial construction occurs during loading. Live rebuilds visit at most 768 polygons per tick. Ray checks, ground support and short substeps guard remote movement. Woodlands uses terrain height, slope and feature checks. A blocked sweep discards local traces and steers sideways on retry. |
| [Articulated](../../../scripts/ai/drifters/proxy.gd) and [distant](../../../scripts/ai/drifters/distant.gd) bodies | Pool reuse resets physical, sensory and pose state. Standard, uninjured walk cycles beyond 30 m can reuse compatible phase and gait samples in solo play. Both posing joints and skinned bone rotations are restored. Individual phase progression remains speed-dependent. Attacks, injuries, close contact and co-op keep individual evaluation. Distant silhouettes still use the existing shader, hit zones and thermal signature. |
| [Co-op relevance](../../../scripts/coop/relevance.gd) | Negative slot serials keep the same identity across body swaps within a raid. The nearest 36 entries retain priority. Up to 96 additional candidates rotate through each refresh, with the existing 12-row packet format. Guest Drifter visuals use the host's appearance and interpolated motion with no local decision or collision authority. Host sight, pressure, grips and kill credit include squad members. |

### Scheduling and tuning

The existing internal detail order is reversed relative to the goal's numbering. The default full, standard and simple radii are 19, 60 and 125 m. Camera zoom, visibility, projected motion, combat and squad proximity can raise fidelity. Distance hysteresis and a 0.65 second promotion grace limit oscillation. Pending visible promotions receive priority, with an immediate contact exception within 9 m. Setup and forced debug conversions bypass the normal budget.

| Internal tier | Decisions | Representation |
|---|---|---|
| 3 FULL | 20–30 Hz | Articulated body with contact and movement every physics tick |
| 2 STANDARD | 10–15 Hz | Swept intervals with continuous position and hitbox updates |
| 1 SIMPLE | 4–7 Hz | Distant shader model with individual hit support, retaining articulation where required |
| 0 ABSTRACT | About 0.8–1 Hz | Persistent record with no required node. Group decisions and spatial bookkeeping have separate schedules |

Tune `cell_samples`, `visibility_budget`, `event_limit`, `event_work`, `route_cache` and lifetimes together. Numeric limits are clamped on configuration. The default field has at most 1,024 entries. Repeated successful crossings increase direction weight up to 0.16, then it decays over eight seconds. Excess density suppresses the preference. Blockage and navigation changes invalidate it. Disable `traces` to isolate the effect. The population remains sealed unless an explicit developer spawn is requested.

The F3 AI overlay with F8 shows nearby tier colors, movement, sampled density, cues, confidence and expiry, group route, current flow directions, navigation iteration, skipped social checks, reused poses and path workload. Gray, blue, yellow and orange represent tiers 0 through 3. F9 freezes the director, F10 steps it, F11 forces detail and F12 emits a stimulus. Reset by redeploying. Profiling and overlay drawing should stay off for comparable production timings.

### Live horde spawning

In a debug raid, enter `horde 200` and close the console. The director captures the aim point at submission and processes requests in order when simulation resumes. The console logs the final count for each request. A blocked area ends the request after 120 consecutive rejected candidates. Each rendered frame allows up to eight probes, a soft 1 ms placement budget and at most three successful additions at default settings. A single navigation query can exceed that budget.

Both AI modes use the existing lightweight, individually damageable bodies sooner in dense crowds. The director counts members within the normal 60 m range and anticipates the current nearby request. At 96 members it shortens the standard range to 26 m, falling to 19 m at 480 members. It returns to normal below 56. Outside a surround, scope use and narrow fields of view restore the normal range subject to promotion budgets. The lightweight mesh has three query zones instead of seven. Hits promote it immediately. Nearby combat, injuries and sleeping characters keep articulated bodies.

Run the [console profile](../../../tools/drifters/spawn_profile.gd) in a debug build from the project root.

```powershell
& $godot --path . res://tools/drifters/spawn_profile.tscn -- 200
& $godot --path . res://tools/drifters/spawn_profile.tscn -- 200 --ehis
& $godot --path . res://tools/drifters/spawn_profile.tscn -- 500
```

Perimeter ballfield, Godot 4.7.2 Forward+, RTX 4090, 1080p High, uncapped, Drifter seed 89, 160 initial records. Each row is one run. The peak includes opening and closing the console in the same frame. Ready time ends when all requests have been placed and the body backlog first reaches zero. The last column covers 120 consecutive rendered frames with no backlog. Live combat and positions vary.

| Mode | Requested | Command ms | Ready s | Peak ms | Final 120 frames p95 ms |
|---|---:|---:|---:|---:|---:|
| Default before fix | 200 | 268.90 | 3.52 | 382.96 | 42.12 |
| Default | 200 | 0.05 | 1.68 | 56.98 | 14.64 |
| EHIS | 200 | 0.06 | 1.31 | 61.63 | 15.09 |
| Default | 500 | 0.05 | 3.58 | 59.69 | 15.48 |

These measurements cover the spawn and the first moments of play, before the close combat changes below.

### Sustained close combat

With 64 or more Drifters inside the usual 19 m range, both modes switch to a tighter contact radius. The director leaves this mode when the count falls below 40. Active attacks, grabs and recent combat still require a physical body. On foot, the default 2.2 m promotion radius leaves 0.72 m before melee reach. The next ranks use swept motion. Healthy rear ranks can use the lightweight representation from about 3 m away. The camera and magnified view can raise detail locally. Attack and damage checks still run on physics ticks. Full bodies evaluate poses at approximately 30 Hz for attacks and stuns and 15 Hz for other actions in the dense group.

The director tracks occupancy in 2 m cells around the fight. When the space ahead contains more than four Drifters, following members reduce forward drive while keeping separation. This reduces overlapping bodies and can change the number of simultaneous attackers. There is no fixed attacker or population cap.

```powershell
& $godot --path . res://tools/drifters/spawn_profile.tscn -- 300 --chase
& $godot --path . res://tools/drifters/spawn_profile.tscn -- 200 --combat
& $godot --path . res://tools/drifters/spawn_profile.tscn -- 200 --combat --ehis
```

The chase keeps console spawn positions and emits gunshot stimuli every two seconds. The 35-second, 300-addition run recorded 3,437 frames, 16.96 ms p95 and a 39.01 ms worst frame. The separate surround test repositions live additions around the invulnerable player, lets the simulation settle for 45 physics ticks and measures the next 600. The camera faces north on the same field. Counts below are additions to the normal raid. Performance varies with combat, camera, hardware and other activity on the machine.

| Surround test | Mean FPS | Frame p95 ms | Worst ms | Peak concurrent attacks | Peak grips |
|---|---:|---:|---:|---:|---:|
| Default 200, spawn fix only | 4.1 | 268.11 | 274.95 | 25 | 10 |
| Default 100 | 126.4 | 13.35 | 19.42 | 15 | 2 |
| Default 200 | 96.5 | 15.68 | 59.35 | 19 | 5 |
| Default 300 | 78.8 | 17.06 | 52.57 | 19 | 5 |
| EHIS 200 | 68.6 | 19.77 | 43.00 | 13 | 8 |

Compare the 200-Drifter [original surround](surround_before.jpg) and [revised surround](surround_after.jpg). The director spent 14.52 ms per physics tick posing bodies and 6.54 ms moving them in the baseline. The revised run measured 1.33 ms and 1.20 ms respectively. End-of-test draw calls fell from 5,576 to 2,081. Actor positions vary between runs. The on-screen counter shows a short sample, whereas the table uses all rendered frames divided by elapsed wall time.

All runs retained the requested identities. Occasional long frames remain. An additional 300-Drifter run after the chase recorded a 144 ms outlier while other checks were running. These short measurements cover one desktop, one open field and a stationary invulnerable player. They do not establish performance in interiors, in co-op, with sustained mass casualties or on lower-end systems.

### Integration boundaries

[Profile](../../../scripts/core/profile.gd) persists progression between raids. Living Drifters and tombstones last only for the current raid. No mid-raid world save or new network stack was added. The shared Stimuli bus and existing [operations](../../../scripts/events/operations.gd) remain the entry points for authored events. Existing voice limits, near footsteps, chorus, ragdoll limits, corpse settlement, loot and infection mechanics remain in use. The desktop export preset still excludes tools. See [qualification](qualification.md) for the separate diagnostic export.


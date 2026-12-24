# Scav, JCC and Redline AI audit

December 24, 2026 · Working tree based on `23dde44b` · Godot 4.7.2 on Linux x86-64

## Repair status

The changes based on `b3eca112` address findings 1–10. The original audit below describes the earlier build.

- **Squad reports and perception (1, 2, 8).** The simulation keeps an observation in transit while newer sightings arrive. Death, removal and retirement clear identities from personal, shared and pending memory. A missed ray budget defers the check without refreshing the sighting. The body checks sight again before direct fire.
- **Movement and targeting (4–7, 9).** Redline checks eligible pilots across the squad and evaluates each visible member's evidence once per observation. The strongest signal counts once. Sentries rank visible contacts independently of list order. Native movement honors cover tolerances and applies crouch speed once.
- **Tests (3, 10).** Shared GDScript fixtures select the legacy backend explicitly. Native fixtures inspect delivered reports, sound evidence and synchronized ammunition. The search test starts after the contact grace period and checks two hidden destinations.

### Verification after repair

| Run | Result |
|---|---|
| [Core tests](../native/tests/core_tests.cpp) | 2,278 checks passed on Linux and 2,278 under Wine. The Windows debug DLL loaded and exported the expected entry point under Wine. A Windows Godot session remains unverified. |
| Combined Badlands, Redline, world events, rockets and Scav AI | 642 checks passed on the first repair build. The Woodlands worker crash did not recur. Its root cause remains open. |
| Final Linux extension in Flatpak Godot 4.7.2 | 137 focused checks passed, including native retaliation, sharing, hearing, supplies, sentry targeting, pilot selection, cover, movement and airspace. Both factions returned fire in 20 of 20 trials each. |
| Legacy comparison | 35 checks passed, including all previously failing lost-sight assertions. |
| Co-op checks | 111 checks passed. A two-process Everglades raid also passed guest pilot, passenger, seat release and cargo checks after test teardown released the extraction cues. Launcher targeting was verified in a separate controlled fixture. |

The 200-record native benchmark completed 30 simulated minutes with median tick time 0.008 ms, p99 0.070 ms and worst latency 0.03 s. The audit measured p99 0.052 ms. The repaired run also simulated 450 encounters against 270 previously, so these are different workloads. Review encounter frequency in live raids before drawing balance conclusions.

These runs overlap. The Linux debug extension links against the Godot Flatpak 25.08 SDK's libm for compatibility with its runtime. The existing Linux latency-upscaling extension error and navigation warnings remain separate. No terrain, encounter tuning or campaign affiliation changes were made.

## Original findings at a glance

**Fix squad memory first.** Native Scavs and Redline can miss reports while the observer maintains contact, then receive a target ID after the target has died or left. The existing tests can miss both failures because several inspect the retired GDScript brain on native bodies.

| Priority | Confirmed implementation defects | Other findings |
|---|---|---|
| Critical | None established | No AI cause established for the terrain crash below |
| High | 1–2, squad reports and invalid identities | 3, unreliable native fixtures |
| Medium | 4–7, aircraft, cover, perception and movement | 8–9, suspected failures under load and in co-op |
| Low | — | 10, unresolved movement assertions |

Scavs and Redline normally use the C++ simulation with a Godot `ScavAgent` body. The two Ellis West JCC sentries use `Scavenger` directly. They share its perception with fallback Scavs and Redline. The aircraft lock and movement helper are inherited by native bodies too. Findings apply only to the indicated paths.

## Prioritized corrections and regression cases

### 1. High · Confirmed defect · Continuous sight postpones squad reports

**Scavs and Redline.** [Perception](../native/src/core/perception.cpp#L178) publishes every sighting. [Assignment](../native/src/core/threat_memory.cpp#L190) overwrites the previous timestamp. [Group delivery](../native/src/core/groups.cpp#L155) skips records younger than 0.6 seconds. The [scheduler](../native/src/core/sim.cpp#L582) processes perception before the group update.

In a two-member native group, one observer saw an identified player 10 m ahead every 0.2 seconds. After ten one-second group updates, group memory held one report and the other member held zero. This affects individual evidence delivery. Group objectives can still react.

Keep a pending observation until eligible, separately tracking subsequent sightings. Test continuous sight, interrupted sight and alternating informants. Require no early delivery, a report at the first eligible update, subsequent updates without starvation, and no personal visual identification from radio alone.

### 2. High · Confirmed defect · Group memory restores dead or removed targets

**Scavs and Redline.** [Actor removal](../native/src/core/sim.cpp#L322) and [death](../native/src/core/sim.cpp#L129) clear individual memories. Group records can still [copy the identity back](../native/src/core/threat_memory.cpp#L159). In separate native probes a recipient learned ID 1000000 after removal and ID 3 after confirmed death. The report carried partial identification. No direct shot at a deleted actor was demonstrated.

Apply the existing [identity removal](../native/src/core/threat_memory.cpp#L218) to every group's intel and pending reports on removal, death and retirement. Keep anonymous location evidence. Test removal before delivery, death after delivery, a pooled proxy and a surviving second target. Assert neither target nor candidate ID reappears on later updates.

### 3. High · Coverage gap · Native tests drive the wrong brain

[Spawn selection](../scripts/raid/raid.gd#L657) returns a native body when available. [ScavAgent](../scripts/ai/scav/scav_agent.gd#L1) bypasses legacy decision logic. Its [stimulus callback](../scripts/ai/scav/scav_agent.gd#L135) does nothing and its [reserve](../scripts/ai/scav/scav_agent.gd#L113) lives in inventory.

- [Cover and ammo](../tests/test_scav_ai.gd#L73) set legacy goals and spare rounds. The native run moved 2.8 m farther from the injected cover goal and 1.4 m closer to the threat. Neither proves a native decision failure.
- [Hearing](../tests/test_scav_ai.gd#L295) calls the empty callback. Two checks failed. [Lost sight](../tests/test_scav_ai.gd#L248) can pass by reading the same legacy belief the test seeded.
- [Squad sharing](../tests/test_ai.gd#L24) sets the lead's legacy target and expects the wing's legacy target. The native run returned null. A radio report should convey evidence without granting personal sight.

Select the intended backend explicitly and assert the spawned type. Keep legacy fixtures for the sentry base. For native tests, deliver stimuli through the director, synchronize real inventory, inspect native memory and commands, and check body movement separately. Run both configurations in CI and flag missing native support.

### 4. Medium · Confirmed defect · Redline launcher ignores a secondary pilot

[Hostility](../scripts/raid/raid.gd#L791) recognizes the involved pilot. [Aircraft engagement](../scripts/ai/scavenger.gd#L1229) requires a global alert and only reads the primary player's aircraft. With a visible Kestrel at (0, 32, −20), a native launcher ignored the hostile secondary pilot even under global alert. Making that same pilot primary enabled tracking. This was a local two-player fixture, without network transport.

Select occupied aircraft by pilot eligibility and hostility, preserving visibility, minimum distance and lock duration. Extend the [launcher test](../tests/test_rocket.gd#L116) for both body types, primary and secondary pilots, neutral passengers, individual provocation, global alert, seat changes and disconnect during lock.

### 5. Medium · Confirmed defect · Cover arrival can be reported too early

**Native Scavs and Redline.** The [cover command](../native/src/core/actions.cpp#L979) requests 0.6 m. [Walking](../scripts/ai/scav/scav_agent.gd#L385) also accepts the [shared helper's](../scripts/ai/scavenger.gd#L1398) 0.9 m threshold. [Holding cover](../scripts/ai/scav/scav_agent.gd#L644) requests correction beyond 0.5 m through that same helper. At 0.8 m the body cleared its goal and remained stationary through 60 hide updates.

Pass the caller's tolerance through movement and waypoint completion. Preserve the existing default for other callers. Test 0.5, 0.6, 0.8 and 0.9 m, low cover, side peeks and obstructed final steps. Verify actual crouched occlusion at arrival and release reservations on failure.

### 6. Medium · Confirmed defect · JCC target selection depends on iteration order

[Shared perception](../scripts/ai/scavenger.gd#L429) uses the current winner's distance to reject candidates before evaluating its distance-and-angle score. With clear sight, a 10 m contact 60° off-axis beat a better-scoring 11 m central contact only when processed first. Reversing the same two candidates reversed the Ellis sentry's choice. Fallback Scavs and Redline share this code.

Filter by vision range, score all eligible actors and use a deterministic tie-break. Preserve current-target sight bookkeeping and wildlife priority. Repeat with reversed order, a blocked central contact and a previously tracked target.

### 7. Medium · Confirmed defect · Crouch speed is applied twice

**Native Scavs and Redline.** [Walking](../scripts/ai/scav/scav_agent.gd#L392) multiplies by 0.55, then [shared movement](../scripts/ai/scavenger.gd#L1400) applies the stance blend again. A straight path at command speed 1 measured 1.0 standing and 0.3025 fully crouched. [Cautious investigations](../native/src/core/actions.cpp#L364) request this stance.

Apply the blend once in shared movement. Compare equal commands during standing, transition and full crouch. Expect a final ratio of 0.55 before other modifiers. Check that progress detection still works on slow routes.

### 8. Medium · Probable defect · Exhausted visibility budget looks like lost contact

[Ray denial](../native/src/core/perception.cpp#L69) returns false. [Target selection](../native/src/core/perception.cpp#L178) then clears sight and requests an urgent decision. With a stationary visible target, forcing zero rays cleared ID 1000000 in one step. Frequency under real load remains unknown.

Distinguish deferred checks from occlusion. Retry fairly while aging existing evidence and require fresh sight before firing. Stress the [64-ray default](../native/src/core/config.h#L54) with multiple simultaneous threats. Measure denied rays, contact changes and time to retry with and without a real wall.

### 9. Medium · Probable defect · A nearer teammate can mask Redline evidence

[Event observation](../scripts/events/director.gd#L174) retains the nearest visible member and evaluates symptoms, restricted areas and adaptation only for that member. A second visible member's evidence can therefore be omitted. The [world-event fixture](../tests/test_world_events.gd#L150) uses one player.

Test a quiet nearby member and a second visible symptomatic member, then reverse distances and add occlusion. Evaluate evidence per witnessed player before aggregating squad risk. Keep assistance attribution separate. Live co-op impact was not measured.

### 10. Low · Coverage gap · Legacy lost-sight movement remains unresolved

The [legacy scenario](../tests/test_scav_ai.gd#L248) retained the old belief but closed only 0.3 m against a required 0.5 m and also failed the direction assertion. Distance alone cannot establish tracking through a wall. Pin the tactic and route, record the requested goal, and repeat with two hidden destinations. Assert unchanged belief and goal independently of path detours.

## Documented implementation gap

[Opening relations](Lore/JCC_AND_REDLINE.md#opening-relations) define three commands and Redline hostility toward outsiders. The [integration register](Lore/JCC_INTEGRATION.md) explicitly leaves combat affiliation open. The inspected runtime has [local West watch offenders](../scripts/world/badlands/watch.gd#L31), [pre-alerted Badlands teams](../scripts/world/badlands/encounters.gd#L26) and [conditional Redline hostility](../native/src/core/sim.cpp#L18). No equivalent East or Central sentry implementation was found. Track that migration separately. Keep baseline disposition, personal identification and warning escalation independently testable.

## Verification record

| Run | Observed result |
|---|---|
| Standalone C++17 core, optimized build | 2,241 checks passed. Includes personality, psychology, leadership, memory, inventory, cancellation, activation, stale reports, offscreen combat and scheduler tests. |
| Native scheduler benchmark | 200 records for 30 simulated minutes. Median 0.009 ms, p99 0.052 ms, worst latency 0.03 s. Engine-free measurements only. |
| Additional native probes | Empty magazine and reserve blocked engagement and reload while allowing withdrawal. A failed cover path released its one reservation. Findings 1, 2 and 8 reproduced separately. |
| Badlands and Redline | All six methods completed without logged assertion failures before the combined run crashed in the following suite. Scavs and Redline each returned fire in 20/20 trials. Slowest responses were 0.967 s and 1.017 s respectively. |
| World events, isolated rerun | 82 checks passed across Woodlands, Everglades and Whiteout. |
| Co-op checks | 111 passed. No multi-process peer or reconnect run. |
| Focused brain, launcher and airspace cases | 43 passed. |
| Rocket and selected aircraft and airspace cases | 153 passed. Overlaps the focused run. |
| Four Scav scenarios | Native 4 failed of 9 assertions. Legacy 2 failed of 9. See 3 and 10. |
| Native squad sharing and corpse scenario | 1 failed of 18 assertions. See 3. |

The Linux debug extension was built against pinned godot-cpp `7d69bf214ce5f4bd2a75ce9047f606bdd536e679`. The Flatpak runtime lacked the host build's GLIBC 2.43 symbols. Results above use the installed Godot binary directly with host libraries and isolated profile directories. The unrelated latency-upscaling extension lacked Linux support. Godot also reported navigation edge overlap warnings. The combined run stopped with signal 11 in a [Woodlands grass worker](../scripts/world/terrain/dem_terrain.gd#L1111). Its cause remains open. The isolated rerun does not clear that crash.

To repeat the focused comparison, use the [headless runner](../tests/run_tests.gd#L51) with `LH_SUITES=scav_ai` and `LH_TESTS=hurt_scav,scav_without_ammo,breaking_line_of_sight,hearing_a_gunshot`. Run once with the extension loaded and again with `LH_LEGACY_SCAVS=1`. The extra probes used temporary fixtures. They are not permanent regression tests. Full map, multiplayer transport and whole-suite coverage remain open.

## Remediation order

1. Separate native and legacy fixtures. Add failing group delivery and lifecycle cases before changing memory.
2. Repair report timing and identity invalidation together. Recheck squad death, retreat, activation and pooled actors.
3. Correct pilot selection, cover tolerance, candidate ranking and stance speed independently. Rerun the matching Godot scenarios after each change.
4. Measure ray pressure and co-op observation with multiple peers. Resolve the terrain crash independently and rerun the combined suites.

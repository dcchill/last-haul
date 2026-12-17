# Vertical slice review · 17 December 2026

**Decision** Keep the candidate opt-in for a human playtest. Follow the [controls and build notes](README.md). The comparison uses the existing third-person toggle at revision `71f77e072a4d812825b0f29a07654bf57dbfa87e` on the left and the candidate on the right.

## Local review files

Paths below are relative to the ignored `.animation-local` directory. These files use the supplied survivor and remain local. The camera script captures 1280 × 720 JPEG frames at 30 simulated frames per second. The MP4s are normal-speed, silent H.264 review copies. The names identify the recording passes, without implying player approval.

| File | What to check |
| --- | --- |
| `third-person-before/gameplay.mp4` | Original orbit, immediate aim and tablet looting |
| `third-person-playtest/gameplay.mp4` and `comparison.mp4` | 455 frames of Everglades gameplay and the paired comparison |
| `third-person-playtest/gaits.jpg`, `aim.jpg`, `comparison.jpg` | Contact sheets around transitions and comparison landmarks |
| `third-person-playtest/large.jpg`, `small.jpg`, `body.jpg`, `inspection.jpg` | Actual grids at play distance and full-screen item review |
| `third-person-bunker-candidate/comparison.mp4` and `stash.jpg` | Bunker approach, larger workspace and equipped items |
| `third-person-bake/retarget.mp4` and `contacts.jpg` | 87 frame pairs of unedited retarget and adapted kneel on the same skin |
| `third-person-bake/Survivor_Controls.blend` | Editable FK actions, targets, poles, fingers and mount references |

The raid is a seeded day deployment with a hiker pack, carried items, a railed AK and a variable scope. The script adds two searched sources, then a scavenger corpse. It stages the car and resets the player to the original location before loot. Only the fixture changes location for setup. The interaction solver does not move the actor. The sequence covers frames 0–99 for travel, reversal, sprint and crouch, 100–146 for leg injury and jump, 147–228 for shoulder aim, swap, sights, 2× and release, 235–364 for containers, inspection and corpse, and 381–454 for the reader and vehicle. Some scripted inputs consume an extra simulation tick between captures. Legacy inventory lacks the separate inspection view.

Visual checks found an inverted hinge in the original locomotion skin, an excessive torso fold under the pack, a blurred inventory surface, a clipped stash column and an early view-hands switch. The candidate gait library, revised leg solve, depth-writing panel, bunker dimensions and later handoff address these issues. Check the sight switch in frames 180–182. The third-person and viewmodel arms have different meshes. The source clip moves the hands generically and does not guarantee contact with every lid or pocket.

## Verification

| Run | Result |
| --- | --- |
| Project compile | 558 scripts, zero failures |
| Native library round trip | 32 animations with 23 tracks each. Finite inputs and closed loop boundaries checked before export |
| Blender 5.3.1 | 52 original bones, 30 finger joints, four IK chains, 12 FK actions. Rest-target errors below 0.002 mm on all four chains |
| `third-release.log` | 4,319 checks passed for third person, player body, attachments, UI overhaul and FIELD OS |
| `third-physics.log` | 276 checks passed for DPM and vehicle use |
| `third-contracts.log` | 3,364 checks passed for inventory, profile, free aim, survivor, survival, body, vehicle, migrations, helmets and scav gear |
| `third-handoff.log` | 156 third-person checks passed after the final camera adjustment, at 120 fixed frames per second |
| `third-checks.log` | 110 co-op checks passed |
| `third-impaired.log` | Both peers passed the raid. Both saw 24 impairment cases including a burst. The host logged 63 lost and 1,056 delayed packets and a peak queue of 8 |
| `third-rejoin.log` | Both peers passed a separate raid. Host verified the original pawn on reconnect |

The test counts overlap. The first three focused runs used a fixed 60 fps simulation. The combined impairment and reconnect run did not pass the guest coverage assertion. Only 3 of 24 cases reached that peer before settlement. A bunker-only test had no raid impairment coverage. The two separate raid passes do not establish simultaneous impairment and reconnect coverage. The network harness uses headless peers, so visual agreement of remote outfits and searches still needs a paired screen review.

The whole-project run in `third-full.log` loaded earlier code. It was stopped after more than 30 minutes when newer focused runs had superseded it. It recorded failures in tablet priority, DPM timing and notifications, scavenger squad communication, brute charging, accessory materials, reliability definitions, layout overlap, map geometry and item previews. A layout test dereferenced a missing mesh at `tests/test_layouts.gd:134`. Tablet and DPM checks passed in the focused reruns. The other failures remain unresolved and were not independently reproduced on the baseline. No map, faction behavior or weapon catalog changes were made to suppress them.

Both bunker passes logged shader instance allocation errors and seven texture RIDs at shutdown. That baseline comparison does not prove there are no additional leaks. The fixture finishes with the stash open. Tests do verify that the reused display stops rendering after close. Other logs include navigation edge warnings, optic resource UID fallback and the Windows certificate-store warning on headless startup.

## Timing

Godot 4.7.2 stable console, Vulkan Forward+, Intel Iris Xe, 1280 × 720. Everglades seed 2116878456, eight infected and zero entries in the legacy scavenger list at insertion. A deployed player stands at the same start for exploration and looks at the same inventory source for loot. For each view the runner warms 60 frames and measures 150 intervals between completed draws with vsync off, the frame cap removed and no image readback. CPU and GPU figures are viewport render times. Draw, primitive and video memory values are final-frame monitors. A camera change affects the set of visible objects.

| Build and view | Mean ms | P95 ms | P99 ms | CPU ms | GPU ms | Draws | Primitives | Video MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline exploration | 24.02 | 29.67 | 34.74 | 3.48 | 20.63 | 587 | 2,128,209 | 1,513 |
| Baseline loot | 26.31 | 36.90 | 43.12 | 3.58 | 20.07 | 674 | 1,827,429 | 1,601 |
| Candidate exploration, concurrent tests | 26.93 | 30.10 | 47.27 | 1.49 | 25.33 | 587 | 2,128,209 | 1,513 |
| Candidate loot, concurrent tests | 25.01 | 26.74 | 38.04 | 1.58 | 23.37 | 590 | 1,848,493 | 1,528 |
| Final exploration, isolated | 26.31 | 27.04 | 68.16 | 1.23 | 24.68 | 587 | 2,128,209 | 1,513 |
| Final loot, isolated | 24.16 | 26.14 | 26.62 | 1.29 | 22.79 | 590 | 1,848,493 | 1,528 |

The isolated run averaged 2.29 ms slower in exploration and 2.15 ms faster in loot than the baseline. Exploration retained the same draw count and geometry, with higher GPU time and a 70.27 ms worst frame. The change in loot draw count includes a different camera view. These short samples do not establish a sustained frame rate or isolate the cause of the exploration spikes. The raw records are `metrics.json` under `third-person-bench-baseline`, `third-person-bench-candidate` and `third-person-bench-isolated`. An earlier attempt under memory pressure stalled and was excluded.

In the isolated run, 120-call probes after the measured frames averaged 113 µs per moving animation sample, 14 µs per terrain fit including pose-array copies, 19 µs per camera physics update, 6.5 µs per forced panel validation and 1.5 µs per pointer projection. These are small isolated operations. They exclude scene drawing, panel construction, full skin deformation and event handling. The visual controller reduces distant remote work and uses the existing reader display.

## Release gates

The default switch and expansion to other actors require gameplay and visual approval. The following checks are open.

* Review a human-controlled run through a doorway, a low ceiling, wet and icy slopes, stairs and traversal. Test rapid turn interruption, planted feet and the sight handoff on both shoulders and across optics.
* Verify clothing and pack combinations including heavy loads, accessory clipping, shadows and reflections. Validate the search contact and upper-body release under close inspection. Confirm the supplied survivor's publishing rights separately.
* Review pointer targeting and drag/drop at additional aspect ratios and UI scales. Listen to search and transfer cues. Verify guest interaction with an authoritative host, remote outfit changes and distinct perspectives under network impairment.
* Repeat profiling in crowded points of interest. Confirm long-run stability and investigate the renderer diagnostics, general-suite failures and combined network test before release.
* Only after the slice passes, evaluate the shared rig on eligible scavenger and Redline variants. No faction or nonhuman migration has been applied.

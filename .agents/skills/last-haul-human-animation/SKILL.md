---
name: last-haul-human-animation
description: Develop, integrate, diagnose and validate Last Haul human animation in Godot 4. Use for player or NPC rig onboarding, gait and foot contact, terrain IK, procedural layers, faction behavior, ambient activity, interactions, seated poses, physical reactions, ragdolls, animation LOD, regression recordings and performance reviews.
---

# Last Haul human animation

Read [the permanent standard and current open findings](../../../Documentation/HumanAnimation/README.md), AGENTS.md and the applicable art and production standards. For video reconstruction, authored reloads or grip fitting, also use [the animation pipeline](../last-haul-animation-pipeline/SKILL.md). Preserve the owner's dirty files and original recordings.

## Establish evidence before changing a rig

1. Trace every active instance of the body and weapon from the actual definition to the imported scene, fallback, physics owner, pose writers, equipment and cameras. Check the live mesh bounds. Old generators can describe retired assets.
2. Use an isolated disposable profile. Record an unchanged run of the [lab](../../../tools/human/lab.gd) at 60 simulation ticks per second, the affected live route and the six benchmark cases. Save settings, rig, loadout, seed, engine, hardware and before images under an ignored private directory. Keep failed takes. Never replace an approved comparison.
3. Inventory clips with `python tools/human/audit.py`. Confirm source, author, applicable licence version, commercial and redistribution terms, attribution and modifications per take. Check motion, mesh, texture and model rights separately. Keep uncertain material on hold. Use licensed capture suited to the task, original keys or existing cleared sources. Use game footage for observation only. Never upload private references.

## Bind and author

- In Blender inspect the bind pose, metre scale, forward/up axes, handedness, root displacement, contact timing and twist chains on an isolated copy. Preserve skin weights and source names. Export one representative action first.
- Extend the [rig adapter](../../../scripts/human/rig.gd) with a mapping. Check ordered ancestry, non-reflected uniform scale, left/right, rest frames, measured segment lengths and available sockets. Validate on a standing pose, crouch, pivot and two-hand reach. Leave absent eyes and fingers inactive. Reject a bad bind before writing poses.
- Retarget rest-relative rotations and root-relative translation to the target proportions. Let the motor own displacement. Check loop seams and heel strikes. Rebuild travel curves with `godot --headless --path . --script res://tools/human/bake.gd` after qualifying the source. Inspect the diff and retain licence credit. Keep conventional blending until held-out trajectories prove pose search improves continuity, cost and contact.
- Drive phase from measured travel. Preserve foot contacts in world space, predict touchdown, probe the actual support and swing clearance, distribute reach shortfall at the pelvis and clamp IK to measured lengths. Release on steps, suspension, teleport and lost support. During a turn alternate feet. Compare upward and downward stair approaches.
- Apply stance, trunk and gaze before arm targets. Respect hands already occupied by weapons, props and special boss actions. Solve the assembled grip using the active stack. Align skinned and rigid rendering at the same interpolated root. Check wrists, individual digits, gear, muzzle, action interruption, sound and return to carry in both cameras. Keep hitboxes, ammo, aim, input, damage, inventory and AI hearing authoritative.
- Seed variation from the persistent identity, using a separate random stream. Tune [profiles](../../../data/human_profiles.json) in groups, respect existing duty actions and avoid simultaneous idles. Drive condition from real injuries and exposure. Preserve the commands and equipment of each JCC region.
- Author a local point on the real moving object. Check supported action, direction, approach path, limb reach and obstruction. Request a short exclusive claim, follow its transform, release on expiry, interruption, deletion and teardown. Test two contenders, denied access, loss of the target and reacquisition. Keep navigation and gameplay reservations authoritative.
- Share motion data across actors. Schedule visual updates by projected size, visibility, activity and distance. Stagger work, expire interactions even when skipped, and test re-entry. Keep nearby IK and the local player responsive. Check ragdoll limits, floor contacts, equipment, sleeping and cleanup under simultaneous deaths.

## Review and report

Run the lab's `check`, `film`, `terrain`, `contact`, `fall`, `seats`, `indoor`, `region` and `bench` modes as applicable. Use live F1 and B for the overlay. Check ordinary and adverse conditions at each affected installation. Inspect motion at speed and slowed down, then step through every contact boundary. Compare first person, third person, side, rear, front and closest views. Inspect actual rendered pixels in addition to joint error. A one-frame prop separation can pass every geometry test.

Follow the documented thresholds. Run relevant suites with identical pre-change and current conditions, inspect runtime errors and compare CPU, GPU, memory and frame tails. Update the ledger, evidence, correction history and unresolved cases. Leave failed or unobserved cases open. Do not extrapolate a single route, camera, asset family or isolated timing to a whole map or live swarm.

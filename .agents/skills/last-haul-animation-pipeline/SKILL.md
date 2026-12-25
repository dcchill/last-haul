---
name: last-haul-animation-pipeline
description: Reconstruct and validate Last Haul skeletal motion, first-person gun handling, weapon inspection and grip IK in Godot. Use for video matching, retargeting and animation replacement requests.
---

Read [the reconstruction guide](../../../tools/local_animation/MATCHING.md), the project art and quality instructions, the relevant rig README and runtime pose path. Check reference rights and preserve source files. Identify the action, contact events, camera, frame timestamps, rig hierarchy, procedural layers and transition requirements.

For first-person weapons, use the [owner's AR-15 motion standard](../../../Documentation/HumanAnimation/WeaponMotion.md). Match its dynamics across the arsenal while preserving the weight, hand contacts and action of each assembly. The source, bakes and captures are private pending licence review.

Use match.py for supported calibrated references. Start with one representative motion in a fresh ignored job. Record the reference hash, profile, hardware and timing. Keep video, extracted landmarks and review renders private. For a new rig or motion, implement and test its mapping, calibration, occlusion model and constraints before scoring it. Do not substitute the example walk or an authored guess for a missing observation. The legacy planar and Blender tools remain useful for inspection and interchange.

Fit locally, render, overlay, measure and correct each proposed key. Keep the root fixed for limb solves. Reject low coverage, local misses, implausible turns, clipping, deformation or temporal failures even above 90%. Retain failed evidence and stop on exhausted retries. Keep weights and camera fixed per job.

For guns follow [first-person weapon matching](../../../tools/local_animation/MATCHING.md#first-person-weapon-matching). Use gun.py for fixed two-grip motion. Preserve the selected ItemStack, attachment pivots, viewmodel camera and procedural hand ownership. Track GripL, GripR, Sight and Muzzle, verify elbow and wrist trajectories and inspect individual finger contacts. Check entry, interruption and recovery. Reloads or other releases require explicit contact phases, moving-part tracks and event validation before acceptance. Keep ammo, firing, recoil, ADS and networking logic out of cosmetic review clips.

For M4 hand poses follow [finger fitting and review](../../../tools/local_animation/MATCHING.md#finger-fitting-and-review). Check both hands in the 60 fps playback. Inspect the thumb, trigger clearance, fingertip spacing and release timing through every contact change. Recalibrate for different grip geometry or rigs.

For the [other first-person assemblies](../../../tools/local_animation/RELOAD_REVIEW.md#other-first-person-assemblies), fit the exposed part of each magazine and check thumb clearance at full insertion. Follow individual rounds across the queue boundary. Compare action travel against casing and impulse times and check the grip during slot changes. Inspect the first and last visible frames of dropped or exchanged parts in the player camera.

For reloads use the [reload observations and checks](../../../tools/local_animation/RELOAD_REVIEW.md). Collect filmed and game references at their original timestamps. Record which hand carries each part, where it bears weight, when the fingers release and when the mechanism moves on its own. Mark hidden movements as inferred. Author the motion on the assembled Last Haul rig and retain the gameplay clock.

Compare the old and new takes in synchronized first-person, overhead and opposing side views. Check motion relative to the receiver as well as finger drift relative to the held part. A magazine can look suspended even with perfect hand contact. Review the approach speed through seating, the visibility of every mesh at handoff and any pivot on a curved part. Inspect the actual player view at normal speed and step through each exchange, interruption and recovery. Distinguish decoded source frames, simulated samples and measured runtime cost in the report.

Replay the exported animation in Godot at all decoded timestamps. Subdivide poor intervals, rerun the sequence, inspect overlays and compare approach, near and intended gameplay cameras. Verify state entry, cancellation, blend recovery, procedural contacts and any first-person or network counterpart. Report the actual evidence, unresolved limitations and performance. Numerical fit alone cannot approve an asset. Protect production clips and gameplay until reconstruction and in-engine review both pass.

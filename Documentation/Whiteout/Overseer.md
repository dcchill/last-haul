# The Overseer at Borealis

[Field review and test results](OverseerReview.md) · [Approach](validation/overseer/approach.jpg) · [Kit](validation/overseer/near.jpg) · [FIELD OS receiver](validation/overseer/first.jpg)

The former Eidolon security commander still has a working B03 radio and the last shift's access codes. He watches from the meteorological range. He can see across the valley in daylight and follow heat contrast in a storm. Ground, walls and closed doors interrupt contact. The B03 calls tell the player what he has confirmed. There is no boss bar, compass marker or musical cue.

On Whiteout, holster with **3** and hold **period** to use the survey glasses. This is an optical view available on this deployment. It adds no item to the player's loadout. The default controls can be rebound. Looking through the glasses can draw a warning. Being seen within 100 m, holding a weapon on him in ADS for a full second, or attacking him commits him to combat for the rest of the raid.

## Phase 0 and work plan

The numbered encounter decisions below replace the original boss exclusion for Whiteout only. Preserve the raid economy, map gates and player Parallax definition.

1. Register one raid-owned Scavenger at B03 after navigation sync. Use the watch corridor and an instrument platform with stair access.
2. Keep player evidence distinct from combat focus. Gate every observation with physics and drive intent from DPM. No binocular item exists in this build.
3. Route sender events through a separate receiver with data-defined profiles, priority, subtitles and a voice envelope.
4. Reuse RaidRoutes, door interactions and stair links. Add a platform descent with collision and recovery.
5. Reuse ScavModel, DPMIK, Helmet, Hitbox and scav ballistics. Resolve temporary component damage separately from recovered items. Contract personnel already assigned to security sites can take orders without changing faction relations.
6. Check existing building interiors, withdrawal, single corpse transfer and extraction. Use existing Borealis credentials.
7. Adapt the supplied Mixamo body through the current scav converter. Review the kit, processed speech and FIELD OS against in-engine views.
8. Repeat populated High, roll 13, 1280 by 720, short routes on Intel Iris Xe. Baseline nav 3214 ms, 355784 polygons, 886 paths in 13786 ms. Valley CPU/GPU 3.47/17.58 ms, near 3.22/25.12, ice 3.16/15.96, video memory 1479 MiB. No boss perception queries.
9. Run independent receiver, encounter, map and regression checks. Report remaining visual and lifecycle risks.

## 4. Authoritative AI decisions

### Round 1 — Core behavior

1. Always attempts to track the player while respecting physical occlusion.
2. Proximity aggression triggers at 100 meters.
3. Deliberately aiming a weapon at him for one second triggers aggression.
4. His territory encompasses the entire Whiteout map.
5. Issues radio warnings.
6. Once hostile, remains hostile for the remainder of the raid.
7. Uses the Parallax exclusively. No secondary weapon.
8. Uses enhanced movement and special traversal.
9. No summoned reinforcements.
10. Attempts to escape when critically injured.
11. Spawns at a fixed observation post with randomized patrol positions.
12. Commands existing Eidolon security personnel and fights opposing factions.

### Round 2 — Detailed mechanics

13. Becomes strategically aware of the player after first legitimate detection.
14. Proximity aggression requires confirmed detection within 100 meters.
15. Radio warning and aggression begin simultaneously.
16. Binocular observation creates suspicion but does not independently trigger hostility.
17. Weather imposes minimal perception penalties.
18. E-Frame power is persistent, with equipment damage affecting functionality.
19. Supports expanded authored traversal, including controlled drops.
20. Immune to fall damage during valid special traversal actions.
21. Uses a unique boss health pool.
22. Has unlimited ammunition reserves.
23. Has finite usable medical supplies.
24. Equipment components can be damaged individually.
25. Escape behavior activates below 15% maximum health.
26. Escapes through secure shelter.
27. Successful escape permanently removes him from the current raid.
28. Guaranteed spawn in every Whiteout raid.
29. No boss HUD or boss health bar.
30. Shares legitimately observed threats with existing Eidolon security personnel.
31. Uses a synthetic processed radio voice.
32. E-Frame produces distinctive audible actuator sounds.
33. Uses the shared character rig with exclusive animation layers.
34. Recovered equipment is always fully functional.

### Round 3 — Final encounter mechanics

35. Observation range encompasses the entire visible map.
36. Frequently observes through the Parallax.
37. Retains the last known player position indefinitely, with decreasing confidence.
38. Issues a radio transmission upon first detection.
39. Maximum health equals three times normal scav health.
40. Uses existing body-part damage and armor calculations.
41. Medical supplies can restore health and stop bleeding.
42. Fixed difficulty, independent of player progression.
43. Sprint speed is 25% greater than the equivalent normal scav.
44. Continuous enhanced movement, reduced by equipment damage.
45. Navigation failure triggers recalculation and alternate destination selection.
46. Uses both shared and boss-exclusive traversal links.
47. Can resume combat if healed above the escape threshold before successfully escaping.
48. Completes escape after entering suitable shelter and becoming unobserved.
49. Selects the nearest suitable existing building as escape shelter.
50. Issues a synthetic radio transmission when escaping.
51. Supports global and proximity-based radio delivery depending on dialogue event.
52. No dedicated boss music.
53. Equipment damage produces visual, animation and audio changes.
54. Snow footprints use the standard character footprint system.
55. Guaranteed Parallax drop upon death.
56. Guaranteed E-Frame mobility module, with chances of additional modules.
57. Helmet is lootable; body armor is not.
58. Additional rewards include classified intelligence and an exclusive access key.

These decisions supersede conflicting earlier proposals.

## Station and lifecycle

The [B03 visibility range](../../scripts/world/whiteout/observatory.gd) extends the existing station on its downhill side. Concrete feet carry bolted steel shoes, cross braces and joists. Galvanized stairs reach the raised deck. Rails leave clearance at the orange hoist markings. Paired optical heads feed a sealed box with cable loops, recessed vents, fasteners and a service label. The deck looks across the campus. The original watch corridor supplies a sheltered route behind it. This pass leaves terrain, gates and extraction rules intact. The [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md) and [Station 07](../Woodlands/station07/README.md) informed the scale and finish.

Raid inserts the commander at the same post after navigation sync and the regular roster roll, before play begins. Only the empty map review fixture suppresses deployment. Six positions on and around B03 are snapped to the map. The raid seed determines the next distinct stop. The ordinary Whiteout crew distance cull never disables this actor. He stays in the scavenger list used by combat and the existing snow track pool. The station accepts one deployment and one terminal outcome.

The [controller](../../scripts/ai/overseer.gd) owns the decision for each tick. Death and extraction terminate it. Committed physical traversal lands first. Treatment can be interrupted by a hit. Withdrawal takes precedence over normal reload, treatment and repositioning. Otherwise the actor can engage a visible threat, investigate sound, follow a stored report, scan or patrol. A medical recovery can end withdrawal. Hostility remains latched.

The [senses](../../scripts/ai/overseer_senses.gd) store one player track independently of the immediate opponent. Player position schedules tests. Only a clear eye or torso ray admits direct evidence. The existing thermal signature and atmosphere adjust resampling after visibility is established. This needs no second thermal camera. Nominal scans are 83 ms nearby and 240 ms beyond 125 m. A rotating group of up to 24 other candidates is considered every 280 ms. The real sight direction, current weapon state and a silhouette test gate the continuous hold timer. Stale sightings retain their coordinates with decreasing confidence. Hearing and incoming hits can produce imprecise leads.

The security role uses the existing contract faction. Only allied squad IDs on this shift are registered. With the native director, the list also includes allied groups whose bodies are unloaded. Raid relays the snapshot to their group memory. Without the extension the ordinary squad board carries the report. The commander may engage freight crews and infected without making an unobserved player his target. He has no roster creation path.

The [route controller](../../scripts/ai/overseer_route.gd) owns translation. It uses RaidRoutes, existing stair links and unlocked door interactions. Stalls allow the DPM step and ledge probes to try a physical recovery. Two failed requests with a retry delay release the destination. The one-way hoist descent is on layer 2 and is available only after ground, clearance, condition and onward-route checks. Only a landing near the validated endpoint waives impact injury. No runtime recovery moves the actor by directly setting his position.

At less than 45 of 300 HP, the nearest candidate is chosen by straight-line distance to an existing surface building with rooms. A ground-floor hall inside the footprint must have a valid route. Failed candidates are temporarily excluded. Underground sectors and open platforms do not qualify as secure exits. The commander remains vulnerable inside. Removal requires a grounded interior arrival, 1.5 s of cover and a final visibility check from both the player's eye and the active camera. Looking away alone is insufficient. Death produces one searchable body. Escape cancels the sender and removes the actor without a body.

## Character and recovery

The [source record](../../assets/scavs/overseer_SOURCE.txt) identifies the user-supplied model. The conversion retains the finger chains and skinned body, sets a 1.86 m standing height and uses the shared procedural pose system in place of the supplied clip. Godot generates mesh LODs and mipmaps for the three 2048 px PBR maps. [Secondary motion](../../scripts/ai/overseer_gear.gd) follows rig joints. Aim, reload, cycle, treatment, bracing, injury and landing modify a single pose. Nearby hardware is drawn to 75 m. Pose updates slow beyond 55 m and 180 m.

The standard scav damage path receives torso, head and limb hits. The existing Helmet calculation applies to the sealed shell. Frame condition tracks the mobility unit, each leg, load supports, arms, power and sensors. Faults alter the related ability, joint alignment, indicator and actuator response. A fresh frame gives 1.25 times scav sprint speed. Two 2.8 s treatments can each stop bleeding and restore up to 55 HP. The default delay between completed treatments is 18 s. Timing, reposition chance and optional loot are in the controller's tuning dictionary. The existing Parallax definition supplies the magazine, cycle and reload. Reserve is supplied per reload and discarded on death.

| Recovered item | Use |
| --- | --- |
| M-77 Parallax | The held stack with remaining magazine contents |
| E-Frame mobility harness | Outer clothing slot, 12% movement assistance and linked recovery |
| Sealed helmet | Fresh shell with 120 durability |
| Classified intercept | Valuable carrying the HELIX countersign record |
| Command key | Existing Borealis security and executive credentials |
| Stabilizer cuffs | 42% roll, glove slot, linked handling modifiers |

The first five rows are guaranteed. Component damage is raid-local. The body armor and reserve are excluded. Corpse transfer, extraction and profile persistence use normal inventory stacks. The key shares existing clearance classes and does not create a new location.

## Authoring a transmission

Register a profile, sender and uniquely named event in [radio.json](../../data/radio.json). A profile supplies low and high cutoff frequencies in Hz and a pitch multiplier. A sender provides display name, faction, channel, profile, quality, optional encryption and minimum spacing. Events override sender fields. Give each event a sender ID, an imported audio path, caption text, priority and cooldown in seconds. Omitting `range` permits global delivery. A local event needs a spatial owner and a radius in metres. Its signal strength falls with distance. No receiver operation reports positions back to AI.

After the gameplay condition succeeds, a scene node can request playback with `raid.receiver().request("watch", self)`. Use the new event ID for other senders. The boolean return indicates acceptance for immediate or queued play. Observe `started(id)` and `ended(id, interrupted)` for presentation callbacks. Use `cancel(self)` on a terminal transition. Weak references also reject removed owners. Missing senders and audio are refused. Repeated IDs are suppressed. An urgent event with `interrupt` can bypass sender spacing and preempt a lower priority interruptible event. Queued events expire after `ttl` seconds, default 12, and recheck delivery before starting.

The [receiver](../../scripts/field_os/radio.gd) creates a private filtered bus on demand. A short opening signal precedes the voice. The [strip](../../scripts/field_os/radio_strip.gd) draws a smoothed history of the 220–4200 Hz band from a 1024-point spectrum analyzer. The caption uses translated text and optional `subtitle_start` and `subtitle_end` in clip seconds. The default window is the entire voice. The closing sound clears the caption, then the receiver releases the stream and stops processing. Reduced motion lowers sampling from about 30 to 12.5 Hz. Open UI, pause and death suppress the strip. Closing the scene releases its bus.

The nine spoken events cover [first contact](../../assets/audio/field/watch.wav), a combined first contact inside the perimeter, later perimeter crossing, sustained aim, a direct hit, survey observation, lost sight, equipment failure and [withdrawal](../../assets/audio/field/withdraw.wav). The local calls are `glass`, `lost` and `fault`. Critical warnings are global. Voice generation and sound provenance are in [audio credits](../../assets/audio/CREDITS.md).


# HELIX implementation and capture log

December 17, 2026 · Godot 4.7.2 · Windows

The six pathways, 23 active families, 115 active levels and 33 passives are integrated in the project. Production acceptance remains open. The [decision register](TRACE.md) links each of the 190 decisions to the relevant source and evidence and lists all 17 acceptance gates.

## Playing and authoring

Open **Adaptive Evolution** from Medical in the bunker. During a raid, open HELIX in FIELD OS to inspect your build. Make changes in the bunker.

- **Pathways** — Choose a pathway, then Active or Passive. The [unlock checklist](menu-start.jpg) shows your progress. Choose a missing prerequisite to jump to it. The [upgrade preview](menu-upgrade.jpg) shows what changes at the next level. **Full effects** lists the details and **Evolutions** [compares each choice](menu-evolutions.jpg) with the base ability.
- **Loadout** — [Select a slot](menu-loadout.jpg) to assign a learned ability, swap with another slot, change its key or limit its level. **Max** uses the highest level your training and infection allow. [Manage passives](menu-passives.jpg) shows their effects and capacity costs.
- **Laboratory** — Select a [research topic](menu-install.jpg) to see the required sample, stash count and unlocks. Install the lab at the medical bench. Confirming analysis consumes one sample. Select an analyzed topic to read its notes.
- **Inspection** — Check injuries, active slots and equipped passives. In a raid, this page also shows recovery times and reasons an ability is unavailable.

The default keys are Q, E and X. Press the same key after 0.5 seconds to end a sustained power. Last Stand triggers automatically. Treatment can make a learned adaptation dormant.

The project keeps [definitions and tuning](../../data/helix.json) in JSON. Run [the source checker](../../tools/check_helix.py) before importing changes. It checks duplicate JSON keys, roster size, exclusions, progression, compatibility and levels. [HelixDB](../../scripts/helix/helix_db.gd) checks the game item catalogue, effect vocabulary and references. Data errors produce diagnostics. Neither tool proves that every executor behaves correctly.

### Migration and ownership

- The [career profile](../../scripts/core/profile.gd) retains the existing save envelope. Its genome section uses schema 2. Old actives retain the three previously available levels and saved slot caps. Sensory maps to Hyperawareness. Heat Dissipation becomes Thermal Regulation with Heat Resistance. Former passive slots migrate to the passive bank within capacity. The original learned list survives duplicate filtering. Bunker changes use one snapshot, validation, save and rollback path.
- [Progression](../../scripts/helix/helix_progression.gd) gates lab work, learned levels, prerequisites, specimen spending and expression. The existing medical potential, cost, specimen and field-study gates still apply where present. Inventory, currency and learned levels remain on the career. The raid checkpoint also stores genome progress. A successful extraction halves remaining instability once. A loss grants no relief.
- [Raid execution](../../scripts/helix/helix_controller.gd) validates state, availability, compatibility, reserves and movement before charging. No refund follows a committed action. Sustained cooldowns start on release. Instant strike recovery begins at execution, the three-shot volley finishes committing on its last emission, and a grab recovers on release. Interruption charges the ordinary recovery. Death and settlement clear transient actions. [Combat](../../scripts/helix/combat.gd) uses the existing damage API and hitboxes. Player targets are excluded.
- [Deployment](../../scripts/coop/manifest.gd) validates the equipped subset. [Co-op world](../../scripts/coop/world.gd) routes slot input by the existing owner and sequence, sends phase deadlines, shield state, vitals, fatigue and growth receipts. Authority over the raid resides on the host. The project uses local careers, so pre-raid point history and legitimately earned unlocks cannot be independently attested from this packet. Use matching builds on both peers.
- [FIELD OS and bunker](../../scripts/ui/helix/assay.gd) share one clinical interface. The [HUD](../../scripts/ui/hud.gd) shows temporary slot feedback. Nominal branch statistics and contextual live instability costs appear separately. EIDOS reports observations in diagnostics.

## Tuning choices

These are initial calibration choices. They need a longer economy and encounter playtest.

- Start with 4 AP. Installation costs 1,200 scrip. Each unique assay consumes one specified specimen and grants 3 AP and 2 capacity, from 6 to 20. A first eligible discovery awards 2 AP. A qualifying extracted haul with successful use awards 1 AP. The first, third, seventh and fifteenth credited raids per family each grant 1 AP. Contacts, completed traversal, actual regeneration, shield absorption and 25 m of grounded travel on selected powers qualify. Some noncombat families lack a dedicated use milestone.
- New levels cost 1 through 5 AP. Prerequisite-dependent families, passives costing at least 3 and level III require pathway analysis. Level IV, Predator Form and evolution choice require the Eidolon protocol. Switching an evolution costs 550 scrip and locks further changes for 90 real seconds. A single choice applies from level IV or immediately on evolved passives. Infection thresholds of 20, 30, 40, 50 and 60 gate expression, subject to individual minima of 15–60. A low-minimum family can express level I below 20. Diagnostic bands use 20-point steps. Legacy medical symptoms and lethal infection at 100 remain distinct.
- Each normal commitment adds 1 infection and 0.4 activity before the existing medical modifiers. Overlap adds 2 infection and 2 instability. Evolution adds 10% to instability, poor energy or hydration adds 20%, three same-path passives save 5%, and a qualifying pair saves 5%. Rest removes 0.125 instability per second. Movement or bleeding scales this to 30%, poor reserves or lethal temperature to 40%, and suppression accelerates recovery. At 100 instability a 20-second crisis starts. Suppressant treatment clears the timer and removes 30 instability. Expiry sets 80 instability and calls the existing incapacitation or death path.
- Exclusions pair Anchoring with Pounce, Predator Form with Bulwark, and Dermal Camouflage with Dermal Thickening. Synergies pair Recovery with Accelerated Clotting, Overdrive with Improved Endurance, Tendril Lash with Tendril Efficiency, and Resonance with Auditory Enhancement. Predator Form allows Overdrive, Pounce, Tendril Lash, Bone Spikes, Seismic Slam and Bio-Spike. Body-region occupancy still applies.
- Base melee is 20. Lash sweeps five angular sections across 100 degrees at 3 m for 2.5 times base. Wide Sweep covers 145 degrees at 4 m. Piercing Impact covers 26 degrees at 3.75 times base. Grasp restrains for up to 1.2 seconds. Heavy targets resist restraint. Maximum health approximates mass. Bio-Spike emits three 1.3-times-base shots 0.17 seconds apart at 55 m/s. Corrosion schedules six 0.35-times-base ticks with 0.025 hitbox armor loss per tick and 2 helmet durability loss on eligible head contacts. Slam starts at three times base and falls off to 10%. The hit query caps at 256 shapes. Bulwark has a 90-damage pool with a projected 0.70 by 0.78 m ellipse. Carapace adds 55 points and absorbs 35% of residual regional damage while intact.
- Recovery drains 0.65 energy and hydration each second at level I. Tissue Reconstruction treats eligible limb severity at 0.018 per second. The game tracks limb severity, so severe trauma stands in for fractures. Clotting uses 48 seconds against a nominal 60-second bleed because ordinary untreated bleeding is persistent. Last Stand holds health at one for eligible wounds before ordinary death processing, excludes direct kills, drowning, heatstroke, hypothermia and falls, then exhausts stamina and imposes 45 seconds of penalties. Override suspends eligible stamina, breath, food and water costs. Damage, external hazards and instability remain live.
- The [Whiteout cache](../../scripts/world/whiteout/operations.gd) adds a sample and plate at restricted B2-07. The C02 custody receipt or one of three MedTac records supports advanced analysis. [Building ladders](../../scripts/world/building_ladder.gd) register authored anchors, including the Whiteout D01 ladder. Keep the lower approach and upper exit unobstructed. Both need floor support. The host tests the aimed point, full capsule path and final support, then uses the [movement solver](../../scripts/dpm/dpm_controller.gd). Forward climbs, releasing forward holds Wall Grip, and jump or back drops. Grapple follows the checked route. Conventional ladder interaction remains available. Pounce tests eight segments and the destination slope. The fixture exercises the same component on a test platform. The complete Whiteout route has not been walked in a live raid.

### Passive capacity costs

- **1** · Enhanced Reflexes, Traversal Efficiency, Auditory Enhancement, Ocular Adaptation, Tendril Efficiency
- **2** · Improved Endurance, Joint Reinforcement, Enhanced Balance, Vestibular Adaptation, Peripheral Awareness, Tissue Resilience, Joint Stability, Fall Resistance, Dermal Thickening, Accelerated Clotting, Cellular Resilience, Improved Recovery, Scar Remodeling, Cold Adaptation, Pulmonary Efficiency, Toxin Filtration, Metabolic Surge, Environmental Acclimation, Enhanced Unarmed Strength, Organic Tissue Resilience
- **3** · Muscular Hypertrophy, Neural Coordination, Skeletal Density, Thermal Regulation, Resource Efficiency, Biomass Efficiency
- **4** · Tissue Regeneration, Mutation Recovery

## Evidence

Runs used the bundled Godot console, per-process test saves and local peers. Scope overlaps between runs. Counts must be read separately.

| Run | Result |
|---|---|
| Revised Adaptive Evolution menu, HELIX and FIELD OS | 1,648 checks passed. Includes browsing every family, upgrade comparisons, cancellation, confirmation, slots, passives and raid restrictions |
| Pre-change definition and activation smoke check | 48 checks passed |
| HELIX, thermal infection, profile, migration, FIELD OS, Redline, third person and audio | 1,987 checks passed before the last interaction, timing and presentation edits |
| Focused sensory, strike, shield, signature, traversal, transaction and physiology rerun | 76 checks passed |
| HELIX, thermal infection, profile, migration, FIELD OS and vehicle use after adding the boss and climbing fixtures | 1,057 checks with 9 failures, all in the vehicle fixture. The fixture aimed from the eye and asserted first-person return while spawning in chase mode |
| Vehicle use after explicitly selecting the original fixture's first-person camera and adding a separate chase-mode Bulwark boarding case | 145 checks passed |
| Independently specified base windows for every family and five-level activation, effect, interruption and cooldown sweep for 19 actives, plus untreated crisis expiry | 674 checks passed. Last Stand and the three movement powers use separate fixtures |
| Bunker services, unlocks, inventory transactions, migration, passives and evolution choices | 531 checks passed before the last anatomical layout edit |
| Stalker movement, occlusion, dusk versus daylight, Redline response and the starter suppressant | 20 checks passed |
| Final player hand, weapon hold and transaction checks including all five clinical pages | 45 checks passed after setting the first-person hands fixture to use that camera |
| Co-op integration scene | 110 checks passed with a first-person fixture |
| Two peers on loopback with rejoin | Host accepted one level II guest Overdrive, retained the pawn after reconnect and both peers settled and reloaded |
| Impaired loopback | Passed both peers with all 24 RTT and loss combinations, the 800 ms burst, rejoin and settlement. Host lost 62 transient messages and guest lost 71. Peak queues reached 8 on each peer. The host recorded 900 samples, 124 late ticks and 0.628, 1.182 and 1.797 ms replication times |

The [HELIX scenarios](../../tests/test_helix.gd) exercise a Runner, solid cover, the Collector, corrosion timing, radial contact, shielding, invalid anchors, a surveyed test platform and Pounce. The evidence fixture uses a stationary then moving Stalker, 15 cm and 80 cm partitions, character dusk state, one Redline observer and the medical application of a real starter dose. The [AI test](../../tests/test_ai.gd) covers moving infected, suppression and overload. The [peer harness](../../tests/coop/peer.gd) uses a temporary local career. An early stress run failed coverage because disconnect replaced the guest link before all windows ran. A second run also counted time spent streaming the map. The HELIX stress fixture now starts impairment on active raid traffic and completes the windows before rejoining. The assertion still requires all 24 delay and loss combinations and the burst.

Reproduction from the project root in PowerShell follows. The full combined command includes the latest fixtures and will have a different count from the incremental runs.

```powershell
python tools/check_helix.py
$env:LH_SUITES = 'helix,thermal_infection,profile,profile_migration,field_os,redline,third_person,audio,vehicle_use'
$env:LH_TESTS = ''
.\Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_runner.tscn
$env:LH_SUITES = 'ai'
$env:LH_TESTS = 'sensory_adaptation'
.\Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_runner.tscn
.\Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/coop/checks.tscn
$env:LH_COOP_HELIX = '1'
python tests/coop/run.py 2 --raid --rejoin --impair
.\Godot_v4.7.2-stable_win64_console.exe --path . --resolution 1280x720 --disable-vsync res://tests/screenshot.tscn -- scene:res://tests/helix_review.gd .tmp/helix.png
```

The [bunker review](../../tests/helix_menu_review.gd) uses a temporary career. Set `LH_MENU_REVIEW` to an existing output directory and run the screenshot command above with `scene:res://tests/helix_menu_review.gd`. The [raid review](../../tests/helix_review.gd) accepts `LH_HELIX_MENU_OUT` to capture just the four revised FIELD OS pages in a separate directory.

### Gameplay captures and measured cost

[Review harness](../../tests/helix_review.gd) · Everglades seed 31 · clear day · Intel Iris Xe · Forward+ · 1280 × 720. This uses a seeded test loadout, invulnerable survivor and live raid. For the first three mutations the controller clock is held at chosen phases while the camera settles. These are stills. A separate front camera shows attachments on the live third-person body. The captures cannot establish continuous motion quality, collision or sound.

| State | View A | View B |
|---|---|---|
| Initial and restored stance | [Approach](approach.jpg) | [After retraction in first person](ready.jpg) |
| Bone Spikes | [Guard](bone_spikes-first.jpg) | [Guard](bone_spikes-third.jpg) |
| Bulwark | [Inside](bulwark-first.jpg) | [Coverage](bulwark-third.jpg) |
| Tendril Lash | [Wide Sweep](tendril_lash-first.jpg) | [Extension](tendril_lash-third.jpg) |
| Predator Form | [Hands](predator_form-first.jpg) | [Shoulders](predator_form-third.jpg) |
| Reinforcement with Carapace | [Weapon clearance](reinforcement-first.jpg) | [Rear view](reinforcement-third.jpg) |
| Additional inspection cameras | [Predator Form](predator_form-detail.jpg) | [Carapace](reinforcement-detail.jpg) |
| FIELD OS | [Diagnostics](field-os.jpg) | [Pathways on the tablet](pathways.jpg) |
| FIELD OS | [Loadout](loadout.jpg) | [Laboratory](laboratory.jpg) |
| Clinical view | [Inspection](inspection.jpg) | Regional injuries and active status |

| Live scene phase | Mean ms per rendered frame over 90 frames | Engine static memory in bytes | Nodes |
|---|---:|---:|---:|
| Before activation | 43.43 | 908,747,637 | 20,117 |
| Bone Spikes active | 42.59 | 909,797,767 | 20,197 |
| After release | 45.74 | 910,530,920 | 20,214 |

The revised tablet review sampled 90 frames with Loadout open at 45.73 ms per frame and 90 in the same raid after retraction at 43.69 ms. Concurrent tests, camera movement and the tablet render all contribute. This comparison cannot isolate the menu changes.

The live scene changed during sampling and other tests ran on the machine. Static memory increased by 1,783,283 bytes and node count by 97 over this interval. These samples cannot isolate mutation overhead, establish a speedup or rule out a leak. The first ordinary two-peer run reported 452 host samples, 73 late ticks and a replication time triplet of 0.652, 1.174 and 2.123 ms. No matched unmodified build, long soak or dense horde benchmark was recorded.

A second run with `LH_HELIX_CLEANUP=1` and `--verbose` closed FIELD OS, ended all mutations, freed the entire raid and waited 24 frames. Nodes fell from 20,226 to 14 and engine static memory from 936,969,318 to 569,837,278 bytes. Godot still reported seven texture RIDs and one RefCounted instance at shutdown. The same warnings appeared in the ordinary captures. Ownership remains unresolved. The test does not establish leak-free operation.

### Tendril review

[Tissue](../../scripts/helix/tissue.gd) uses the solved right elbow and wrist and the collision-limited target. The [tendril surface](../../scripts/helix/tendril.gd) uses a cached indexed mesh with 18 strands up close and 11 beyond ten metres. The [shader](../../shaders/helix_tendril.gdshader) bends the core, twists muscle around it and lets smaller strands curl away. Both Lash and Grapple use the red muscle material. Grapple keeps a narrower profile. The visual sweep passes through five sector centers at 50 ms intervals beginning at the configured windup. The combat code owns range, timing and damage.

Set `LH_TENDRIL_OUT` to an existing directory for the raid review. It captures Wide Sweep at 155, 345, 420, 470, 615 and 770 ms from each gameplay camera, plus [a side view](tendril_lash-side.jpg), [a shadow test](tendril_lash-shade.jpg) and release. The first-person still above uses 470 ms and the chase view uses 345 ms. The side camera and shadow caster exist only in the review. The controller clock is held for each still. These views do not establish continuous motion quality or rule out clipping of outer fibres near walls.

A focused rerun of the strike, surveyed traversal, menu and transaction scenarios passed 304 checks, including contact, mesh reuse, wrist bounds and release. The headless test attaches the tissue and a camera to the solved rig because the headless body skips mesh creation.

The last 1280 × 720 run on Iris Xe averaged 44.05 ms per frame at idle and 39.93 ms during a held strike, over 90 rendered frames each. Static memory moved from 911,292,981 to 912,950,837 bytes. Concurrent tests and other changes in the raid prevent attributing the difference to the tendril. The mesh uses 18,304 triangles near the camera and 3,036 at distance. Grapple shares the material and geometry but has no separate capture here.

### Remaining work

- [Tissue](../../scripts/helix/tissue.gd) uses a dedicated tendril surface and a separate deforming surface for other mutations, with distance LOD and player IK. [Pulse](../../scripts/helix/pulse.gd) synthesizes local positional audio. Stills show the raised guard, plate silhouette, extended lash, returned weapon and physical tablet. Fine tissue detail and hand transitions need work. The chase view hides portions of the forearms and chest. Predator Form is partly obscured by foliage. Clothing clearance is approximate. No full animation clips, garment variants, listening pass or multi-lighting review.
- Scav temperament reactions are limited to the legacy brain. The native simulation receives visibility changes. HELIX-specific Redline behavior uses observed symptom proxies, visible use and the existing event director. Dedicated containment chatter, detailed equipment detection, AI memory through every LOD transition and a full quest-to-analysis run remain unverified or incomplete.
- Remaining scenarios include repeated dense horde use, all armor and injury combinations, hostile network inputs, remote visual fidelity, interior wall materials, full heat and cold raids, long campaign pacing, and a continuous accessibility and input pass. Existing navigation edge and imported weapon UID warnings appeared in the runs. See [acceptance status](TRACE.md#acceptance-gates) for each gate.

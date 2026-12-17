# HELIX decision register and acceptance results

[Implementation, test runs and capture evidence](README.md)

Each decision below follows the supplied register. Validated means the cited check or direct inspection covered that decision at the indicated scope. Partial means at least one implementation or verification step remains. Missing elements are named where identified. A definition check alone confirms only configuration. Test names refer to [the HELIX suite](../../tests/test_helix.gd) unless otherwise identified.

71 validated and 119 partial. The wider acceptance gates remain open.

## Evidence index

| Key | Source | Evidence available |
|---|---|---|
| D | [helix.json](../../data/helix.json) · [helix_db.gd](../../scripts/helix/helix_db.gd) | check_helix.py and test_data_is_valid cover definitions |
| P | [helix_progression.gd](../../scripts/helix/helix_progression.gd) · [profile.gd](../../scripts/core/profile.gd) | test_transactions and test_equip_rules |
| E | [helix_db.gd](../../scripts/helix/helix_db.gd) · [helix_progression.gd](../../scripts/helix/helix_progression.gd) | test_evolution_and_milestones checks selection, cost, retries and resolved name |
| L | [helix_controller.gd](../../scripts/helix/helix_controller.gd) · [player.gd](../../scripts/player/player.gd) | test_activation_rules, test_active_windows_and_expression and test_raid_effects |
| U | [helix_effects.gd](../../scripts/helix/helix_effects.gd) · [helix_controller.gd](../../scripts/helix/helix_controller.gd) | test_passive_expression_and_legacy_heat checks every modifier and removal |
| F | [dpm_condition.gd](../../scripts/dpm/dpm_condition.gd) · [player.gd](../../scripts/player/player.gd) · [player_weapons.gd](../../scripts/player/player_weapons.gd) | test_activation_rules and test_raid_effects check movement and carry |
| H | [player_condition.gd](../../scripts/player/player_condition.gd) · [helix_controller.gd](../../scripts/helix/helix_controller.gd) | test_raid_effects checks reserves, injury, crisis and expiry |
| T | [player_thermal.gd](../../scripts/player/player_thermal.gd) · [player_condition.gd](../../scripts/player/player_condition.gd) | test_thermal_infection.gd and legacy heat migration |
| S | [helix_controller.gd](../../scripts/helix/helix_controller.gd) · [player.gd](../../scripts/player/player.gd) · [hud.gd](../../scripts/ui/hud.gd) | test_sensory_adaptation covers Hyperawareness |
| A | [combat.gd](../../scripts/helix/combat.gd) · [dpm_controller.gd](../../scripts/dpm/dpm_controller.gd) · [building_ladder.gd](../../scripts/world/building_ladder.gd) | test_shield_signature_and_travel and test_surveyed_route |
| C | [combat.gd](../../scripts/helix/combat.gd) · [player_melee.gd](../../scripts/player/player_melee.gd) | test_melee_strike and test_obstruction_boss_and_corrosion |
| B | [helix_controller.gd](../../scripts/helix/helix_controller.gd) · [player_condition.gd](../../scripts/player/player_condition.gd) · [dpm_controller.gd](../../scripts/dpm/dpm_controller.gd) | test_shield_signature_and_travel and test_raid_effects |
| R | [director.gd](../../scripts/events/director.gd) · [raid.gd](../../scripts/raid/raid.gd) | test_redline.gd covers ordinary encounters. HELIX evidence thresholds inspected in source |
| I | [encounters.gd](../../scripts/ai/drifters/encounters.gd) · [infected.gd](../../scripts/ai/infected.gd) · [helix_controller.gd](../../scripts/helix/helix_controller.gd) | test_shield_signature_and_travel checks recognition factors |
| G | [scav_director.gd](../../scripts/ai/scav/scav_director.gd) · [scavenger.gd](../../scripts/ai/scavenger.gd) | Source review of visibility and legacy temperament |
| M | [manifest.gd](../../scripts/coop/manifest.gd) · [world.gd](../../scripts/coop/world.gd) | test_transactions and two-peer Overdrive deployment |
| V | [tissue.gd](../../scripts/helix/tissue.gd) · [player_body.gd](../../scripts/player/player_body.gd) · [helix_fibre.gdshader](../../shaders/helix_fibre.gdshader) · [helix_skin.gdshader](../../shaders/helix_skin.gdshader) | Everglades first and third person stills in the capture log |
| W | [player_weapons.gd](../../scripts/player/player_weapons.gd) · [player_body.gd](../../scripts/player/player_body.gd) | Third-person suite and ready.jpg |
| Y | [pulse.gd](../../scripts/helix/pulse.gd) · [helix_controller.gd](../../scripts/helix/helix_controller.gd) | Rendered raid and test_audio.gd. No listening comparison |
| Q | [assay.gd](../../scripts/ui/helix/assay.gd) · [pages.gd](../../scripts/field_os/pages.gd) · [helix_screen.gd](../../scripts/ui/helix/helix_screen.gd) | test_transactions browses all nodes. field-os.jpg and pathways.jpg |
| J | [hud.gd](../../scripts/ui/hud.gd) · [helix_icons.gd](../../scripts/ui/helix_icons.gd) | Approach, transformed and ready HUD stills |
| O | [operations.gd](../../scripts/world/whiteout/operations.gd) · [helix_progression.gd](../../scripts/helix/helix_progression.gd) · [profile.gd](../../scripts/core/profile.gd) | test_transactions and authored loot source review |
| X | [test_helix.gd](../../tests/test_helix.gd) · [peer.gd](../../tests/coop/peer.gd) · [helix_review.gd](../../tests/helix_review.gd) | Test and capture log |

## Round 1

| Decision | Requirement | Status | Source and evidence keys | Specific evidence or limitation |
|---|---|---|---|---|
| R1.01 | Ability realism — Full biological superpowers. | Partial | D, L | check_helix.py and test_data_is_valid cover definitions. Full behavior unverified. |
| R1.02 | Player identity — Progressively mutated human who retains consciousness. | Partial | V, L | Everglades first and third person stills in the capture log. Full behavior unverified. |
| R1.03 | Purpose — Balanced combat, survival, traversal and sensory abilities. | Partial | D, C, A | check_helix.py and test_data_is_valid cover definitions. Full behavior unverified. |
| R1.04 | Strength — Powerful situational abilities with meaningful consequences. | Partial | L, H | test_activation_rules, test_active_windows_and_expression and test_raid_effects. Full behavior unverified. |
| R1.05 | Non-HELIX playstyle — Viable but more reliant on equipment and preparation. | Partial | F, L | No comparative balance playthrough. |
| R1.06 | Progression architecture — Five specialization pathways with hybrid builds (expanded to six by R1.07). | Validated | D, P | check_helix.py and test_data_is_valid cover definitions |
| R1.07 | Specialization — Add a sixth Offensive Mutation pathway. | Validated | D | check_helix.py and test_data_is_valid cover definitions |
| R1.08 | Discovery — Research, compounds and biological progression. | Partial | O, P | test_transactions and authored loot source review. Full behavior unverified. |
| R1.09 | Currency — Biological adaptation points earned through HELIX progression. | Validated | P | test_transactions and test_equip_rules |
| R1.10 | Evolution — Multiple upgrade levels and branching evolutions. | Validated | E, D | test_evolution_and_milestones checks selection, cost, retries and resolved name |
| R1.11 | Compatibility — Some advanced mutations biologically incompatible. | Validated | P | test_transactions and test_equip_rules |
| R1.12 | Persistence — Retain unlocked mutations and progression between raids. | Validated | P | test_evolution_and_milestones persists the selected branch and points. |
| R1.13 | Equipped actives — Three configurable slots. | Validated | P, Q | test_transactions and test_equip_rules |
| R1.14 | Passives — Limited by biological compatibility and capacity. | Validated | P, U | test_passive_expression_and_legacy_heat covers denial above capacity. |
| R1.15 | Activation — Dedicated keybinds only. | Partial | L | Three input actions plus automatic Last Stand. No complete rebinding exercise. |
| R1.16 | Resources — Instability, stamina and metabolic resources, contextual cooldowns. | Partial | L, H | test_activation_rules, test_active_windows_and_expression and test_raid_effects. Full behavior unverified. |
| R1.17 | Simultaneous abilities — Compatible abilities overlap with increased costs. | Validated | L | test_activation_rules checks surcharge and concurrent activation. |
| R1.18 | Loadout changes — Bunker only. | Validated | P | test_transactions and test_equip_rules |
| R1.19 | Existing Overdrive, Hyperawareness, Reinforcement and Recovery — Preserve and expand with progression and unique effects. | Partial | E, L | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R1.20 | Adrenal Burst — Merge into Overdrive as an evolution. | Validated | E | Adrenal Burst is selected under Overdrive only. |
| R1.21 | Nocturnal Adaptation and Resonance — Both individual sensory abilities. | Validated | D, S | check_helix.py and test_data_is_valid cover definitions |
| R1.22 | Carapace — Advanced Reinforcement evolution, visible tissue hardening. | Partial | E, V | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R1.23 | Pain Suppression — Separate active ability. | Validated | H | test_raid_effects checks reserves, injury, crisis and expiry |
| R1.24 | Biological Mimicry — Partial Drifter recognition suppression. | Partial | I | test_shield_signature_and_travel checks recognition factors. Full behavior unverified. |
| R1.25 | Myofiber Surge — Strength-specialized Overdrive evolution. | Validated | E, F | test_raid_effects measures the carrying limit. |
| R1.26 | Coagulation — Recovery upgrade. | Partial | E, H | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R1.27 | Tendril ability name — Tendril Lash. | Validated | D | check_helix.py and test_data_is_valid cover definitions |
| R1.28 | Transformation — Multiple muscular tendrils extend from forearm to form striking limb. | Partial | V | Everglades first and third person stills in the capture log. Full behavior unverified. |
| R1.29 | Attack — Wide directional sweep with damage and knockback. | Partial | C | Aimed sweep hits a Runner and applies mass-scaled velocity to the Collector. |
| R1.30 | Range — Extended melee roughly 2–4 m. | Partial | C | 3 m configured, contact at 2 m. Exact reach boundary unverified. |
| R1.31 | Enemy reactions — Mass-dependent knockback, stagger and potential knockdown. | Partial | C | Mass proxy and stagger. Knockdown limited to a Drifter slam. |
| R1.32 | Weapon integration — Lower weapon, transform one arm, strike, retract, return to ready. | Partial | V, W | Poses and return observed separately. No continuous clipping review. |
| R1.33 | Tendril evolutions — Sweep, concentrated impact and grabbing variants. | Partial | C, E | test_melee_strike and test_obstruction_boss_and_corrosion. Full behavior unverified. |
| R1.34 | Separate persistent mutation progression and temporary instability. | Validated | P, L | test_transactions and test_equip_rules |
| R1.35 | Advanced consequences — Physiological symptoms, visible mutations, faction reactions and instability. | Partial | H, V, R | test_raid_effects checks reserves, injury, crisis and expiry. Full behavior unverified. |
| R1.36 | Redline hostility and Drifter recognition respond to detectable biological changes. | Partial | R, I | test_redline.gd covers ordinary encounters. HELIX evidence thresholds inspected in source. Full behavior unverified. |

## Round 2

| Decision | Requirement | Status | Source and evidence keys | Specific evidence or limitation |
|---|---|---|---|---|
| R2.01 | Overdrive — Enhanced speed, acceleration, stamina efficiency and traversal. | Partial | F | test_activation_rules and test_raid_effects check movement and carry. Full behavior unverified. |
| R2.02 | Overdrive branches — Adrenal Burst, Myofiber Surge, endurance-focused branch. | Partial | F, E | test_activation_rules and test_raid_effects check movement and carry. Full behavior unverified. |
| R2.03 | Pounce — Powerful directional leap for traversal and emergency evasion. | Validated | A | test_shield_signature_and_travel verifies a bounded leap and release. |
| R2.04 | Hydraulic Strike — Exclude. | Validated | D | Source validator excludes hydraulic_strike. |
| R2.05 | Wall Grip — Temporary biological adhesion for climbing authored surfaces. | Validated | A | test_surveyed_route holds without input then climbs and lands. |
| R2.06 | Motor passives — Enhanced Reflexes, Muscular Hypertrophy, Improved Endurance, Joint Reinforcement, Traversal Efficiency, Enhanced Balance. | Partial | U, F | test_passive_expression_and_legacy_heat checks every modifier and removal. Full behavior unverified. |
| R2.07 | Hyperawareness — Heightened visual and auditory awareness with clearer environmental cues. | Validated | S | test_sensory_adaptation checks movement echoes, directional hearing and overload. |
| R2.08 | Hyperawareness branches — Threat Perception, Enhanced Focus, Sensory Acuity. | Partial | E, S | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R2.09 | Nocturnal Adaptation — Improved dark vision with dynamic adaptation and bright-light sensitivity. | Validated | S | test_signal_evidence_and_field_treatment. Dusk and daylight exposure transition. Brightness comfort unreviewed. |
| R2.10 | Resonance — Detect nearby vibrations/movement through thin surfaces with ambiguous spatial cues. | Validated | S | test_signal_evidence_and_field_treatment. Moving Stalker sensed through 15 cm, blocked at 80 cm. Quiet target silent, no wall outline. |
| R2.11 | Neural Acceleration — Brief heightened perception and reduced input-related handling penalties without slowing game time. | Partial | F, S | test_active_windows_and_expression checks handling. No reaction time measurement. |
| R2.12 | Sensory passives — Auditory Enhancement, Ocular Adaptation, Vestibular Adaptation, Peripheral Awareness, Neural Coordination. | Partial | U, S | test_passive_expression_and_legacy_heat checks every modifier and removal. Full behavior unverified. |
| R2.13 | Reinforcement — Region-specific tissue strengthening with reduced flexibility. | Validated | B | test_raid_effects checks exposed legs and reinforced torso. The active sweep checks speed cost. |
| R2.14 | Carapace — Visible overlapping organic plates on vulnerable body regions. | Partial | V, B | Chest plates may be hidden from both standard cameras. |
| R2.15 | Structural evolution branches — Carapace, Kinetic Dampening, Skeletal Fortification. | Partial | E, B | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R2.16 | Bulwark — Temporary large organic forearm shield with limited durability. | Validated | B, V | test_shield_signature_and_travel and test_raid_effects |
| R2.17 | Anchoring — Brace against knockback, falls and crowd pressure. | Partial | B | test_shield_signature_and_travel and test_raid_effects. Full behavior unverified. |
| R2.18 | Structural passives — Skeletal Density, Tissue Resilience, Joint Stability, Fall Resistance, Dermal Thickening. | Partial | U, B | test_passive_expression_and_legacy_heat checks every modifier and removal. Full behavior unverified. |
| R2.19 | Recovery — Accelerated regeneration over time with substantial physiological resource consumption. | Validated | H | test_raid_effects checks reserves, injury, crisis and expiry |
| R2.20 | Recovery branches — Coagulation, Tissue Reconstruction, Systemic Recovery. | Partial | E, H | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R2.21 | Tissue Reconstruction — Recover significant soft-tissue injuries and gradually repair fractures. | Partial | H | Existing limb severity represents structural injuries. No independent fracture record. |
| R2.22 | Last Stand — Temporarily prevent critical incapacitation once per raid, followed by severe crash. | Validated | H | test_raid_effects checks reserves, injury, crisis and expiry |
| R2.23 | Pain Suppression — Suppress pain, injury-related handling and movement penalties without healing injuries. | Validated | H | test_raid_effects checks reserves, injury, crisis and expiry |
| R2.24 | Regenerative passives — Accelerated Clotting, Tissue Regeneration, Cellular Resilience, Improved Recovery, Scar Remodeling. | Partial | U, H | test_passive_expression_and_legacy_heat checks every modifier and removal. Full behavior unverified. |
| R2.25 | Temperature adaptations — Expand Cold Adaptation and Thermal Regulation with heat-resistance and extreme-environment evolution branches. | Partial | E, T | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R2.26 | Biological Mimicry — Alter biological signature and apparent infected status, detection dependent on behavior and infected type. | Partial | I | test_shield_signature_and_travel checks recognition factors. Full behavior unverified. |
| R2.27 | Thermal Masking — Exclude. | Validated | D | Source validator excludes thermal_masking. |
| R2.28 | Metabolic Override — Temporarily stop consuming physiological resources. | Partial | H | Stamina test passed. Full set of consumption paths unverified. |
| R2.29 | Dermal Camouflage — Adaptive exposed-skin pigmentation modestly improves concealment. | Validated | V, G, I | test_signal_evidence_and_field_treatment. Concealment bounded in darkness and reduced in daylight. |
| R2.30 | Adaptive passives — Cold Adaptation, Thermal Regulation, Pulmonary Efficiency, Toxin Filtration, Metabolic Surge, Environmental Acclimation, Resource Efficiency. | Partial | U, T | test_passive_expression_and_legacy_heat checks every modifier and removal. Full behavior unverified. |
| R2.31 | Tendril Lash — Directional sweep influenced by camera direction, valid targets and physical obstruction. | Validated | C, V | Runner contact, Collector contact and solid cover checked separately. |
| R2.32 | Tendril Lash branches — Wide Sweep, Piercing Impact, Grasping Tendril. | Partial | E, C | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R2.33 | Grasping Tendril — Grab, displace or restrain smaller enemies, larger enemies resist. | Partial | C | Collector resists. Small-target hold and release need a separate encounter. |
| R2.34 | Bone Spikes — Temporary sharp organic forearm structures for close-range combat. | Validated | V, C | Everglades first and third person stills in the capture log |
| R2.35 | Bio-Spike — Limited hardened biological projectiles from forearm. | Validated | C, V | test_melee_strike and test_obstruction_boss_and_corrosion |
| R2.36 | Corrosive Expulsion — Short-range fictional secretion applies damage over time and armor degradation. | Partial | C | Six scheduled ticks, first tick and expiry in the Collector fixture. Armor degradation needs a quantitative check. |
| R2.37 | Seismic Slam — Powerful biological ground impact with nearby stagger and displacement. | Partial | C, V | One boss contact and mass-limited reaction in the Collector fixture. |
| R2.38 | Tendril Grapple — Pull toward authored traversal anchors or ledges. | Validated | A, V | test_surveyed_route pulls onto an elevated landing and releases. |
| R2.39 | Predator Form — Temporary advanced offensive transformation enhancing movement, melee and mutation behavior while restricting firearm use. | Partial | F, V, C | test_activation_rules and test_raid_effects check movement and carry. Full behavior unverified. |
| R2.40 | Offensive passives — Tendril Efficiency, Enhanced Unarmed Strength, Biomass Efficiency, Mutation Recovery, Organic Tissue Resilience. | Partial | U, C | test_passive_expression_and_legacy_heat checks every modifier and removal. Full behavior unverified. |
| R2.41 | Five ability levels with advanced evolution choice. | Validated | D, E | check_helix.py and test_data_is_valid cover definitions |
| R2.42 | One evolution per ability, reassignment through bunker research. | Validated | E, P | test_evolution_and_milestones checks selection, cost, retries and resolved name |
| R2.43 | Shared instability, existing physiological resources and ability-specific cooldowns. | Validated | L | test_activation_rules, test_active_windows_and_expression and test_raid_effects |
| R2.44 | Major injuries, knockdowns and invalid movement states can interrupt certain abilities. | Partial | L, B | test_activation_rules, test_active_windows_and_expression and test_raid_effects. Full behavior unverified. |
| R2.45 | Mass, physiology, armor and boss-specific resistance affect results. | Partial | C | Boss tested. Full armor and species matrix outstanding. |
| R2.46 | Permanent subtle mutation changes plus dramatic temporary transformations. | Partial | V | Everglades first and third person stills in the capture log. Full behavior unverified. |
| R2.47 | Advanced unlocks — Progression requirements and relevant Eidolon research, samples or compounds. | Partial | O, P | test_transactions and authored loot source review. Full behavior unverified. |
| R2.48 | Abilities can outperform equipment in specialized situations but never universally replace firearms, medicine or survival equipment. | Partial | F, H | test_activation_rules and test_raid_effects check movement and carry. Full behavior unverified. |

## Round 3

| Decision | Requirement | Status | Source and evidence keys | Specific evidence or limitation |
|---|---|---|---|---|
| R3.01 | Infection increases through exposure, biological activity and specific events. | Partial | L | test_activation_rules, test_active_windows_and_expression and test_raid_effects. Full behavior unverified. |
| R3.02 | Unlocks persist, infection severity influences availability and strength. | Validated | L, P | test_activation_rules, test_active_windows_and_expression and test_raid_effects |
| R3.03 | Instability range 0–100% with escalating thresholds. | Validated | D, L | check_helix.py and test_data_is_valid cover definitions |
| R3.04 | Ability-specific instability costs influenced by evolution, infection and physiological condition. | Partial | L | test_activation_rules, test_active_windows_and_expression and test_raid_effects. Full behavior unverified. |
| R3.05 | Dynamic recovery affected by rest, physiology and suppressants. | Partial | H | test_raid_effects checks reserves, injury, crisis and expiry. Full behavior unverified. |
| R3.06 | Critical instability triggers tremors, sensory disturbances, involuntary symptoms and possible ability interruptions. | Partial | L, H | test_activation_rules, test_active_windows_and_expression and test_raid_effects. Full behavior unverified. |
| R3.07 | Terminal instability creates critical biological crisis with limited stabilization opportunity. | Validated | H | test_active_windows_and_expression checks survival until the final 0.25 s and the untreated crisis cause. |
| R3.08 | Suppressants temporarily suppress infection and instability without deleting learned mutations. | Validated | H, T | test_signal_evidence_and_field_treatment. Starter suppressant consumes the item, reduces severity, relieves 30 IS and leaves learned mutations intact. |
| R3.09 | Instability partially resets on successful extraction. | Validated | P | test_transactions and test_equip_rules |
| R3.10 | Points from HELIX-related experiences, research and progression milestones. | Partial | O, P | test_transactions and authored loot source review. Full behavior unverified. |
| R3.11 | Meaningful use grants bounded progression with diminishing returns. | Validated | L, P | test_evolution_and_milestones checks one credit per raid and four lifetime thresholds per family. |
| R3.12 | Research from authored Eidolon locations, classified containers, quests and rare infected encounters. | Partial | O | Authored Whiteout and legacy discovery hooks. End-to-end quest delivery unverified. |
| R3.13 | Research items permanently unlock knowledge after analysis. | Partial | O, P | test_transactions and authored loot source review. Full behavior unverified. |
| R3.14 | Upgrade existing bunker medical infrastructure into HELIX laboratory. | Partial | P, Q | Profile bench upgrade, no separate placeable station. |
| R3.15 | Advanced requirements — Adaptation points, prerequisite abilities and relevant research. | Partial | P | test_transactions and test_equip_rules. Full behavior unverified. |
| R3.16 | Gradual early/middle/late-game pacing. | Partial | P | No campaign-length economy calibration. |
| R3.17 | Moderate resource cost and biological recovery period for respecialization. | Validated | E, P | test_evolution_and_milestones verifies fee and lockout. |
| R3.18 | Death preserves mutations, progression and analyzed research. | Validated | P | test_transactions and test_equip_rules |
| R3.19 | Capacity expands through progression and specialized research. | Validated | P | test_transactions and test_equip_rules |
| R3.20 | Most active combinations allowed, advanced incompatible mutations cannot coexist. | Partial | P, L | test_transactions and test_equip_rules. Full behavior unverified. |
| R3.21 | Variable passive capacity costs based on strength/complexity. | Validated | P, U | test_transactions and test_equip_rules |
| R3.22 | Compatible, synergistic, conflicting, mutually exclusive relationships. | Partial | P | Explicit exclusions and synergy. Occupancy conflicts apply on activation. |
| R3.23 | Specific complementary mutations provide modest physiological/functional benefits. | Partial | L | test_activation_rules, test_active_windows_and_expression and test_raid_effects. Full behavior unverified. |
| R3.24 | Prevent equipping conflicting mutations. | Validated | P | test_transactions and test_equip_rules |
| R3.25 | Major transformations occupy body regions, conflicting simultaneous transformations prohibited. | Validated | L | test_melee_strike rejects an occupied arm. |
| R3.26 | Predator Form uses specialized subset of compatible offensive/motor mutations. | Validated | L | test_shield_signature_and_travel accepts spikes and rejects Recovery during Predator Form. |
| R3.27 | Hybrid flexibility, specialists gain deeper abilities/efficiency. | Partial | P, L | test_transactions and test_equip_rules. Full behavior unverified. |
| R3.28 | Permanent visuals — Only subtle skin changes. | Partial | V | Everglades first and third person stills in the capture log. Full behavior unverified. |
| R3.29 | Distinct pathway-specific biological appearance, blended for hybrids. | Partial | V | Blended pigment only. No separate scars per path. |
| R3.30 | Predominantly asymmetric mutations with ability-specific exceptions. | Partial | V | Everglades first and third person stills in the capture log. Full behavior unverified. |
| R3.31 | Animate growth, extension, deformation and retraction. | Partial | V | Everglades first and third person stills in the capture log. Full behavior unverified. |
| R3.32 | Equipment-aware transformations using authored mesh deformation and clearance rules. | Partial | V, W | Hand locks and armor offset. No garment-specific deformation. |
| R3.33 | Unique organic sound, breathing changes and physiological strain for major mutations. | Partial | Y | Rendered raid and test_audio.gd. No listening comparison. Full behavior unverified. |
| R3.34 | Equivalent anatomical transformation in first and third person. | Partial | V | Everglades first and third person stills in the capture log. Full behavior unverified. |
| R3.35 | Physical examination, character inspection and FIELD OS biological analysis. | Partial | Q, V | test_transactions browses all nodes. field-os.jpg and pathways.jpg. Full behavior unverified. |
| R3.36 | Physical tissue growth, organic deformation, restrained particles and physiological screen effects. | Partial | V | Everglades first and third person stills in the capture log. Full behavior unverified. |
| R3.37 | Redline detection through visual observations, witnessed use and appropriate detection equipment. | Partial | R | test_signal_evidence_and_field_treatment. Visible Bulwark increases suspicion. No scanner hardware exercise. |
| R3.38 | [Superseded by Redline's hostile baseline](../Lore/JCC_AND_REDLINE.md#opening-relations). | Legacy behavior verified | R | test_signal_evidence_and_field_treatment still checks low-severity neutrality outside restricted areas. [Migration pending](../Lore/JCC_INTEGRATION.md#implementation-sequence). |
| R3.39 | High-infection Redline escalates containment response, radio callouts and coordinated engagement. | Partial | R | test_signal_evidence_and_field_treatment. Persistent observed symptoms trigger hostility. Radio delivery and coordination unverified. |
| R3.40 | Drifter recognition depends on biological signature, behavior, distance and infected type. | Partial | I | test_shield_signature_and_travel checks recognition factors. Full behavior unverified. |
| R3.41 | Suspicious behavior, proximity and hostile actions can compromise mimicry. | Partial | I | test_shield_signature_and_travel checks recognition factors. Full behavior unverified. |
| R3.42 | Different special infected archetypes recognize/respond differently. | Partial | I | test_shield_signature_and_travel checks recognition factors. Full behavior unverified. |
| R3.43 | Confirmed visible mutations influence scav fear, aggression and retreat according to psychology. | Partial | G | Legacy fear and aggression adjustment. Native simulation has visibility only. |
| R3.44 | EIDOS observes progression and occasionally references it through environmental lore or diagnostics. | Partial | Q | Diagnostic observation only. |
| R3.45 | Authored traversal anchors, biological interactions and alternate exploration routes. | Partial | A, O | Existing ladder geometry supports an optional ascent. No bespoke route network. |
| R3.46 | Data-driven Godot ability resources, reusable execution components and centralized lifecycle. | Partial | D, L | check_helix.py and test_data_is_valid cover definitions. Full behavior unverified. |
| R3.47 | Integrate existing movement, combat, damage, medical, inventory and AI APIs. | Partial | L, F | test_activation_rules, test_active_windows_and_expression and test_raid_effects. Full behavior unverified. |
| R3.48 | Host-authoritative progression, activation, damage, effects and physiological state. | Partial | M | Host validates raid effects. Pre-raid progression comes from local careers. |
| R3.49 | Authoritative physics queries with obstruction, valid-target checks and deduplication. | Partial | C | test_melee_strike and test_obstruction_boss_and_corrosion. Full behavior unverified. |
| R3.50 | Validated authored traversal anchors and collision-aware motion. | Validated | A | Unmarked grapple rejected and a surveyed route completed on a fixture. |
| R3.51 | Skeletal/procedural deformation, dedicated mutation animations and synchronized timing. | Partial | V | IK poses and procedural deformation. No authored full-body mutation clips. |
| R3.52 | Visibility-dependent animation/VFX detail with pooled temporary meshes/effects. | Partial | V | Reusable surface and distance LOD. No sustained allocation soak. |
| R3.53 | Automated ability tests and representative combat, traversal, boss and co-op scenarios. | Validated | X | Runner, Collector and ladder fixtures plus the peer test in the log. |
| R3.54 | Shared foundation, representative ability validation, then full pathways/integration. | Partial | X | Several gates have open scenarios. |

## Round 4

| Decision | Requirement | Status | Source and evidence keys | Specific evidence or limitation |
|---|---|---|---|---|
| R4.01 | Overdrive — +25% movement speed, improved acceleration, 15s duration, 60s CD, 12 IS. | Partial | F | test_activation_rules and test_raid_effects check movement and carry. Full behavior unverified. |
| R4.02 | Pounce — 6m maximum leap, 25s CD, 10 IS. | Partial | A | test_shield_signature_and_travel and test_surveyed_route. Full behavior unverified. |
| R4.03 | Wall Grip — 12s adhesion, 35s CD, 8 IS. | Partial | A | Maximum window, with early exit, drop and interruption. |
| R4.04 | Motor passives — Enhanced Reflexes +10% interaction speed, Muscular Hypertrophy +15% carry capacity, Improved Endurance +15% stamina, Joint Reinforcement +15% injury resistance, Traversal Efficiency +15%, Enhanced Balance +20% stumble resistance. | Partial | U, F | test_passive_expression_and_legacy_heat checks every modifier and removal. Full behavior unverified. |
| R4.05 | Hyperawareness — 20s duration, 60s CD, 10 IS, substantially clearer environmental cues. | Partial | S | test_sensory_adaptation covers Hyperawareness. Full behavior unverified. |
| R4.06 | Nocturnal Adaptation — 60s duration, 45s CD, 8 IS. | Validated | S | test_signal_evidence_and_field_treatment. Lighting response plus base window test. |
| R4.07 | Resonance — 15m sensing range, 8s duration, 35s CD, 8 IS. | Partial | S | test_signal_evidence_and_field_treatment. Wall and movement filtering checked. Exact range boundary unverified. |
| R4.08 | Neural Acceleration — 8s duration, 30% reduction in eligible handling penalties, 60s CD, 12 IS. | Validated | F, S | Level I handling multiplier, duration and cooldown in test_active_windows_and_expression. |
| R4.09 | Sensory passives — Auditory Enhancement +20% effective hearing sensitivity, Ocular Adaptation +15% low-light sensitivity, Vestibular Adaptation −20% disorientation, Peripheral Awareness improved peripheral cues, Neural Coordination −10% handling penalties. | Partial | U, S | test_passive_expression_and_legacy_heat checks every modifier and removal. Full behavior unverified. |
| R4.10 | Reinforcement — 30% regional damage reduction, 20s duration, 60s CD, 12 IS. | Validated | B | test_shield_signature_and_travel and test_raid_effects |
| R4.11 | Bulwark — Hold up to 10s or until depleted, durability comparable to intermediate protective equipment, 45s CD, 12 IS. | Validated | B | Level I duration, cost and cooldown plus shield depletion and rear exposure. |
| R4.12 | Anchoring — 75% resistance for 8s, 30s CD, 8 IS. | Partial | B | test_shield_signature_and_travel and test_raid_effects. Full behavior unverified. |
| R4.13 | Structural passives — Skeletal Density −15% fracture susceptibility, Tissue Resilience −5% soft-tissue damage, Joint Stability −15% joint injury susceptibility, Fall Resistance −15% fall damage, Dermal Thickening −10% superficial injury severity. | Partial | U, B | Fracture susceptibility uses limb trauma as a proxy. |
| R4.14 | Recovery — Recover up to 20% maximum health over 25s using physiological resources, 120s CD, 15 IS. | Validated | H | test_raid_effects checks reserves, injury, crisis and expiry |
| R4.15 | Last Stand — Prevent one eligible incapacitation per raid for 10s, 25 IS, followed by severe physiological crash. | Validated | H | test_raid_effects checks reserves, injury, crisis and expiry |
| R4.16 | Pain Suppression — Suppress eligible pain/injury penalties for 30s, 75s CD, 12 IS. | Validated | H | test_raid_effects checks reserves, injury, crisis and expiry |
| R4.17 | Regenerative passives — Accelerated Clotting −20% bleeding duration, Tissue Regeneration limited minor-injury recovery, Cellular Resilience +15% condition resistance, Improved Recovery +15% recovery efficiency, Scar Remodeling reduces eligible persistent injury penalties by 10%. | Partial | U, H | Clotting uses a 60 s reference for otherwise persistent bleeding. |
| R4.18 | Biological Mimicry — 60s duration, 120s CD, 15 IS, effectiveness depends on behavior and infected type. | Partial | I | test_shield_signature_and_travel checks recognition factors. Full behavior unverified. |
| R4.19 | Metabolic Override — Suspend physiological consumption for 30s, 120s CD, 15 IS. | Partial | H | test_raid_effects checks reserves, injury, crisis and expiry. Full behavior unverified. |
| R4.20 | Dermal Camouflage — Up to 25% concealment improvement scaled by exposed skin/environment, 45s duration, 60s CD, 8 IS. | Partial | G, I | test_signal_evidence_and_field_treatment. Bounded daylight and dusk concealment. Gear coverage is a proxy. |
| R4.21 | Adaptive passives — Cold Adaptation −20% cold stress, Thermal Regulation −15% temperature stress, Pulmonary Efficiency +25% breath-hold capacity, Toxin Filtration +20% resistance, Metabolic Surge +15% resource conversion efficiency, Environmental Acclimation −10% exposure penalties, Resource Efficiency −10% eligible consumption. | Partial | U, T | test_passive_expression_and_legacy_heat checks every modifier and removal. Full behavior unverified. |
| R4.22 | Tendril Lash — 3m reach, 2.5× damage, 15s CD, 8 IS, directional sweep and mass-dependent displacement. | Partial | C | test_melee_strike and test_obstruction_boss_and_corrosion. Full behavior unverified. |
| R4.23 | Bone Spikes — 2.5× unarmed damage, 20s duration, 40s CD, 10 IS. | Validated | C | test_melee_strike measures damage. test_active_windows_and_expression checks the window and cost. |
| R4.24 | Bio-Spike — 3 projectiles per activation, 25m effective range, 35s CD, 10 IS. | Partial | C | Three emissions tested. Maximum-range armored impact unverified. |
| R4.25 | Corrosive Expulsion — 4m range, 6s damage effect with bounded armor degradation, 40s CD, 12 IS. | Partial | C | Tick count and expiry tested. Degradation and range boundaries need measurement. |
| R4.26 | Seismic Slam — 4m impact radius, 35s CD, 15 IS, falloff and mass-dependent displacement. | Partial | C | test_melee_strike and test_obstruction_boss_and_corrosion. Full behavior unverified. |
| R4.27 | Tendril Grapple — 18m anchor range, 20s CD, 8 IS. | Partial | A | Surveyed anchors only. Boundary range unverified. |
| R4.28 | Predator Form — 45s duration, 240s CD, 35 IS, enhanced movement, offensive abilities and melee. | Validated | F, C | test_active_windows_and_expression checks the level I modifiers and timing. The shield fixture checks permitted combinations. |
| R4.29 | Offensive passives — Tendril Efficiency −10% tendril cost, Enhanced Unarmed Strength +15% unarmed damage, Biomass Efficiency −10% eligible offensive costs, Mutation Recovery −10% contextual cooldowns, Organic Tissue Resilience +15% mutation durability. | Partial | U, C | test_passive_expression_and_legacy_heat checks every modifier and removal. Full behavior unverified. |
| R4.30 | Overdrive evolutions — Adrenal Burst +15 percentage points of speed for shorter duration, Myofiber Surge +30% temporary carrying capacity and enhanced force, Endurance extends duration by 50% and reduces stamina consumption. | Partial | E, F | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R4.31 | Hyperawareness evolutions — Threat Perception enhances directional threat cues, Enhanced Focus reduces distraction and handling penalties, Sensory Acuity increases hearing and low-light sensitivity. | Partial | E, S | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R4.32 | Reinforcement evolutions — Carapace forms durable organic plates, Kinetic Dampening specializes in impact/displacement, Skeletal Fortification specializes in fractures/structural injuries. | Partial | E, B | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R4.33 | Recovery evolutions — Coagulation prioritizes bleeding control, Tissue Reconstruction repairs eligible injuries/fractures, Systemic Recovery improves general recovery efficiency. | Partial | E, H | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R4.34 | Tendril Lash evolutions — Wide Sweep reaches up to 4m with broader coverage, Piercing Impact concentrates damage into narrower strike, Grasping Tendril restrains/displaces eligible enemies. | Partial | E, C | test_evolution_and_milestones checks selection, cost, retries and resolved name. Full behavior unverified. |
| R4.35 | Infection — 0–19% suppressed, 20–39% emerging, 40–59% developed, 60–79% advanced, 80–100% extreme. | Validated | D | check_helix.py and test_data_is_valid cover definitions |
| R4.36 | Instability — 0–19% stable, 20–39% elevated, 40–59% unstable, 60–79% severe, 80–99% critical, 100% terminal crisis. | Validated | D | check_helix.py and test_data_is_valid cover definitions |
| R4.37 | Natural instability recovery — Approx. 1 percentage point per 8s under favorable resting conditions, modified by physiology/environment. | Validated | H | test_raid_effects checks reserves, injury, crisis and expiry |
| R4.38 | Successful extraction — Remove 50% of accumulated instability, remainder persists. | Validated | P | test_transactions halves 40 to 20 on extraction and leaves 20 on death. |
| R4.39 | Terminal crisis — 20s stabilization window with severe symptoms and contextual treatment. | Validated | H | test_raid_effects covers stabilization and test_active_windows_and_expression checks untreated expiry. |
| R4.40 | Adaptation point economy — Milestone-based awards, typically 1–3 points per meaningful research/progression milestone. | Partial | P | test_transactions and test_equip_rules. Full behavior unverified. |
| R4.41 | Five-level costs — 1, 2, 3, 4, 5 points, with advanced research prerequisites. | Validated | D, P | check_helix.py and test_data_is_valid cover definitions |
| R4.42 | Ability-specific level improvements, typically 5–10% per level in selected attributes, not all attributes. | Partial | D | Different selected stats including stamina costs. No long campaign tuning. |
| R4.43 | Passive capacity — Start at 6 and expand toward 20 via progression/research, passives cost 1–4 each. | Validated | P, U | test_passive_expression_and_legacy_heat checks capacity at both ends. |
| R4.44 | Cooldowns start after effects end, instant abilities after execution, interruptions contextual. | Partial | L | test_activation_rules, test_active_windows_and_expression and test_raid_effects. Full behavior unverified. |
| R4.45 | FIELD OS HELIX identity — Distinct clinical diagnostics with subtle red/purple biological anomalies. | Validated | Q | test_transactions browses all nodes. field-os.jpg and pathways.jpg |
| R4.46 | Progression visualization — Interactive anatomical/biological pathway diagram with connected mutation nodes. | Validated | Q | field-os.jpg and pathways.jpg show connected scan and branch views. Browsing test covers all 56 selections. |
| R4.47 | Three configurable active slots alongside pathway, compatibility and capacity information. | Partial | Q, P | test_transactions browses all nodes. field-os.jpg and pathways.jpg. Full behavior unverified. |
| R4.48 | Exact upgrade stats, costs, CDs and biological requirements inside FIELD OS, minimal in-raid HUD. | Partial | Q, J | Nominal upgrade preview and separate live IS cost. Some combined modifiers omitted. |
| R4.49 | Detailed infection and instability values in FIELD OS, contextual indicators/physiological gameplay feedback. | Validated | Q, J | field-os.jpg shows both live readings and diagnostic bands. |
| R4.50 | Research archive with analyzed Eidolon records, specimens and prerequisites. | Partial | Q | test_transactions browses all nodes. field-os.jpg and pathways.jpg. Full behavior unverified. |
| R4.51 | Subtle contextual availability indicators, physiological cues, detailed reasons in FIELD OS. | Partial | Q, J | test_transactions browses all nodes. field-os.jpg and pathways.jpg. Full behavior unverified. |
| R4.52 | Three contextual in-raid ability indicators with cooldown/readiness, hidden when unnecessary. | Partial | J | Visible while relevant in captures. Full idle and accessibility matrix pending. |

## Acceptance gates

Numbers follow section 9 of the supplied goal. Each row summarizes the requested gate.

| # | Gate | Status | Result |
|---|---|---|---|
| 1 | Roster and evolutions | Partial | Definitions, per-level variation, passives and branch selection covered. Several specialized effects need live verification. |
| 2 | Inputs and capacity | Partial | Core gates and overlaps checked. Key reassignment and conflicting inputs need device tests. |
| 3 | Tuning and previews | Partial | Editable baselines, source checks and nominal previews. Contextual multipliers are not all shown together. |
| 4 | Severity, instability and persistence | Partial | Thresholds, rest, relief, death, stabilization and persistence covered separately. Untreated crisis and medical application checked. Interrupted use and co-op treatment remain. |
| 5 | Research and progression | Partial | Retries, fees and milestones checked. No full suppressed career or interrupted disk-write exercise. |
| 6 | Tendril Lash | Partial | Runner, Collector, obstruction, count and poses checked. Mobile grasp, downed targets, continuous clipping and network impact pending. |
| 7 | Traversal | Partial | Field fixture and ordinary geometry only. Whiteout access rules and dynamic blockage require live route review. |
| 8 | Protection | Partial | Shield front, rear, exhaustion and regional protection checked. More projectile angles and equipment combinations needed. |
| 9 | Medical and metabolic effects | Partial | Recovery, crash, wound preservation and stamina checked. Full medical and environmental combinations pending. |
| 10 | Senses and concealment | Partial | Moving Runner, echo, suppression, overload, Stalker behind two thicknesses, dusk and daylight checked. Material-specific transmission and full gear matrix pending. |
| 11 | Offensive powers | Partial | Emission count, corrosion schedule, boss, slam, whitelist and release covered. Simultaneous forms, recipients and persistence need broader coverage. |
| 12 | Factions and EIDOS | Partial | Recognition factors, low severity, witnessed transformation and sustained symptoms checked. Specific containment calls and native scav psychology incomplete. |
| 13 | Presentation | Partial | Still captures, shared procedural body and pulse generation. No garment matrix, full clips or auditory review. |
| 14 | FIELD OS and HUD | Partial | Working pages and confirmations. No full device interaction pass, live body preview or combined forecast. |
| 15 | Authority and networking | Partial | Host guest slot, invalid level, rejoin and settlement. Local career trust, visual timing and adversarial action matrix remain. |
| 16 | Scenario regressions | Partial | Selected suites, boss fixture and Everglades run. Dense horde, full weather, interiors and quest playthrough remain. |
| 17 | Performance and cleanup | Partial | Live before, during and after samples. No matched original build performance comparison or long soak. |

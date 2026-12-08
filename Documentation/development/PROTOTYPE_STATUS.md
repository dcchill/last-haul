# Prototype Status — Goal 002 (First Playable)

> Historical prototype status and test counts. Production now follows **Everglades First**; Perimeter is frozen. Current consolidation validation is in EVERGLADES_AUDIT.md, not the historical counts below. See [current policy/roadmap](../EVERGLADES_FIRST.md).


**Date:** 2026-11-22 · **Engine:** Godot 4.7.2 (Forward+, Jolt) · **Build state:** playable end to end; not yet hand-playtested by a person.

This records what exists, how it was verified, and what is still temporary or unproven. "Tested" means exercised by the automated suite or an observed render, not that the code merely exists.

## How to run and verify

- Play: open the project in Godot 4.7.2 and run (main scene `scenes/main.tscn`).
- Tests: `godot --headless --path . res://tests/test_runner.tscn` exits 0 on success. Current result: **1817 checks, 0 failures**.
- Visual review: `godot --path . res://tests/screenshot.tscn -- <view> <out.png>`. Views include `weapons`, `infected`, `raid:x,y,z,yaw,pitch[,flags]` and `ui:<screen>` (see `tests/screenshot.gd`).

Test suites: `test_inventory` (grids, rotation, stacks, bulky rules, nesting, serialization), `test_profile` (save/load, extract vs. death loss rules, MIA on quit, infection model, treatments, adaptation gating), `test_compile` (every script compiles), `test_raid` (zone build, navmesh reachability to every building floor, roof, extract, insertion and house plan, conditions, extraction/death flow, power-gated exit, damage/armor model, reload math), `test_ai` (behavioural playtests on the real navmesh), `test_ui` (inventory actions), `test_loop` (three consecutive raids through the real screen flow).

## Systems fully implemented and tested

| System | Notes |
|---|---|
| Player controller | Walk/sprint/crouch/jump, acceleration, stamina with exhaustion, landing and fall damage, crouch-height blocking, subtle optional head motion, flashlight. |
| Interaction | Ray-resolved interactables; instant and hold interactions (search, lift, harvest, signal, install). |
| Inventory | Grid footprints, rotation, stacking/split/merge, nested bags, equipment slots, weight and value, drag-and-drop UI, quick-move, context menu, ground drop. |
| Loot | 34 data-defined items across all required categories (`data/items.json`); 14 loot tables (`data/loot_tables.json`) seeded per raid. |
| Hauling | Comfortable 30 kg / limit 55 kg with speed and stamina penalties; bulky salvage carried in both hands (weapon holstered, slower, no jump, droppable with G). |
| Weapons | K-45 auto SMG (quiet, low penetration), AK-47, Mason 12 pump shotgun (per-shell reload, pump cycle, buckshot/slug), Model 700 bolt-action, P9 sidearm. Other guns were retired in save v4, which refunds them (`SaveMigration`). Magazine/tube ammo, tactical +1, ammo-type switching, ADS, recoil with partial recovery, spread/bloom, switching. |
| Weapon parts | M4 (auto) and M16 (3-round burst) with swappable barrel, handguard, stock, sights, optic, grip, light and suppressor (`WeaponParts`, `test_weapon_parts`). Fitted from Modify in the inventory menu: everything in the hub, attachments only in a raid. Balance not yet hand-playtested. |
| Ballistics and damage | Stepped projectiles with drop and falloff; hit zones via hitboxes; armor penetration thresholds (front-only dermal plating); penetration through plaster/wood/sheet metal; shared `DamageInfo`. |
| Infected | Runner, Stalker and Brute with distinct perception, decisions, silhouettes and procedural animation (see table below). |
| Perception | Vision cone + line of sight with awareness build-up (crouch, stillness, flashlight matter); occlusion-aware hearing via bounded `Stimuli`; investigate → search → return; F3 shows state and reason. |
| Infection | HELIX infection level (persistent `severity`) plus activity/suppression/potential. Five data-driven stages (Latent, Symptomatic, Advanced, Severe, Critical ≥90%) with warned coughing, tremor, stamina/health caps; critical adds heartbeat, telegraphed aim spasms, ×1.3 spike vulnerability and 60% treatment. Never a death clock. See `docs/helix.md`. |
| Treatments | Virex suppressant, MedTac stabilizer (drowsiness), EX-7 serum (potential gain, 25% acute reaction); two settlement services. |
| Adaptation | HELIX ability system: four families (Overdrive, Hyperawareness, Reinforcement, Recovery) × three tiers, unlocked in the biolab, two equipped slots (Q/E), activated manually at the tier the infection level allows (25/50/75%), +3/7/12% infection per use, family-specific after-effects, cooldowns, suppression ≥ 50% holds them dormant. Data in `data/helix.json`; tested in `test_helix`. Basic melee strike (V) added for Overdrive. |
| Zone | MedTac Outbreak Perimeter (see below). |
| Extraction | North and South Avenue exits (always), MedTac Helipad (power-gated by a Relay Fuse at the utility-yard switchgear), West Storm Drain (variable; guaranteed after the survivor diary). Beacon call + hold-the-zone countdown; leaving aborts. |
| Raid loop | Deploy from operations, raid, results screen, hub, repeat. Death/MIA forfeit carried gear; quitting mid-raid resolves as MIA on next launch. |
| Hub and economy | Stash, loadout, two vendors (buy/sell at 60%), medical station (healing, services, in-stash treatments), biolab, operations intel and loadout warnings, free issue kit when unarmed. |
| Character progression | 15 backgrounds, 47 traits (14 more pending), 10 use-based skills, 55 perks, 50 training volumes, an eight-page creator with random survivors, and a Survivor tab in the hub. See [progression.md](../progression.md) and [PROGRESSION_REPORT.md](PROGRESSION_REPORT.md). |
| Save | Versioned JSON (v5), atomic write, corrupt-file backup, unknown IDs dropped with warning. Saves stash, loadout, currency, health, infection, adaptations, discoveries, stats, raid counter and the survivor. Skills learned in a raid survive a hard quit. |

### Infected behaviour (verified by `test_ai`)

| Archetype | Behaviour | Verified |
|---|---|---|
| Runner | Hears well; screams on acquiring (alerts others); sprint bursts then winded; forces doors; gives up after 6 s without contact. | Reacted to gunfire 28 m away and closed to attack; forced a closed door. |
| Stalker | Blind; hunts by sound; shadows at 18 m, closes when your back is turned or you are busy (reloading, treating, looting, carrying); freezes and slips out of sight when watched; hit-and-run lunge with bleeding; clicks give it away. | Stalked and ambushed a player facing away; broke contact without attacking when watched. |
| Brute | Front dermal plating deflects low-penetration rounds; back growth takes ×2.5; telegraphed roar-then-charge, stunned on wall impact (takes ×1.5); slam; territorial. | Charged in the open; stayed within territory when the target left; SMG deflected frontally, rifle penetrated, back weak point multiplied. |

## Zone: MedTac Outbreak Perimeter (Map 01)

About 700 × 420 m with stable geography, stored as editable scenes in `scenes/maps/outbreak_perimeter/` (see [map_editing.md](../map_editing.md)), originally generated from the concept image `docs/design/outbreak_perimeter_map.png`. Every building is enterable.

- **MedTac Campus:** walled grounds with four ways in, parking, triage camp, utility yard, and MedTac Central (three-storey wing, two-storey main block, fire escape, helipad roof).
- **Quarantined Neighborhood:** fenced houses from four floor plans, checkpoints, central green, survivor house, storm drain. Three farmhouses and the Old Ballfield lie to the west.
- **Office Park:** Office A (4 floors) and Office B (3 floors over a parking podium).
- **City Blocks:** storefronts with apartments above, a pawn shop, and Police Substation 9.

Measured content: 681 containers, 102 infected spawn points, about 48 infected at medium population. Five insertions, each at least 180 m from every extract.

Extracts: North Avenue Checkpoint and South Avenue Barricade (always open), MedTac Helipad (needs a Relay Fuse at the utility-yard switchgear; loud), West Storm Drain (variable; guaranteed after the survivor diary). Variability per raid: insertion, loot rolls, which infected spawn, drain availability, time of day and weather.

Navigation is baked in tiles on worker threads and cached per session. Stair flights carry explicit `NavigationLink3D`s because Recast can leave T-junctions where a ramp meets a landing. `map_get_path` stops after 4,096 polygons, so very long AI paths are partial and refined on repath.

Measured at 1600×900 on the development machine (RTX 4090), across seven views: 851–1,466 draw calls, 169–241 fps. Build plus navigation bake: about 2.9 s.

## Systems partially implemented

- **Suppression from incoming fire:** not applicable, because no enemy currently shoots. Incoming-hit direction and vignette feedback exist.
- **Hit reactions:** stagger thresholds and pain vocals exist; there is no per-limb flinch animation.
- **Weapon condition and malfunctions, attachments:** not implemented. The design lists them as intended, but they were out of scope for this goal.
- **Human factions, Nesters, Aberrants:** not implemented. Out of scope.
- **Raid map:** shows the player's position. This aids prototype usability but may conflict with "learned navigation". Decide after playtesting.

## Temporary assets (replace before content production)

- All 3D models are code-built (`scripts/art/*`). They follow the low-poly direction but are prototype quality: flat-shaded, with no baked textures or authored UVs.
- Characters use part rigs with procedural animation, not skinned meshes.
- All audio is synthesized (`scripts/audio/sfx.gd`). Functional and distinct, but not production sound.
- Inventory icons are category glyphs, not rendered icons.
- The viewmodel arms are minimal sleeves and gloves.

## Known bugs and limitations

- **No human hand-playtest yet.** Mouse feel, recoil tuning, AI difficulty, economy balance and pacing are unvalidated by a real player. That is the most important next step.
- The viewmodel is large in frame at 80° FOV and can still clip at extreme angles (wall-pull mitigates it).
- Infected do not avoid each other (no RVO), so groups can bunch in doorways.
- Navmesh erosion rounds to whole 0.2 m cells, so every walkable doorway must be at least 1.25 m wide. This constraint is now applied across the zone.
- The brute's 0.6 m body cannot use 0.3 m-radius paths through tight interiors; it is placed only in open areas by design.
- Dead infected and dropped items persist for the whole raid (bounded by raid length).
- The stash is fixed at 10 × 18 with no expansion.
- The `docs/*` entry in `.gitignore` excludes `docs/design/` and `docs/development/` from version control. This needs a decision.

## Performance observations

Measured windowed at 1280×720 on an RTX 4090. This is not representative of target hardware, which is still UNDECIDED.

- Raid build plus async navmesh bake: about 0.45–0.6 s.
- 143–223 fps with 14 infected active. 1,700–2,900 draw calls per frame and about 385k primitives at the busiest view.
- Draw calls are the clear bottleneck. Props and vegetation are individual meshes, so batching vegetation and repeated props into MultiMesh, or merging static props per area, is the first optimization.
- Synthesizing all audio cues takes under 1 s on first use.

## Acceptance criteria

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Launches into main menu | Tested | `test_loop`, screenshot |
| 2 | Preparation hub | Tested | `test_loop`, screenshots of all hub tabs |
| 3 | Equip weapons, ammo, supplies | Tested | `test_ui`, `test_inventory` |
| 4 | Deploy into a handcrafted zone | Tested | `test_loop` |
| 5 | Move, explore, interact, search | Tested (logic) | `test_raid` reachability, `test_loop` container search; movement feel not hand-tested |
| 6 | Collect, organize, carry loot | Tested | `test_inventory`, `test_ui`, `test_ai.test_carry_rules` |
| 7 | Fight distinct infected | Tested | `test_ai`, `test_raid.test_combat_damage_model` |
| 8 | Infected perceive and investigate disturbances | Tested | runner gunfire, cough alert, door noise tests |
| 9 | Take damage and use medical supplies | Tested | armor/melee tests, item-use path; quick-use keys not hand-tested |
| 10 | Persistent infection effects | Tested | `test_profile`, `test_ai.test_infection_symptoms_in_raid` |
| 11 | Adaptation with advantage and tradeoff | Tested | `test_ai.test_sensory_adaptation`, echo render |
| 12 | Reach and complete extraction | Tested | `test_raid`, `test_loop` |
| 13 | Extracted loot persists in the hub | Tested | `test_loop` |
| 14 | Sell loot and buy supplies | Tested | `test_loop`, `test_ui` |
| 15 | Manage infection and prepare again | Tested | `test_loop` (in-hub treatment, redeploy) |
| 16 | Fail a raid with consequences | Tested | death and MIA in `test_loop` and `test_profile` |
| 17 | Progress persists across sessions | Tested | `test_loop` save→reload, `test_profile` |
| 18 | Loop repeats without intervention | Tested | three consecutive raids in `test_loop` |

## Design decisions made during implementation (all PROPOSED, revisit after playtest)

- Discoveries become permanent only on extraction, following doc 06's "extracted clue" language.
- There is no raid timer. Pressure comes from noise, infection progression and population, per doc 02.
- Loss rule: death or MIA forfeits everything equipped and carried. The stash and currency are never at risk.
- The infection rates, stage thresholds, treatment values and adaptation costs are the numbers in `scripts/core/infection.gd` and `data/items.json`.
- The UI uses the PSX Horror UI kit. The grid inventory rules and saves are unchanged. The map shows unseen, visited and current buildings and known exits, never loot or infected; visited buildings reset each raid. See the UI section of `docs/art-direction.md`.

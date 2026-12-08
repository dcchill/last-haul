# Prototype Implementation Plan — First Playable (Goal 002)

> Historical prototype plan. Perimeter-specific expansion is **Frozen** as of 2026-12-07. Shared core gameplay remains active only as required by the Everglades vertical slice. See [current policy/roadmap](../EVERGLADES_ROADMAP.md).


**Status:** Working plan for the first playable prototype. Design authority remains `docs/design/`. Values below are prototype tuning and are **PROPOSED** unless the design bible already decides them.

## 1. Audit summary

| Finding | Consequence |
|---|---|
| The working tree holds only `project.godot`, docs and an icon. 5,316 legacy files (scripts, scenes, resources, assets, UI, tools, tests) are staged as deletions by the reboot decision recorded in `09_PROJECT_AUDIT_AND_MIGRATION.md`. | No running code to preserve. The staged deletions are left untouched; this plan neither restores nor commits them. |
| Doc 09 classifies legacy inventory, combat, persistence, NPC, extraction and UI code as "discard as production foundation", and voxel/pixelation presentation as retired. | All systems are rebuilt for the new design. Legacy source in `HEAD` is historical reference only. |
| There are no art, audio or animation assets. | Every 3D asset is generated in code to the low-poly bible: authored shapes, chamfered forms, physical materials. Sounds are synthesized procedurally. Characters use procedural part-rig animation. |
| Engine: Godot 4.7.2, Forward+, Jolt physics. | This stays. API usage was checked against a `--doctool` dump of 4.7.2. |
| `.gitignore` ignores `docs/*` except three legacy notes, so `docs/design/` and this plan are untracked. | Flagged to the user. Not changed without their decision. |

### Existing systems worth preserving
- `project.godot` engine settings: Jolt, physics interpolation, 1280×720 base viewport. The legacy pixel-snap 2D settings are removed because they belong to the retired presentation.
- Lessons from the legacy architecture notes worth keeping: a disposable raid authority separate from the persistent profile, stable item IDs and versioned saves. These are re-expressed in the new code, not copied.

### Systems requiring replacement
All gameplay systems, including those listed in doc 09 "Missing foundations": persistent infection, distinct infected ecology, hauling rules, conditional extraction, discoveries, and the low-poly art pipeline.

## 2. Scene and resource architecture

```
scenes/main.tscn            Persistent root (scripts/core/main.gd): swaps screens (menu, hub, raid, results)
scripts/core/               Autoloads: Game (flow, input map, settings), Profile (persistent state + save)
scripts/data/               ItemDB autoload. Loads data/items.json (item, weapon, ammo, treatment definitions)
data/                       Data files: items.json, loot_tables.json
scripts/inventory/          ItemStack, InvGrid (grid storage), Loadout (equipment slots + carried containers)
scripts/art/                MeshKit (low-poly mesh builders), Mats (shared physical materials), model builders
scripts/audio/              Sfx autoload: procedural sound synthesis and cached AudioStreamWAV buffers
scripts/player/             Player controller, condition (health/bleeding/infection effects), weapon controller, viewmodel
scripts/combat/             DamageInfo, Ballistics (projectile stepping, penetration), impact/muzzle effects
scripts/ai/                 Stimuli (sound/disturbance events), Infected base (perception + state machine), Stalker/Runner/Brute
scripts/world/              Interactables (container, loose item, door, extraction, generator, record), BuildingKit, Zone builder
scripts/raid/               Raid session: builds zone, rolls raid conditions, spawns actors, tracks stats, resolves outcome
scripts/ui/                 Theme, HUD, inventory screen/grid views, main menu, hub, results, raid map
tests/                      Headless test runner (tests/run_tests.gd) and screenshot harness
```

Scenes stay thin. Content is assembled from code and data so the prototype can be reviewed and diffed without an editor round trip. Data (items, loot tables, weapons) lives in JSON, so new items need no code.

## 3. Gameplay system architecture

- **Ownership boundary.** `Profile` is the only persistent state: stash, loadout, currency, infection, adaptations, discoveries and stats. A `Raid` instance owns transient state and hands back a `RaidResult`. Death and loss rules apply in one place (`Profile.apply_raid_result`). This boundary also suits future host-authoritative co-op: the raid computes results and the profile applies them.
- **Items.** `ItemDB` holds immutable definitions. `ItemStack` instances carry per-instance state: count, loaded rounds and ammo type, durability, nested container contents, and a found-in-raid flag. Inventory placement is grid-based (`InvGrid`), with footprint, 90° rotation, stacking, splitting and merging.
- **Interaction.** A camera ray hits colliders on the world and interact layers. Colliders resolve to an interactable that exposes `get_prompt`, `get_interact_time` and `interact`. Hold-to-interact supports searching, extraction channeling and generator restart.
- **Damage.** `DamageInfo` (amount, penetration, type, zone, point, direction, source) goes to any `apply_damage` receiver. Hitbox areas map to zones with multipliers and per-zone armor. Penetration through thin cover is checked against collider metadata (`pen_resist`).
- **Perception.** `Stimuli` publishes bounded sound events (position, radius, kind, source). Infected listen within radius, attenuated by occlusion. Vision uses a cone plus line-of-sight ray and builds awareness over time. Each actor exposes its current state and the reason for its last transition, toggled with F3.
- **Infection.** Profile state holds severity (persistent symptom load), activity (rate of change), suppression (treatment effect) and adaptation potential. Raid time and exposure advance it. Treatments and the settlement medical station adjust it. Adaptations are data entries with a benefit, a drawback and unlock requirements.

## 4. Prototype rules (PROPOSED tuning)

- **Carry:** comfortable to 30 kg, limit 55 kg. Speed and stamina penalties scale between those values. Bulky salvage is hand-carried, one item at a time: weapon holstered, slower movement, droppable with G.
- **Loss:** on death or MIA, everything equipped and carried is lost; the stash and currency are kept. Raid state is saved on deploy, so quitting mid-raid counts as MIA.
- **Extraction:** primary North Checkpoint (always available, 8 s channel). Conditional Freight Lift needs power restored at the substation: a Relay Fuse is required, and the restart is loud. Variable Fence Breach is open in some raids and announced in intel.
- **Infection:** severity drives symptom stages (Latent / Symptomatic / Advanced / Critical) with clear audiovisual cues. It never kills directly and never removes control without warning.
- **Adaptation:** Enhanced Sensory Perception. Unlock needs the Stalker research record (a discovery), a Stalker auditory gland and adaptation potential. Benefit: perceive moving infected through walls within range. Drawback: loud nearby sounds cause sensory overload. Suppression above 50% dampens the adaptation, which creates the suppression-versus-adaptation tension.

## 5. Asset and animation requirements

| Category | Prototype approach | Replace later with |
|---|---|---|
| Architecture | Authored floor plans built by `BuildingKit`: thick walls, framed openings, slabs, stairs, trim, parapets | Modeled modular kit |
| Props / loot / weapons | Code-composed low-poly meshes with chamfers and part-level materials | DCC-authored meshes and baked textures |
| Characters / infected | Part rigs with distinct silhouettes and procedural locomotion, attack and stagger poses | Skinned meshes with authored animation |
| Materials | Shared physical material library (metal, concrete, wood, plastic, fabric, rubber, organic, glass) with subtle noise | Texture sets |
| Audio | Procedural synthesis: weapons, foley, infected vocals, ambience, UI | Recorded and designed library |
| Icons | Category-coded drawn icons | Rendered item icons |

## 6. Dependencies and order

1. Core autoloads, input, data loading (no dependency)
2. Inventory model (needs ItemDB) → tested headless
3. Art kit, materials, audio synth (no gameplay dependency)
4. Player controller, interaction, HUD (needs 1, 3)
5. Weapons, ballistics, damage (needs 2, 4)
6. Zone builder and interactables (needs 3, 4); runtime navmesh bake
7. Infected AI and perception (needs 5, 6)
8. Infection and adaptation (needs Profile, player condition)
9. Raid session, extraction, results (needs 2 through 8)
10. Hub, vendors, medical, deployment, main menu, save (needs 9)
11. Integration, polish, validation passes

## 7. Testing strategy

- **Headless unit tests** (`tests/run_tests.gd`, run with `godot --headless -s tests/run_tests.gd`): grid placement and rotation, stacking, split and merge, weight, loadout serialization round-trip, profile save and load, raid result application (extract vs. death), infection progression and treatments, adaptation unlock rules, weapon ammo and reload math, damage and armor.
- **Headless integration:** a raid is built in the SceneTree, the navmesh bakes, actors spawn and simulate N seconds without errors, and a scripted extraction and a scripted death each resolve into the profile.
- **Screenshot harness:** renders representative views (zone POIs, interiors, weapons, infected, UI screens) to PNG for visual review.
- **Manual loop checklist:** the 18 acceptance criteria of Goal 002, exercised in consecutive raids.

## 8. Milestone acceptance criteria

The 18 criteria in Goal 002. A milestone counts only when it is exercised by a test or by an observed run. Code merely existing does not count. Results are recorded in `docs/development/PROTOTYPE_STATUS.md`.

## 9. Technical risks

| Risk | Mitigation |
|---|---|
| No editor round trip; every asset is code-generated | Screenshot harness for visual review; thin scenes |
| Runtime navmesh bake time and multi-floor connectivity | Ramp collision under visual stairs; bake once per raid async; validate path queries in tests |
| GDScript audio synthesis cost at startup | Short samples, low mix rate, generated once and cached |
| AI stuck on doors and props | Doors excluded from navmesh parse; infected force doors open; stuck detection repaths |
| Save corruption or version drift | Versioned JSON, unknown item IDs dropped with a warning, atomic write (temp + rename) |

## Outcome

Implemented as planned. Results, test evidence, temporary assets and open issues are recorded in [PROTOTYPE_STATUS.md](PROTOTYPE_STATUS.md).

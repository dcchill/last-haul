# Last Haul — Master Game Design Bible

**Status:** Authoritative creative direction. System details marked **PROPOSED** or **UNDECIDED** need validation before implementation. This document supersedes conflicting legacy design notes; it does not claim that proposed features already exist.

## Identity

- **Title:** Last Haul
- **Tagline:** “The world is dying. Everything still has a price.”
- **Genre:** Tactical survival-action extraction game.
- **Premise:** Civilization fractured after a catastrophic biological outbreak. The player is an infected scavenger entering abandoned quarantine zones to recover supplies, fulfill contracts and return alive. They manage infection, prepare equipment and choose when a haul is worth the risk. Saving the world is not the premise; surviving long enough to make another haul is.
- **Players:** Solo is fully viable. Cooperative play is a core design consideration for up to four players. PvP is not required.

## Intended raid loop

1. At the settlement, review intelligence and contracts, treat or study infection, select equipment and supplies, and choose a zone.
2. Enter a recognizable, handcrafted quarantine zone and orient using its geography, landmarks and learned routes.
3. Search physically plausible places, assess threats, and carry, protect or leave recovered goods.
4. Encounter infected, desperate survivors and environmental hazards. Fight, avoid, distract or reroute; gunfire and disturbances can change local activity.
5. Choose a known extraction or earn access to a situational alternative. The longer or deeper the expedition, the more value and danger may accumulate.
6. Extract to retain carried resources and discoveries, then use the settlement to recover, trade, craft and prepare again.

The loop links equipment weight and condition, medical supplies, infection choices, noise, enemy ecology, route knowledge and extraction risk. Avoid isolated feature systems that do not affect a raid decision.

## Five design pillars

1. **Survival under pressure.** Supplies, injuries, gear and infection matter. Competence comes from preparation, awareness and decisions; the player is capable but never invulnerable.
2. **Deliberate tactical combat.** Positioning, awareness, ammunition, weapon handling, suppression, cover, preparation and teamwork matter. Avoid arcade combat, damage sponges and combat as the answer to every obstacle.
3. **Exploration with purpose.** Each zone has identity, history and legible geography. Curiosity uncovers useful resources, routes, research and environmental history; quest markers are not the only guide.
4. **Cooperative survival.** Teammates can revive, share medical supplies and discoveries, coordinate movement, cover interactions and jointly move bulky salvage. Avoid mandatory MMO-style classes.
5. **A hostile living world.** Infected, human groups and environmental hazards affect one another. Prefer systemic encounters over an exclusive reliance on scripted events.

## Creative and technical direction

- **3D art (DECIDED):** One Stylized Low-Poly Realism direction (low-poly geometry, PBR materials, realistic lighting) for every 3D asset: environments, architecture, characters, infected, weapons, props, loot, vehicles, equipment, vegetation and destructibles. It replaces the earlier PS2-era presentation while keeping low-poly modeling; existing content migrates in phases. The legacy voxel direction is not an alternate style. See the [art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md).
- **Combat and scavenging:** Tactical, legible, physical and consequential. The player should understand the plausible cost of firing, carrying, searching and staying.
- **Infection:** A persistent biological condition with viable suppression and adaptation approaches, not an arbitrary real-time death clock. See [03 Infection](03_INFECTION_AND_ADAPTATION.md).
- **Worlds:** Hand-authored, coherent geography with functional buildings and established routes. Raid conditions can vary without rebuilding the underlying map.
- **Progression:** Economic, knowledge and character growth should add options, not erase the value of preparation or player skill.
- **Multiplayer:** Design ownership and interactions with solo viability in mind. Network implementation is future work; see [07 Cooperative Multiplayer](07_COOPERATIVE_MULTIPLAYER.md).

## High-level system relationships

Settlement preparation determines the tools and medical options available in a zone. Zone structure and the hostile ecology shape routes and encounter risk. Combat and physical searching spend time, ammunition, condition and carrying capacity. Infection treatment and adaptation change capability and future medical needs. Discoveries persist as knowledge and can open research, contracts, treatment or trade. Extraction turns the raid's carried value into settlement resources; death or abandonment should make the haul's risk meaningful. Co-op changes how these costs and tasks are shared, not whether solo play works.

## Non-negotiable principles

- Keep the Stylized Low-Poly Realism direction consistent across all 3D categories.
- Keep infection as a choice-rich condition; suppression and adaptation must both be viable.
- Make combat consequential, readable and avoidable where appropriate.
- Make loot, locations and discoveries have a comprehensible purpose.
- Build buildings with connected, usable spaces and purposeful routes.
- Preserve solo viability when designing co-op interactions.
- Label unvalidated design as **PROPOSED** or **UNDECIDED**; examples are not implementation requirements.
- Prefer interconnected, bounded systems over scope growth and power creep.

## Repository-wide rules for future development

- Consult this bible before major implementation and the relevant supporting document for the system being changed.
- Maintain one unified art style; do not reintroduce voxel modeling as the primary visual direction.
- Adapt useful genre conventions to Last Haul rather than copying another game's systems.
- Prefer interconnected mechanics and handcrafted, logically structured environments.
- Avoid unnecessary complexity and scope expansion.
- Do not assume original gameplay code or assets are production foundations; replace them to meet this vision.
- Update these documents when a major design decision changes.

## Design questions still open

**UNDECIDED:** Outbreak chronology and player origin details; exact infection variables and treatment costs; weapon roster and handling values; raid duration and extraction timing; zone roster and campaign structure; economy balance; whether crafting consumes time in the settlement; detailed co-op failure/rejoin policy; target hardware and performance budgets. Resolve these through focused prototypes and playtesting rather than silently fixing them in code.

## Supporting documents

[Art direction](01_ART_DIRECTION_BIBLE.md) · [Gameplay](02_GAMEPLAY_DESIGN.md) · [Infection](03_INFECTION_AND_ADAPTATION.md) · [Infected ecology](04_INFECTED_ECOLOGY_AND_AI.md) · [World and zones](05_WORLD_AND_ZONE_DESIGN.md) · [Economy and progression](06_ECONOMY_AND_PROGRESSION.md) · [Co-op](07_COOPERATIVE_MULTIPLAYER.md) · [Audio](08_AUDIO_AND_ATMOSPHERE.md) · [Audit and migration](09_PROJECT_AUDIT_AND_MIGRATION.md) · [Roadmap](10_DEVELOPMENT_ROADMAP.md)

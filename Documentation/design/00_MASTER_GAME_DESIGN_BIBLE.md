# Last Haul — Master Game Design Bible

**Status:** Authoritative creative direction. System details marked **PROPOSED** or **UNDECIDED** need validation before implementation. This document supersedes conflicting legacy design notes; it does not claim that proposed features already exist.

## Identity

- **Title:** Last Haul
- **Tagline:** “The war ended. The quarantine didn't.”
- **Genre:** Tactical survival-action extraction game.
- **Premise.** In autumn 2036 a former scav begins [New Recruit](../Lore/ONE_NATION.md) already enrolled with JCC East or West. The quarantine is confined to the United States. A haul keeps the bunker supplied and can change who controls a route, a record or a treatment. The recruit's survival of HELIX and subsequent abilities draw them into General Reyes's effort to reunite three commands.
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

- **3D art** · Use [grounded survival realism](../ArtDirection/LAST_HAUL_ART_BIBLE.md) for every category, including environments, architecture, characters, infected, props, loot, equipment, vehicles and effects. Match the [approved Woodlands frames](../Woodlands/README.md) for scale, surface response, lighting, depth and gameplay clarity.
- **Combat and scavenging:** Tactical, legible, physical and consequential. The player should understand the plausible cost of firing, carrying, searching and staying.
- **Infection:** A persistent biological condition with viable suppression and adaptation approaches, not an arbitrary real-time death clock. See [03 Infection](03_INFECTION_AND_ADAPTATION.md).
- **Worlds:** Hand-authored, coherent geography with functional buildings and established routes. Raid conditions can vary without rebuilding the underlying map.
- **Progression:** Economic, knowledge and character growth should add options, not erase the value of preparation or player skill.
- **Multiplayer:** Design ownership and interactions with solo viability in mind. Network implementation is future work; see [07 Cooperative Multiplayer](07_COOPERATIVE_MULTIPLAYER.md).

## High-level system relationships

Settlement preparation determines the tools and medical options available in a zone. Zone structure and the hostile ecology shape routes and encounter risk. Combat and physical searching spend time, ammunition, condition and carrying capacity. Infection treatment and adaptation change capability and future medical needs. Discoveries persist as knowledge and can open research, contracts, treatment or trade. Extraction turns the raid's carried value into settlement resources; death or abandonment should make the haul's risk meaningful. Co-op changes how these costs and tasks are shared, not whether solo play works.

## Non-negotiable principles

- Keep all new visual work consistent with the approved Woodlands standard while retaining location and faction identities.
- Keep infection as a choice-rich condition; suppression and adaptation must both be viable.
- Make combat consequential, readable and avoidable where appropriate.
- Make loot, locations and discoveries have a comprehensible purpose.
- Build buildings with connected, usable spaces and purposeful routes.
- Preserve solo viability when designing co-op interactions.
- Label unvalidated design as **PROPOSED** or **UNDECIDED**; examples are not implementation requirements.
- Prefer interconnected, bounded systems over scope growth and power creep.

## Repository-wide rules for future development

- Consult this bible before major implementation and the relevant supporting document for the system being changed.
- Follow the current art bible for production and generated content. Check visual changes in Godot.
- Adapt useful genre conventions to Last Haul rather than copying another game's systems.
- Prefer interconnected mechanics and handcrafted, logically structured environments.
- Avoid unnecessary complexity and scope expansion.
- Do not assume original gameplay code or assets are production foundations; replace them to meet this vision.
- Update these documents when a major design decision changes.

## Design questions still open

The [war chronology](../Lore/Last_Haul_Master_Timeline.md), [faction relationships](../Lore/JCC_AND_REDLINE.md) and [five chains and seven endings](../Lore/ONE_NATION.md) govern story design. See [remaining implementation work](../Lore/JCC_INTEGRATION.md) before assuming a feature is available.

**UNDECIDED** · Specific quest gates, the source of Reyes's discovery, treatment costs, weapon handling values, raid and extraction timing, future zones, economy balance, crafting duration, detailed co-op failure and rejoin policy, target hardware and performance budgets. Resolve these through focused prototypes and playtesting rather than silently fixing them in code.

## Supporting documents

[Art direction](01_ART_DIRECTION_BIBLE.md) · [Gameplay](02_GAMEPLAY_DESIGN.md) · [Infection](03_INFECTION_AND_ADAPTATION.md) · [Infected ecology](04_INFECTED_ECOLOGY_AND_AI.md) · [World and zones](05_WORLD_AND_ZONE_DESIGN.md) · [Economy and progression](06_ECONOMY_AND_PROGRESSION.md) · [Co-op](07_COOPERATIVE_MULTIPLAYER.md) · [Audio](08_AUDIO_AND_ATMOSPHERE.md) · [Audit and migration](09_PROJECT_AUDIT_AND_MIGRATION.md) · [Roadmap](10_DEVELOPMENT_ROADMAP.md)

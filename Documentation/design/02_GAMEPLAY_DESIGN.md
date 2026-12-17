# Gameplay Design

**Status:** Experience and decision principles are **DECIDED**. Numeric tuning and detailed interaction rules are **PROPOSED** until prototyped.

## Player experience

The player starts as a vulnerable JCC recruit with scavenging experience. [East or West membership](../Lore/ONE_NATION.md) shapes assignments and trust. Their attention moves between reading a zone, choosing how much risk to accept, finding useful things, managing contact and leaving with value. Calm traversal, tense discovery, consequential combat and relief or loss at extraction should all have room in the loop.

## Raid loop and decisions

Preparation → insertion → orient and explore → encounter/search/haul → reassess resources and infection → extract or continue → settle and progress.

At each stage make tradeoffs legible: carry capacity versus value, speed versus concealment, treatment versus future adaptation, ammunition versus avoidance, known exit versus conditional route, and immediate loot versus discovery. Avoid forcing a single correct play style.

## Survival

Resources, injuries, equipment condition and infection create pressure through competing needs. The player should recover from setbacks with preparation and treatment; avoid arbitrary attrition or a hidden timer that removes meaningful choices. Hunger and hydration are **DECIDED**: graded penalties that never kill directly, with a free settlement ration as a floor (see [thermal.md](../thermal.md)). Specific injury and sleep mechanics are **UNDECIDED**; do not add them by assumption. Infection rules live in [03 Infection](03_INFECTION_AND_ADAPTATION.md).

## Tactical combat

Combat should reward positioning, awareness, ammunition management, weapon handling, suppression, cover, teamwork and preparation. Avoid excessive enemy health and avoid treating every encounter as a damage race.

The intended system includes weapon-specific recoil and handling; magazine-based ammunition and ammunition/penetration differences; armor and protection; weapon condition and possible malfunctions; suppression; cover and tactical positions; attachments; human faction AI; and infected combat behavior. Exact values, malfunction frequency, armor model and friendly fire are **UNDECIDED**. Each system must support understandable decisions and clear feedback. Combat sounds and disturbances can alter world activity.

Before committing to a fight, the player can weigh its objective, likely noise, ammunition, wounds, route options and expected salvage. Enemies should be dangerous through behavior and positioning rather than inflated health pools.

## Physical scavenging and inventory

Search places that plausibly contain the item. Containers and loose objects should have readable affordances, meaningful interaction cost and reliable feedback. Inventory should make space, weight and item condition relevant without making routine handling tedious. Loot value can be economic, crafting, medical, research, progression or discovery value. Avoid filler items without a clear use or exchange path.

### Physical hauling

Large salvage is **PROPOSED** as a cooperative and solo decision: bulky items may occupy hands, limit weapon readiness or require a slower carry; a teammate can help move or protect the carrier. Define movement, interaction, drop and extraction behavior before implementation. The penalty must be visible and predictable; do not make item handling arbitrarily obstructive.

## Survivor identity

**PROPOSED.** A survivor's occupation, traits, skills and perks change how they approach a raid: what they notice, how quietly and quickly they work, and which alternatives they have. Essential actions stay open to everyone. An old trade adds information or another way to do something and never gates the only way. See [progression.md](../progression.md).

## Risk and extraction

Known extraction locations make route learning and planning possible. Conditional alternatives emerge from a world interaction such as restored power, access credentials, repaired machinery or a cleared route. Alternatives carry an understandable cost or exposure and do not appear as arbitrary exit markers. The player should know the relevant condition before investing where practical.

Remaining longer may reveal more value and danger, but the game should avoid a mandatory countdown that makes exploration impossible. Death, extraction, abandonment and carried-item loss rules require consistent communication. Exact raid duration and exit channel times are **UNDECIDED**.

## Solo and co-op

Solo must offer viable access to the core loop and its rewards. Co-op improves coordination, shared tasks and rescue options without making required content numerically or mechanically dependent on a full team. See [07 Cooperative Multiplayer](07_COOPERATIVE_MULTIPLAYER.md).

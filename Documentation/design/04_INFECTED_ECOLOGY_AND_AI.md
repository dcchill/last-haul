# Infected Ecology and AI

**Status:** Five broad classifications and systemic behavior goals are **DECIDED as initial direction**. Individual species, exact senses, population simulation and combat values are **PROPOSED**.

## Ecology principles

Infected are biological survivors with distinct identities, not interchangeable targets. A creature needs a recognizable silhouette, behavioral identity, gameplay purpose, plausible biological explanation and environmental context. Differences should affect how players detect, avoid or fight it.

Encounters emerge from interacting populations and environment where possible. Gunfire, movement, light, blood, disturbance, territory and other creatures can change behavior. Use authored beats to support pacing, with systems that let situations develop differently. Avoid uncontrolled swarms or opaque AI reactions.

## Initial classifications

| Classification | Behavioral identity | Encounter role |
|---|---|---|
| Stalkers | Observe, follow and ambush | Create uncertainty and punish careless isolation |
| Runners | Fast, aggressive pursuit | Force quick route and team decisions |
| Brutes | Powerful and territorial | Deny space and test positioning or avoidance |
| Nesters | Establish colonies and defend territory | Make local ecology and nest disturbance matter |
| Aberrants | Unusual and unstable mutations | Introduce rare, distinct biological problems |

These categories can contain multiple species. Classification alone does not define health, damage or rarity. Those values and species roster are **UNDECIDED**.

## Detection and behavior

Potential inputs include sound intensity and direction, visual exposure, blood or biological material, environmental disturbances, territorial boundaries, light and weather, and nearby infected behavior. Each species uses only the senses justified by its biology. Players need feedback—sound, posture, tracking evidence or world response—so detection does not feel arbitrary.

Potential behavior states include rest, investigate, stalk, pursue, attack, retreat, defend territory and return to territory. Not every species requires every state. Behavior should remain stable enough to learn and varied enough to avoid simple exploits.

## Environmental relationships

- Gunfire and machinery may attract creatures from plausible nearby locations.
- Disturbing a nest may change local activity and make the route more dangerous.
- Some species may avoid specific environmental conditions.
- Territorial creatures may defend a place, not chase indefinitely across the whole map.
- Infected can react to each other and to competing threats.
- Human factions can respond to infected activity according to their knowledge and objectives.

These are system opportunities, not mandatory universal reactions. Bound propagation and population response for performance and player comprehension.

## Human factions and encounter design

Human survivors should have readable motivations and tactical behavior. Use [JCC and Redline dispositions](../Lore/JCC_AND_REDLINE.md#opening-relations) for institutional relationships. Actual engagement depends on perception, circumstances and available resources. Independent scavs vary. The [implementation sequence](../Lore/JCC_INTEGRATION.md#implementation-sequence) covers existing alert logic. Avoid treating them as uniform target dummies. Cross-faction encounters should follow zone context and can create opportunities for stealth, rerouting or third-party pressure.

Encounter spaces need readable cover, flank routes, escape options and landmarks. Give players opportunities to observe and decide before contact when the fiction permits. Avoid relying only on scripted ambushes.

## Implementation guidance

Keep sensing, decision-making and movement separable enough to tune and inspect. Expose debug evidence for the reason an actor changed state. Prefer bounded perception and event propagation to expensive full-world scans. Exact engine architecture is **UNDECIDED**; do not treat legacy guard AI as the final model without a design and performance review.

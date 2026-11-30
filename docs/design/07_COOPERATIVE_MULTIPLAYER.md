# Cooperative Multiplayer

**Status:** Solo viability, co-op as a core consideration, four-player target and no mandatory PvP are **DECIDED**. Session policy and network implementation are **PROPOSED/FUTURE WORK**.

## Design target

The game is fully viable as a single-player experience. Support co-op for up to four players. Cooperation adds shared capability and meaningful decisions without making a solo player inferior or unable to reach core content. PvP is not required and should not be presumed by any system.

## Cooperative interactions

- Revive a downed teammate, with readable risk and time cost.
- Share or administer medical supplies.
- Trade eligible equipment and supplies.
- Coordinate movement, observation and tactical contact.
- Carry bulky salvage together.
- Cover a teammate during searching, treatment or access interactions.
- Share discoveries and research credit.

These are interaction directions, not a final mandatory checklist for the first prototype. Define eligibility, interruption, ownership and failure behavior before each implementation.

## Flexible specialization

Possible specializations include combat specialist, field medic, scavenger and biological specialist. They are equipment and progression emphases, not locked classes. Any teammate may contribute to core survival tasks with appropriate equipment and cost. No role should be mandatory for a four-player raid or secretly required for solo success.

Each survivor owns their own traits, skills and perks, and experience goes to whoever acted. Nothing is shared automatically. Skills improve efficiency and add alternatives, and every essential action remains available at level 0. See [progression.md](../progression.md).

## Solo compatibility and balance

Provide a solo method for every essential task, even if it is slower, riskier or uses different resources. Do not scale enemy health as the only co-op adjustment; consider detection, positioning, encounter composition, task coverage and reward economy. Group size and expected capability should be visible to encounter design. Avoid tying progression to matchmaking or a specific teammate role.

## Networking and authority

No network implementation is part of this design-document milestone. Future networking should treat gameplay actions as host-validated requests, keep actor state and raid outcomes authoritative, use stable player/entity identifiers, and protect persistent profile commits. The existing technical proposal is in [the networking note](../networking.md) and must be reviewed against the eventual product model. Host migration, dedicated servers, matchmaking, reconnect timing, disconnect outcomes and trust model are **UNDECIDED**.

Prefer deterministic rules and explicit action outcomes where they improve testing and replication. Do not add networking assumptions to UI or persistence ownership prematurely. A pause menu for one co-op client must not pause shared world simulation.

# Room archetypes

The prop lists and sizes live in `scripts/archetypes.py`. Replace prop names with the game's real ones as they exist.

| Archetype | Player reason to enter | Cover shape that suits it | Landmark |
|---|---|---|---|
| storage | supplies | broken aisles with one cross-gap | pallet tower |
| barracks | personal loot, contested | bunks along walls, lockers jutting out | stove |
| workshop | parts | benches at edges, engine block island | engine hoist |
| medbay | healing items | beds in a row, screens between | surgery table |
| office | keys, documents | low desk maze, one tall filing row | map board |
| security | ammo, access | sandbags facing the main door, flank route behind | monitor wall |
| canteen | food, crossroads | scattered tipped tables | serving counter |
| loading_bay | big haul | large blocks making long diagonals | wrecked forklift |
| utility | switch or fuse | tight, tall machinery | generator |
| boss_arena | boss and cache | ring around the centre, no dead ends | totem |
| corridor | travel | one or two offset pieces | broken vending machine |
| safe_room | heal and sort | little needed | campfire |

## Adding an archetype

Add an `arch(...)` call with a purpose sentence, name keywords (for guessing), cover multiplier, loot count, enemy count, and props covering these roles:

- one `landmark`
- two or more `signature` props that identify the room on sight
- optional extra `cover`
- one `loot`

Heights decide behaviour: keep full cover at 1.5 m or more and half cover between 0.8 and 1.5 m. Keywords match as substrings of room names, so avoid very short ones.

## Map-level pacing

Alternate pressure: connector, fight, reward, breather. Do not place two rooms of one archetype next to each other. Put the richest loot behind the most exposed approach, and give boss arenas at least two ways in.

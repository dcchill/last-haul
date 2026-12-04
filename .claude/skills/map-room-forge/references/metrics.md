# Metrics and validator codes

Defaults sit at the top of `scripts/roomtool.py`. Tune them to the game's real player capsule, eye height and weapon ranges before relying on results.

| Metric | Default |
|---|---|
| Player radius | 0.35 m |
| Clear zone inside a door | door width x 1.2 m |
| Walk-over height | under 0.35 m |
| Half (crouch) cover | 0.8 to 1.5 m |
| Full (standing) cover | 1.5 m and up |
| Cover within walking distance of each door | 5 m |
| "Near cover" | 3 m, target 85% of floor |
| Longest line from a door | 12 m |
| Cover count | area / 14 x archetype multiplier, at least 2 (1 under 12 m²) |

## Errors

| Code | Meaning | Usual fix |
|---|---|---|
| NO_PURPOSE / NO_ARCHETYPE | room has no identity | write them |
| NO_DOORS | nothing to measure from | add door markers |
| DUP_ID | two objects share an id | rename |
| OUT_OF_BOUNDS | prop clips a wall | slide inward |
| OVERLAP | props intersect | separate, or `allow_overlap` for intended stacks |
| BAD_HEIGHT | declared cover is too short | change kind or prop |
| DOOR_BLOCKED / DOOR_SEALED | cannot enter | clear the zone |
| DOORS_SPLIT | no route between doors | open a 0.9 m or wider gap |
| LOOT_UNREACHABLE / SPAWN_STUCK | walled in | open access |
| LOW_COVER / NO_FULL_COVER | too bare | add cover where fights happen |
| ENTRY_EXPOSED | player enters with nowhere to go | cover within a few steps, off the door axis |
| SPAWN_ON_DOOR / SPAWN_VISIBLE | unfair opening | move behind full cover. `sentry: true` downgrades visibility to a warning |

## Warnings

| Code | Meaning |
|---|---|
| NO_HALF_COVER | nothing to peek over |
| DEAD_ZONE | large open floor |
| LONG_SIGHTLINE / DOOR_SEES_ALL | one position controls the room |
| WEAK_PURPOSE | props do not tell the story |
| NO_LANDMARK | players cannot call out a position |
| TOO_SQUARE / MIRRORED | looks editor-placed |
| TOO_SIMILAR | two rooms feel the same |

Corridors and safe rooms may keep some warnings on purpose. Say so when reporting.

Elevation limits and codes are in `elevation.md`.

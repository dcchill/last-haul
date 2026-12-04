# Elevation in larger rooms

Opt-in. A room qualifies at **80 m² or more with a short side of at least 7 m**.

## Turning it on

| Where | How | Effect |
|---|---|---|
| whole run | `upgrade ... --elevation` | every qualifying room gets a platform |
| new room | `create ... --elevation` | refused if the room is too small |
| one room | `"elevation": true` in JSON, or node metadata `elevation` | required: the validator errors without a platform |
| opt out | `"elevation": false` | the flag skips this room |

## What gets generated

One 1.0 m corner platform, 3.5 to 6 m long and 2.4 to 3 m deep, stairs on both open sides, and a crate on top. It goes only where no existing prop, door or stair foot is in the way, preferring the spot far from doors. If nothing fits, it says so and the room stays in error. It never moves props to make space.

## Data

```json
"platforms": [{"id": "platform_a", "rect": [0, 0, 5, 2.8], "height": 1.0, "added": true,
  "stairs": [{"edge": "S", "offset": 2.5, "width": 1.2},
             {"edge": "E", "offset": 1.4, "width": 1.2}]}]
```

`rect` is x, z, width, depth. `offset` runs along the edge from its west or north end. `run` (stair length) is optional and defaults to 1.54 x height. Only platforms with `"added": true` are built by the apply script.

## Rules

- height 0.5 to 1.5 m, stairs at least 0.9 m wide and no steeper than 40 degrees
- stairs and platforms stay inside the room, clear of door zones and each other
- props stand fully on the floor or fully on a platform, never on stairs
- walking changes level only by stairs; jumping and dropping down are not counted as routes
- a ledge 0.8 m or higher counts as nearby cover from the floor, but not toward the cover count

## Checks

| Code | Level | Meaning |
|---|---|---|
| NO_ELEVATION | E | requested but missing |
| ELEVATION_TOO_SMALL | E | requested in a room that does not qualify |
| BAD_PLATFORM | E | height, fit, stair width, slope or intersection |
| PROP_STRADDLES | E | prop over an edge or on stairs |
| LEVEL_UNREACHABLE | E | no walkable way up |
| ONE_ROUTE | W | platform of 12 m² or more with one stair |
| BARE_HIGH_GROUND | W | nothing to hide behind on top |
| HIGH_GROUND_DOMINATES | W | sees more than 80% of the floor; add a tall blocker below |

## Designing it well

Give the high ground a price: exposed stairs, a flank that reaches the second stair unseen, or loot below that cannot be watched from above. Tie it to the purpose, for example a mezzanine office over a loading floor or a guard catwalk. Vary position and shape between rooms.

## Godot

Mark your own platforms with a node named `Platform*` (or metadata `room_platform`) holding a box or mesh, with each stair as a child named `Stairs*`. Platforms must be axis aligned in the room. Props belong beside the platform in the tree, not under it. Generated stairs look stepped but collide as a ramp. Rebake navigation afterwards.

## Not supported

Sunken pits (they need the floor cut open), mezzanines you can walk under, ladders, and stacked platforms.

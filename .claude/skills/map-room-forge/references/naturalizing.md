# Naturalizing

## What the script does

- rotates free props 4 to 12 degrees and nudges them up to 0.18 m
- keeps wall props nearly flush (3 degrees, 0.08 m)
- adds up to 8 pieces of low litter by room size
- leaves loot, landmarks, spawns, lights and `locked` objects alone
- rejects any change that creates a new validation error
- is seeded, so a result can be repeated; it skips rooms already done unless `--force`

## What to do by hand

Randomness alone reads as noise. Add cause:

- **Traffic**: debris piles in corners and along walls, paths between doors stay clearer
- **Use**: chairs face tables, tools sit near benches, bottles cluster by a seat
- **Event**: one directional story, such as a barricade knocked inward with rubble on one side
- **Imbalance**: one side of the room messier or more collapsed than the other
- **Rhythm breaks**: in a row of five lockers, leave one open, one fallen, one gap
- **Restraint**: keep one clean surface so the mess reads

Keep machinery and built-ins aligned with their supports. Match the [Woodlands interior](../../../../Documentation/Woodlands/station07/after-office.jpg) for use, scale and clutter. Keep circulation clear and batch repeated details.

## Check afterwards

Walk it at eye height. Litter must not hide loot or look like it should block movement. Rebake navigation.

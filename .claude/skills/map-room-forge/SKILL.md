---
description: Use when the user wants to modify, naturalize, validate or
  create rooms in a game map (Last Haul / Godot 4), give rooms a purpose
  or cover, add elevation to large rooms, fix empty, boxy or unfair
  rooms, or check doors, entries and spawn sightlines.
name: map-room-forge
---

**Visual standard** · Follow [the Last Haul art bible](../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and [approved Woodlands captures](../../../Documentation/Woodlands/README.md) for every new or revised implementation. For built assets and props, match the construction, material response and signs of use in the revised [Station 07 views](../../../Documentation/Woodlands/station07/README.md). Verify grounded survival realism at gameplay distance with the [quality checklist](../../../Documentation/AssetProduction/QUALITY_CHECKLIST.md).

# Map Room Forge

Turn grey, interchangeable rooms into places with a reason to exist,
somewhere to hide, and signs of use. Match the approved Woodlands office for fabrication, scale, motivated practical lights and restrained storytelling.

## The standard every room meets

1.  **Purpose**: one sentence saying what the player does or risks
    there. "Storage room" is a label. "Players search shelves for
    supplies while one scav holds the back aisle" is a purpose.
2.  **Cover**: enough, mixed in height, reachable, and close to every
    door.
3.  **Readability**: a landmark to call out, and at least two props that
    show the purpose without a sign.
4.  **Fairness**: doors clear and connected, no enemy visible or on top
    of the player as a door opens.
5.  **Life**: nothing looks snapped to a grid, mirrored or cloned from
    the room next door.
6.  **Elevation (optional, large rooms)**: when turned on, a room of 80
    m² or more with a 7 m short side gets high ground that is reachable,
    has cover, and can be contested. Read `references/elevation.md`
    before using it. It is off unless the user asks (`--elevation`, or
    `"elevation": true` on a room).

For rooms using the [existing kit generator](../last-haul-maps/references/realism_areas.md),
keep built cover as gameplay cover. KitDresser props must leave doors (1.3 m)
and aisles (0.6 m) clear. Tell the room's story through finishes, damage
variants and placement within the generator's existing decal budget.

Numbers behind these are in `references/metrics.md`. Archetypes and how
to design a new one are in `references/archetypes.md`. Naturalizing is
in `references/naturalizing.md`.

## Pick the job

  -----------------------------------------------------------------------
  User wants                          Do
  ----------------------------------- -----------------------------------
  "check / validate my rooms"         export, validate, report. Change
                                      nothing

  "modify / fix / improve existing    export, assign purposes, creatively
  rooms"                              upgrade, naturalize, validate,
                                      draw, apply

  "make it look natural"              export, naturalize, validate, draw,
                                      apply

  "make a new room"                   creatively design (or hand-design),
                                      create, validate, draw, apply
  -----------------------------------------------------------------------

## Pipeline

`<skill>` is this folder. Python 3 is enough; `draw` also needs Pillow.
The Godot steps need a Godot 4 editor binary and the whole project,
because maps reference other scenes.

### 1. Prepare the map

The exporter finds rooms in group `room`, otherwise the children of a
node named `Rooms`. In each room:

-   a node named `Floor*` sets the room rectangle
-   `Wall*`, `Ceiling*`, `Roof*` are treated as shell and ignored
-   doors are nodes named `Door*` or in group `door` (optional metadata
    `width`). A mesh called `DoorFrame` would count as a door, so rename
    it `WallDoorFrame`
-   props are scene instances, bodies, meshes or CSG boxes. Optional
    metadata: `room_kind` (cover_full, cover_half, dressing, landmark,
    loot, spawn_enemy, light, ignore), `locked`, `signature`, `sentry`,
    `allow_overlap`

If the map is organised differently, adapt the exporter or write the
JSON by hand. Do not rearrange the user's scene tree without asking.

### 2. Export

``` bash
godot --headless --path <project> -s <skill>/scripts/export_rooms.gd -- res://maps/map.tscn /abs/rooms.json
```

Check the result before trusting it: room count, sizes, door count, and
that no wall was picked up as a prop. Without Godot, read the `.tscn`
text and write the JSON yourself:

``` json
{"rooms": [{"id": "storage_a", "archetype": "storage", "size": [10, 8],
  "purpose": "Players search shelves for supplies while one scav holds the back aisle.",
  "doors": [{"id": "west", "pos": [0, 4], "width": 1.2}],
  "objects": [{"id": "shelf1", "prop": "shelf_unit", "kind": "cover_full",
               "size": [2.0, 0.6, 2.0], "pos": [4, 3], "rot": 8, "locked": false}]}]}
```

`size` is width, depth (and height for objects). `pos` is the footprint
centre from the north-west floor corner. `rot` is Godot yaw in degrees.

### 3. Validate first

``` bash
python3 <skill>/scripts/roomtool.py validate rooms.json
```

Errors (`E`) break play and must be fixed. Warnings (`W`) are design
smells: fix them or say why they are intended.

### 4. Creative design pass: think like a level designer

Do this before assigning archetypes and running `upgrade`. The model is
responsible for creative direction; the room tools are responsible for
geometry generation, placement mechanics, naturalization and validation.
Do not waste effort manually calculating routine cover positions or
writing a complete object layout when the tools can generate a
candidate.

For every room, inspect its name, dimensions, doors, existing props,
neighboring rooms and its role in the larger map. Then establish a
compact design brief:

-   **Identity**: a memorable, specific description of what this place
    is. Avoid generic labels such as "office" or "storage room".
-   **Purpose and player experience**: one sentence describing what
    players come here to do, what they risk, and what makes the
    encounter or exploration interesting.
-   **Before the outbreak**: what the room was used for, supported by
    plausible fixtures, equipment and wear.
-   **After the outbreak**: what happened here later. Show this through
    physical evidence, not explanatory text: improvised barricades,
    abandoned work, scavenged equipment, makeshift treatment, signs of
    evacuation, or other context-appropriate details.
-   **Signature feature**: one strong visual landmark that makes the
    room easy to recognize and call out.
-   **Tactical idea**: the intended combat or traversal situation, such
    as a contested central objective, a defensible work area with a
    vulnerable flank, broken sightlines, a risky loot position, or
    multiple routes between cover.
-   **Distinctive twist**: one condition, history, tactic or trade-off
    that this room owns. Do not repeat the same twist in neighboring
    rooms.
-   **Neighbor contrast**: explain briefly how its silhouette, mood,
    purpose or tactical rhythm differs from adjacent rooms.

Make the design believable for Last Haul's setting: an abandoned,
outbreak-damaged world with grounded institutional, industrial,
commercial and residential spaces. Favor practical architecture and
plausible object use over theme-park set dressing. The room should look
like a place people once used and that people later survived, fought,
hid, looted or abandoned.

#### Creativity rules

1.  **Design from story and function, not from a prop list.** Decide
    what happened here and what the player experiences; then choose
    props that communicate it.
2.  **Give each room one dominant idea.** A room can contain secondary
    details, but it should be recognizable at a glance.
3.  **Avoid repetition.** Do not give every room a barricade, overturned
    desk, shelf maze or central loot pile. Vary the room's spatial
    silhouette and gameplay rhythm, not merely its prop names.
4.  **Use the architecture.** Work with doors, windows, alcoves,
    columns, counters, machinery, wall breaks and room proportions. Do
    not make every room an empty rectangle filled with movable objects.
5.  **Create readable tactical choices.** Cover should support movement
    and decisions. Avoid both empty firing galleries and clutter so
    dense that navigation becomes awkward.
6.  **Keep stories environmental.** Use a small number of related props
    arranged with intent. A half-eaten meal, pulled-out drawers and a
    blocked exit can tell more than a random scatter of debris.
7.  **Respect the map as a whole.** Vary the pacing between pressure,
    exploration, loot, traversal and breathing spaces. Not every room
    should be a combat arena.
8.  **Do not invent unavailable assets as if they exist.** Prefer props
    already mapped in the project. If a needed signature prop is
    missing, list it as a proposed grey-box or new asset for later
    creation.
9.  **Do not sacrifice fairness for novelty.** Keep door approaches
    clear, avoid unavoidable spawn sightlines, and preserve usable
    routes around cover.
10. **Do not silently alter the user's scene structure or delete
    existing objects.** Follow the existing apply and deletion
    safeguards.

Record the design brief in the room JSON where supported, especially
`archetype` and `purpose`. If the schema does not preserve all creative
notes, keep a separate concise design-notes section in the working
report. Ask the user only when a room could reasonably serve two very
different purposes and the choice materially affects the map.

### 5. Assign purpose and archetype

Assign the best-fit archetype and a specific purpose to each room using
the creative design pass. The tool only guesses from room names. Read
each room's name, existing props, doors and neighbors; do not rely on
names alone.

Think about the map as a whole: where loot pulls players, where fights
happen, where they can breathe, and how the experience changes as
players move through it. Read `references/archetypes.md` and follow its
guidance when choosing or defining an archetype.

### 6. Upgrade

``` bash
python3 <skill>/scripts/roomtool.py upgrade rooms.json -o upgraded.json --seed 7 [--room ID] [--no-spawns] [--elevation]
```

Keeps existing objects, slides unlocked ones only if they block a door,
clip a wall or overlap, then adds landmark, signature props, cover, loot
and enemy spawns. Use `--no-spawns` if the game places enemies another
way. Try several seeds and keep the one that reads best.

The output is a first pass, not a finished design. Inspect the drawing
and edit the JSON so the generated layout expresses the creative brief.
Props should form a story (a barricade facing the door it defends), not
a scatter. Change the layout silhouette when it feels generic: ring,
aisles, diagonal, clustered corner, perimeter workstations, broken
central island, or another shape suited to the room.

Mark hand-added objects `"added": true` and hand-moved existing ones
`"moved": true`, or they will not be applied. Deleting objects is not
applied; ask the user before removing anything from their scene.

### 7. Naturalize

``` bash
python3 <skill>/scripts/roomtool.py naturalize upgraded.json -o final.json --seed 7
```

Naturalization should break artificial alignment and repetition without
damaging the room's purpose, readability, tactical plan or fairness. It
is not a substitute for intentional composition. Inspect the result;
reject or edit any variation that makes the room look randomly
cluttered.

### 8. Validate and look

``` bash
python3 <skill>/scripts/roomtool.py validate final.json
python3 <skill>/scripts/roomtool.py draw final.json --before rooms.json -o compare.png
```

Open the image. Blue is cover (darker is full height), purple landmark,
yellow loot, red enemy spawn, green door, orange outline newly added. A
pass from the validator does not mean the room is good: check that each
room is recognizable at a glance and offers at least two routes or
positions.

Also compare neighboring rooms. Look for repeated silhouettes, identical
cover arrangements, duplicated landmark placement, and rooms with the
same tactical rhythm. If two rooms feel interchangeable, revise the
creative brief and layout rather than merely changing prop names.

### 9. Apply to a new scene

``` bash
godot --headless --path <project> -s <skill>/scripts/apply_rooms.gd -- res://maps/map.tscn /abs/final.json res://maps/map_rooms.tscn [/abs/props.json]
```

`props.json` maps prop names to the user's scenes. Unmapped props become
coloured grey boxes with collision, so the layout is playable before art
exists. For missing models, use the `last-haul-props` skill with the
sizes in `scripts/archetypes.py`. The mapped scene should have its
origin at bottom centre and match that footprint; re-export and validate
afterwards to confirm.

Then re-export the new scene, validate it, and tell the user to rebake
navigation and walk each room.

## Creating a unique room

``` bash
python3 <skill>/scripts/roomtool.py create rooms.json -o rooms.json --id fuse_room --archetype utility --size 7x6 --door 0,3 --door 7,2,1.4 --seed 3
```

Add `--elevation` for a large room, for example
`--size 12x10 --elevation`.

It tries several layouts and keeps the one that passes best and
resembles existing rooms least. A created room has no node in the map:
add an empty room node with a floor and door markers, export again, then
upgrade and apply.

Before creating it, write the creative design brief described above.
Give it one **twist** no other room has, and make that twist visible in
the layout and props. Possible sources:

-   **Condition**: flooded, burnt, collapsed corner, lights out except
    the landmark
-   **History**: a barricaded last stand, an abandoned meal, a
    half-finished repair
-   **Tactic**: a loot item in the open, a flank gap behind shelving, a
    ring around a central block
-   **Trade-off**: the best loot sits furthest from cover

`TOO_SIMILAR` means two rooms of one archetype share a layout. Change
the silhouette of the cover (ring, aisles, diagonal, clustered corner),
not just prop names.

## Reporting back

For each room give:

-   **Identity and purpose**: what the room is and what the player does
    or risks there.
-   **Story and twist**: what happened here and the detail that makes it
    memorable.
-   **Gameplay and layout**: cover, routes, sightlines and intended
    tactical situation.
-   **What changed**: props added or moved, naturalization and other
    modifications.
-   **Remaining warnings**: unresolved validator warnings and why they
    remain.
-   **Missing assets**: grey-box props that still need models.

State which checks you ran; never call a room validated without running
the validator. Distinguish creative review from automated validation.

## Limits

-   Rooms are treated as rectangles. For L-shapes, split into two rooms
    joined by a wide door, or fill the missing part with a locked
    full-height object.
-   Checks are mostly top-down. Raised platforms and stairs are covered
    (`references/elevation.md`); pits, walk-under mezzanines, ladders,
    jumping and windows are not. Sightlines over ledges are approximate.
-   Cover is judged by size, not by whether bullets penetrate it.

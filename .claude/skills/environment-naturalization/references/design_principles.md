# Environment design principles

## Causes before objects

Each layer explains the next:

```
landform -> water -> soil and moisture -> vegetation
                 \-> routes -> settlement -> events -> evidence
```

When something looks wrong, look one layer up. Bare, scattered-looking trees often mean there is no habitat logic. A building that feels dropped in often means no route, level ground or reason connects to it.

## Intentional flat versus bad flat

Most of both current maps is deliberately at y = 0, because buildings, paving and raid logic need it. Flat is not a defect by itself.

**Flat is justified when you can name the cause:**

- engineered ground: parking lot, road bed, runway, loading yard, building pad, sports field, farmed field
- depositional or wet ground: floodplain, tidal flat, salt marsh, lake bed, glades prairie
- water itself

**It reads as intentional when:** it has an edge where the cause stops (curb, bank, ditch, retaining slope, tree line); its surface shows its use or history (drainage, ruts, patches, ponding, regrowth); and something nearby contrasts with it.

**It reads as unfinished when:** it runs on unchanged to the horizon or boundary; objects stand on it with nothing tying them to it; one material covers it; different land uses meet with no transition; or "wild" ground is as level as a car park.

**Remedies, cheapest first.** Real relief is often not the answer, especially in wetlands, where height changes are tiny.

1. Material patches that follow use and drainage
2. Edge features: ditches, berms, banks, fences, hedgerows
3. Vegetation masses that break the plane and the sightline
4. Shallow water and wet hollows
5. Relief in open ground (`terrain_geography.md`)

## Composition

Judge every important viewpoint (insertion, POI approach, crossing, extract) as a picture in three depths.

| Depth | Roughly | Job | Typical content | Common failure |
|---|---|---|---|---|
| Foreground | 0-15 m | Scale, framing, tactile story | Grass, reeds, roots, fallen trunks, rocks, debris, fence sections, natural obstacles | Bare plane at the player's feet, or clutter that hides the route |
| Midground | 15-80 m | Decisions: where to go, where the danger is | Buildings, roads, waterways, cover, vegetation clusters, gameplay locations | Equal-sized things spread evenly |
| Background | 80 m to the fog limit | Orientation and the larger world | Ridges, forest silhouettes, roofs, towers, power lines, water running on | Ground meeting sky in a straight line |

Foreground framing is occasional. If every view is framed, none is, and the player can't see.

## Visual hierarchy

- Each view gets **one** primary read, a few secondary shapes and a quiet remainder.
- Detail concentrates where players slow down: entrances, crossings, loot, story sites. Between them, let mass and shape carry the view.
- Contrast (height, value, shape, light) makes the hierarchy. Saturated colour stays reserved for functional signals.
- Fog is the hierarchy tool the game already has. Design silhouettes that still read at 40-100 m.

## Rhythm and repetition

Vary at several scales at once: big open and closed areas, medium clusters, small individual variation. Random yaw and scale on evenly spaced objects still reads as a grid. People notice repeated **spacing**, **alignment** and **distinctive shapes** (one bent tree, one red car) before they notice repeated models. Human-made things may be regular (plantation rows, utility poles, a housing tract) when the regularity has a cause and time has broken it in places.

## Gameplay is part of composition

Terrain and vegetation change sightlines, cover, noise routes and navigation. Keep routes readable at dusk and in fog, offer more than one way between important places with different exposure, and keep what looks walkable walkable. If a naturalization change closes a fight to one approach or hides an extract, it is wrong however good it looks.

## Good and bad composition

| Subject | Bad | Good |
|---|---|---|
| Open ground | A level grass plane with bushes dotted evenly | A damp swale holds taller grass and standing water, a drier rise carries a few trees, and a worn track takes the dry line between them |
| Road | Ruler-straight dirt strip ending in grass | Track leaves the highway, bends along the high side of a creek, narrows past the last house and fades into regrowth at a washed-out bank |
| River | Constant width, parallel banks, even plants on both sides | Wider and shallower on one reach, tight on another; a cut bank opposite a silty shallow with reeds; a side channel isolating a hummock |
| Settlement | Six identical shacks at equal spacing and angle | Houses on the dry bank facing the water, sheds behind, docks reaching out, one lot flooded, yards joined by a shared path |
| Map edge | A solid band of identical trees along a straight line | Woods of varying depth with a gap where the road runs on, a drainage line leading out, a ridge beyond on one side, open water to the horizon on another |
| Background | Detailed copies of playable houses spread round the rim | A few distinct silhouettes in chosen directions: a water tank over the trees, poles marching down the highway, one long industrial roofline |
| Dressing | Barrels and crates spread to fill an empty yard | An empty yard with drag marks leading to a half-loaded trailer and a gate left open |
| Landmark | Five tall objects competing | One tower visible from most of the map, smaller local markers at each POI |

## The explanation test

Stand at any viewpoint and ask: where would rain go? How did people get here? Why is this building on this spot? What happened, and what shows it? What is beyond that edge? A good area answers all five without text.

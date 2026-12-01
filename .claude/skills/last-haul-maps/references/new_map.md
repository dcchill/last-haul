# Making a whole map

A new map is a new zone: geography, buildings, props, mood and the code that loads it. Build it in the order below. Each stage is cheap to change until the next one is built on it.

## 1. Read the plan

Concept plans live in `docs/development/<name> Map/`. Open the image.

- **Plan colours are a legend, not art.** Flat pink buildings and bright blue water mean "building" and "water". The game's colours come from the palette and the mood.
- List every legend entry, building footprint, route, water body, barrier, spawn, extract and loot spot.
- List what the plan doesn't say. It usually gives no scale, and may omit spawns or extracts.

## 2. Agree the brief

Ask the user before building, with your proposal for each answer:

- **Scale:** overall width in metres. Offer one derived from a known object, such as a road about 8 m wide. The Outbreak Perimeter is about 700 x 420 m.
- **Identity:** what the place was, what happened there, and how it differs from the Outbreak Perimeter in colour temperature, weather and silhouette. A bright holiday beach or a golden desert has to become overcast, silted and neglected to belong to this game.
- **Landmarks and points of interest**, with what each building was for.
- **Anything the plan omits:** insertions, extracts, barriers, loot tiers.

Write the agreed brief and a metric coordinate table (x east, negative z north, origin at map centre) to `docs/development/<name> Map/brief.md`.

## 3. List what is missing

Make this list before building, because each item is its own piece of work.

- **Props:** for each room and outdoor area, list what it needs. Search `data/props.json`, `data/prop_models.json` and `tools/props/baseline.json` for each. Reuse first, then a variant (`kind#rust,dent`), then a new prop (`new_props.md`). Show the user the new-prop list.
- **Water and sand:** the user is adding these themselves. Don't create their materials, textures or shaders, and don't hold up the map for them. Lay out those areas at their planned outline, use whatever `Mats` has for them by then, and otherwise stand in with `dirt` or `gravel`. List the stand-ins in your report.
- **Other materials:** `Mats` has `dirt`, `gravel`, `grass` and `grass_dry`; check `scripts/art/mats.gd` for anything else the plan needs. A new surface needs a weathered CC0 photo texture (SKILL.md, Palette and materials).
- **Terrain:** maps are flat with ground at y = 0. Slopes, riverbeds and bridges are new ground. Say how each blocks or allows movement. Where the plan has water the player can't cross, add collision that also keeps it off the navmesh, so routes are right before the water exists.
- **Systems:** water effects, new loot tables or new enemy behaviour are gameplay work. Report them; don't build them as part of the map.

## 4. Wire the zone

These are tied to the Outbreak Perimeter today. Check the code for more (`grep -rn "ZonePerimeter" scripts tests`), then tell the user which shared files you will change before editing them.

| What | Where |
|---|---|
| Zone class: scene path, bounds, `nav_height`, environment, insertions | `scripts/world/zone_perimeter.gd` is the model |
| Which zone a raid builds, and its rolled insertions | `Raid.make_zone()` and `Raid.roll_conditions()` in `scripts/raid/raid.gd` |
| District moods | `ZoneGrade.DISTRICTS` and `MOODS`; `ZoneGrade` is typed to `ZonePerimeter` |
| Insertion ids and titles | `MapInsertion` reads `ZonePerimeter` |
| Briefing text and loading title | `scripts/ui/hub.gd`, `scripts/core/main.gd` |
| Tests | `tests/test_map_scene.gd`, `test_layouts.gd`, `test_raid.gd` load the perimeter |
| Z-fighting audit | `Audit.DIR` in `tools/maps/mesh_audit.gd` |

Share the environment, grading and map-piece code with the existing zone rather than copying it, so the two maps can't drift apart visually. The QA tool launches whatever `Raid.make_zone()` returns, so to test the new zone, `make_zone()` must be able to return it. The existing zone has to keep working: run the raid, map_scene and layouts suites after wiring.

## 5. Block out, then check

Build ground, roads, barriers and empty shells at their final footprints, with doors, stairs, `MapSpawn`, `MapInsertion` and `MapExtraction` nodes. Run QA with `--checks nav,approaches` before dressing anything. A route problem costs minutes here and hours after furnishing.

Vary the buildings in the blockout:

- Give each building a different footprint or plan, not one scene copied along a street.
- Start from how the building was used: a main space, service rooms, circulation. A dock, a shop floor or a pump hall should be visibly larger than the offices beside it.
- Break the regular grid with offset corridors, double-height spaces, collapsed walls and L-shaped rooms.
- Give every combat space at least two ways in, ideally from different directions with different cover.

## 6. Dress one district at a time

Dress, then run the QA loop on that district before starting the next. Early districts set the standard, so show the user the first one's renders before continuing.

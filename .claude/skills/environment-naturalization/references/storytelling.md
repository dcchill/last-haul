# Environmental storytelling and landmarks

Outdoor storytelling is told by layout first, damage second and props third. Text adds specifics but must not carry it (`docs/design/05_WORLD_AND_ZONE_DESIGN.md`).

## Sources of truth

Read the map's brief and zone briefing text, and `docs/design/last_haul_lore_bible/` where relevant. MedTac's detailed history and the outbreak chronology are marked undecided in the zone design doc, so don't invent canon. Propose new facts to the user, or keep evidence open to more than one reading.

## Three layers of time

Give a site evidence from each, and make later layers act on earlier ones:

1. **Before:** why the place existed and how it worked (docks, fuel tank, nets, signage, parking).
2. **The event:** what people did under pressure (queues, barriers, half-loaded vehicles, treatment area).
3. **After:** what time did (regrowth, flooding, collapse, rust, silt, scavenging).

## Build a site

1. Write one or two sentences: purpose, what happened, what the player should notice.
2. Change the **layout** first: where the barrier stands, which way vehicles point, what is blocked, which door is forced.
3. Add **damage** with a physical cause and consistent direction.
4. Add the **fewest props** that make it read. Each must answer who used it and why it is still here.
5. Link it to the next site with a trace: tracks, dropped gear, a fence line, a power line, drag marks.
6. Leave quiet space around it.

## Patterns

| Site | Evidence chain |
|---|---|
| Abandoned evacuation route | Vehicles all heading out, jamming where the road narrows; some pushed to the shoulder; luggage thinning past the jam; a footpath leaving the road |
| Overgrown military checkpoint | Barriers that force a slow S-turn, sandbags facing the way the threat came, a booth, regrowth through gravel, one barrier shoved aside |
| Flooded settlement | A consistent waterline stain, debris collected on one side, boats where yards were, paths running into water, planks laid later by someone |
| Abandoned boats | Aground on the shallow bend or still moored; cargo and fuel that explain where they were going |
| Collapsed bridge | Approach road still pointing across, barriers added afterwards, wreckage in the water downstream, an improvised crossing nearby |
| MedTac research facility | Perimeter control, an access road and power line larger than the area needs, sealed doors, quarantine kit, signs removed or painted over |
| Emergency barricade | Made from what was nearby, blocking something for a reason, breached or bypassed from one side |
| Damaged infrastructure | A leaning pole run with a downed span, a washed-out culvert, and the consequence downstream |

Check the prop exists before designing around it. New props go through `last-haul-maps`.

## Consistency rules

- Same cause, same effects across the area: one flood height, one prevailing wind, one direction of flight.
- Story is fixed geography, the same every raid. Raids vary conditions, loot and encounters.
- Blood is rare outdoors and has a source. Decals follow the settings and total budget in `last-haul-maps`.
- Vary repeated aftermath: the fourth identical suitcase pile reads as a stamp.
- Nothing decorative may imitate loot, an extract or a route that doesn't work.

**Bad:** crates, barrels and wrecks spread evenly across a field to "add detail".
**Good:** the field is empty except for ruts curving to one stuck truck, its tailgate down, crates dropped in a line toward the dock.

## Landmarks and wayfinding

| Level | Seen from | Examples | Rule |
|---|---|---|---|
| Map landmark | Much of the map | Tower, tank, large industrial roofline | One or two; unique silhouette; consistent direction cue |
| District landmark | Its area | Bridge, motel sign, beached hull | One per district, different in shape from its neighbours |
| Local marker | A few tens of metres | A bent pole, a painted stake, a lone dead tree | Marks decisions: junctions, fords, turnoffs |

- Fog limits reach. At clear-day density a landmark loses most of its contrast by 150-200 m, so "visible from everywhere" is not possible on a large map. Build a chain of landmarks so that from each the next can be seen or found.
- Test from approach routes at eye height in day, dusk and fog. Shape must read with no light or colour.
- Use leading lines (roads, shores, fences, power lines, canopy gaps) to point toward destinations.
- A lit practical makes a strong night marker; give it a visible source and follow the lighting rules.
- `MapLandmark` is a named test position, not a visual landmark. `MapPoi` and `MapRegion` label the raid map; keep them in step with moved or added places.

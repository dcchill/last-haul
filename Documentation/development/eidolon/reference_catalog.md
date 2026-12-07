# EIDOLON — Reference Catalog (Milestone 1) — VISUALLY CONFIRMED

All files under `docs/development/Eidolon Headquarters Map/`.
Inspected 2026-12-03 by the orchestrator agent (direct image reading — the
"vision blocker" from the previous session is resolved). Descriptions below are
from actual inspection, not inference.

## Authoritative layout sources

### headquarters_plan.png — SURFACE PLAN (confirmed)
A gameplay-annotated top-down map ("EIDOLON HQ SURFACE: loot tier + threat
read"). Header note: "Surface = lower-risk, key hunting. Real payoff is
underground."
- **Corporate HQ (tier 2, orange)** — large rectangular block, west-center.
  Interior courtyard (olive square with scattered green dots = sprinkled
  trees). Boardroom on top floor holds the **SECURITY CACHE KEY**; offices hold
  evacuation notes.
- **Parking garage (tier 1, blue)** — north-east corner, flat-roofed block.
  Vehicles, scrap, fast loot; **stair entry below** (to substructure).
- **R&D / PROTOTYPE (tier 3, red)** — east, south of garage. Destroyed
  platforms, observation glass; **patrol bots + armed survivors**. Interior
  greenery square. Adjacent orange stub on its west wall = **skybridge**
  connecting toward Corporate HQ ("overwatch, sniper nest" label).
- **SECURITY OPS / RAMP BAY (tier 3, purple)** — south-center. Recordings of
  lockdown; **turrets guard the ramp** down to the underground.
- **Road** — dark grey: enters from garage (north-east), runs south past the
  skybridge junction, dog-legs west then south to the ramp bay / road-end
  extract. Label: "drone patrol + vehicle route".
- **Extraction points (cyan):** west edge ("quiet pocket — long walk, low
  risk"), east edge next to R&D ("close to R&D camp risk, high contest"), south
  road end ("near turret bay"), plus a small cyan notch at the very bottom
  centre (ramp bay road).
- **Terrain:** dense tree barrier (dark green) ringing most of the map;
  grass/sprinkled trees (bright green) elsewhere; **water (blue)** fills the
  south-west corner and a strip of the north-east outside the garage; small
  cyan pools at the west edge. "Open field: drones sweep, little cover" between
  HQ and the water; "Courtyards: infected hordes (tree cover)" south of HQ.
- **Legend:** dense trees / sprinkled trees / grass / research buildings /
  parking garage / skybridge / road-concrete / **entrance to underground area
  (gold)** — the gold stub east of the garage marks the second underground
  stair/ramp — downward ramp (dark grey) / extracts / water.

### headquarters_underground_plan.png — SUBSTRUCTURE PLAN (confirmed)
"corrected read (white = walkable)"; white arrows show the circulation loop.
Single level. Header: "Power radiates out from the live AI core: dark/flooded
in the west, flickering on the east ring."
- **AI CORE (green, centre)** — "Huge AI center / server room / data library",
  filled with high-voltage electronic infrastructure. **LIVE: 3 entrances (W,
  E, wide S). Electrified floor, catwalks, best electronics.**
- **COOLING ROOM (purple, north-west)** — "lots of pipes and fans to cool the
  servers". **FLICKERING: steam vents, fan hazards, hacking terminal (power
  cell).**
- **GARAGE / DEPOT (light green, west)** — "dark, flooded, infected nest".
  Receives the **RAMP ENTRY: 480px lane into depot (turret gallery, dead
  drones)** from the south (Road Ramp Entrance lane along the bottom).
- **SECURITY ROOM (magenta, centre-south, north of the cache door)** — "needs
  key, but lots of weapons and ammo". Single stub corridor off the bottom lane.
- **SECURITY CACHE (dark red door, bottom lane)** — "off the bottom lane, needs
  boardroom key, single exit". (The surface Corporate HQ boardroom key opens
  this.)
- **SOLID BLOCK (purple outline, east of centre)** — unused; "suggest: locked
  Prototype Testing room, door off stair run or bottom lane".
- **Circulation:** **east service run** (orange, flickering: drones, partial
  power) loops from the cooling room east and down to the stair run; **STAIR
  ENTRY (gold, north-east)** comes down **from the surface parking garage**;
  **STAIR RUN 490px lane, ~150px from AI core E door**; **BOTTOM LANE 650px
  straight — turret/drone sightline, add cover**; **30px crawlway** flank route
  west of the AI core; a **dead-end loot nook** on the north-west blue lane.
- **Legend:** dark/flooded (blue): infected, no power · flickering (orange):
  drones, partial power · live (red): AI core, hostile security · solid block
  (purple): room to carve.
- Note: pixel annotations (650px lane etc.) are relative proportions, not
  world metres.

## Aesthetic references (all confirmed)

| File | Confirmed content | Use |
|---|---|---|
| eidolon_hq_realistic.png | Aerial render of a dark corporate campus at dusk: large U-shaped HQ with rooftop helipad "H", EIDOLON SYSTEMS wordmark on the atrium facade, central courtyard with fountain, glass skybridge to an east data-center block with rooftop parking, south guard house + vehicle gate on a curved access road, trucks/dumpsters at loading dock, campus ringed by wetland forest. Warm interior lights vs cold dusk. | Master mood/composition target for the surface. Note it closely matches the surface plan: HQ + skybridge + data building + garage. |
| outside_building.jpg | Overgrown ruined glass office towers: shattered curtain-wall, floor slabs exposed, vegetation cascading from rooflines, foggy white sky, tree canopies in front. | HQ/R&D exterior decay level; broken glazing treatment. |
| overgrown_aesthetic.jpg | Interior courtyard overgrown with tropical plants, derelict machine with a glowing cyan screen, green-tinted volumetric light from a collapsed roof. | Courtyard / R&D vegetation + working-tech accent lighting. |
| overgrown_aesthetic_2.jpg | Flooded lab hall behind cracked observation glass: cylindrical pods hanging from cables, heavy mould growth, ferns, cold cyan murk. ("Paradise Lost" watermark — inspiration art, not an asset source.) | Prototype testing room (the solid block) mood; observation glass storytelling. |
| buildings.jpg | Aerial photo of abandoned 1970s office complexes: green moss roofs, courtyard donut plans, autumn trees, empty parking. | Building massing/roof language for generic campus blocks. |
| boardroom.jpg | Abandoned executive boardroom: long table, dust/sheets, cobwebs, dead laptops, glasses, whiteboard scribbles, blinds. Grey-green palette. | Boardroom set-piece (security cache key location). |
| offices.jpg | Open-plan office: rows of CRT-era desks/monitors, collapsed ceiling tiles with hanging vines, tree roots through the window wall, hazy god-rays. | Office interior kit; root/vegetation intrusion. |
| offices_2.jpg | Dark rainy office: desks and mesh chairs, wet floor litter, floor-to-ceiling windows on a night skyline. | Storm-lit office mood; night-window treatment. |
| moldy_offices.jpg | Break-room/lobby: heavy black mould blooms across ceiling tiles and drywall, armchairs, coffee table, cubicle behind. | Decay dressing for employee facilities. |
| crumbed_office.jpg | Corridor with collapsed ceiling: shredded debris fanned across the floor and hanging overhead, offices either side, daylight at the far end. | Ruin dressing for R&D/plant. |
| data_library.jpg | Archive hall: floor-to-ceiling shelving of tape/binders both sides, an industrial retrieval robot arm on a floor rail, cold fluorescent light, worn cabinets. | Data library interior (AI core / archives). |
| datacenter.jpg | Cavernous rock-cut data center: glass-walled server aisles glowing blue/cyan, cables, gridded floor, observer silhouette. | AI core "live" hall reference. |
| servers.jpg | Dark server corridor: black racks with red/green status LEDs, loose cable coils across raised floor, one flickering ceiling panel. | Server aisle dressing; flicker lighting. |
| security_room.jpg | Underground armoury/security cache: gun racks (rifles, pistols), steel cabinets with blue terminal, cool white bars, damp mottled walls. | Security room + cache look; weapon-wall props. |
| infrastructure.jpg | Plant room: red/green piped ceilings, ductwork, gauge banks, motor-generator sets on plinths, back-lit control panels with red buttons, cage lamps. | Cooling room / B1 plant kit. |
| underground.jpg | Big empty subterranean hall: ribbed steel ceiling, mezzanine rails, caged fluorescents, a massive circular blast door at the far end, grey-green palette. | Depot/garage mood; blast-door landmark. |
| underground_road_entrance.jpg | Urban vehicle ramp descending into a dark garage: corroded steel lintel, cable bundles and pipes on tiled walls, traffic light, wet corrugated ramp. | Road ramp entrance dressing. |
| eidolon_logo_plain.svg/.png, eidolon_logo.png, eidolon_logo_realistic.png, eidolon_hq_realistic.png | Eidolon Systems branding (triangle mark + wordmark), plain and realistic renderings. | Signage/decals source. (Logo texture bake TBD — SVG needs rasterising for Mats.) |

## Confirmed visual language
- Palette: overcast grey-green campus + warm interior practicals on the
  surface; underground splits cold cyan-blue LIVE (AI core, security) vs
  sodium/amber FLICKERING (cooling, east run) vs flooded dark green-grey
  (depot, west lanes).
- Surface decay: moderate (overgrowth, broken glazing, mould) — buildings
  stand. Underground decay: heavy (flooding, dead drones, cobwebs) except the
  LIVE core.
- Tech accents: cyan screens/LEDs mark powered, hostile areas; red indicator
  LEDs for standby racks.
- The realistic render (eidolon_hq_realistic.png) is the composition target;
  the annotated plan is the layout authority; the render's dusk-warm windows
  vs plan's cold palette → go with the plan/Lore: overcast dusk, sparse warm
  practicals only where power remains.

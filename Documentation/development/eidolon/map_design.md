# EIDOLON — Master Map Design (M2)

Sources: headquarters_layout.md (coordinates from the two authoritative plans),
EIDOLON_LORE.MD (revised production goal), goal.md, reference_catalog.md.
Milestone: M2. Greybox gate (M3 approval) still applies before any custom assets.

## IDENTITY
Eidolon Systems Regional Headquarters — a defunct AI/robotics corporate campus
in wetland forest. Surface = lower-risk key hunt across a corporate campus that
still mostly stands; the single underground substructure level = the dangerous,
high-value heart, split by power state (dark flooded west, flickering east ring,
live AI core). Theme: "human error is the greatest weakness in any system."

Difficulty: EXTREME tier zone (sits above terminal in intended difficulty).

## WORLD LAYOUT (surface 520 × 470 m)
See headquarters_layout.md for the coordinate tables. Composition summary
(north at top, +z south):
- **North-east:** parking garage (tier 1) + NE vehicle gate + gold stair down.
- **Centre-west:** Corporate HQ (tier 2, U-shape around a courtyard) holding the
  boardroom key; offices with evacuation-note records.
- **East:** R&D / Prototype (tier 3), skybridge connecting it to HQ level 2 over
  the N–S road.
- **South-centre:** Security Ops / Ramp Bay (tier 3) guarding the vehicle ramp
  down; road-end extract behind it.
- **South-west:** water/wetland + quiet-pocket extract on the west rim.
- **Rim:** dense tree barrier; interior grass field with drone-sweep openness;
  infected courtyards under tree cover.
- Roads: one main looped route (garage → skybridge junction → dog-leg → ramp
  bay) + perimeter service track to the west extract.

## UNDERGROUND (one level, y = −7, under the campus east/centre)
Full room table in headquarters_layout.md §2. Circulation loop and the three AI
core entrances (W/E/wide S) preserved; bottom lane keeps its ~240 m straight
turret/drone sightline; crawlway (1 m, crouch-only) flanks west; two entrances
from the surface (garage stair NE, road ramp SW into the depot).

## TRAVERSAL PLAN
- Surface: vehicle road (fast, exposed, patrolled) vs treeline/grass (slow,
  covered) vs skybridge (elevated, contested, connects the two tier-2/3
  interiors at height).
- Vertical: garage stair (primary, tier-1 access), ramp bay vehicle ramp
  (tier-3 guarded), skybridge (inter-building only).
- Underground loop: stair entry → east stair run → bottom lane ⇄ west lane ⇄
  crawlway → AI core (W/E/S entries); east service run links cooling → east
  junction → stair run; depot ⇄ road ramp.
- Extractions: quiet_pocket (low risk, long walk), rd_east (high contest),
  road_end (near turret bay), + **powered underground lift** next to the AI
  core S entrance (`sub_lift`, needs_power — unlocked by the cooling-room
  switchgear loop) giving the underground its own exit once power is restored.

## LOOT / RISK PROGRESSION
Tier 1 garage scrap → Tier 2 HQ (boardroom key, notes) → Tier 3 R&D + Ramp Bay
(proto key, security key, lockdown records) → underground: flooded depot (mid) →
security room (weapons) → security cache (top, key-gated) → AI core (best
electronics, highest threat) → prototype room (top, key+power gated).
Loot tables wire into the existing data-driven container/loose system; advanced
electronics/robotics loot tags for the underground rooms.

## THREATS
- Infected: courtyard hordes, depot nest, dark west lanes, flooded rooms.
- Scavengers (armed survivors): R&D camp, ramp bay, bottom-lane patrol.
- Automated security (NEW, minimal): **turret emplacements** (ramp bay surface
  + road-ramp gallery + bottom lane ends) and **drone patrols** (east service
  run, open field). Reuse: none exists in code (verified) — implement as a
  small stationary-hostile + flying-patrol pair under scripts/raid or reuse scav
  AI stations if cheaper; greybox uses placeholders (map marks + spawn logic
  stubs) so the gate is not blocked.
- Hazards: electrified floor patches (AI core), steam vents/fans (cooling),
  flooding (depot, west lanes — thermal flood rule), darkness.

## POWER / KEY FLOW
See headquarters_layout.md §3. Implementation uses existing systems only:
keyed MapDoor (`key_id`), Switchgear/PowerCircuit for the east ring +
prototype door + sub-lift extract, thermal floods for the depot.

## MOOD / ART DIRECTION
Apply the [current art bible](../../ArtDirection/LAST_HAUL_ART_BIBLE.md) to Eidolon's clinical spaces and wetland perimeter. Match [Woodlands at dusk](../../Woodlands/after/dusk.jpg) for depth and readability.

- Use ZoneOutdoor overcast dusk on the surface and the wetland ring in
  `eidolon_hq_realistic.png`. Only power lamps in the garage, HQ lobby, R&D bays and ramp bay.
- Below ground, use ZoneGrade moods with district rectangles keyed to the underground plan.
  Give the west depot (`sub_dark`) deep shadows and graduated haze. In the east (`sub_flicker`),
  tie intermittent amber and cyan to failing fixtures. Keep the AI core (`sub_live`) cool
  with machine hum. Check exits and threat silhouettes in the darkest view. Existing interior
  detection works at negative Y.
- Storytelling beats (from lore hooks): deleted MedTac boardroom deck,
  evacuation notices in HQ offices, lockdown-recording terminals in the ramp
  bay, destroyed platforms + escaped-prototype glass in R&D, dead drones at the
  road ramp, still-running terminals in the AI core.

## TECHNICAL APPROACH
- `tools/maps/eidolon/` generator (layout.gd → coordinates from
  headquarters_layout.md; specs.gd → surface buildings + underground shells;
  dressing.gd → props/spawns/records; build.tscn; check.tscn) modeled on
  terminal, reusing everglades gen.gd/shells.gd.
- `scripts/world/zone_eidolon.gd` extends ZoneOutdoor; overrides `nav_aabb()`
  to extend the bake column down to y = −8.5 (verified need: base starts at
  −2.0, zone.gd:95); adds the new MOODS + underground districts; registers
  insertions.
- Registration: Raid.ZONE_IDS + 5 static matches (raid.gd:72–215),
  tests/test_layouts.gd ZONES, MapInsertion id validation; GEOMETRY_VERSION bump.
- Screenshots: LH_ZONE=eidolon + `raid:` views; `plan:` view with floor_y for
  the −7 level. map_qa `--zone eidolon`.
- No existing turret/drone systems (verified) — greybox ships without them;
  M6 adds them or documents substitution with scav/infected pressure.

## OPEN RISKS
1. Nav bake at negative Y with the tiled column — resolve first in M3 with a
   minimal stair + room test before generating the full map.
2. Turrets/drones need new AI code (free-model work, M6; placeholder in M3).
3. Ceiling slabs over the underground must not break the outdoor sky ambient —
   the `_roofed` raycast mood path covers rooms; verify lighting in M3 shots.

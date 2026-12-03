# EIDOLON — Headquarters Layout Specification (M2)

Authority: `headquarters_plan.png` (surface) and `headquarters_underground_plan.png`
(underground), both visually inspected 2026-12-03 (see reference_catalog.md).
This document converts the plans to world coordinates. The generator
(`tools/maps/eidolon/layout.gd`) implements these numbers; deviations must be
recorded here.

Conventions: x east, −z north, metres, surface ground y = 0.
Plan-image pixels map px→m at **S = 0.42** (surface) / **S = 0.32** (underground,
whose px annotations are relative). Image-down = +z (south).

## SCALE SUMMARY
- Surface bounds: **x 0–520, z 0–470** (~520 × 470 m campus parcel).
- Underground: one level, floor **y = −7.0**, ceiling slab y ≈ −2.5 under the
  surface terrain; footprint ~340 × 280 m under the east/centre of the campus.
- **Exactly ONE underground level** (goal §5). No B2/B3.

## 1. SURFACE (from headquarters_plan.png)

Identity: "Surface = lower-risk, key hunting. Real payoff is underground."

| POI | Tier | Rect x0,z0 → x1,z1 | Notes |
|---|---|---|---|
| Corporate HQ | 2 | 110, 71 → 279, 239 | U-shaped block around an inner courtyard (per eidolon_hq_realistic.png). Boardroom on the top floor holds `key_eidolon_cache` (opens the underground Security Cache). Offices hold evacuation-note records. |
| Parking garage | 1 | 350, 36 → 470, 95 | Open deck, vehicle remains, scrap, fast loot. Contains the **stair entry** down (shaft at ~370, 80) and a grey vehicle ramp down beside it. |
| R&D / Prototype | 3 | 338, 174 → 470, 305 | Damaged halls, destroyed platforms behind observation glass, overgrown interior bay. Patrol bots + armed survivors (scavs). Holds `key_eidolon_proto`. |
| Skybridge | — | 279, 220 → 340, 235 | **Traversable** enclosed bridge, HQ level 2 → R&D level 2, crossing the N–S road; overwatch/sighting spot. |
| Security Ops / Ramp Bay | 3 | 296, 380 → 386, 458 | Lockdown recordings; **turrets guard the ramp**; holds `key_eidolon_security`. Vehicle ramp descends to the underground road-ramp entrance. |
| Road | — | polyline | Garage S (365, 95) → (330, 200) → passes **under the skybridge** (315, 228) → (310, 300) → dog-leg west (283, 313) → south (288, 380) → ramp bay (315, 415). Drone patrol + vehicle route. |
| Water | — | SW blob x 0–220, z 300–470; NE strip x 458–520, z 0–60; west pools x 0–10, z 95–130 | Swampy edges (matches eidolon_hq_realistic.png wetland ring). |
| Dense tree barrier | — | map rim | Dark-green ring; breaks only at road entries/extracts. |
| Open field | — | x 120–280, z 250–380 | Little cover, drone sweeps. |
| Infected courtyards | — | HQ inner courtyard + x 120–200, z 245–290 | Tree cover, horde nests. |

### Surface extracts (preserve plan positions)
| id | pos (x, z) | Character |
|---|---|---|
| `quiet_pocket` | (8, 110) | West edge, long walk, low risk |
| `rd_east` | (508, 250) | East edge beside R&D, high contest |
| `road_end` | (395, 462) | South road end, near turret bay |

### Surface insertions (rolled via `zone_insertion_ids`)
| id | pos | Story |
|---|---|---|
| `treeline` | (30, 250) | West treeline, near quiet pocket |
| `north_gate` | (430, 28) | NE vehicle gate by the garage |
| `south_road` | (255, 452) | South road, near ramp bay (risky spawn) |

## 2. UNDERGROUND (from headquarters_underground_plan.png) — floor y = −7

Power radiates from the live AI core: **west dark/flooded (no power, infected) ·
east ring flickering (drones, partial power) · AI core LIVE (hostile security)**.

| Room | Power | Rect x0,z0 → x1,z1 (y=−7) | Notes |
|---|---|---|---|
| AI core / server hall / data library | LIVE | 150, 130 → 290, 170 | ~140 × 40 m hall. Server aisles, catwalks, electrified floor patches, best electronics. **Exactly 3 entrances: W (150,150), E (290,150), wide S (x 200–250 on z=170).** |
| Cooling room | FLICKERING | 60, 55 → 180, 100 | Pipes, fans, steam vents; **hacking terminal + power cell** (restores east-ring lighting and unlocks the prototype room door via switchgear/PowerCircuit). |
| Garage / Depot | DARK | 30, 200 → 120, 265 | Flooded (~0.3 m, thermal flood), infected nest, dead drones, blast-door landmark. Receives the road ramp. |
| Security room | FLICKERING | 150, 190 → 200, 215 | Weapon racks + ammo; locked, needs `key_eidolon_security` (from surface Ramp Bay). Single stub door south to the bottom lane. |
| Security cache | DARK | 200, 226 → 230, 242 | Off the bottom lane; **door locked with `key_eidolon_cache` (boardroom, surface HQ)**; single exit; top-tier loot. |
| Prototype testing room (the "solid block") | LIVE | 245, 190 → 315, 215 | Carved per plan's suggestion; door off the **stair run**, locked (`key_eidolon_proto` from R&D) **and** powered (cooling-room power). Observation glass, pod hall (overgrown_aesthetic_2.jpg). |
| East service run | FLICKERING | corridor | Cooling E door (180, 78) → (300, 78) → south (310, 78 → 205) → joins stair run/bottom lane SE corner. Drone-active. |
| Stair run | FLICKERING | x 325–340, z 100 → 212 | ~110 m lane from the stair entry room down-lane to the bottom lane; ~20 m from AI core E door (plan: 150 px). |
| Stair entry room | — | 318, 88 → 348, 104 | Gold marker; stairs up to the **parking garage** shaft. |
| Bottom lane | DARK→FLICKER | z 215–225, x 90–330 | **~240 m straight** (plan 650 px). Turret/drone sightline — cover islands required. Security cache door off it. |
| Road ramp entrance | DARK | ramp lane | Tunnel from surface ramp bay (315, 415) descending NW to depot S door (95, 265); ~150 m lane (plan 480 px) with turret gallery + dead drones. |
| Crawlway | DARK | x 72–73, z 155 → 200 | **1.0 m wide, crouch-only** flank from the west lane to the AI core W approach (plan 30 px narrow). |
| West lane | DARK | x 60–80, z 100 → 200 | Dark/flooded connector cooling→depot; includes a **dead-end loot nook** at 55–75, 160–170. |

Underground circulation loop (white arrows on plan): stair entry → stair run →
bottom lane → depot → ramp OR west lane → crawlway → AI core W; east service run
→ AI core E. AI core S entrance faces the bottom lane across open ground.

### Underground entrances (surface ↔ substructure)
1. **Garage stair** — parking garage shaft (370, 80) ⇄ stair entry room (330, 96).
2. **Road ramp** — ramp bay (315, 415) ⇄ depot (95, 265). Turret-guarded.

## 3. KEY / POWER FLOW (preserve exactly)
1. Boardroom (HQ top floor) → `key_eidolon_cache`.
2. `key_eidolon_cache` → Security Cache door (bottom lane) — single exit, best loot west.
3. Ramp Bay Security Ops → `key_eidolon_security` → underground Security Room (weapons/ammo).
4. R&D → `key_eidolon_proto` + cooling-room power → Prototype Testing Room (stair run door).
5. Cooling-room hacking terminal + power cell → east-ring flicker steadies + prototype door unlocks (existing Switchgear/PowerCircuit + powered extract pattern).

## 4. CONFIRMATIONS
- Underground levels: **1** (AI core, cooling, depot, security room, security
  cache, prototype room, lanes — all one floor at y = −7).
- AI core entrances: **3** (W/E/wide S), preserved.
- Security cache: single exit, boardroom key, off the bottom lane — preserved.
- Bottom lane straight sightline, crawlway flank, road ramp lane, stair-entry
  proximity to the AI core E door — all preserved with plan-derived numbers.

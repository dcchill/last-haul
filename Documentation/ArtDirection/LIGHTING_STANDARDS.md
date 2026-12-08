> Supersession (2026-12-07): [Cinematic Low-Poly Biopunk v4](LAST_HAUL_ART_BIBLE.md) overrides conflicting numbers, texture filtering, proportions and visual guidance below. This text records the legacy production system; frozen maps retain it. New adoption is opt-in through the Eden benchmark.

# Lighting standards

## Eden distance fog (v4, applied 2026-12-07)

The opt-in `tools/art_direction/eden_profile.gd` uses sage-grey (`#A3B6A0`) depth fog: begin 6 m, end 90 m, curve 2.0, density 1.0, sky affect 1.0. The quadratic fade keeps close interactions and threats readable, builds mist through the middle distance and fully obscures distant scenery for mystery. Keep the same distance fog on Low, High and Ultra; localized volumetric haze remains optional. This overrides the legacy distance-fog guidance below for the Eden benchmark only.

Part of the [art bible](LAST_HAUL_ART_BIBLE.md). Values are **PROPOSED** and are tuned in the Phase 2 test scenes and the Phase 4 pilot ([plan](../ART_DIRECTION_MIGRATION_PLAN.md)). Under Stylized Low-Poly Realism, realistic light is what makes simple forms feel solid.

## 1. Constraints from the architecture

- **DECIDED:** Forward+ renderer.
- Zones are assembled at raid start from `MapPiece` scenes and code-built meshes, and raid conditions change time, weather and power. Lighting must work **at run time**.
- The sky rebuilds its ambient map when its material changes. **Don't use `TIME` in the sky shader or set its parameters per frame.**
- Set sky ambient with `ambient_gain`; `ambient_light_energy` has no visible effect on sky ambient at default settings.
- `ZoneGrade` owns fog, ambient and grade per district and room. New room identities are added there, not as per-map environment copies.

## 2. Strategy

| Component | Decision |
|---|---|
| Sun and sky | One shadowed directional light, 4 splits, overcast sky ambient. Keep |
| Interior practicals | Omni and spot lights placed with their fixtures. Most unshadowed |
| Ambient occlusion | SSAO at the current default. Material AO adds the fine scale |
| Global illumination | SDFGI stays **optional** (off in Low to High, on in Ultra). A scene must look correct without it |
| Baked lightmaps | **Not in the migration.** They need UV2 on baked shells, a bake per lighting condition, and don't fit run-time assembly. Revisit only for fixed interiors if probes and SSAO fail the pilot |
| Reflections | Reflection probes indoors (section 5). SSR optional, as now |
| Volumetric fog | Keep the thin haze for beams and shafts, localized. Player can turn it off |
| Distance fog | Zone-coloured, from `ZoneGrade`; separates depth planes. Never hides a needed route |
| Directional light | Soft overcast by day, low and warmer at dusk, dim and cool at night. Facets must show distinct lit and shaded sides |
| Contact grounding | SSAO, material AO and vertex AO together. No black halos, no floating props |
| Tonemap | AgX. Keep |

## 3. Light budgets

Per ground-level gameplay view:

| Item | Limit |
|---|---|
| Shadowed positional lights in view, besides the flashlight | 4 |
| Unshadowed positional lights in view | 32 |
| Overlapping lights on one surface | 6 |
| Omni, spot, decal and probe elements in view | Stay well inside Forward+'s 512 default |

- Every positional light sets distance fade. Existing streetlights fade from 70 m; indoor practicals should fade from about 25–35 m.
- Shadow only lights that shape a space or a fight. Prefer spot shadows to omni shadows (omni renders more passes).
- Shadow atlas sizes come from the `Graphics` presets. Don't override them per map.
- Keep light ranges tight. A 13 m streetlight pool is large; most room fixtures need 5–8 m.

## 4. Colour and identities

| Space | Key light | Colour temperature | Character |
|---|---|---|---|
| Laboratory | Even ceiling panels, one task light | 4,500–5,500 K, slight green | Flat, clinical, a few dead panels |
| Medical | Panels plus exam lamps | 5,000–6,000 K | Cold, bright centre, dim edges |
| Office | Rows of panels, desk lamps, window light | 3,800–4,500 K | Uneven; daylight from one side |
| Industrial and plant | High bay and caged lamps | 3,000–4,000 K | Hard pools, deep shadow between machines |
| Corridor | Spaced fixtures, about a third failing | 4,000 K | Rhythm that leads the player |
| Residential | Window light, warm lamps if powered | 2,700–3,200 K | Soft, domestic, mostly daylight |
| Emergency | Red or amber at exits and doors | red / 2,200 K | Marks routes. Never the only light on a threat |
| Damaged or abandoned | Daylight through breaches, a single live fault | cool exterior | Contrast between breach and dark |
| Contaminated | Weak bio-glow as accent | green-yellow | Dim; emissive never lights a whole room |
| Exterior day / dusk | Overcast sun and sky | existing `SKY_LOOKS` | Keep the current values as the starting point |
| Sodium street | Streetlight practicals | about 2,100 K | Warm against cold fog |
| Flashlight | Warm white, visible falloff, shadowed | about 4,000 K | The main tool indoors |

Warm practicals against cold ambient stays the core contrast. Existing fixture styles (`fluor`, `warm`, `red`, `service`, `core`, `dim`) in the map generators are the vehicle for these; add a style rather than hand-colouring lights.

## 5. Reflection probes

PBR metal and wet floors look wrong indoors without them, since they reflect the sky.

- One probe per significant room or corridor run, box-fitted, interior mode on, update **once**.
- Place them with `MapRoom` data so they are generated, not hand-placed.
- Skip rooms with no metal, gloss or wet surfaces under about 20 m².
- Give them visibility distance limits; keep roughly 8 or fewer contributing in a view.
- Capture at raid start costs load time. **Measure it** in a real zone, including power-on changes.
- Set reflection atlas size and count per graphics preset ([performance](PERFORMANCE_STANDARDS.md#8-phase-2-measurements)).

## 6. Exposure and readability

- A mid-grey (sRGB 118) card in a lit room should render as mid-grey.
- Darkest navigable interior: door openings and obstacles are distinguishable without the flashlight after a few seconds.
- A threat at 10 m in an unlit room is detectable with the flashlight, and by sound without it.
- Don't compensate for dark albedo with more light energy; fix the albedo.
- Review every room: flashlight only, practicals only, dusk, fog, and post-processing off.

## 7. Post-processing under the new direction

| Setting (`Game.settings`) | Before D8 | Now (DECIDED, D8, 2026-12-06) |
|---|---|---|
| `render_scale` | 0.5 | 1.0 on High and Ultra, 0.77 Medium, 0.67 Low, upscaled with FSR |
| `psx`, `psx_wobble`, `psx_affine`, `psx_texels` | on | off (settings kept; removal is D13) |
| `dither` | 0.8 at 5-bit depth | 0 |
| `grain` | 0.65 | 0.15, adjustable to 0 |
| `sharpen` | 0.6 | 0 (available below native scale) |
| `blocky_upscale`, `scanlines` | off | removed |
| Vignette | light | keep light |
| Per-zone grade | tint, saturation, lift | keep |
| Contrast curve and black crush | 0.35 / 0.015 | 0.2 / 0.006 |

**Applied** with the Phase 4 pilot as one change (`Game.settings`, `Graphics.PRESETS`, `shaders/screen_fx.gdshader`). Settings files saved before it are migrated: the screen values above return to the new defaults, every other choice stays (`Game.migrate_settings`, settings version 2).

Anti-aliasing is **UNDECIDED**. The old direction turned it off. Candidates: FSR 2, TAA, SMAA, MSAA 2×. Compare foliage, chain-link, thin wires and flashlight stability, and measure cost.

Every effect keeps a player setting, especially grain and flicker.

## 8. Revalidation findings

Test scenes: `tools/realism/review.tscn -- lights:<yard|office>:<state>` and `post:<today|proposed|off>` ([report](../PHASE2_REVALIDATION.md#v5-lighting)). Values below are **PROPOSED**, in [validation.gd](../../tools/realism/validation.gd), except the flashlight, which is **DECIDED** and in the game.

| Subject | Value |
|---|---|
| Exposure check | Mid-grey card (albedo 118) reads 100–140 where light falls |
| Detection check | A threat shows over 40% of its silhouette by 8/255 or more, averaging 10/255 |
| Office ceiling panel, energy / range | Day 1.6 / 6, dusk 2.0 / 5, fog 1.55 / 6, practicals only 2.8 / 3.8 |
| Indoor ambient energy | Day 0.72, dusk 0.36, fog 0.64, practicals only 0.12, power cut 0.03 |
| Outdoor dusk ambient | 2.3 times the zone sky value |
| Outdoor route lamp | Energy 6, range 11, along routes and behind likely sightlines |
| Flashlight energy / falloff | 3.2 / 0.95, in `player.gd` (replaced 3.0 / 1.5, which hid a threat at 10 m with the screen treatment off) |
| Probe presets | Low 16 at 128, High 16 at 256; not yet in the `Graphics` presets |

A power cut must darken a fixture's emissive surface as well as its lamp.

## 9. Applied: Eidolon HQ and R&D (Phase 6, batch 6.1)

Section 4's identities are applied to the kit-finished rooms through `tools/maps/eidolon/realism.gd` (`LIGHTING`): lab 5,000 K slightly green and even, office 4,000 K and uneven, hall 4,000 K with amber door lamps, utility 3,400 K with hard pools and lit caged wall lamps. Probes are one per room above a per-finish floor area. Values are **PROPOSED** until V5 is re-run per room and V10 is measured on the minimum tier. [Report](../PHASE6_REPORT.md#batch-61-lighting-identities-hq-and-rd).

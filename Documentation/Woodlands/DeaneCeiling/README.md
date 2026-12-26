# Deane Market • Visual fidelity and renderer limits

[Directional transport trials](transport/index.html) · [Fixture results and limits](transport/README.md)

**Follow-up.** The owner rejected the extra shadows. The [matched block review](block/index.html) and [findings](block/README.md) supersede the pending decision below. Original evidence follows.

**25 December 2026 · Keep the current build. The visual gap remains open.** [Open the comparison](index.html), [watch the current walk](A.mp4) or [watch the trial](B.mp4). The only project changes are evidence, replay tools and the open ledger entry. No shipping switch, new imports, engine changes or rollout.

## Finding

At the shop threshold, the brightest feature overhead is a broad pool between unpowered fittings. The aisle walls and racks remain similarly readable far from the openings. The [same shop in Cycles](offline.png) shows stronger separation between ceiling bays beside the windows and those facing the rear. The repeat of punched panels, long empty shelves and evenly spaced stock survives the change of renderer. Surface and transport issues coexist.

**The centre aisle has almost no path to the sun at the benchmark hour.** I traced 600 rays from a 10 × 60 grid 3 cm above the deck, 10 cm apart, local x 0.2–1.1 m and z −2.2 to −8.1 m. Using [DayCycle](../../../scripts/world/day_cycle.gd) and Woodlands height 0.8, at 10:15 all hit the exported site. The enamel trays were the first hit for 375, pine for 60. The [49-angle sweep](sun.csv) found 184 unobstructed paths at 08:00 and 191 at 08:15. These are openings through the subset only. Neighboring blocks, alpha cutouts, cast flags, shadow bias and runtime LOD can change visibility. The earlier full-scene 08:00 sun-off control shows little difference. Avoid inferring actual lux or guaranteed sun from these counts.

This explains why a sharp shaft across this floor is a poor acceptance target at 10:15. It also separates the visible soft pool from direct solar light. A stronger candidate for the remaining flatness is how much of the sky each indoor surface can see. The current High preset supplies a room-wide ambient term and approximates openings with diffuse spots. Extra shadow maps on those spots did little to reproduce a window-to-back gradient. This finding is local. It cannot establish a game-wide renderer ceiling.

## What the reference shows

I inspected the public player’s one-second storyboard previews of [Surprising Duty with an SR-25](https://www.youtube.com/shorts/CA2CMM5tihk). Approximate times below use the storyboard interval. Each vertical preview is only 101 × 180 pixels. Horizontal gameplay with a different crop, compressed highlights, edits and possible recording adjustments limit comparisons. Continuous motion, exact exposure, FOV, material maps, filtering, shader and engine features cannot be read from these samples. No third-party media is included.

| Time | Observation and confidence | Closest local evidence and gap | Candidate or limit |
|---|---|---|---|
| 0–5, 40–46 s | High confidence in bright sky, patchy ground, shrubs and a long repetitive façade. | [Crossing](deane_corner_clear.jpg) and [frontage](market_front_clear.jpg) have a more continuous paved foreground. Different land use dominates. | No equivalent grassy courtyard in this pilot. Foliage motion and transmission unresolved. |
| 8–19, 31–39 s | A large optic repeatedly fills the centre, with action visible through it. High confidence in composition only. | The survey hides the body and weapon. No defensible magnitude. | Preserve weapon presentation. No timing or recoil inference. |
| 20–25 s | High confidence in bright angular floor patches against a shaded passage and staircase. | [Entrance](market_in_clear.jpg) shows softer local patches with less depth separation. Large qualitative difference, confounded by window orientation, surrounding mass and hour. | Sun-path audit and C3 shadow test. |
| 26–30 s | A concentrated bright patch moves between dark wall and door views. Medium confidence in a local light. | [Exit](market_out_clear.jpg) is brighter through the room. The walk turns around before the rear office. | Different illumination and possible cuts. No matched flashlight claim. |

## Prior work and disposition

The latest local Daylight LM evidence supersedes its A/L/M studies. Some prior galleries are ignored local files. This review includes its own captures against the current source. The owner-approved General Store and Checkpoint B at 44f92dde remain unchanged.

| System and evidence | Status and disposition | Consequence |
|---|---|---|
| [Regional survey](../../../tools/environment/regional.gd), [market installer](../../../scripts/world/terrain/cove_deane.gd), a8539723 → 9c118af7 | VERIFIED WORKING for the installed trial, REUSE | Real canopy, glazing and street hardware survived. Daylight LM separated rack ends and reduced brick repetition. Residual even ceiling and prior entrance p95 remain open. Vehicle models DEFERRED, DO NOT TOUCH. |
| [Surface overrides](../../../scripts/world/terrain/cove_fidelity.gd), [vacancy](../../../scripts/world/terrain/cove_vacancy.gd), [shelf shader](../../../shaders/cove_shelf.gdshader) | VERIFIED WORKING locally, PRESERVE | Per-bay contact data and sheltered enamel already address cool tray reflections. A room probe was SUPERSEDED after about 555 MiB extra allocation in the earlier review. No repeat. |
| [Graphics presets](../../../scripts/core/graphics.gd) and [ZoneGrade](../../../scripts/world/zone_grade.gd) | VERIFIED WORKING for High, REUSE. Adaptive optimization beyond observed behavior UNKNOWN. | High uses SSAO with SDFGI, SSIL, SSR and TAA off. Ultra changes multiple terms including GI fill. The fixed camera snaps lighting. Live entry changes exposure. An Ultra comparison cannot isolate one transport term. |
| [PEDS](../../PEDS/README.md), [district](../../../scripts/world/terrain/cove_district.gd), [cell streaming](../../../scripts/world/puas/city_cells.gd), [retail kit](../../../tools/maps/woodlands/market.py) | VERIFIED WORKING for inspected installation and returns, PRESERVE | Weather masks, search sockets and vacancy remain active. Stock repeats in both renderers. No new dressing, import, geometry or streaming experiment. |
| [Weapon import review](../../../tools/weapons/RENDERING_OVERHAUL.md), [model assembly](../../../scripts/art/weapon_models.gd), [reload playback](../../../scripts/player/reload_motion.gd), [motion review](../../HumanAnimation/Reconstruction.md) | Prior catalog and event checks VERIFIED WORKING as recorded. Current equipped comparison UNKNOWN, DO NOT TOUCH. | Prior review covered 170 defaults and separate 49 reload cases. fbad3133 includes newer motion work. The follower walk cannot test hand contacts, ADS, firing, viewmodel clipping or equipment reflections. Private media excluded. |
| [District walk and return](../../../tools/architecture/puas/cove_check.gd), local Daylight background worker | VERIFIED WORKING, REUSE | Isolated profile and virtual display. Two interrupted graphics attempts discarded. The headless GLB lost MultiMesh placements. Repeated export on Vulkan restored both gondolas. |

## Matched scene and test

[Current Godot](market_in_clear.jpg) and [Cycles](offline.png) share the entrance eye, basis and 80° vertical field. The export copied 642 visible mesh instances with 240 material identities from the streamed main_1801 host, including the actual shell, floor, window openings, local ground, plant geometry, racks and contents. UVs, normals, material slots and instance transforms passed through GLB. Selected base, roughness and normal textures were reconnected, including enamel and tile. The floor uses the 3.6576 m repeat. The headless result and an opaque duplicate floor contact pass were rejected before comparison.

Blender 5.3.1 CPU Cycles used 960 × 540, 32 samples, denoising, five bounces, AgX, log2(1.27) exposure, sun axis (0.466082, 0.609293, 0.641506) in Godot space, energy 3.03 and constant blue-white world strength 3.03. The world is a proxy. No fitted fill lights or proxy window spots. Godot used native 2560 × 1440 with AgX and exposure 1.27. Compare at the same displayed size. The export omits district context, landscape beyond the lot, atmospheric transport, animator state, custom glass response, decal blending, wear, exact shader projection, contact masks and cutout behavior. Unmapped materials use 18% grey. Treat absolute brightness, color and highlights as inconclusive.

[Grey Godot](g1.png) and [grey Cycles](o1.png) use the same store geometry at 960 × 540, 18% grey and roughness .7. Both omit glass and contact overlays. This isolates constant background illumination plus direct sun and SSAO in Godot against path-traced sky visibility. [Removing SSAO](ambient.png) further erases contact. The intentionally uniform test exaggerates the weakness. It does not represent the production grade or prove what GI-enabled Godot can achieve.

**C3 · Rejected.** Test whether light passing through stock from two short unshadowed window spots causes the even appearance. Enable shadow casting only on openings 0 and 2 alongside existing opening 1. Keep geometry, weather, materials, camera, light energy and range fixed. Reject if the room still looks evenly filled at play distance or the extra work causes visible instability. Compare [entrance B](market_in_occluded.jpg), [aisles B](market_aisles_occluded.jpg) and [exit B](market_out_occluded.jpg). The right tray edges darken slightly. The ceiling patch and rear separation barely change during entry or return. Mean absolute channel differences were 2.23, 1.43 and 1.46 on a 0–255 scale. Only 5.49%, 1.04% and 1.54% of pixels respectively exceeded eight levels of mean absolute channel change. JPEG noise and time-dependent effects contribute. This is a size check, not a perceptual score.

The next ranked test would measure diffuse sky visibility at ceiling, wall and shelf samples against a full-block reference including the opposite façade and correctly masked vegetation. Use the existing site bake only if a spatial error persists under overcast and low sun. Check the cost and behavior when the shop is streamed or doors move. Relief, foliage and camera changes have weaker evidence for this interior. No missing engine access has been demonstrated. Stock lights can perform the tested operation. A compositor, native extension or fork has no demonstrated advantage here.

## Cost and verification

[Reproduce](replay/README.md) · [Survey manifest](manifest.json) · [1440p settings](perf.json) and [samples](samples.csv) · [4K settings](perf4k.json) and [samples](samples4k.csv) · [Walk A trace](A.csv) and [B trace](B.csv)

Godot 4.7.2 stable Flathub ed1daf0bf, Vulkan Forward+, RTX 4090 driver 620.85.02, High scale 1.0, clear 10:15, wind 2.8, survey seed 714023, raid 13 seed 2979167135. Population suppressed. Load the crossing and storefront before the entrance for eleven resident cells. Six warm blocks per resolution in ABBAAB order, each with 24 settling frames followed by 100 measurements. The table pools 300 frames per side. Total measures successive post-draw intervals. CPU and GPU are median viewport render counters. CPU excludes much of the main thread.

| Native | Side | Total median / p95 / p99 / worst ms | GPU ms | CPU ms | Draw calls | Primitives |
|---|---|---|---:|---:|---:|---:|
| 1440p | A | 43.68 / 49.55 / 52.41 / 57.09 | 4.06 | 4.69 | 9,453 | 11,220,175 |
| 1440p | B | 43.90 / 47.49 / 49.14 / 49.98 | 4.26 | 4.64 | 10,039 | 12,187,011 |
| 4K | A | 89.22 / 116.50 / 144.73 / 167.47 | 12.48 | 4.23 | 9,445 | 11,715,952 |
| 4K | B | 88.49 / 108.00 / 131.81 / 156.60 | 12.20 | 4.39 | 10,031 | 12,685,262 |

The repeatable change is 586 extra draws and about 0.97 million extra primitives. Median video allocation within the same process was identical per side at 2,853,593,680 and 3,125,068,368 bytes respectively. Reused allocations can hide marginal costs. Cached raid loads took 11.49 and 10.51 s. The virtual display and concurrent game confound timings. Neither run met 16.67, 11.11 or 8.33 ms total. The apparent 4K speedup is unreliable. Independent launches, idle frame budgets, first-import costs, shader compilation, main-thread attribution and other hardware remain open.

| Goal | Status and evidence |
|---|---|
| Prior work | VERIFIED for the paths and limits above. |
| Production baseline | PARTIAL. Both 53.59 m out-and-back walks completed 1,001 physics ticks with zero airborne ticks. All 166 sampled positions, yaw, lighting and exposure records agree. Real player movement, 1.64 m follower camera, 60 Hz fixed simulation, 10 fps captures, hidden player. No normal populated, equipped raid. |
| Reference | PARTIAL. Timestamped previews inspected. Full-resolution motion and recording settings unavailable. |
| Independent comparison | PARTIAL. Matched subset and neutral control rendered. Material, environment and output parity remain limited. |
| Dominant cause | PARTIAL. Occlusion explains the sampled floor at this hour. Relative contributions to overall fidelity remain unresolved. |
| Distinct experiment | VERIFIED test, FAILED visual improvement. Reproduction confined to disposable surveys. |
| Winner integration and rollback | NOT APPLICABLE. No winner or runtime changes. Exiting the survey discards the trial. |
| Motion, performance and regression | PARTIAL. Both traces, two resolutions and three warm repeats per side. District checks covered 51 properties, 209 rooms, 100 search sockets, 48 doors, nine locks and 64 navigation regions. Two returns had zero failures. All 15 focused tests passed. Plain verify lacked historical Phase 2 files. The documented temporary Git fallback passed after synchronizing the ledger generator. Existing Linux latency extension and unknown worn material warnings remain. No fresh AI, extraction, inventory, save/load, adverse-weather or other-map qualification. |
| Renderer decision | PARTIAL. Stock shadow controls tested. No evidence for an engine change. |
| Owner review | VERIFIED evidence package. Owner decision open. Preserve the existing Deane trial and all other maps. |

# Woodlands · The working valley

[Open the annotated plan and photo comparison](index.html) locally. Switch among the reference, survey, FIELD OS layers and matched Godot views. Select a location below the plan for the approach, walk inside and lighting checks.

[Original plan](../newplan.png) · [Before overhead](before/overhead.jpg) · [After overhead](after/overhead.jpg) · [Playable chart](sites/relief.jpg) · [Aerial chart](sites/satellite.jpg) · [Town detail](sites/street_chart.jpg) · [Frame data](timings.csv)

## The survey

The original map used the entire 10 × 16.2 km elevation grid. Its western businesses, farm and Station 07 left all five marked sites undeveloped. The [zone](../../../scripts/world/zone_woodlands.gd) now confines play to **9,884 × 5,980 m**. The outer hills remain scenery. Three road closures mark the through roads.

The original relief fits the markup at [50,1036) × [50,1647) px. East is +X, south is +Z. The road loop, northern switchbacks and eastern stream forks align without rotation. The inside of the red stroke at [56,1031) × [427,1017) snaps inward to the 4 m grid at X −4436…5448, Z −3172…2808. Largest rounding difference is 0.37 px. The unlabelled tan square and distant red cross have no assigned purpose.

Each [site centre](../../../scripts/world/terrain/cove_plan.gd) samples its own colour in the original. The colour patches indicate districts. The 10 px centre check is a regression tolerance chosen for this build. Construction periods below are visual interpretations.

| Site and plan pixel | Route and distinguishing detail |
|---|---|
| [Eidolon bunker](sites/portal.jpg) · 254, 715 | A retrofit west of the loop. The 1.2 m cut and planted slope shelter a concrete vault. Pass the parked steel door and either side of the [transfer desk](inside/vault.jpg) to reach the filters. |
| [Relay Station](sites/lattice.jpg) · 284, 981 | A postwar utility exchange and later dishes. The spur bends to a buildable shelf about 25 m from the yellow mark’s centre. Feeder runs tie a 45 m mast to the [patch racks](inside/exchange.jpg). |
| [Industrial Sawmill](sites/bay.jpg) · 547, 782 | A timber yard modernized with steel trusses, dust collection and a [roller line](inside/line.jpg). The 20 × 34 m hall sits about 88 m west of the green centre to clear the channel. A [36 m crossing](sites/bridge.jpg) connects the drying shed across the creek. |
| [Quarantine Zone](sites/intake.jpg) · 692, 740 | A recent HELIX field installation. A broken queue leads to a [two-ended ward](inside/ward.jpg) with screens, numbered beds and an intake station. A second lane skirts the compound. |
| [Small Town](sites/arcade.jpg) · 800, 683 | A rural [cooperative](inside/market.jpg) and a later [service garage](sites/workshop.jpg). The tank, striped gallery and utility line orient the street. A back lane serves the homes. Potter House and Orchard Cottage are open. |

The survey file, streams and main road splines are unchanged. Grading blends around dry plots. Ten service tracks and loops use crushed stone, exposed clay and reclaimed shoulders. Forked trees, conifers, deadwood, bank stones and understory share seeded placement and clearance rules. Original procedural construction uses the project's [materials](../../../assets/materials/CREDITS.md), [terrain textures](../../../assets/terrain/cove/CREDITS.md) and existing props. No new external assets.

## Integration and review · 15 December 2026

Woodlands retains its [exploration status](../../EVERGLADES_FIRST.md), four insertion IDs, 26 earlier lots and existing discovery names. FIELD OS uses the cropped relief, a rebaked aerial, new footprints, lanes and visits. World coordinates and saved note format remain unchanged. A note beyond the red boundary can now fall outside the visible chart. No NPC population, navigation bake, loot containers or extraction points exist here. Equipment is scenery.

- **Greybox** — the first relay climb hit an 81% grade. Moving the turnoff and adding a switchback cleared the route checks. Lane centres were sampled every 2 m or less for grade, water and trunk clearance.
- **First review** — opened the mast sightline, varied the canopy and creek margins, added the timber crossing, desk lights, detailed equipment and new homes.
- **Second review** — rebuilt the garage bays and lift, connected the street utilities and added intake fittings. Corrected a missing fabric end cap during mesh batching. Rechecked the [entry](live/quarantine_zone_approach.jpg) and [inside](live/quarantine_zone_entered.jpg).
- **Tests** — 452 checks passed across map availability, Woodlands features, roads, day cycle and FIELD OS. The [movement checks](../../../tests/test_woodlands_features.gd) cover the earlier open interiors, five new main entrances, garage, two houses and bridge in both directions. Live entrance captures start 6 m outside each door. FIELD OS discovered all five. Separate checks covered boundaries and both chart scales.

## Performance

Godot 4.7.2 stable, Vulkan Forward+, Intel Iris Xe, uncapped offscreen window, VSync off. High at native 1600 × 900, seed 1, clear 09:30, 65° field of view. Screen effects on with grain, pixelation, sharpening, dithering and scanlines off. Each fixed view settles for 190 frames before 150 measured intervals. Readback is outside the sample. Overheads use an orthographic camera with fog and distance limits disabled for inspection. See the chart for roads and buildings too small to read from that height.

| Matched view | FPS before → after | Mean ms | p95 ms | Draw calls |
|---|---:|---:|---:|---:|
| Bunker | 46.4 → 39.4 | 21.54 → 25.39 | 21.87 → 25.42 | 751 → 1289 |
| Relay | 32.6 → 35.9 | 30.69 → 27.86 | 31.36 → 28.76 | 977 → 1285 |
| Mill | 64.8 → 61.0 | 15.42 → 16.40 | 15.86 → 16.91 | 292 → 679 |
| Intake | 57.6 → 56.2 | 17.36 → 17.81 | 17.68 → 18.35 | 438 → 1210 |
| Town | 60.2 → 51.9 | 16.62 → 19.28 | 16.98 → 19.89 | 364 → 1254 |
| Creek | 63.3 → 51.1 | 15.81 → 19.55 | 16.11 → 20.38 | 364 → 674 |
| Southeast forest | 25.2 → 23.3 | 39.66 → 42.88 | 39.88 → 44.33 | 1330 → 1456 |

Across 11 outdoor views, mean frame time rose from 25.45 to 26.41 ms (+3.8%). Frames over 16.67 ms rose from 1265 to 1521 of 1650. Peak sampled graphics memory rose from 529 to 560 MiB. Raid setup took 14.36 s before and 18.68 s after on these runs. Interior means ranged from 19.38 to 30.04 ms. The live High deployment averaged 33.8 FPS.

Finishes are batched per building. Repeated props and vegetation use MultiMeshes, with distance limits on detail, lights and shadows. The [CSV](timings.csv) includes viewport CPU and GPU means, p99, worst interval, missed frames and end-of-sample draw, primitive and memory counters. Viewport times exclude some simulation and streaming work.

### Moving through town

Both [HUD walks](street/forecourt.jpg) started at X 3196, Z −556 heading west through a streaming boundary. Low used 1920 × 1080 output and FSR at 67% scale (roughly 1286 × 724 internally). Each run stopped after passing X 3075 or reaching 20 blocks of 150 frames. The player was grounded at each block end.

| Run | Distance | Frames | Mean FPS | Worst ms | Over 16.67 ms |
|---|---:|---:|---:|---:|---:|
| First | 125.6 m | 1950 | 50.9 | 469.7 | 602 |
| Repeat | 117.2 m | 3000 | 87.0 | 48.9 | 111 |

The first run stalled repeatedly near the eastern entrance. Other processes were active. The cause remains unresolved. These two trials lack an old-map movement baseline and cannot certify sustained 60 FPS.

### Review limits

- The [checklist](../../AssetProduction/QUALITY_CHECKLIST.md) and [Station 07](../station07/README.md) guided the player-height review. Compared daylight, practicals, [dusk](dusk/ward.jpg), [flashlight alone](torch/line.jpg) and [dense fog with screen effects off](fog/relay.jpg). The mast loses contrast in backlit fog. The mill is dark beyond flashlight range. Some stock vehicles and secondary walls still look simpler up close than the new fittings. Service tracks retain the terrain's grass surface tag.
- 459 scripts compiled. Catalog validation found zero errors and 12 under-review warnings in the shared catalog. The offline gallery passed browser checks for six layers and 12 view groups.
- No continuous end-to-end raid, exhaustive collision or material audit, neutral studio, full weather sweep, legacy profile migration trial, export build or [target desktop GPUs](../../ArtDirection/PERFORMANCE_STANDARDS.md) were tested.

| Review score out of 2 | Realism | Silhouette | Materials | Detail | Lighting | Scale | Cohesion | Performance |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Woodlands, Codex | 1 | 2 | 1 | 1 | 1 | 2 | 2 | 1 |

Reproduce with the [Godot review scene](../../../tools/maps/woodlands/review.tscn) and a temporary profile. Pass an absolute output folder after `--`, then `1600x900 cove`. Append `inside`, `live` or `quick detail only chart` for the other views. Use `1920x1080 cove live street_run low` for the walk. The reference revision is `204dc0df`. The before set used the working tree before this environment pass.

# Loot validation and open checks

[Gallery](index.html) · [Production method](README.md) · [Per-ID findings](manifest.json) · [Quality checklist](../AssetProduction/QUALITY_CHECKLIST.md)

This report covers the initial reconstruction. See [the material-only follow-up](wear/README.md) for the subsequent wear changes, matched captures and measurements.

## What was tested

**Godot 4.7.2 stable, Forward+, Vulkan, Intel Iris Xe, 1600 × 900 output, VSync disabled.** The [review scene](../../tools/loot/review.gd) used the same launch flags and local game settings on both sides. The separate lineup scene observed a 0.67 3D render scale and scaling mode 2 on entry. The performance runs did not log a full settings snapshot. Do not assume native internal resolution for those runs. The lineup overrides its own viewport to native resolution for the floor crops. No shared renderer settings were changed.

The original catalogue mapped 282 items to 232 distinct art keys. Broadly distributed weak assets included the watch and bandage in 15 direct loot tables each, the circuit board in 11, and the data shard, industrial cell and suppressant in 10 each. These are counts of table memberships, independent of spawn weight. The inspection benchmarks included high-visibility, frequently carried and gated items.

| Sample | Earlier triangles | New triangles | Features checked in the [comparison](inspection-pair.jpg) |
|---|---:|---:|---|
| Trauma kit | 80 | 13,030 | Gusset, zipper track and pull, lift loop, sewn patch |
| Stew | 132 | 7,600 | Rolled seams, recesses, tab, cylindrical print |
| 9mm carton | 116 | 2,454 | Fold closure, exterior stock and printing |
| Transceiver | 76 | 9,282 | Rear clip, grille, display, controls and frame |
| Hiking pack | 132 | 30,190 | Reinforced foot, side pockets, tension straps, buckles and worn silhouette |
| Borealis duty card | 44 | 1,538 | Ring, corner treatment, print hierarchy and reverse stripe |

The first iteration tested massing, wrap direction, label contrast and the relationship between loose objects and the real tablet. Subsequent changes included improved front pockets and strapping, print and framing adjustments, garment shapes, differentiated electronic modules and revised bulky salvage. The late pass revisited the engine and door in the live carry camera. On the first rapid floor sweep, history from the last object was visible. The published sweep uses two more inspection angles and six extra settling frames with temporal scaling disabled for that viewport.

## Timing and memory

Values are **baseline → final repeat**. Durations are in milliseconds. CPU and GPU figures are root viewport render times. They exclude work outside that viewport and cannot be added to obtain frame latency. The interval is wall time between completed draws. Each scenario waits 40 frames then samples 100 frames, excluding initial loading. Draw calls, primitives, video memory and static memory are Godot monitors sampled at the end of each window. Video memory is the engine estimate on integrated graphics.

| Workload | Mean | p95 | p99 | Worst | CPU render | GPU render |
|---|---:|---:|---:|---:|---:|---:|
| Redraw 282 stacks | 17.22 → 18.67 | 28.37 → 27.13 | 30.63 → 32.76 | 32.27 → 38.65 | 0.95 → 0.83 | 1.25 → 3.07 |
| Trader stock | 2.97 → 1.16 | 6.50 → 3.08 | 6.85 → 3.47 | 7.19 → 3.92 | 0.43 → 0.21 | 0.69 → 0.66 |
| Dense pickups | 16.72 → 16.66 | 25.57 → 17.30 | 28.97 → 17.46 | 35.14 → 17.54 | 1.91 → 1.85 | 15.53 → 15.91 |
| Recreate one drop per frame | 16.97 → 16.86 | 18.97 → 17.50 | 46.35 → 17.83 | 46.85 → 18.03 | 1.99 → 1.95 | 16.06 → 16.01 |
| Change inspector every frame | 30.40 → 29.86 | 38.14 → 33.90 | 39.38 → 35.53 | 40.73 → 35.92 | 12.22 → 11.63 | 23.37 → 23.11 |

| Workload | Draw calls | Primitives | Video MiB | Static MiB |
|---|---:|---:|---:|---:|
| Redraw | 1,059 → 1,059 | 9,892 → 9,892 | 449.70 → 469.82 | 299.59 → 311.31 |
| Stock | 80 → 87 | 174 → 174 | 448.98 → 469.10 | 298.98 → 310.73 |
| Dense | 553 → 537 | 217,034 → 412,334 | 1,374.92 → 1,395.55 | 473.07 → 484.49 |
| Recreate | 553 → 537 | 217,034 → 412,334 | 1,374.92 → 1,395.55 | 473.07 → 484.49 |
| Switch | 6,685 → 6,665 | 731,182 → 818,446 | 1,420.61 → 1,483.64 | 483.19 → 494.69 |

The redraw stress test puts every stack into synthetic 40 × 60 rectangles and rotates every third item. The separate gallery uses actual footprints at 40 px per cell. The stock test creates icon controls for the current Trading stock in a GridContainer. Construction took 4.24 → 2.42 ms. Dense places 66 real LooseItem nodes from the six examples in the bunker, with intentional crowding. Recreate frees one and spawns another at the same location. It measures visual churn only. Switch drives the actual tablet hover through six different stacks. The audit loads every model before sampling. These figures do not isolate a cold open, input latency, an entire trade, a pickup transaction or a long raid.

**Performance remains provisional.** The 24-key product cache lowered inspection video usage by 56.4 MiB against the uncapped implementation. The final inspection sample still used 63.0 MiB more than baseline. Redraw and switching exceeded 16.67 ms. The first bounded-cache trial had a 401.5 ms dense outlier, p95 of 78.39 ms and mean of 29.75 ms. It did not repeat. Retain both trials. Background activity, concurrent project edits, the bunker renderer errors below and short windows limit conclusions. Repeat on the [target machines](../ArtDirection/PERFORMANCE_STANDARDS.md), log graphics presets and frame traces, and profile mixed-ID bursts and tablet overdraw before claiming the 60 FPS goal.

Raw runs are available for the [original](before/performance.json), [uncapped](uncapped.json), [first bounded trial](cache-trial.json) and [final repeat before the wear pass](wear/pre-wear.json).

## Regression evidence

| Check | Outcome |
|---|---|
| Script compilation | 477 game and test scripts, zero failures. Tool scenes were exercised separately. |
| Graphical asset verifier | 2,693 checks, zero failures. Floor bounds within 2 mm, stack immutability during build, available wearables, quantity invariance, sources, rotation, populated cells, custom preview queue and cache limit. |
| Final lineup | 519 views, zero capture failures. 1,557 source captures include side, reverse and first-person floor views. Seven texture RIDs were reported at shutdown. |
| Reconciliation | 519 unique keys, 1,038 distinct tile locations across 82 sheets. All checked paths, documentation links, image hashes and registry digests resolved. No stale entries from the fingerprint check. |
| Gallery | Node ran the generated script against a test DOM. Counts matched for base items, all variants, the book category, a single-ID query and the blocked treatment. Browser layout was not tested interactively. |
| 14 suites | 12,949 checks, zero assertion failures. Includes the 10 below plus weapon parts, weapons, attachments and scav gear. A freed-instance error occurred in Drifters AI and a leak warning appeared at shutdown. |
| Core rerun | 7,319 checks, zero failures in UI kit, inventory, profile, migration, trading, learning, FIELD OS, Whiteout, vehicle parts and thermal items. No script error in this rerun. It overlaps the broad run. |
| Asset catalog | Zero errors and 12 warnings. No new third-party acquisitions. |

The broader suites preceded the final cache limit and late visual adjustments. Final graphical verification includes the cache test. Navigation mesh synchronization warnings occurred in raid loading. The broad run reported a previously freed instance in `scripts/ai/drifters/director.gd` at line 236 during concurrent AI work. The baseline and revised bunker both reported shader instance buffer exhaustion and repeated allocation errors. Texture RIDs were also reported at runtime shutdown. The loot shader uses material uniforms. The source of the scene and exit errors has not been isolated. Verify renderer allocations and resource cleanup in a dedicated bunker run. No changes were made to the global buffer, AI, navigation or other maps. A concurrent rename of the existing `bio_adrenal` display text from Runner to Drifter is reflected by the current artwork and recorded in the previous and current name fields.

```powershell
$godot = '.\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path . --script res://tests/check_compile.gd
$env:LH_RAID_LOAD_TIMEOUT_MS = '480000'
$env:LH_SUITES = 'ui_kit,inventory,profile,profile_migration,trading,learning,field_os,whiteout,vehicle_parts,items_thermal'
& $godot --headless --path . res://tests/test_runner.tscn
$env:LH_SUITES += ',weapon_parts,weapons,attachments,scav_gear'
& $godot --headless --path . res://tests/test_runner.tscn
python tools/assets/check_catalog.py
```

## Outstanding acceptance checks

- **Dedicated models** — review all 100 existing rig-dependent assets with their art pipeline. Two groups have identical 96 px output within an ID. The manifest lists their keys. Inspect finish mask coverage and confirm the intended visible difference before changing shared material assets. No two different base IDs share the same PNG hash. Similar objects can still be difficult to distinguish.
- **Small print** — book volumes, packaged stock and FOT modules need recognition checks at real tablet distance. Compare adjacent entries and strengthen large graphic differences where an ID requires hovering to disambiguate. Closely related bags and rigs also need a silhouette check. The trader holdall is deliberately separate when set down in the [original gear source](../../tools/props/blender/scav_gear.py).
- **Materials and close-ups** — the tinted `bio_gland`, `bio_adrenal` and `treat_serum` vessels remain opaque. Review transmission, contents, sorting and cost before approving them. Inspect inherited fitted meshes for angular contours, seams and texture continuity. Verify physical scale against a standing 1.8 m reference and check UV density, joins, contact shadows, crawl and LOD transitions in motion. Bounds checks cannot establish all contacts on uneven ground.
- **Motion and interaction** — verify all body combinations in crouch and sprint, the separate boss body art, carry occlusion, grips and drops. Screenshots show the five bulky items in the existing carry state. Test live quantity, finish, depletion, rotation and condition transitions through trade, crafting, storage, results, deCay and extraction. The suites cover logic. There is no visual certification of every screen, stack combination or animation.
- **Conditions** — inspect each remaining ID from approach to pickup in a raid and compare with both turns. Test dark flashlight-only, fog, dusk, post-processing disabled, multiple output scales and target GPUs. The captured flashlight is on in daylight. Map construction, cover, navigation and door changes are outside this item pass.

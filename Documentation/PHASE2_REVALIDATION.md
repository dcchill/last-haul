> Historical reference only. Use the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Phase 2 revalidation under Stylized Low-Poly Realism

The Phase 2 prototypes ([original report](PHASE2_REPORT.md)) judged against version 3 of the art direction, following the work list and tests in the [transition plan](ART_DIRECTION_MIGRATION_PLAN.md#phase-2--material-and-rendering-prototypes). 2026-12-05, branch `art/enhanced-realism`. Second round: V1, V4 and V5 failed the first time and were reworked. No map or existing asset changed. The one game change is the flashlight, adopted on closing the phase.

## Direction taken from the owner

On 2026-12-05 the owner asked to merge the previous and new styles, pointing at the [Phase 2 laboratory render](Phase2/lab.jpg), and chose: **that render is the target** (real proportions, bevelled and smooth shapes, PBR surfaces, no PSX effects), **with version 3's low-poly budgets** for characters, props and weapons. The laboratory re-rendered with the current library:

![Laboratory with the current library](Phase2/v3/lab.jpg)

## Verdict

**Phase 2 is complete.** Tests V1–V5 pass and decisions D1–D4 are made. Closed by the owner on 2026-12-05.

| Test | Result |
|---|---|
| V1 Material board on low-poly forms | **Passes** |
| V2 Detail frequency | **Passes with a note** |
| V3 Facet acceptance | **Passes:** the owner confirmed smooth shading at the segment guide |
| V4 Rematerialed legacy assets | **Passes**, with authored maps |
| V5 Lighting configurations | **Passes** with the proposed lights; the flashlight is now the game's |

One reviewer (Claude), no blind viewers. Captures have post-processing off unless stated, on an RTX 4090. The numeric limits for shimmer, exposure and detection were set by the reviewer; the plan gives none.

## V1: material board

![Once-confusable families under sun, overcast, interior and flashlight](Phase2/v3/v1_lineup.jpg)
![Metals, concrete, drywall](Phase2/v3/v1_forms_1.jpg)
![Tile, plastic, rubber, fabric, glass](Phase2/v3/v1_forms_2.jpg)
![Wood, ground, biological](Phase2/v3/v1_forms_3.jpg)

| Pass condition | Result |
|---|---|
| Each material identifiable without its colour name | Yes. Drywall is matte orange-peel, plastic smooth and glossy, fabric a woven cloth with seams and folds, stainless brushed against darker mill steel, tissue veined and wet |
| No crawl or sparkle at 5 m | Yes. Worst panel 0.11% of pixels (limit 1%) |
| Values in range | Yes (`test_kit`) |

What changed:

- Four sets are now authored rather than downloaded ([author_maps.py](../tools/textures/author_maps.py), original work): moulded plastic, canvas fabric, living tissue, brushed stainless. Default colours: plastic blue, fabric tan, biological flesh; plain steel darker.
- Contamination, wet tissue, glass scratches and chips read their masks coarser and widen edges with the pixel footprint. Mould patches have softer edges than before.

**Shimmer method** (`review.tscn -- shimmer:<condition>`): every family in `clean`, `damaged` and `contaminated`, 5 m away, drawn from two views half a pixel apart, natively and at four samples a pixel. A pixel counts as crawl if it changes by more than 10/255 natively and that change differs from the supersampled one by as much. The first version of this measure also counted legitimate movement of detail and was replaced; the filtering fixes above came from its failures. Under sun, interior and flashlight light. No camera path was watched by a person.

![Shimmer panels](Phase2/v3/v1_shimmer.jpg)

## V2: detail frequency

![1 m, 5 m, 15 m and 15 m at half size](Phase2/v3/v2_detail.jpg)

Silhouette and large wear read at 15 m and at half size; fine grain fades to calm. The `dirty` drywall wall is still the loudest surface at 5 m. Use `dirty` on large walls sparingly.

## V3: facets

![Each row from 1.5 m, then all three](Phase2/v3/v3_facets.jpg)

Rows: flat-shaded at the segment guide (8 pipe, 12 barrel and wheel), smooth with sharp rims at the guide, smooth at double. The owner chose the **middle row**.

## V4: rematerialed assets

![Today left or top, rematerialed right or below; sun and flashlight](Phase2/v3/v4_rematerial.jpg)
![Three poses each: today's model left, rematerialed right](Phase2/v3/v4_motion.jpg)

Library surfaces alone had not carried these four, so each now has its own albedo, normal and occlusion-roughness-metallic maps on one new atlas ([remat.py](../tools/realism/blender/remat.py), files in `assets/rematerial/`).

| Asset | Maps | Surface response |
|---|---|---|
| Filing cabinet | 1K | Chipped edges down to steel, rust runs, scratches, grime at the foot |
| AK-47 | 2K (first person) | Wood grain, worn blued steel with bright edges |
| Collector | 1K | Cloth folds, stitched seams, webbing, scuffed boots; painted textures kept underneath |
| Runner | 1K | Veins, bruising, open wounds, wet patches; swatch patchwork softened; green kept |

| Pass condition | Result |
|---|---|
| Silhouette unchanged | Yes: triangle counts and corner positions identical (`test_kit`) |
| Clearly better surface response | Yes, in the reviewer's judgement |
| Rig, markers and tests intact | Yes: skin weights kept, node paths identical to the game build (`test_kit`), and walk, run, crouch and limb poses deform the same |

Not changed, and still over version 3: the Collector is 18,062 triangles, and each rematerialed mesh keeps its source topology. These are prototypes on four assets; no game builder uses them.

## V5: lighting

![Yard and office in day, dusk, fog, practicals only and flashlight only](Phase2/v3/v5_lighting.jpg)

Limits, set before tuning: a mid-grey card (albedo 118) placed where the state's light falls reads 100–140; a threat shows over at least 40% of its silhouette by at least 8/255, averaging 10/255; no more than 40% of the frame is black (not applied to flashlight only).

| State | Yard card | Yard threat at 10 m (silhouette shown, mean) | Office card | Office threat at 5 m |
|---|---|---|---|---|
| Day | 111 | 93%, 31 | 108 | 99%, 81 |
| Dusk | 116 | 82%, 33 | 100 | 98%, 71 |
| Fog | 101 | 97%, 26 | 106 | 99%, 74 |
| Practicals only | 103 | 83%, 37 | 104 | 84%, 47 |
| Flashlight only | 106 | 56%, 12 | 127 | 96%, 44 |

All ten states are within the limits. Routes and doors were judged by eye from these captures.

What it took, all in [validation.gd](../tools/realism/validation.gd) (**PROPOSED** values for the pilot):

- Office ceiling panels set per state, with a short range at night so they make pools; more indoor ambient by day.
- A power cut now darkens the fixtures' glowing surfaces too.
- Dusk has a higher ambient floor; night keeps a faint sky.
- The yard has lamps along the route and behind the threat, brighter than the kit default.
- **The flashlight changed.** The former lamp (energy 3.0, falloff 1.5) showed only 9% of a runner at 10 m outdoors with the screen treatment off. The owner adopted energy 3.2, falloff 0.95, now in `player.gd`. A weapon light shares the falloff, so it also reaches much further.

The office is too small for a 10 m sightline, so its threat stands about 5 m off; the 10 m condition rests on the yard. The yard's flashlight result is the closest to its limit.

## Post-processing prototype

![Today, proposed and off](Phase2/v3/post.jpg)

The proposed values (full resolution, no PSX effects or dither, grain 0.15, softer contrast) are clearly cleaner. The game's settings are unchanged; this lands with the pilot.

## Testing and cost

| Check | Result |
|---|---|
| Full suite | 75,214 checks, 23 failures: the same failures as before this work (scavenger spawn counts, progression and traits including sprint drain, prop moving parts, the Galil, one brute check). None in `test_kit` |
| `test_kit` | 2,109 checks, 0 failures |
| `check_compile.gd` | 242 scripts, 0 failures |
| Catalog check | 130 rows, 0 errors, 2 warnings that predate Phase 2 |
| Performance, RTX 4090 at 1920×1080 ([csv](Phase2/v3/performance.csv)) | All test rooms with probes: 314 draw calls, 1,023 MB video memory (1,020 in the first round); with 16 probes at 128, 601 MB. Material board: 452 draw calls |

New files add about 5 MB of rematerial atlases and 1 MB of authored sets.

## Decisions (D1–D4)

**Decided** by the owner on 2026-12-05.

| ID | Decision |
|---|---|
| D1 Faceting | Smooth shells and pipes with sharp edges at about 48°, flat boxes and cloth folds, at the segment guide (V3, middle row) |
| D2 Exaggeration | Real proportions; no thickened parts |
| D3 Texture character | World surfaces calm, photo-sourced or authored; characters and held items get their own authored maps |
| D4 Budgets | Version 3 ceilings hold; exceptions listed per asset |

## Carried into later phases

- Adopt the proposed lamp and exposure values in the Eidolon pilot.
- The ambientCG `plastic`, `fabric` and `stainless` sets are no longer used and can be deleted.
- Rematerialed assets are test-scene prototypes; no game builder uses them. The Collector is still over its triangle budget.
- Nothing was measured on target hardware (decision D5, needed before Phase 4). V6–V8 and the over-budget props belong to Phase 3.

## Commands

```powershell
godot --path . --position -4000,-4000 res://tools/realism/review.tscn -- <view> <out.png>
#   forms:<sun|overcast|interior|flashlight>:<0|1|2>   lineup:<condition>   shimmer:<condition>
#   detail:<1|5|15>   facets[:condition[:row]]   remat:<prop|weapon|human|infected>[:condition]
#   motion:<human|infected>   lights:<yard|office>:<state>[:low|high]   post:<today|proposed|off>[:yard|office]
python tools/textures/author_maps.py
godot --headless --path . --script res://tools/realism/export_remat.gd -- <work_dir>
blender -b --factory-startup -P tools/realism/blender/remat.py -- <work_dir>
```

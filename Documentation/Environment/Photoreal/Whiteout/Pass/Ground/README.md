# Whiteout ground review

The [service roads](road-02.jpg) now separate into worked tyre lanes, broken windrows and softer shoulders. Field staff use shorter single wands on exposed traverses. The [frozen reservoir](sample-02.jpg), [stands](stand.jpg) and [high cuts](reservoir.jpg) carry different amounts of snow. [Thirty-two occupied blocks](front-01.jpg) pick up drifts along the footings, with openings cut away. This is a candidate for owner review.

## Reference and first installation

We compared all four [General Store views](../../../../../Architecture/Benchmark/), the [approved Woodlands forest, lookout and road views](../../../Woodlands/Pass/index.html), the [Station 07 verge](../../../../../Woodlands/station07/README.md) and the [near wear comparison](../../../../../Loot/README.md). The winter [photo study](study.jpg) puts the owner's three Colorado references beside the revised game. The spruce location is unverified. [Sources and usage](study.csv) identify the USDA forest and snowpack photographs and Tewing's CC0 spruce. The Mount Washington summit, Waumbek Station and Arosa terminal images in the [regional register](../../../references.csv) informed the exposed rock, wind-scoured service areas, cable approaches and tree line.

Freight road, the east cut, the reservoir surface, the research fir and the A01/F01 footings were the first installations. [Rejected candidates and retests](corrections.jpg) show four source corrections before propagation.

| Check | Failure | Correction and second check |
| --- | --- | --- |
| East cut | Snow streaked down vertical faces on scaled rocks | The cofactor transform corrects the normal under nonuniform scale. Steeper caps leave chipped faces exposed. See [north](route-02.jpg) and [research spall](road-03.jpg). |
| Reservoir | Scattered white flecks and rippling plate edges | A continuous warped ice projection, a broad filtered snow field and the drift signal replace the speckled breakup. Check both [icebank directions](sample-02.jpg). |
| Freight road | Flat edge and an unseated marker | Irregular section profiles meet the road. Rubber boots, galvanised sleeves, reflector collars and capped amber lenses give the wands a physical mounting. Check [Freight](road-01.jpg) and [other roads](road-02.jpg). The first close checks still showed a shadowless boot. Turning on shadow casting for both marker batches restored [traffic](contact-01.jpg) and [trail contact](contact-02.jpg). |
| Stand | A star of bare roots, then a sharp lip on the first snow collar | Extend the taper below grade and return outer normals to the local slope. Compare [near roots](stand.jpg), [second fir](road-03.jpg) and [the live pass](live-02.jpg). |
| Footings | Even, hard grade at the wall | Grade-following deposits with a dirtier edge follow surveyed walls. Each door receives an extra 1.5 m clear on both sides. Compare [F01 and A01](foundations.jpg) and the front checks below. |

## Source and scope

* [Snowline](../../../../../../tools/maps/whiteout/snowline.py) bakes two half-metre distance fields and the heading of the nearest road segment into [the sweep](../../../../../../data/terrain/whiteout_sweep.gz). The 81 road segments and 43 walks derive from the existing plan. The [ground shader](../../../../../../shaders/whiteout_snowpack.gdshader) reads the original material survey and movement drift as well. Both distant USGS bands project the aerial scan. No height, grade, friction, insertion or exit data changed.
* [Spruce](../../../../../../tools/maps/whiteout/spruce.py) builds three live crown profiles, a snapped snag and low wind-pruned growth. The trunks carry forked limbs, paired needle sprays and shaped snow loads. Godot uses the glTF import's mesh LODs. Four eight-bearing atlases built from those same stems cover the distance change around 100–116 m and fade at 580–630 m. The [tree shader](../../../../../../shaders/whiteout_spruce.gdshader) uses the same branch load and atmospheric lighting across the change. [Alpine](../../../../../../scripts/world/whiteout/alpine.gd) fits existing scanned ledges and scree to the survey. Original Woodlands meshes and materials stay shared and unchanged.
* [Material binding](../../../../../../scripts/world/whiteout/snowpack.gd) and the [asset register](../../../../../../assets/terrain/whiteout/CREDITS.md) identify the five new scan sets, existing CC0 dependencies and metre scales. The old Whiteout ground, fir and sphere-based outcrop paths no longer render in the zone. [Windrows](../../../../../../scripts/world/whiteout/windrows.gd) are visual snow relief with no additional colliders. [Snow](../../../../../../scripts/world/whiteout/snow.gd) retains the existing thermal and traction model. Camera-facing flakes now have a soft profile and close fade. The fallback without a thermal world also checks the camera against covered floors.
* Blender MCP was unavailable on this host. The Blender 5.3.1 background generator saved the work file under `.godot/borealis-ground` and exported the editable-source [tree kit](../../../../../../assets/terrain/whiteout/treeline/). Rebuild with `blender -b --factory-startup --python-exit-code 1 -P tools/maps/whiteout/spruce.py`. Rebuild the sweep with `python tools/maps/whiteout/snowline.py` or the normal Whiteout map bake. A second sweep bake produced the same SHA-256 digest.

## Field log

[Station records](stations.csv) include full-resolution image hashes, camera transforms and the recorded lighting, weather and measurements. The 31 gameplay sheets use complete frames resized to 640 × 360 without grading or sharpening. Their 263 records include repeated checks. The additional study sheet pairs the three field photographs with selected deployed views. The accepted Woodlands and General Store archives were left intact. Captures began from the working tree at `6cc729e2`. The building and character teams were also working in that tree. The comparisons therefore include their work at capture time.

| Coverage | Sheets |
| --- | --- |
| Original 15 stations | [Valley to cable](route-01.jpg), [ice to array](route-02.jpg), [approach and interiors](route-03.jpg) |
| Eight seeded stations, each with a quarter-turn | [Bridge and high station](sample-01.jpg), [south and bank](sample-02.jpg), [plant and nave](sample-03.jpg), [intake and ward](sample-04.jpg) |
| Additional 24 | [Freight](road-01.jpg), [four roads](road-02.jpg), [research](road-03.jpg), [grove](stand.jpg), [switchback and ice](reservoir.jpg), [distance](distance.jpg), [footings](foundations.jpg) |
| Main entrance check, one view per above-ground block | [1–10](front-01.jpg), [11–20](front-02.jpg), [21–30](front-03.jpg), [31–32](front-04.jpg) |
| Secondary installations and fallback | [Six traffic and three trail wands](wand-01.jpg), [Ultra and Low](low.jpg) |
| Clear, grading off, late sun, night and forced snow | [Valley](states-valley.jpg), [staff](states-staff.jpg), [mess](states-mess.jpg) |
| Live weather, HUD and player movement | [Insertion](live-01.jpg), [turn](live-02.jpg), [return](live-03.jpg) |

Use `res://tools/environment/regional.tscn -- <absolute-output-folder> whiteout` with the same flags on both revisions. Add `snowline` for [the extra stations](../../../../../../tools/environment/snowline.gd), `snowline footings preview` for facade and wand checks, or `preview diagnostic states select valley staff mess` for the weather set. The Low subset runs at 67% internal scale and uses `snowline low preview select spruce edge_near rock_lip lake_ice freight_road`. For the moving route use `--fixed-fps 60` before the scene and `walk` after the region. Capture pairs use folders `before` and `after` with optional prefixes `field_`, `states_` and `walk_`. Put the two baseline footings in `more_before`, the preset in `low` and installation checks in `footings`. Optional marker repeats use `wand_retest` for the nine close views and `cost_retest` for seven road views plus the spruce bough. [The sheet builder](../../../../../../tools/environment/snowline_review.py) checks matched poses, frame sizes and station coverage.

## Validation and remaining review

Godot 4.7.2 Vulkan Forward+, RTX 4090, 1920 × 1080, Ultra, 80° field of view. Roll 13 uses seed 3785256543 with population disabled. The original four strata still draw two stations each using seed 714023. Roll 20, seed 3000606457, uses the East Landing insertion and the naturally rolled snow band. The 15 recorded positions, camera transforms and simulation times agree. The player reaches 14.14 m and returns to within 0.26 m. The spawn frame precedes ground contact. All 14 subsequent samples are grounded.

The measured set uses 100 frames per camera from the first complete installation, before the marker shadow correction. The two late baseline footing views and all short diagnostic captures are excluded from these timings.

| Across 53 matched views | Before | Deployed |
| --- | ---: | ---: |
| Median station mean | 5.65 ms | 4.71 ms |
| Median station p95 | 6.74 ms | 5.10 ms |
| Highest station p95 | 14.35 ms | 20.71 ms |
| Median calls | 1,520 | 1,713 |
| Median reported primitives | 1.92 M | 2.71 M |
| Highest reported video memory | 2,257 MiB | 2,630 MiB |

The GPU was shared during the checks. The slowest deployed station was the near spruce bough. These numbers describe the whole working scene, including concurrent building changes. They do not isolate the cost of the landscape. After restoring marker shadows, we resampled the [western and eastern approaches](profile-01.jpg), [remaining road views and the near spruce](profile-02.jpg). Across those eight views, the median station mean was 5.15 ms and the highest p95 was 10.14 ms. The spruce bough p95 was 5.31 ms on that repeat. A controlled low-end run and continuous movement across every tree transition remain open.

The 2,883 Whiteout suite assertions passed, including the new per-segment distance check. The separate distance-fade suite still reports one failure for the shared chair material on surface 0. This pass leaves that furniture shader unchanged. A separate headless replay of the terrain and Alpine with all 20 insertion clearances compared every generated collider transform and size. All 5,744 wood and 5,328 rock rows matched byte-for-byte. The deployed headless review reported zero failures for 1,004 surface probes, 1,204 scenery probes and 5,867 capsule checks across 1,006 openings, 124 flights and 857 room centres. The local Linux editor lacks native latency upscaling and scav extensions. The navigation merge warnings and live-route ObjectDB shutdown warning remain open.

The slope and collar checks sample repeated placements. The H01 entrance check retains the pilaster across the doorway sightline. It verifies the snow return at that corner. They do not clear every boulder edge against its box collider, every windrow toe at a turn or every stem. The long road tread repeat, distant crown change and bright lee snow need owner review in motion. The new terrain treatment leaves the large open, exposed ridges and working yards intact.

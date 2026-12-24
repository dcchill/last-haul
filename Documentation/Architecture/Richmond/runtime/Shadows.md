# Westward shadow study

The [20-property camera run](../downtown/performance/20/stream.json) showed a jump in draw calls looking west along the storefronts after the high survey view. In an isolated copy of the same stage, a headless comparison found the same 3,523 collision shapes before and after the camera returned. All 14 interiors had loaded before the survey. Three stayed loaded overhead. Thirteen were present on return. Only Riverbend’s 84 detail nodes were absent, outside the camera frustum and at least 94 m away. All retained visuals matched by transform, bounds, surface sizes, visibility ranges and shadow settings.

## Isolating the cost

The [private rendering trials](shadows/diagnostics.json) sampled visible and shadow draw calls separately through Godot’s viewport counters. The camera looked west three times, after the survey, after the block and after a second survey. The original build held at 22,553 shadow calls. Streaming produced 34,922, 24,555 and 37,622 calls. The first return increased shadow primitives from 36,450,523 to 56,840,156. Visible primitives held at 2,350,609. Shared GPU use makes elapsed time unsuitable for comparison here.

The west view contained 20 shadowed omni lights and 16 spotlights within shadow range. In the diagnostic process, disabling only spot shadows left 23,472 shadow calls. Disabling only omni shadows left 8,051. Disabling both left 4,189. These temporary switches isolated the cost. The exact renderer scheduling cause remains open. The earlier `city-light-range` flag skipped lights whose fades the graphics settings had already assigned.

## Matched local trial

The optional `city-near-shadows` flag keeps the ordinary light output. It fades only shadows from small building omni lamps between 12 m and 20 m. It leaves explicit custom fades, long-range street lights, spotlights and sunlight unchanged. The [return check](shadows/retained.txt) covers the 67 eligible lamps through unloading, restoration and a second interaction. The test compares identity, transform, energy and fade settings.

The two private daylight runs used Godot 4.7.2, Forward+, High, 1920 × 1080 on a GeForce RTX 4090 with the detailed PEDS tier. Both used streaming, seed 1801 and hour 14.77. The [plate cameras](../../../../scripts/world/puas/plates.gd) followed the table order. Each west view settled for 190 frames before 64 samples. Other views settled for 65 frames before 12 samples. The counts below are median shadow calls. Visible primitive counts were identical in the two runs. The last column is the mean absolute RGB difference on a 0–255 scale across each saved pair. It includes texture noise and animation.

| Camera | Stream | 12–20 m | Stream calls | Fade calls | Visible primitives | RGB change |
|---|---|---|---:|---:|---:|---:|
| Main | [Original](shadows/stream_main.jpg) | [Fade](shadows/fade_main.jpg) | 12,223 | 7,059 | 2,699,170 | 1.06 |
| Corner | [Original](shadows/stream_corner.jpg) | [Fade](shadows/fade_corner.jpg) | 18,310 | 7,516 | 2,823,292 | 1.13 |
| Threshold | [Original](shadows/stream_threshold.jpg) | [Fade](shadows/fade_threshold.jpg) | 12,798 | 10,838 | 2,178,596 | 1.21 |
| Floor | [Original](shadows/stream_floor.jpg) | [Fade](shadows/fade_floor.jpg) | 14,066 | 12,105 | 2,198,564 | 1.20 |
| Receiving | [Original](shadows/stream_receiving.jpg) | [Fade](shadows/fade_receiving.jpg) | 11,664 | 6,662 | 1,873,148 | 1.12 |
| Roof | [Original](shadows/stream_roof.jpg) | [Fade](shadows/fade_roof.jpg) | 15,849 | 5,208 | 2,212,976 | 1.38 |
| Survey | [Original](shadows/stream_survey.jpg) | [Fade](shadows/fade_survey.jpg) | 946 | 946 | 2,961,491 | 0.91 |
| Row west | [Original](shadows/stream_row_west.jpg) | [Fade](shadows/fade_row_west.jpg) | 34,923 | 15,862 | 2,350,609 | 1.29 |
| Block | [Original](shadows/stream_block.jpg) | [Fade](shadows/fade_block.jpg) | 16,117 | 4,407 | 3,062,736 | 1.01 |

In the two later west returns, the candidate recorded 15,863 and 17,747 shadow calls. The matched original recorded 24,556 and 37,622. The daylight comparison showed no missing fittings or large changes at the market counter. Distant shadow loss and spill through exterior walls still require review at night and on longer approaches. The trial leaves ordinary rendering unchanged.

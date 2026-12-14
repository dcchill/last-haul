# Performance standards

Under the [art bible](LAST_HAUL_ART_BIBLE.md), spend detail where it improves the rendered game. Judge performance with real scenes, traversal and frame-time distributions. Preserve the existing hardware goals and state clearly which devices were measured.

## Targets

| Hardware class | Goal |
|---|---|
| GTX 1660 / RX 5600, 6 GB, six-core CPU, 16 GB RAM | 1080p Low with upscaling, 60 FPS |
| RTX 3060 / RX 6700 | Proposed 1080p to 1440p High, 60 FPS |
| RTX 4080 / 4090 | High refresh at 1440p and above. Use 4K at 60 FPS on the development 4090 as a provisional check. |

60 FPS allows 16.67 ms per frame. These are design targets. The [Woodlands measurements](../Woodlands/README.md#performance) are short, warmed RTX 4090 samples. They establish a comparison method and show the cost of this scene on that machine. They cannot certify other hardware or a full raid.

## Measurement

1. Record engine, renderer, GPU, output and internal resolutions, preset, post effects, frame cap, weather, time, seed and camera route. Preserve a matched baseline.
2. Include a dense view, open sightline, an expensive interior or landmark, live HUD and movement across streaming boundaries. Exercise normal AI, effects, interactions and physics where present. Separate setup, shader compilation and loading from warm samples.
3. Report mean, p95, p99 and worst frame time, missed targets, CPU and GPU work, draw calls, primitives, texture and graphics memory. State sample length, counter definitions and missing measurements. Check lower settings and 1080p, 1440p and 4K where practical.
4. Change the measured bottleneck. Compare before and after under the same conditions, including changes in silhouette, pop-in, ghosting or shimmer. Verify gameplay after culling or collision changes.

## Scaling

Prefer spatially chunked MultiMeshes, shared materials, mesh LODs, cheaper distant silhouettes and selective shadow casting. Avoid per-plant processing. Consider foliage overdraw, alpha-tested shadows, batching, texture bandwidth, shader cost and tile-generation spikes together. Never cull required collision or interaction with visual detail.

Preserve the existing controls for shadows, GI, SSIL, reflections, haze, anti-aliasing and render scale. Woodlands samples the shadow tier at deployment for vegetation density and LOD distance. Tune equivalent controls for each area. Use the [review runner](../../tools/maps/woodlands/review.gd) as an example. [Legacy budgets and historical hardware results](PERFORMANCE_STANDARDS_LEGACY.md) document earlier builds.

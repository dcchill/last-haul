# Last Haul · Woodlands

**Current regional fidelity review** &nbsp; [Native Godot comparisons](../Environment/Photoreal/Woodlands/Fidelity/index.html) · [Implementation and remaining checks](../Environment/Photoreal/Woodlands/Fidelity/README.md)

Apply the mandatory [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

**Woodlands Elementary** &nbsp; [School placement and matched views](school/index.html) · [Eastern outpost, room captures and validation](school/README.md)

**Prop reconstruction** &nbsp; [Interactive comparisons](fidelity/index.html) · [Site and asset sheets](fidelity/SHEETS.md) · [Validation and open checks](fidelity/README.md) · [Production rules](fidelity/PRODUCTION.md)

**Current valley build** &nbsp; [Interactive plan and matched views](cove/index.html) · [Routes, construction, performance and checks](cove/README.md). The exploration boundary now follows the red rectangle in [newplan.png](newplan.png). The following galleries document earlier builds.

See the [settlement gallery](settlement/README.md) for Main Street, Cove Farm and the backcountry buildings. The [Station 07 detailing pass](station07/README.md) covers the dispatch office, first-person walkthrough and performance results. The original showcase below remains available for comparison.

Open the [interactive comparison](compare.html) locally to drag across twelve pairs of unedited Godot captures. The screenshots below also work in a Markdown viewer.

| Original | Revised |
|---|---|
| ![Original road](before/road.jpg) | ![Station 07 on Road 31](after/road.jpg) |
| ![Original forest](before/forest.jpg) | ![Northwest Ridge](after/forest.jpg) |
| ![Original bank](before/water.jpg) | ![Stream bank](after/water.jpg) |
| ![Original deployment](before/deployment.jpg) | ![First person](after/deployment.jpg) |

The Operations menu deploys to the existing Woodlands map. Survey posts mark the four clearings. **HELIX Station 07** is the small building on the in-game map near the northern climb at X −202, Z −2238. It is over a kilometre from the closest spawn. The doorway faces north. Follow the concrete steps to the dispatch desk or inspect the broken sample seal on the west wall. The pole line and staggered barriers leave a route through the checkpoint.

[Approach with HUD](after/approach.jpg) · [Inside with HUD](after/entered.jpg) · [Office](after/office.jpg) · [Breach](after/breach.jpg) · [Dusk](after/dusk.jpg) · [Night](after/night.jpg) · [Rain lighting on Low](after/rain-low.jpg) · [Valley](after/distance.jpg)

## What changed

* The original elevation samples, road splines, stream paths, insertions and raid logic are intact. All terrain tiles now blend scanned earth, leaves, grass, stones and weathered road surfaces. Elevation and slope influence the forest mask. World-space variation, wear, cracks, wetness, tangent detail and distant canopy color break up repeated materials. Water uses moving normals with sky reflection.
* Three conifer forms, standing deadwood, saplings, shrubs, curved ferns, sedge, stones, logs and stumps use seeded clusters and surface exclusions. Solid trunks share placement with visuals. Finer tree tiles, crossed distant silhouettes, restricted shadows, a lighter sapling mesh, fading ground cover and idle streaming checks control cost.
* The field office, fence, power line, barriers and field equipment are new. The four insertions have a repeater, wind instruments, a sampling table and a portable light respectively. The breach is localized set dressing. The fixtures and supplies have no new gameplay actions.
* Only Woodlands changes the outdoor grade. The existing moving sun, weather attenuation, cloud shader, AgX curve and graphics controls remain in use. Cool sky illumination supports late-day traversal. The dusk visibility check caught [a nearly black original test](before/dusk-first.jpg) and prompted [a correction](after/dusk.jpg).

See [research, scene index and showcase decision](Fieldwork.md) and [source and license register](../../assets/terrain/cove/CREDITS.md).

## Performance

Godot 4.7.2 stable, Vulkan Forward+, RTX 4090, offscreen window, High, native resolution, uncapped and VSync off. Clear 09:30, identical raid seed, camera transforms, warm-up and 150 consecutive post-draw intervals per view. Baseline runtime files came from 5e2a4eee in a temporary project with the final review runner. Large camera moves settle for 190 frames. Images were saved outside the timed intervals.

| View | FPS before | FPS after | Mean ms before → after | p95 ms before → after | p99 ms after |
|---|---:|---:|---:|---:|---:|
| 1080p road | 809.6 | 594.5 | 1.24 → 1.68 | 1.27 → 1.80 | 1.91 |
| 1080p forest | 788.5 | 730.5 | 1.27 → 1.37 | 1.29 → 1.40 | 1.43 |
| 1440p road | 680.6 | 525.9 | 1.47 → 1.90 | 1.52 → 1.96 | 1.97 |
| 1440p forest | 647.2 | 561.4 | 1.55 → 1.78 | 1.59 → 1.83 | 1.88 |
| 4K road | 465.7 | 323.1 | 2.15 → 3.09 | 2.19 → 3.14 | 3.34 |
| 4K forest | 436.9 | 342.1 | 2.29 → 2.92 | 2.34 → 3.00 | 3.08 |
| 4K HUD deployment | 454.2 | 363.8 | 2.20 → 2.75 | 2.24 → 2.79 | 2.85 |
| 4K moving camera | 426.1 | 271.2 | 2.35 → 3.69 | 3.96 → 6.78 | 8.36 |

The road and forest samples use a fixed 65° review camera in a test raid. HUD deployment runs the normal Raid player, HUD and thermal setup. The moving sample advances a camera 0.52 m per frame over approximately 78 m to stress tile creation. Its worst revised interval was 11.74 ms. No measured revised interval exceeded 16.67 ms. These are short warmed runs on one computer. They exclude first launch, loading and screenshot encoding.

| 4K road counter | Before | After |
|---|---:|---:|
| Viewport render CPU / GPU, mean ms | 0.35 / 2.09 | 0.76 / 3.03 |
| Draw calls | 360 | 1,170 |
| Rendered primitives | 706,756 | 2,337,304 |
| Engine-reported graphics / textures, MiB | 705 / 529 | 798 / 616 |
| Raid setup to started, ms | 1,272 | 1,509 |

CPU here is viewport rendering only. It excludes gameplay and some streaming work. Godot primitive counts include rendering passes and are an approximation for triangle cost. Memory counters are snapshots. The live raid startup measurement went from 1,510 to 1,818 ms. On the intermediate build SDFGI raised the road frame from 3.18 to 3.52 ms and the graphics counter from 796 to 1,142 MiB. The lowest shadow and vegetation tier together reduced that frame to 2.59 ms. The optimized sapling, shadow and streaming changes cut the moving sample p99 from 10.10 to 8.36 ms. Far terrain skips the expensive close surface blend.

[Baseline log](baseline.txt) · [Final log](final.txt) · [Showcase](gate.txt) · [Experiments](experiments.txt) · [Test results](validation.txt)

## Validation and limits

* 364 scripts compiled and 193 checks passed across map availability, Woodlands, roads and day cycle. The real player crossed the step and doorway and stood on the office floor. Tests cover containment at the back wall, matching insertion heights, road tags, vegetation repeatability, water masks, visited-building tracking and unchanged population. All four starting positions settled onto the ground.
* Raid explicitly skips the navigation bake for Woodlands. It has zero enemy definitions, searchable containers and extraction zones. There was no live AI, loot interaction or extraction route to exercise. The scripted walkthrough repositions the player onto the road before walking the last five metres. In baseline logs the inside flag only means passing the future doorway coordinate.
* The work covers the surveyed map through its streamer. The road station is the only substantial building. The art remains conifer-heavy with repeated crowns, simplified branch cards and opaque shallow water. Tree tile transitions and the grass limit can show across open meadows. Smaller debris is decorative. The 4 m ground grid can leave small gaps on steep banks. No full-map walk, lower-end GPU run or release export was performed.
* An editor scan of the temporary baseline flagged existing byte-order marks in unrelated vegetation profile resources. The benchmark runs loaded without script, shader or asset errors. Those profiles remain unchanged.

## Reproduce

Run the console executable from the project root. Supply an absolute output folder and the requested resolution. Append `live` for the HUD and doorway walk or `motion` for the accelerated camera. Other options include `low`, `short_shadows`, `gi`, `dusk`, `night`, `rain`, `north`, `east`, `west` and `quick`. The weather review checks wet surfaces and sky lighting with a fixed precipitation input. The tool uses a dedicated review profile.

```powershell
godot --headless --path . --import
godot --path . --position -5000,-5000 --resolution 3840x2160 --disable-vsync res://tools/maps/woodlands/review.tscn -- "$env:TEMP\woodlands" 3840x2160
$env:LH_SUITES = "map_availability,woodlands_features,roads,day_cycle"
godot --headless --path . res://tests/test_runner.tscn
godot --headless --path . --script res://tests/check_compile.gd
```

## Standards for future maps

Use metre-scale dimensions and collision openings, 1K repeatable albedo and OpenGL normal maps, 512 px packed occlusion/roughness/metallic maps where supported, VRAM compression, mipmaps and alpha clipping. Separate local colors from world illumination. Keep dark material detail legible in shade. Prefer one specific working site with readable access, utility connections, limited warning colors and a small trace of contamination. Check the same shot in clear daylight, overcast weather and twilight.

| Existing tier | Ground cover reach | Detailed tree radius | Sun shadows | Render scale |
|---|---:|---:|---:|---:|
| Low | 27 m | 81 m | 60 m | 67% |
| Medium | 37 m | 100 m | 100 m | 77% |
| High | 48 m | 120 m | 140 m | 100% |
| Ultra | 58 m | 139 m | 200 m | 100% |

Vegetation samples the shadow tier at deployment. Redeploy after changing that tier to refresh density and distances. Far tree tiles reach 450 m. The shared settings control volumetric haze, SDFGI, SSIL, SSR and resolution. High uses sky lighting, shadow cascades, SSAO and haze. Ultra makes the most expensive screen-space effects and GI opt-in. No project-wide preset or forced retro effect was added.

For another map, audit its collision, navigation and interaction boundaries first. Establish a small camera route and capture a baseline. Reuse the shader and material families only where the local ecology fits, recalibrate the haze for sight distances, and budget shadows against the busiest live gameplay view. Keep each conversion on its own branch. No other maps were converted.

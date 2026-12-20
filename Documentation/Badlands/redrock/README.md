# Badlands · River Bend

Use the mandatory [architecture and environmental loot standard](../../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md). The [current River Bend review](../../Architecture/README.md) supersedes earlier building and search counts below.

[Towns and roads](towns.md) · [Open the offline gallery](index.html#towns) · [Inside the raid](index.html#walk) / [Stops](index.html#laybys) · [District plan](districts.md) / [Bridges and runway](index.html#routes) · [Driver cottage](cottage.md) / [Repair 18](hangar.md) / [Headquarters](command.md) / [Flight operations](flight.md) / [Block Six](quarters.md) · [Orchard](exchange.md) / [Water](intake.md) / [Site 09](custody.md) / [Dispatch](shade.md) / [Motor pool](motor.md) / [Outside operations](yards.md) / [Haven](haven.md) / [South window](weaver.md) / [Review the source assets](#stone-and-sediment) · [Explore in Godot](#reproduce-the-review)

**19 December 2026 · Operations → Badlands** now loads River Bend. [Play and rebuild the map](deployment.md) or compare [building finishes](index.html#finishes), [the nine neighborhood streets](index.html#neighborhoods) and [the original landscape](index.html#towns). The gallery also includes the landscape before grading, the individual room studies and the old [Owens Valley](../geo/README.md) baseline. The standalone construction viewer keeps its own camera and has no raid or save.

[![Mercy Springs at sunset](towns/mainstreet_sunset.jpg)](index.html#towns)

## Starting point

I ran the existing raid review and inspected the [feeder](before/feeder.jpg), [runway](before/runway.jpg), [fan](before/fan.jpg) and [overview](before/overview.jpg). The old floor dominates even at eye level. The horizon supplies most of the relief. Rectangular compounds repeat at similar intervals, with few changes of grade between them. Its [baseline log](baseline.txt) includes the spawn check and four profiles. The [migration audit](../geo/migration.md) and [station audit](../geo/expeditions.md) describe dependencies in that build.

The migration retains Harlow and the fictional Ellis installation, 14 ordered sites, 20 stop names, all four insertion keys and eight return stations, four dispatches, eight desks with 16 papers and eight recordings, nine regional items and ten loot tables. The Drifter, West JCC, Redline and infected relationships carry over. Six vehicle sites, the Kestrel pad, chart, cordon, patrols and evidence positions moved with the terrain. Outstanding helicopter recoveries have a new migration flag. See [gameplay checks](deployment.md#what-the-tests-cover).

## Picking the river corridor

Each row links to a diagnostic board and two Godot views. The first five distinct landscapes come from five separate [USGS 3DEP 1/3 arc-second tiles](https://data.usgs.gov/datacatalog/data/USGS%3A3a81321b-c153-416f-98b7-cc8e5f0e17c3). The second Moab window tests moving the centre 776 m east and 560 m north. Statistics use the central 4 × 4 km before any alteration.

| Landscape | Ground and air | Elevation, m | Grade <3% | Grade <15% | Pad candidates | Decision against the photos |
|---|---|---:|---:|---:|---:|---|
| [Moab](Moab.jpg) | [Ground](Moab_ground.jpg) · [Air](Moab_air.jpg) | 1,204–1,602 | 48.16% | 69.27% | 12.06% | Good highway shelf and river for 4 and 6. Too much of the drive stays on the plain, with the view down into the bend from 5 pushed toward the edge. |
| [Sedona](Sedona.jpg) | [Ground](Sedona_ground.jpg) · [Air](Sedona_air.jpg) | 1,225–1,793 | 1.40% | 36.45% | 1.30% | Best skyline for 2 and close gullies for 3. Air approaches cross high shoulders. The road and the runway would require substantial cuts. |
| [Valley of Fire](Valley_of_Fire.jpg) | [Ground](Valley_of_Fire_ground.jpg) · [Air](Valley_of_Fire_air.jpg) | 551–907 | 7.47% | 50.40% | 5.62% | Interlocking ridges fit 1 and 3, good for infantry. Low horizons and dry drainage lose the scale of 5 and the water in 6. |
| [Snow Canyon](Snow_Canyon.jpg) | [Ground](Snow_Canyon_ground.jpg) · [Air](Snow_Canyon_air.jpg) | 885–1,180 | 13.65% | 62.19% | 14.39% | Strong town slopes for 1 and 4, good vehicle access. Less opportunity for an upstream drive or a deep canyon crossing. |
| [Capitol Reef](Capitol_Reef.jpg) | [Ground](Capitol_Reef_ground.jpg) · [Air](Capitol_Reef_air.jpg) | 1,627–2,136 | 2.90% | 19.92% | 1.26% | Deep incision and high ridges fit 2 and 5 from a helicopter. Most vehicle routes would need switchbacks. Little connected low ground for a base. |
| **[River Bend](River_Bend.jpg)** | [Ground](River_Bend_ground.jpg) · [Air](River_Bend_air.jpg) | 1,204–1,536 | 39.36% | 62.01% | 9.07% | The narrow bank from 6, road reveals from 4 and the overlook from 5 all fall inside the trial footprint. The east scarp takes the split cap and broken spurs from 1–3. |

The cyan boundary marks the comparison square. Pad centres screen a roughly 104 m window for less than 6 m of relief and no large D8 flow accumulation. The two Moab crops also exclude the lowest 6 m. These are preliminary siting checks. The white marker indicates the ground camera. [Survey data](survey.json) records source URLs, dates, hashes, 32-bin distributions, control samples and CRS per crop. GeoWorld reprojects NAD83 geographic samples into WGS84 UTM 11N or 12N, using an 8 m output spacing and a 12 × 12 km window. Resampling adds no new survey detail. Elevations use [NAVD88 metres](https://pubs.usgs.gov/tm/11b9/tm11B9.pdf#page=23).

The [ungraded grid](../../../tools/maps/badlands/source/river_bend.npz) is anchored at 624968 E, 4272808 N in EPSG 32612. Local X increases east, Z south and Y equals elevation minus 1,200 m. Both scales are 1:1. The largest absolute difference from the five direct source samples is 0.241 m in this crop. This measures reprojection and interpolation, with no claim about the vertical accuracy of the underlying DEM. Raw GeoTIFFs stay in the separate GeoWorld cache.

## Stone and sediment

[Poly Haven](https://polyhaven.com/license) supplies the CC0 source meshes and textures. The [asset register](../../AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) includes PH-RR-01 through PH-RR-12. [Creator credits](../../../assets/third_party/CREDITS.md#badlands-red-rock-study) and the [file manifest](polyhaven.json) cover all selected assets. The gallery uses in-engine captures and actual diffuse maps. The five scans supply local breaks, ledges and loose rock. The large silhouettes are original meshes fitted to the survey.

| Source | Godot inspection | Width × depth × height, m | Triangles | Use |
|---|---|---:|---:|---|
| [Namaqualand Cliff 01](https://polyhaven.com/a/namaqualand_cliff_01) | [View](scans/namaqualand_cliff_01.jpg) | 8.28 × 4.39 × 4.96 | 43,409 | Overhanging shelf |
| [Namaqualand Cliff 02](https://polyhaven.com/a/namaqualand_cliff_02) | [View](scans/namaqualand_cliff_02.jpg) | 20.23 × 6.59 × 7.19 | 81,513 | Long jointed exposure |
| [Namaqualand Boulder 02](https://polyhaven.com/a/namaqualand_boulder_02) | [View](scans/namaqualand_boulder_02.jpg) | 2.53 × 1.23 × 0.88 | 8,815 | Split blocks |
| [Namaqualand Boulder 05](https://polyhaven.com/a/namaqualand_boulder_05) | [View](scans/namaqualand_boulder_05.jpg) | 1.37 × 0.75 × 0.54 | 6,272 | Detached slab |
| [Rock Face 02](https://polyhaven.com/a/rock_face_02) | [View](scans/rock_face_02.jpg) | 2.71 × 2.13 × 2.47 | 29,566 | Upright remnant |

Dimensions are the delivered mesh bounds, especially for Rock Face 02 where website dimensions differ. [Blender adaptation](../../../tools/maps/badlands/outcrops.py) centres each pivot at the base. It keeps UVs, removes the original material and reduces four of the meshes. The [Godot inspection log](scans.txt) records index counts and bounds. The terrain builder samples the lowest vertices in each footprint against actual ground triangles and turns the large scans along slope contours.

Use [Cliff Side](https://polyhaven.com/a/cliff_side) for wall relief, [Rock Boulder Cracked](https://polyhaven.com/a/rock_boulder_cracked) for broken tops and fallen plates, [Red Mud Stones](https://polyhaven.com/a/red_mud_stones) for iron-rich fans and [Damp Sand](https://polyhaven.com/a/damp_sand) for bank fines. Each set has a 2K diffuse, OpenGL normal and ARM map. AO and roughness use red and green. Geological layers share a world-space dip across the ground and outcrops. Dark runoff stains cross those layers, following the [Canyonlands geology reference](https://www.nps.gov/articles/nps-geodiversity-atlas-canyonlands-national-park.htm).

Three additional sets stayed out of the scene. [Sandstone Cracks](https://polyhaven.com/a/sandstone_cracks) lacked close relief. [Dry Riverbed Rock](https://polyhaven.com/a/dry_riverbed_rock) read like laid masonry. [Red Sand](https://polyhaven.com/a/red_sand) would have stamped tyre marks through undisturbed ground.

## Natural landscape review

| Photograph | Evidence | Evaluation |
|---|---|---|
| 1 · foothills | [Terrace](natural/terrace_day.jpg) · [Spurs](natural/formation_sunset.jpg) | Broken lower ribs and a cooler horizon give the fan depth. Exposed soil and scattered sage remain visible between them. The wide foreground has fewer small stones than the photograph. |
| 2 · monuments | [Basin](natural/airstrip_sunset.jpg) · [Split cap](natural/curve_sunset.jpg) | The cap splits into towers with a separate needle. Low sunlight catches one side. The drier Moab basin has less tree cover than Sedona. |
| 3 · close erosion | [Approach](natural/approach_day.jpg) · [Inside](natural/gap_day.jpg) | Two tilted shelves form a short shaded passage at player scale. The rough recesses read up close. More wind cavities would strengthen the most sheltered wall. |
| 4 · road | [First pass](before/first_road.jpg) · [Revised](natural/curve_day.jpg) · [Narrow cut](natural/narrows_day.jpg) | Replaced diagonal repetition and crisp double paint with worn aggregate, broken yellow paint and a frayed verge. The curve now frames the divided crest. |
| 5 · canyon | [First flight](before/first_flight.jpg) · [Flight](natural/flight_sunset.jpg) · [Rim](natural/rim_day.jpg) | The outer wall separates the plateau from the nearer shelf. Tall fins and slumped spurs interrupt the first pass's smooth ramps. Foliage still thins too rapidly from the air. |
| 6 · river | [First pass](before/first_river.jpg) · [Upstream](natural/river_day.jpg) · [Bank](natural/bank_sunrise.jpg) | Connected silt-coloured water, vertical fractures and riparian bands now share the same valley. More mixed willow canopy and finer bank contours would bring it closer to the photograph. |

The terrain is strong enough to site districts. It has a recognisable skyline from the road, a walkable split, and two distinct sides to a deep canyon inside the central 4 km. The western plain is the exception to the broken ground, with 34.85% of the graded core below 3% overall. The next phase used this plain for the airfield. [Flight line and road views](index.html#deployment) show the result after construction.

The [Colorado Riverway](https://www.blm.gov/visit/colorado-riverway-recreation-area) informed the road and river relationship. The [riparian reference](https://www.nps.gov/arch/learn/nature/plants.htm) informed the willows. The hydroflattened channel runs from the east boundary to the south, dropping from approximately 1,208.23 m to 1,202.94 m. A 24 cm stage allowance and up to 4.8 m of carved bed are fictional. Small rills use the survey catchments. The review now uses the same water triangles for depth and submersion queries. [Network checks](settled.txt) cover the shallow margins, deep channel and 757 points on the dry bridge decks. The [raid movement check](prove.txt) enters swimming state beside Freight Bridge.

[Engineering samples](engineering.json) cover the trial highway. The spline runs 3.821 km horizontally with a 7.29% maximum sampled lane grade. The largest local cut and fill are 12.77 m and 3.34 m. The alignment was moved towards the water after an initial uphill edge test found excessive grades. The new road leaves all submerged vertices unchanged. The [connected road network](districts.md) replaces its southern end. [Physics results](physics.txt) cover 5,706 vertical probes across three lines of travel, all five scan types in active cells and eleven measured 1.68 m eye positions. These probes cannot establish vehicle handling or AI path continuity.

## Rendering cost

Godot 4.7.2 Forward+, RTX 4090, High settings, 1280 × 720, 4× MSAA, VSync and game screen effects off. Directional light, sky, ambient occlusion, ACES and aerial perspective remain. Each station warms up for 16 frames then samples 120 frame-post-draw intervals. The following medians use the same 12 daylight cameras. Both passes load the same assets. Hiding everything except the terrain isolates the rendering change.

| Pass | Mean interval | p95 interval | Calls | Submitted primitives |
|---|---:|---:|---:|---:|
| [Ground alone](ground.txt) | 1.01 ms | 1.05 ms | 5 | 9.60 M |
| [Full landscape](profile.txt) | 2.16 ms | 2.21 ms | 793 | 16.66 M |

Intervals include renderer scheduling and are unsuitable for predicting end-user FPS. They exclude raid systems and collision streaming. The landscape pass reported 614 MB of video memory and a 1.96 s build. The existing raid had a different scene, camera set and load path. Split the monolithic ground mesh for shadow culling, test distant ledge LODs and profile collider cell entry on deployment hardware before release.

## Reproduce the review

Use the [GeoWorld environment](../../../tools/geo/README.md) and a project with Godot imports available. Run from the repository root. Substitute the installed console executable for `godot`. To start on the porch in the graded world use the [launcher](../../../tools/maps/badlands/visit.py). First launch builds a local mesh cache. Add `--check` for road, runway and interior checks, `--natural` to see the terrain study, or `--rebuild` to force a new bake.

```powershell
.\tools\geo\.venv\Scripts\python.exe -B tools/maps/badlands/visit.py --godot godot
```

For individual landscape checks use the following commands.

```powershell
py -B tools/maps/badlands/stone_sources.py
.\tools\geo\.venv\Scripts\python.exe -B tools/maps/badlands/bend.py
.\tools\geo\.venv\Scripts\python.exe -B tools/maps/badlands/check_bend.py
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://bend explore
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://bend physics
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://bend all profile
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://ground all day profile ground_only
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://scans scans
```

In the viewer use WASD, E and Q for altitude, Shift for speed, F for walking or flying, Space to jump, Tab for stations, H for the porch in the built scene, L for the flashlight, T for lighting and Escape to exit. The collision window follows a single observer. The camera can fly past its edge.

For an optional fresh comparison use `redrock.py --acquire` with the GeoWorld interpreter, then `godot --path . --script res://tools/maps/badlands/redrock.gd`. The [survey script](../../../tools/maps/badlands/redrock.py) regenerates the comparison boards in this directory. It leaves the pinned source alone. For source downloads run `stone_sources.py --stage <external-folder>` and pass that folder after `--` to Blender 4.5 running `outcrops.py`. Regeneration is unnecessary for normal review.

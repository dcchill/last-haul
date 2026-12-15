# Whiteout pedestrian routes

## Current approaches · navigation revision 25

Follow the short orange snow poles from the [warming shelter](validation/grades/shelter.jpg) to the [East Switchback crossing](validation/grades/turn.jpg). The trail doubles back across the slope to Plant Road. The spur north reaches the garage. On the upper road, the [headquarters approach](validation/grades/executive.jpg) now starts farther north and climbs along the ridge. The [FIELD OS Roads layer](validation/grades/chart.jpg) shows the new paths in tan.

| Approach | Previous | Current |
|---|---|---|
| E02 response garage | [Steel stair](validation/grades/garage-before.jpg) | [Ploughed drive](validation/grades/garage.jpg) · [Threshold](validation/grades/garage_sill.jpg) |
| G04 cable terminal | [Stepped approach](validation/grades/terminal-before.jpg) | [Shallow approach](validation/grades/terminal.jpg) |
| D03 coolant distribution | [Uphill stair](validation/grades/distribution-before.jpg) | [Curved walk](validation/grades/distribution.jpg) |

The [schedule](Schedule.md) raises six buildings and the [cooling yard](validation/grades/coolers.jpg) and lowers D04, E04 and F07. D02 gains 12 m, with shorter pipe drops and a walk from Plant Road. At the garage the road rises to meet the existing building and its underground stair. The six roads total 4,705 m. Peak design grade is 14.81%. The 43 walks total 2,390 m. The [control workshop shortcut](validation/grades/control_steps.jpg) retains two flights with a level landing. Every surface site has a stair-free approach. Other exterior maintenance stairs and the interior circulation are separate.

### Ground checks

The [terrain bake](../../tools/maps/whiteout/build.py) holds road surfaces, paths and foundations in place while distributing the cut and fill into the banks. It checks the finished triangles beside roads. The same grouping as in the earlier review below gives these results.

| Area | Triangles at or above 42° before → after | 95th percentile slope before → after |
|---|---:|---:|
| Road, 0–4 m | 0 → 0 | 8.3° → 9.0° |
| Roadside, over 4 through 16 m | 488 → 0 | 36.4° → 32.2° |
| Building surrounds, over 4 through 16 m | 751 → 12 | 33.4° → 31.0° |

Three more steep triangles remain within 4 m of footprints. These small banks lie outside the walked lines. Stair-free walks have design grades up to 20%. Sampling at half-metre intervals found a local peak of 32.5% at the East Traverse bend. The perimeter audit found no crossing at 42°, 45°, 50°, 55° or 58°.

The four original TIFFs were unavailable. This build used the pre-footway terrain from d22419c3. Relative to the previous footway pass, 39.06% of playable vertices moved over 25 cm. Both distant height bands and the ice mask match byte for byte. The original atlas and survey statistics remain historical. To reproduce this build in PowerShell, use Python 3.13 with NumPy, SciPy and Pillow. The bake checks the source hash to avoid grading the same slopes twice.

```powershell
py -c "from pathlib import Path; import subprocess, tempfile; Path(tempfile.gettempdir(), 'borealis-base.gz').write_bytes(subprocess.check_output(['git','show','d22419c3:data/terrain/whiteout_height.gz']))"
py tools/maps/whiteout/build.py --regrade "$env:TEMP/borealis-base.gz"
py tools/maps/whiteout/floors.py
godot --headless --path . --script res://tools/maps/whiteout/chart.gd
```

### In-engine review

The player walked all 43 round trips without jumping, covering 4,809 m with one setup relocation per walk, survival damage disabled and encounters cleared. An earlier run caught the back corner of F07. The revised path rounds the north side and joins the front approach. All 100 navigation tiles synchronized. All 886 local paths, 60 surface routes, 5,797 capsule checks, 1,004 surface probes and 1,204 scenery probes passed. In a populated run the player covered 367 m from Freight Verge through G02 and extracted with the inspection drive. The tablet passed under live weather.

Godot 4.7.2 Forward+, RTX 4090, High, 1280 × 720 native, VSync off, clear day. Same horizontal positions and targets, camera height relative to the ground. Each view settled for 90 frames before 150 measured intervals. Setup took 8,142 → 6,937 ms. Peak graphics memory across the eight matched views was 1,166 → 1,156 MiB, textures 813 MiB both times. Revised mean times rose in these views. Background work varied between runs.

| View | Mean ms before → after | Revised p95 / p99 / max ms | Revised CPU / GPU ms | Calls before → after | Primitives before → after |
|---|---:|---:|---:|---:|---:|
| Garage | 1.38 → 1.54 | 1.95 / 2.37 / 2.46 | 0.86 / 0.99 | 990 → 970 | 1,411,127 → 1,403,191 |
| Terminal | 1.22 → 1.72 | 2.60 / 2.75 / 2.88 | 0.86 / 1.21 | 794 → 778 | 1,515,309 → 1,454,599 |
| Distribution | 1.12 → 1.71 | 3.81 / 4.29 / 9.85 | 0.79 / 0.87 | 563 → 567 | 1,298,206 → 1,321,542 |
| Exchange | 1.56 → 2.01 | 3.49 / 3.56 / 3.65 | 1.01 / 1.17 | 1,280 → 1,253 | 2,180,564 → 2,216,018 |

All 428 scripts compiled. Whiteout, movement, map availability, roads and FIELD OS passed 2,040 checks. Godot logged navigation edge merges and a Jolt job queue warning. The fixed-rate combined suite reported 14 leaked objects and five resources at exit. The catalog returned 11 warnings and no errors. All materials and geometry use project resources. [Checklist](../AssetProduction/QUALITY_CHECKLIST.md) scores are 2 for realism, silhouette, materials, detail, scale and cohesion. Lighting and performance score 1 each. Heavy dusk snow reduces path contrast. Lower-end GPUs, flashlight-only conditions and populated traversal of every path remain unverified.

## Earlier stair and footway pass · revision 22

The new crossing at Z 82 climbs from the F07 warming shelter to East Switchback and continues up to Plant Road. Follow the spur north to the response garage. Other shortcuts link research to the summit, materials engineering to Plant Road and the thermal district to the research climb. The [FIELD OS Roads layer](validation/footways/chart.jpg) shows the walks in tan.

| Approach | Before | Revised |
|---|---|---|
| E02 response garage | [Snow bank](validation/footways/garage-before.jpg) | [Stairs](validation/footways/garage.jpg) · [Nearest treads](validation/footways/treads.jpg) |
| East Switchback | [Hillside](validation/footways/switchback-before.jpg) | [Uphill crossing](validation/footways/switchback.jpg) |
| F01 dormitory | [Yard](validation/footways/staff_path-before.jpg) | [Swept path](validation/footways/staff_path.jpg) |
| G04 cable terminal | | [Heavy snow at dusk](validation/footways/terminal.jpg) |

## Construction and grade

The [civil schedule](../../tools/maps/whiteout/plan.py) defines 42 walks with a combined horizontal length of 1,624 m. Sixteen stairways contain 63 flights. The [bake](../../tools/maps/whiteout/build.py) seats the flights on the two-metre grid and leaves level rest bays. The [assembler](../../scripts/world/whiteout/works.gd) uses the same profile for 2.8 m wide galvanized stairs, orange handrails, guards and sloping metal collision. Dark nosings distinguish individual treads from below. Grit strips, sockets and exposed bolts are close detail. The main mesh ends at 125 m and trim at 80 m. All geometry and finishes use existing project tools and materials. No new external assets.

Roads and building pads constrain the smoothing pass. Its influence fades to zero within 36 m of roads and pads and within 31 m of walks. The reservoir, building interiors, spawn and extraction landings and outer scarp retain their elevations. Packed yard and road masks clear trees and rocks from the walking line and give firm footing in snow. The narrow cut between Plant Road and D02 still has a steep face. Use the existing return stair there.

Each count below includes both terrain triangles per two-metre cell. Group cells by the northwest corner inside the central 1,096 m square and measure distance to road centrelines and nearest surface footprint separately. Groups can overlap. The threshold is the 42° navigation slope limit. These figures exclude the separate stair colliders.

| Area | Triangles at or above 42° before | After | 95th percentile slope before → after |
|---|---:|---:|---:|
| Road, 0–4 m | 50 | 0 | 8.0° → 8.3° |
| Roadside, over 4 through 16 m | 5,606 | 488 | 46.6° → 36.4° |
| Building surrounds, over 4 through 16 m | 2,501 | 751 | 45.1° → 33.4° |

This pass used the previous centimetre height band and byte masks at the same point in the bake as a full [survey rebuild](Terrain.md). The four original TIFFs were unavailable locally. Relative to that previous bake, 16.14% of playable vertices moved by over 25 cm. The original atlas and grading report describe the initial works. The game uses the new compressed terrain and regenerated tablet relief.

## Godot review

Godot 4.7.2 Forward+, RTX 4090, High, 1280 × 720, native scale, VSync off. Same horizontal camera positions at eye height above each surface, 90 settling frames then 150 samples per view. Setup took 9,289 → 9,451 ms. Peak reported graphics memory rose from 1,156 to 1,166 MiB across eight views. Texture memory peaked at 813 MiB both times. Background work and cache state varied. The timing differences do not establish a speedup.

| Camera | Mean ms before → after | Revised p95 / p99 / max ms | Revised CPU / GPU ms | Calls before → after | Primitives before → after |
|---|---:|---:|---:|---:|---:|
| Garage | 3.38 → 3.06 | 5.26 / 5.48 / 5.48 | 1.28 / 1.33 | 1,008 → 990 | 1,376,473 → 1,411,127 |
| Treads | 3.20 → 3.10 | 5.40 / 5.62 / 5.92 | 1.27 / 1.35 | 985 → 980 | 1,374,279 → 1,415,911 |
| Switchback | 3.34 → 3.04 | 5.81 / 6.14 / 6.16 | 1.20 / 1.47 | 853 → 814 | 1,154,602 → 1,184,306 |
| Dormitory | 4.08 → 3.43 | 5.60 / 5.86 / 6.33 | 1.69 / 1.62 | 1,471 → 1,433 | 1,715,850 → 1,616,304 |
| D03 distribution | 3.16 → 2.67 | 5.39 / 5.76 / 5.79 | 1.00 / 1.23 | 546 → 563 | 1,176,342 → 1,298,206 |
| D01 exchange | 3.98 → 3.29 | 5.73 / 6.00 / 6.23 | 1.54 / 1.61 | 1,251 → 1,280 | 2,151,554 → 2,180,564 |

Navigation revision 22 synchronized 100 tiles. The player walked 3,407 m in 42 out-and-back tests with one setup relocation per walk, no jumping, survival damage disabled and no encounter pressure. The first attempt caught a railing at H05. Moving the turn four metres back cleared it. All 42 route queries and round trips passed, along with 886 local and 60 surface routes, 5,797 clearance checks, 1,004 terrain probes and 1,204 off-map probes. The [perimeter audit](../../tools/maps/whiteout/perimeter.py) found no escape at 42°, 45°, 50°, 55° or 58°.

The general map audit reported zero findings across 60 buildings, 857 rooms and 69 combat spaces. Its snapshot counts zero generic doors or pieces for this procedural kit, so the dedicated capsule and movement checks above cover the actual openings and flights.

In a separate populated raid, the player walked 366 m from Freight Verge through G02, searched the inspection cabinet and extracted via Lower Mountain Road with the recovered drive. The test issues interaction commands directly. The tablet passed with live and fixed weather after the review tool stopped passing an empty climate dictionary to the HUD.

All 428 scripts compiled. Whiteout, movement, map availability, roads and FIELD OS passed 2,048 checks. The combined suite logged six leaked objects and three resources at shutdown. Godot also reported navigation edge merges and a Jolt job queue warning during the raid checks. The asset catalog returned 11 warnings and no errors. Lower-end hardware, populated traversal of every path, flashlight-only views and a full storm raid remain unverified.

[Quality checklist](../AssetProduction/QUALITY_CHECKLIST.md) scores for the captured approaches, out of two. The performance score is provisional. The long straight runs have repeated silhouettes and the walks lose contrast in heavy snow.

| Grounded realism | Silhouette | Materials | Detail | Lighting | Scale | Cohesion | Performance |
|---|---|---|---|---|---|---|---|
| 2 | 1 | 2 | 2 | 1 | 2 | 2 | 1 |

Run the [review scene](../../tools/maps/whiteout/review.gd) with an absolute output folder. The live movement test uses [the player controller](../../tools/maps/whiteout/traverse.gd).

```powershell
$review = 'res://tools/maps/whiteout/review.tscn'
godot --headless --path . --fixed-fps 60 $review -- "$env:TEMP/walks" live routes surface access footways
godot --path . --disable-vsync --resolution 1280x720 $review -- "$env:TEMP/walk-day" footways
godot --path . --disable-vsync --resolution 1280x720 $review -- "$env:TEMP/walk-dusk" footways quick dusk heavy
godot --path . --disable-vsync --resolution 1280x720 $review -- "$env:TEMP/walk-chart" live tablet weather
```

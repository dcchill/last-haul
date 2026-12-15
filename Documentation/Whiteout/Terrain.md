# Survey, earthworks and rendering

[Pedestrian routes and updated grades](Footways.md) · [Original terrain atlas](Atlas.html) · [Original sample statistics, hashes and shortlist](survey.json) · [Initial grade and pad measurements](grading.json) · [Programme by floor](Schedule.md)

## Survey and siting

The inputs are the four supplied USGS 1 m CO_DRCOG_2020_B20 tiles, x42 and x43 crossed with y442 and y441, zone 13. The files contain metre-valued, area-sampled floating-point data in NAD83 / UTM 13N (EPSG 26913). Each 10,012² tile has six extra samples along every edge. The four 10,000² cores cover 420000–440000 E and 4400000–4420000 N. No core cell contains the −999999 sentinel. The core extrema are 2,626.659 and 4,074.060 m, a 1,447.401 m span.

Overlap checks compared all 12 duplicate columns or rows on facing edges. The largest discrepancies were 0.1602 m north/south and 0.0196 m east/west. Trim equal margins, never repeat or average overlapping cores. The playable site crosses the northern east/west join at local x = 280. The largest difference between duplicate samples on that join was 8.1 mm. Across the full playable crop the maximum adjacent 1 m change is 1.921 m. Treat this as relief, with no interpolation of missing data.

[Screening](../../tools/maps/whiteout/screen.py) used 20 m cells and separated candidate centres by at least 1 km. It rewards sheltered construction ground, a high shoulder, low eastern benches and a steeper rim. The highest score at 431440 E / 4407840 N has a broad flat summit and a short abrupt east face. Its lower yard is too small for the road, settlement and impoundment together. The eighth result at 429840 E / 4414160 N has a stronger valley, a second ridge and an extended grade suitable for switchbacks. Moving the centre 120 m west and 80 m north keeps the control and freight groups on the valley floor and brings the western district onto the shoulder. No landscape outside the supplied data was substituted.

| Quantity | Result |
|---|---|
| Playable UTM bounds | 429120–430320 E, 4413640–4414840 N |
| Game position | x = E − 429720, z = 4414240 − N, y = (height − 2840) × 0.92 before local works |
| Deployment and backdrop | 1,200 × 1,200 m inside a 20 × 20 km mosaic. 398.56 km² is scenery only |
| Playable source | 2,839.070–3,099.811 m. Original span 260.741 m. Scaled span 239.882 m |
| Survey slope | Under 8° 25.60%, 8–15° 24.80%, 15–25° 20.96%, 25–35° 19.19%, 35–42° 8.33%, 42° and above 1.12%. Central differences at one metre |
| Initial works | −0.64 to 247.00 m. Before the pedestrian pass, 27.67% of the playable vertices changed by more than 25 cm including margins, roads, aprons and water |
| Reservoir | 19,844 m² sampled at y = 7 m, above the transverse sill site near z = −194. Walkable and permanent. H01 is downstream to the north |
| Initial roads | 4,662.8 m designed length. Largest segment grade 14.86% on the steep service climb. The staff loop peaks at 6.61%. Distances include the last section covered by a rockfall |

The [current footways and roads](Footways.md) supersede these initial alignments. Road grades are centreline design values. They do not measure the finished edges of junctions. The colour atlas shows planned roads and site labels. It is a production aid and must never be used to reveal undiscovered information on FIELD OS.

## Architecture and movement

The freight road enters from the south, passes the bonded docks and bifurcates around staff housing. One end reaches H01 via the lower dam road. The uphill service lane doubles back at the north bench, visits E01, the D01 frontage and G04, then climbs past research to the executive escort stop and communications. Keep pedestrian shortcuts between successive turns. Separate freight, employees and intake traffic. Use a closed crossing from computational research to HELIX and an exposed inspection bridge on the thermal slope. Tie shielded feeders from H03 to the plant and B1. Route paired insulated lines across the plant road from D02 to D01, then down the service core. The executive service basement and C02 restricted lab need independent sheltered links. Preserve a public stair route to the surface from the B1 maintenance side.

The rough interior budget from full rectangular surface plates is 53,186 m², excluding the four open compounds and A03. A01 basement, stair and shaft cuts, the double-height D01 gallery and partitions need a net measurement. Use measured real walkable area after greyboxing to set the B1, B2 and B3 comparison, targeting 35%, 40% and 25%. Do not treat this preliminary budget as an acceptance result.

## Technical decisions

The signed little-endian height bands use a 601² grid every 2 m near the player (centimetre precision), a 601² grid every 10 m through the first 6 km square, then a 501² grid every 40 m across the full survey (4 cm precision on both outer bands). The inner terrain samples the four cells around each grid vertex. Coarser data uses distributed taps. Adjacent grids meet on the coarser boundary line. An RGB data mask stores roads, ice and aprons. Terrain LOD triangles retain every perimeter vertex. The outer bands have no collision, shadows, GI or navigation. The irregular edge break and rockfall use the same survey coordinates as the surface. An early version had a traversable strip up to the collision boundary. The [scarp audit](../../tools/maps/whiteout/perimeter.py) splits every cell along the same diagonal as the height field and connects only edge-sharing triangles within the slope limit. On the rebuilt grid no component connects the interior to the outermost cells at 42°, 45°, 50°, 55° or 58°. This test ignores tree trunks, rock props and airborne movement. Run it again on the compressed heights after changing the grade. The last southern road section ends under fallen rock.

Rebuild from the repository root with Python 3.12, NumPy, SciPy and Pillow. Allow about 1.6 GB of temporary storage for the uncompressed mosaic. Only the baked data ships. Survey and terrain are authored independently of the raid seed.

```powershell
$work = Join-Path $env:TEMP 'whiteout-survey'
python tools/maps/whiteout/survey.py "$HOME/Downloads" $work
python tools/maps/whiteout/build.py $work
python tools/maps/whiteout/atlas.py $work
godot --headless --path . --script res://tools/maps/whiteout/chart.gd
```

## Godot survey checkpoint

| Initial surface | Regraded surface with trees and rock |
|---|---|
| ![First valley](terrain/bare.jpg) | ![Forested valley](terrain/valley.jpg) |

[Reservoir](terrain/ice.jpg) · [Upper ridge](terrain/ridge.jpg) · [Plant approach](terrain/approach.jpg) · [Near apron](terrain/near.jpg) · [North](terrain/north.jpg) · [West](terrain/west.jpg) · [South](terrain/south.jpg) · [East](terrain/east.jpg)

These frames predate building construction. The first images showed excessive snow brightness and a uniform bank. The next pass changed exposure, grade, snow breakup, rock faces and tree placement. A boulder collider projected past the east edge. The revised placement bounds its rotated shape. A dedicated test now casts just outside all four edges at 4 m intervals, compares the actual surface under overlying cover and separately checks unobstructed spawns.

[Control log](terrain/bare.txt) · [Alpine log](terrain/measurement.txt). Godot 4.7.2 Forward+, Intel Iris Xe, 1280 × 720 window, High, native scale, no VSync, fixed 10:00 light, no live raid. Each measured camera settled for 90 frames before 150 post-draw intervals. Setup rose from 674 to 1,345 ms. Godot reported 246 to 255 MiB video and 153 to 160 MiB texture memory.

| View | Mean before → after ms | p95 / p99 / worst after ms | Viewport CPU / GPU ms | Draw calls | Primitives |
|---|---:|---:|---:|---:|---:|
| Valley | 8.65 → 13.00 | 13.35 / 13.55 / 13.58 | 1.91 / 12.63 | 170 → 802 | 641,634 → 1,644,726 |
| Near | 8.24 → 10.95 | 11.46 / 11.76 / 11.90 | 1.58 / 10.54 | 117 → 605 | 516,824 → 1,301,268 |
| Ice | 8.77 → 12.01 | 12.32 / 12.54 / 12.96 | 2.10 / 11.56 | 167 → 779 | 594,202 → 1,615,344 |

The 1,004 surface checks including all 20 insertions and 1,204 off-map rays passed in the alpine build. [Perimeter trials](validation/perimeter4.txt) repeated these probes and sampled sixteen approaches with the normal movement controller on the revised scarp. [The populated freight run](validation/haul2.txt) tested the approach to G02 from an insertion. The other 398.56 km² of the nominal survey is scenery only. Terrain visibility uses a lower envelope of the innermost height field at 20 m spacing, leaving out cells crossed by the shafts. [Later measurements](Performance.md) include the working facility. Rocks, ice specularity, sparse understorey and tree silhouettes need further work.

```powershell
$godot = '.\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path . --position -5000,-5000 --resolution 1280x720 --disable-vsync res://tools/maps/whiteout/review.tscn -- "$env:TEMP/whiteout-views"
& $godot --headless --path . res://tools/maps/whiteout/review.tscn -- "$env:TEMP/whiteout-check"
& $godot --headless --path . res://.claude/skills/last-haul-maps/scripts/map_qa.tscn -- --zone whiteout --out "$env:TEMP/whiteout-qa"
```

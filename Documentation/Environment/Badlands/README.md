# Badlands · River Bend

This is the terrain, water and linework review for the raid. **Visual approval remains open.** These are gameplay assets in Godot. The survey maps are computed from the deployed terrain. Each thumbnail links to an unedited 1280 × 720 frame.

| Station | Baseline | First study | Revised |
|---|---|---|---|
| Old fuel road, looking back | [![Open valley](before/window_reverse.jpg)](before/window_reverse.jpg) | [![First arch](study/window_reverse.jpg)](study/window_reverse.jpg) | [![Revised arch](after/window_reverse.jpg)](after/window_reverse.jpg) |
| Mesa circle, inside the cut | [![Bare valley](before/cut_floor.jpg)](before/cut_floor.jpg) | [![First cave](study/cut_floor.jpg)](study/cut_floor.jpg) | [![Revised cave](after/cut_floor.jpg)](after/cut_floor.jpg) |
| Canyon highway catchment | [![Dry brush](before/channel_margin.jpg)](before/channel_margin.jpg) | [![Flooded brush](study/channel_margin.jpg)](study/channel_margin.jpg) | [![Silt and reeds](after/channel_margin.jpg)](after/channel_margin.jpg) |
| North string termination | [![Bare shoulder](before/feed_detail.jpg)](before/feed_detail.jpg) | [![First timber](study/feed_detail.jpg)](study/feed_detail.jpg) | [![Tapered stock](after/feed_detail.jpg)](after/feed_detail.jpg) |

The [32 matched views](iterations.csv) include both directions, close ground, road and overhead cameras. [Before](before/cameras.json), [study](study/cameras.json) and [after](after/cameras.json) store eye XYZ then target XYZ in metres. The [evening pass](evening/cameras.json) repeats a subset plus additional sightlines. The south Mercy camera intersects an existing outcrop. The [west view](evening/mercy_west.jpg) reaches the bed, though the deep shade still limits contrast.

## Survey and access

[![Site survey and access](survey_after.jpg)](survey_after.jpg)

Compare the [base terrain](survey_before.jpg) and [delivered overlay](survey_after.jpg). The cordon encloses 15.97 km². The [sector log](coverage.csv) includes all 275 intersecting groups of 8 m samples in 256 m squares. The squares index the survey only. The [waypoint register](waypoints.csv) gives site elevations, grades, accumulated drainage cells and proximity to the 45 road polylines, 247 plot anchors and existing navigation triangles. Road distances use centreline samples. The survey precedes runtime driveway adjustments.

The central flight reserve, dune fields south of Ellis and open ground west of the river retain long views. Clusters concentrate where channels collect water, in the lee of slopes and at trail margins. The chart shows the existing 14 districts and roadside stops for context. No new town, quest stop or loot allocation accompanies the terrain.

| Access | Ground evidence | Reason for siting |
|---|---|---|
| Old fuel road to the sandstone window at X 176, Z 264 | [Shoulder](after/trail_origin.jpg) · [Track](after/window_trail.jpg) · [Under the arch](after/window_floor.jpg) · [Crown](after/window_crown.jpg) | The drainage crosses a shelf near the dunes, with 3,377 upstream cells. A 367 m dirt path climbs at up to 21.7% grade and continues under the asymmetric opening. |
| Mesa circle to the cut at X 1232, Z 1304 | [Path](after/cut_trail.jpg) · [Approach](after/cut_entry.jpg) · [Far mouth](after/cut_exit.jpg) · [Aerial](after/cut_air.jpg) | A narrow gully drains 7,120 upstream cells. The 208 m path winds around an existing boulder. Peak grade is 40.5%. Both ends open to daylight. |
| Sunfield to the flood gauge | [Array track](after/service_road.jpg) · [Line crew](after/service.jpg) · [Flood gauge](after/service_end.jpg) · [Plain](after/service_air.jpg) | 39 treated posts follow the road shoulder over 1,225 m. Three sagging conductors sit on braced arms and insulators. Banded risers disappear into grade at each end. The implied buried terminations are scenery. |
| Eight isolated low points | [Channel](after/channel_air.jpg) · [Quarry](after/quarry.jpg) · [Freight](after/freight.jpg) · [Canyon](after/canyon.jpg) · [Fuel](after/fuel.jpg) · [Ellis](after/ellisside.jpg) · [Mercy](normal/mercy_west.jpg) · [Plateau](after/plateau.jpg) | The high-stage connected component of each hollow stays inside a dry border. The small pockets have much less visible water than the channel. All remain passable on foot. |

Both rock masses follow the existing bed. They have eroded seams, inclined bands and cross fractures, with 95,514 and 186,244 triangles respectively. Visible geometry supplies the streamed collision mesh. The paths add two FIELD OS polylines while the original navigation graph stays intact. These are optional player routes outside that graph. Cable spans have no collision. The posts have wood collision.

## Water and habitat

| Dry | Normal | High |
|---|---|---|
| [![Dry](dry/channel_margin.jpg)](dry/channel_margin.jpg) | [![Normal](normal/channel_margin.jpg)](normal/channel_margin.jpg) | [![High](after/channel_margin.jpg)](after/channel_margin.jpg) |

Water represents **prior runoff fixed at deployment**. The shared condition seed modulo seven selects 30 cm for remainder 3, 15.5 cm for 1 or 2, and dry terrain otherwise. During the regional dust front only remainder 3 retains 12 cm. No raid random draws are consumed. The [normal](checks/normal.txt) and [dry](checks/dry.txt) reviews override the seed for comparison. [Dusk](evening/channel_margin.jpg) uses the same high stage as the revised day frame. The [dust front](front/channel_margin.jpg) also uses the Low graphics preset to check reduced foliage, so it cannot isolate weather effects.

The shader and water queries use the same triangle diagonal and zero-depth contour. Wet silt darkens around the basin. The surface uses crossing ripples and varies specular response with depth. All eight hollows stay below the 35 cm wading limit. Existing river flow, swimming, weather and thermal interfaces remain in use. No active rising water, flood damage or new river simulation is claimed.

The [bake](../../../tools/maps/badlands/washes.py) reads the delivered height grid, original flow accumulation, slope, aspect, substrate and river margin. It excludes grading, runway, moving sand, steep shelves and access buffers. Clusters vary in size, rotation and age colour. Small batches are culled before delivery. Of 20,593 delivered instances, 2,415 are prickly pears, 4,030 yuccas, 4,051 saltbush, 2,999 ricegrass, 4,331 rock chips and 2,767 sedges. A position-checked mask clears 252 existing plants from flooded beds, trails and the shelter. New foliage uses instancing, quality settings and distance fade. The existing canopy stays at [the riverbank](after/bank.jpg).

Birds by day and insects by night use the existing crossfade near Freight bank and the wet channel. A damp cut picks up dripping water. Exposed desert retains the regional ambience. These are habitat sounds. There is no new wildlife simulation, harvest, inventory item or reward.

## References and iteration

The local architecture skill was reviewed at SHA-256 `8138e4f178604b2be2465cc20629e2a5d979253af31bb9a4e6af30d9d4595b0b` against the [art bible](../../ArtDirection/LAST_HAUL_ART_BIBLE.md) and [architecture standard](../../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md). The packaged photos below are for study. Credits follow the supplied `references/SOURCE_MANIFEST.csv`. No pixels from those photos ship with the raid.

| ID | Reference | Design cue and retest |
|---|---|---|
| A | NPS / CA Hoyt, `desert_wash_trail_and_transitional_vegetation.jpg` | Keep the drainage floor brighter and open between uneven plant groups. Check the [walking view](after/window_trail.jpg). |
| B | NPS / CA Hoyt, `low_desert_wash_groundcover.jpg` | Low clumps touch the soil, leaving gaps visible. Compare [dry](dry/quarry.jpg) and [wet](after/quarry.jpg). |
| C | BLMUtah, `cottonwood_canyon.jpg` | Keep shaded sandstone and riparian cover local. Compare [the cut](after/cut_exit.jpg) with the [bank](after/bank.jpg). |
| D | NPS / CA Hoyt, `desert_wash_seasonal_plant.jpg` | Retain straw-coloured outer leaves and occasional fruit. [Close view](after/fuel.jpg). |
| E | NPS / CA Hoyt, `boquillas_canyon_river_and_sand.jpg` | Distinguish the wet margin from pale exposed silt. [High water](after/channel.jpg). |
| F | [Approved Woodlands water](../../Woodlands/after/water.jpg) | Keep reflected sky and depth legible in arid light. [Evening](evening/channel_margin.jpg). |
| G | [Revised Station 07 verge](../../Woodlands/station07/after-verge.jpg) | Separate the road shoulder from hardware and service access. [Line crew](after/crew_close.jpg). |
| H | [Lower wear example](../../Loot/wear/near-pair.jpg) | Fade the identification band, darken buried timber and carry vertical grain behind the clipped riser. [Stock](after/feed_detail.jpg). |

The study exposed thin, detached cap fragments, black cave walls and dry plants under rock. The bake now removes isolated volumes, widens the abutments and leaves stone chips under cover. Two small daylight-dependent bounce lights reveal the cut. The [initial pool](study/channel.jpg) caught dry shrubs in overly blue reflections. The revision clears the bed and adds a coarser sedge margin. The [first pole](study/feed_detail.jpg) showed horizontal seams. A tapered shaft with continuous normal and long-grain coordinates replaces it.

## Verification

* [Initial test](checks/check.txt) recorded four failures. Three bed samples hit elevated road shoulders. A fourth overlapped an existing boulder. The path starts moved onto the bare margin and the cut route bends around the rock. [Retest](checks/recheck.txt) passed 864 checks.
* [Extended test](checks/extended.txt) passed 965 checks, including all eight basin capsules, lower stage queries, grounded capsule samples every two metres along both paths, overhead rock, map shapes and thermal membership. All 39 post colliders registered. The minimum sampled centreline clearance under maximum sag was 8.99 m.
* [Regional proof](checks/prove.txt) passed 1,718 checks, including 1,078 searches, 62,990 navigation polygons, regional paths, river swimming, foot movement, driving and lift. [Expeditions](checks/expeditions.txt) passed 453 checks across the four insertion and extraction pairs. These ran before the final shaded plant substitution.
* A [topology check](checks/weld.txt) found six coincident vertex pairs after converting the cave to world-space float precision. Welding these removed twelve zero-area triangles and consolidated their normals. All surviving face positions were identical. The [final physics retest](checks/weldcheck.txt) passed 965 checks again.
* [Second bake](checks/digest.txt) matched all 4,081,975 bytes. Invalid test points on a road, on a building and outside the cordon were rejected. All three conductors clear the sampled terrain by at least 8.965 m. The minimum new plant distance to a road sample was 11.68 m. Five noninteractive instances extend just outside the polygon because the habitat mask uses the nearest 8 m terrain sample.
* The standalone architecture verifier encountered missing pre-existing `Documentation/Architecture/phase2/before/perimeter.json` in this checkout. No missing phase-two file was restored for these measurements.

### Performance and limits

[Profiles](profiles.csv) use 32 matched 1280 × 720 High cameras with VSync off on an RTX 4090, Godot 4.7.2 Forward+. Each camera settled for five frames then sampled 120. Statistics below use medians of camera means or camera percentiles. Memory figures are the maximum reported during that run. The engine's total primitive counter includes all render passes.

| Pass | Load, s | Mean, ms | p95, ms | p99, ms | Calls | Primitives | Peak VRAM, bytes | Texture bytes |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| [Before](checks/before.txt) | 32.213 | 2.775 | 2.860 | 2.975 | 1,132 | 20,688,948 | 2,637,357,712 | 1,127,395,328 |
| [Revised under concurrent load](checks/after.txt) | 51.512 | 8.355 | 10.285 | 10.540 | 1,234 | 22,729,694 | 2,716,162,048 | 1,128,797,184 |
| [Final repeat](checks/repeat.txt) | 33.527 | 3.030 | 3.320 | 3.740 | 1,235 | 22,708,506 | 2,716,161,744 | 1,128,797,184 |

The concurrent run overlapped other Godot workloads and precedes the zero-area face cleanup. The final repeat ran after those checks finished, with a separate GUI process still open. Its frames are the revised daylight shots in `after`. Relative to baseline, the median camera mean rose 0.255 ms, median p95 rose 0.460 ms and load time rose 1.314 s. Peak reported VRAM rose 75.15 MiB. This comparison includes settlement changes. The alternate light and water views use short, unprofiled captures from before the weld.

The [round-trip check](checks/walk.txt) passed 971 assertions with the player controller. With the optional `-- walk` argument, each path starts with one placement and streams the subsequent outbound and return legs continuously. The window recorded 368.0 and 367.9 m. The cut recorded 210.7 and 210.6 m. These are horizontal distances with small corrections between waypoints.

Remaining work includes live cooperative travel, comprehensive AI, vehicle and combat checks near the new geometry, sustained performance on lower hardware, nighttime audio listening and visual sign-off. The sector survey covers the map numerically. Ground inspection sampled these sites and routes. Individual foliage instances and all sides of each repeated utility post have not received separate visual review. Small pool edges inherit angles from the 8 m triangles. The cut remains conspicuous from above.

## Reproduction and rollback

From the repository root, use Python 3.13 with NumPy, SciPy, scikit-image 0.25.2, Shapely and Pillow for an offline rebuild. Runtime uses only the packed data. Use the project's Godot 4.7.2 executable in place of `godot`.

```text
py -B tools/maps/badlands/washes.py
py -B tools/maps/badlands/washes.py --verify
py -B tools/maps/badlands/wash_survey.py
godot --headless --path . --fixed-fps 60 res://tools/maps/badlands/wash_check.tscn
godot --headless --path . --fixed-fps 60 res://tools/maps/badlands/prove.tscn
godot --headless --path . --fixed-fps 60 res://tools/maps/badlands/expeditions.tscn
godot --path . --resolution 1280x720 --disable-vsync res://tools/maps/badlands/review.tscn -- res://Documentation/Environment/Badlands/after rooms profile
```

For a separate run copy the desired camera JSON into a new output directory and substitute that directory for `after`. For the other captures use `rooms dry`, `rooms normal_stage`, `rooms fog low` or `rooms evening`. The original baseline requires the source before this pass and the same review instrumentation. The [working-tree hashes](dependencies.csv) record the new layer, region-specific changes and the terrain inputs.

The survey derives from [USGS 3DEP and regional terrain credits](../../../data/terrain/CREDITS.md). The existing [rock and sand sets](../../../assets/third_party/CREDITS.md#badlands-red-rock-study), [pine maps](../../../assets/terrain/cove/CREDITS.md) and [ambience loops](../../../audio/ambience/CREDITS.md) are CC0. The pole, additional plants, cave and arch geometry are original. The bake adds `data/terrain/river_bend_washes.gz`. Rebuild it when replacing the terrain delivery. It has no save fields or account migration. To roll back the terrain pass, revert its changes to `river_raid.gd`, `river_bend.gd` and `sandstone.gdshader` together before removing the region-only wash files and their tests. The former DEM, river, roads and navigation delivery are unchanged.

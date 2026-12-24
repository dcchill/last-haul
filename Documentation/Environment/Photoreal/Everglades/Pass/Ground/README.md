# Blackwater ground, crossings and coastline

[Matched viewpoints](../../../Passes/index.html#west_arm) · [Survey coordinates](stations.csv) · [Trials and retests](corrections.webp) · [Performance](frames.csv) · [Sources](../../../../../../assets/terrain/blackwater/CREDITS.md)

## Place and construction

The owner’s Florida National Scenic Trail footbridge photo in the regional reference set guided the span depth, timber deck, hand-height rail and bank connection. The [FIU Liu Lab](https://environment.fiu.edu/facilities-research-groups/research-groups/liu-lab/) field photography and [Everglades and Big Cypress field photographs](https://www.lostwithlydia.com/destinations/usa/fl/Best-Way-To-Spend-3-Days-in-the-Everglades-and-Big-Cypress/) informed the dark water, flared cypress stems, broken reflections and pockets of light under the canopy. Compare the [Phase 1 benchmark](../../../../../Architecture/Benchmark/), [Station 07](../../../../../Woodlands/station07/README.md) and [Woodlands field review](../../../Woodlands/Pass/README.md) for detail at the player's eye. No field photograph is shipped in the game.

| Installation | Trial, correction and retest |
| --- | --- |
| South approach and north highway | A uniform road surface hid the margin. The worn lane, chips and pale verge now follow the original 11 m route and both highway extensions. A 720 m field of road distance, submergence and canopy influence follows 19 dirt tracks and all 5,137 tree bases, including 1,165 in grouped scatter. |
| West and east crossings | Rail posts and planks lacked visible joints. The surviving collision spans now locate the cleats, bolts, caps, eased board edges, paired fasteners and pile straps. A second pass lifted boards clear of approach paving. Missing guardrail sections remain open. Two ford meshes use fitted stones in place of regular polyhedra. |
| West arm and north shore | The early shallows read as a hard edge. The basin depth now controls the muddy shallows and sand transition. Crosswind ripples break reflections. Screen-edge reflections remain viewpoint dependent. |
| Cypress and palm stands | Distant silhouettes initially reverted to the old crowns. Both bands now originate on the same tree. Bark relief, pleated fans, hanging strands, bromeliads and fronds use the original surveyed roots. The first shoreline tint was too dark, followed by washed out reeds. The retest brings down exposed blade brightness and separates dry tips. |
| Sedans, pickups and vans | The first burned body read as clean paint. Cabin soot, glass and low corrosion use separate material responses. The same 28 parking poses and nine search hosts retain their bodies. Imported detail levels remain in use. Specialty vehicles, buses, ambulances and short hatchbacks keep their own bodies. |

## Matched survey

Godot 4.7.2 Forward+, 1280 × 720, High, 67° vertical field, 1.65 m camera, first roll at 09:42. All 56 original and added cameras retain their eye and target. The [station file](stations.csv) adds 19 track stops, three alternate approaches and 28 vehicle placements.

| Sheets | Review |
| --- | --- |
| [01](route-01.webp) · [02](route-02.webp) | South entry, footbridge, depot, north approach, parking, west ford and cypress |
| [03](route-03.webp) · [04](route-04.webp) | Lakes, channel margins, 90 m approach, grove, handrails and marina |
| [05](route-05.webp) · [06](route-06.webp) · [07](route-07.webp) | Original ranger, marina, boat landing, fishing, motor, trunk, root and floating-plant controls |
| [Tracks 01–14](tracks-1.webp) · [Tracks 15–19 and returns](tracks-2.webp) | The short centerlines at 10, 14 and 19 meet occupied footprints. Keep the obstructed cameras with the views from the nearest clear aprons. |
| [Vehicles 01–14](vehicles-1.webp) · [Vehicles 15–28](vehicles-2.webp) | Includes the nine searchable positions. The highway and north parking lot expose the same body in different light. |
| [Light 1](light-1.webp) · [Light 2](light-2.webp) · [Light 3](light-3.webp) | The same 19 cameras with adjustment and glow disabled, at dusk and at 22:00. The unaided night views lose fine detail in shadow. |
| [Rain](rain.webp) | Separate Low preset, 1920 × 1080, seed roll three. The original six viewpoints include the landing, marina and ranger station. |
| [Player circuit](circuit.webp) | Actual player intent both ways, beginning once per route. 66.34 m west, 68.26 m east and 35.52 m highway. No blocked legs. An initial armed encounter interrupted isolation testing, so authored enemy spawns were cleared only in the test scene. |

Some original diagnostics are obstructed. The visitor stop has a palm across the frontage, the mangrove camera intersects a leaf cluster, the eastern stop faces a covered passage and the cypress foot looks into the shallows. Keep the additional views and [building sheets](../Buildings/README.md) beside these controls.

## Performance and limits

The RTX 4090 samples use 55 settling frames and 100 measured frames at each of eight stations. The video memory column is the maximum reported by Godot. Shared CPU and GPU use, material compilation and map startup affect these readings. Compare [each station](frames.csv) before drawing conclusions from medians.

| Measure | Prior build | Revised with live projection | Installed |
| --- | ---: | ---: | ---: |
| Median of station medians | 4.14 ms | 4.16 ms | 4.30 ms |
| Median station p95 | 5.25 ms | 4.50 ms | 7.22 ms |
| Worst observed frame | 2,977.20 ms | 3,263.89 ms | 10.36 ms |
| Median calls | 1,651 | 1,826 | 1,870 |
| Median primitives | 3.64 M | 5.95 M | 5.95 M |
| Video memory | 1,981 MiB | 2,376 MiB | 2,376 MiB |

A headless 395-frame run recorded a 3,541 ms pause immediately before the original scatter completed. Running without its four sources removed the pause. The installed solution stores all 17,414 transforms across 166 small batches. The projection check matched each original cell transform and buffer exactly. No frame in the repeated headless sample exceeded 51 ms. The 800 measured graphics frames also cleared the long pause.

The original meadow geometry cost over nine million submitted primitives on the north highway. Smaller near-grass cells keep detailed seed stems at every third root above the continuous stand. The aggregate cost is still higher. Console or low-end performance, packaged exports, multiplayer and a full populated session remain open. This host lacks the optional Linux scavenger and latency libraries. The map resolves two older scene UIDs by path, reports navigation edge overlap and logs seven texture handles on graphics shutdown.

## Reproduction

From the project root, use the Godot 4.7.2 executable in place of `godot`. Use separate output folders. The grass tool requires a graphics device. Omitting `check` rebuilds its static scene from the original modifiers. The basin tool writes the field after a change to rivers, roads or tree anchors.

```sh
godot --headless --path . res://tools/maps/everglades/tide_field.tscn
godot --path . --fixed-fps 60 res://tools/maps/everglades/tide_grass.tscn -- ../../.godot/gulf/grasscheck photos everglades check
godot --path . --disable-vsync --fixed-fps 60 res://tools/maps/everglades/tide_review.tscn -- ../../.godot/gulf/deployed photos everglades profile
godot --path . --fixed-fps 60 res://tools/maps/everglades/tide_review.tscn -- ../../.godot/gulf/field2 photos everglades sites
godot --path . --fixed-fps 60 res://tools/maps/everglades/tide_walk.tscn -- "$PWD/.godot/gulf/circuit"
godot --path . --fixed-fps 60 res://tools/maps/everglades/review.tscn -- "$PWD/.godot/gulf/rain2" low rain only=grove,highway,bridge,landing,marina,ranger
```

Run the review scene with `pilot plain`, `pilot dusk` and `pilot night` for the light rows. The [sheet tool](../../../../../../tools/maps/everglades/tide_sheets.py) also uses the archived baseline and intermediate trial folders from this review. The repository preserves the paired images, station list and frame table.

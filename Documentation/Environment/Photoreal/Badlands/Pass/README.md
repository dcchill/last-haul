# River Bend · Badlands

[Compare the gameplay views](index.html) · [Street fronts](Fronts.md) · [Interiors](Rooms.md) · [Plants](Plants.md) · [Routes and sectors](routes.csv) · [Frame times](timings.csv)

**23 December 2026 · Owner review open.** The owner approved [Woodlands Checkpoint B](../../Woodlands/Pass/README.md) at `44f92dde` as the regional standard. The [four original General Store views](../../../../Architecture/Benchmark/) remain the minimum for construction, surface detail and player distance. This pass applies those references to the [River Bend raid](../../../../../scripts/world/badlands/river_raid.gd). The old Owens Valley scene is outside this deployment.

Start with the [highway split](index.html#pairs/highway_clear/split), [dry wash](index.html#pairs/channel_clear/split), [Mercy Coffee & Pie](index.html#pairs/150_front_clear/split), [market](index.html#pairs/151_oblique_clear/split) and [adobe living room](index.html#pairs/163_lounge_clear/split). The diner has a wayfinding sign at the left of its fixed front camera. [The opposite side of the approach](sheets/blocks-02.jpg) shows the full entrance.

## Site decisions

| Location and reference | Source change and observed result |
| --- | --- |
| Canyon highway, curves and narrows. The owner's `badlands_roadside.jpg` and cracked asphalt study show mineral aggregate, loose shoulders and a worn traffic path. | The old gray seal ended in a softly shaded brown ribbon. [Bend road](../../../../../scripts/world/badlands/bend_road.gdshader) now carries eroded markings, worn wheel paths, oxidized asphalt and a shoulder made of the same two deposits as the terrain. The first test exaggerated the stone size. The second brought down the coarse layer and darkened the outer fill. Check [route sections 0–19](sheets/road-01.jpg), [20–39](sheets/road-02.jpg) and [40–44](sheets/road-03.jpg). |
| Channel, bank, window trail and exposed plateau. The recovery pack's `badlands_scrub.jpg` and `badlands_rock_draw.jpg` show horizontal joints, gravel fans and sparse woody crowns. | [Sandstone](../../../../../scripts/world/badlands/sandstone.gdshader) replaces repeated seams and red mud with tilted jointed beds, dark runoff, sorted gravel, red fines and bank staining. [Broken shale](../../../../../scripts/world/badlands/bend_shale.gd) replaces rounded mounds. The same scan families continue across the surveyed mesh, distant scarps and embedded rocks. Preserve the original river ripple, drainage, eight surveyed basin elevations, wind ripples and trail masks. The first shader trial failed because the color and ARM samplers shared a helper. The corrected shader compiled and the route was repeated. [Surface credits](../../../../../assets/terrain/bend/CREDITS.md) identify the scans. |
| Ellis runway and aprons. Watch the slab joints and gravel where they meet the sealed surfaces. | [Ellis strip](../../../../../scripts/world/badlands/ellis_strip.gdshader) separates touchdown rubber, worn asphalt, concrete and gravel. Retain lights, thresholds, 18/36 markings and pad geometry. A conflicting name in the pad calculation was fixed before the [final apron and threshold views](sheets/facilities-13.jpg). |
| Residential streets, Mercy, Camp Haven and base shops | [Fronts](Fronts.md) records 235 lots, 71 second approaches, formed signs, doors, cladding and glazing. [Rooms](Rooms.md) records 579 fitted objects across 139 blocks. Fixture locations, collisions, active searches and storage follow the [existing plan](../../../../../data/terrain/river_bend.json). The [12 bespoke buildings](sheets/facilities-01.jpg) and [21 service yards](sheets/yard-01.jpg) retain their independently authored structures. Their approaches and landscape use the new sources. |
| Stationary cars, pickups and vans. The approved [fleet study](../../Woodlands/Pass/Fleet.md) shows formed panels, wheel wells, glass and road film. | [Bend fleet](../../../../../scripts/world/badlands/bend_fleet.gd) fits approved meshes into the original measured bounds. Five live [trial pairs](index.html#fleet/pickup_truck/split) preceded deployment. A local sheet gives each vehicle its own River Bend plate. Inspect [64 frontage positions](sheets/park-01.jpg) and [20 stops](sheets/stop-01.jpg), including four more compatible vehicles. Emergency, military, burned, searchable and drivable vehicles keep their own sources. |
| Wash mouths, agricultural edges and open fans | [Plant record](Plants.md) covers eight families, near and distant geometry and original placement exclusions. [Low retest](sheets/low-01.jpg) confirms the striping on bare ground at the plateau and Window trail cleared after changing the two shadow biases in River Bend alone. The other presets retain the regional values. |

## What the survey proves

[Frame records](frames.json) retain 76 matched pairs. The viewer keeps 36 at native resolution and all 76 in the original camera groups. The additional vehicle trials use one deployment with the camera fixed while a single body changes. No retouching, exposure changes or replacement skies. The 95 sheets contain 1,773 labeled frames including baselines. The proof sheets use resized copies.

* Godot 4.7.2 Forward+, RTX 4090, 1920 × 1080 Ultra, 80° field of view. The [fixed survey](sheets/after-01.jpg) includes 15 ordinary stops, command, eight seeded stops with perpendicular views and 12 diagnostic, evening, night and overcast repeats. [32 property views](sheets/sites_after-01.jpg) use the same camera and light checks. Seed 714023 selected the curve, narrows, plateau, canyon, billet step, Mercy drive, 151 and 108. Pose, FOV, exposure, sun, sky, cloud, wind, shadow range, wetness, storm and fog match across each pair.
* The [property sweep](sheets/blocks-01.jpg) used 872 fixed 1280 × 720 High views. The [district sweep](sheets/sector-01.jpg) used 719 views at the same setting. The [route log](routes.csv) follows the original 275 cells, all 45 named road sections, 64 parked vehicles and 20 laybys. The nearest in-bounds grid point to each cell center uses a live ray from above. A ray can hit a roof or cliff. This is sampled coverage. It cannot establish that every camera is reachable or that every slope, gap or shelf has been inspected.
* The [controller run](sheets/walk_final-01.jpg) kept the HUD, turned and returned under player movement. The initial spawn frame preceded ground contact. All 14 later samples were grounded, the greatest displacement was 16.85 m and the raid cleared on exit. The last three samples switched from High to Low and back. Driving completed 17 sections. Wash checks passed 965 assertions including the two passages. The diner run passed 201 checks across six restaurants, 22 service bays and 58 additional premises. The independent box test matched 579 shapes. The targeted architecture, Badlands encounters, map availability, road and prop suites passed 62,684 checks.
* [Architecture coverage](../../../../Architecture/coverage.csv) points each of the 268 building and yard entries to its evidence. [The source verifier](../../../../../tools/architecture/river_bend.py) checks active bindings, scan imports, current poses, IDs, survey settings and the review files. The project checkout lacks 3,351 older Phase 2 files, including `before/perimeter.json`. Use the existing archive option below. It fills only missing files temporarily and checks live files first.

## Measured cost and open work

Each of the 24 clear reference stations has 100 warmed frames per run. The table reports the median of each station's statistic, with separate maxima where noted. The 32 extra property pairs, side views and adverse states have four samples each and are excluded from the timings. Load times include setup. The working tree had concurrent development activity during this pass. Treat timing differences as whole-scene observations.

| 1080p Ultra on RTX 4090 | Before | Revised |
| --- | ---: | ---: |
| Startup | 28.37 s | 29.74 s |
| Mean frame time | 6.23 ms | 6.52 ms |
| p95 / p99 | 8.14 / 9.43 ms | 10.74 / 12.09 ms |
| Single worst sample | 41.17 ms | 22.21 ms |
| Renderer CPU / GPU | 2.57 / 5.06 ms | 2.29 / 6.24 ms |
| Draw calls | 3,513 | 3,689 |
| Primitives | 26.72 M | 26.29 M |
| Peak graphics memory | 3.41 GiB | 3.63 GiB |

Mercy Drive was the most expensive revised reference. Its 1080p p95 went from 8.35 to 17.12 ms, then 18.84 ms on a separate eight-stop repeat. The highway p95 moved from 8.10 to 8.02 ms, the channel from 8.97 to 10.98 ms and the rim from 12.17 to 7.41 ms. At native 3840 × 2160 Ultra the eight mean frame times ranged from 8.44 to 16.16 ms. Mercy Drive reached 16.71 ms p95 and 23.38 ms p99. The diner reached 17.71 ms p95. Peak graphics memory reached 4.49 GiB. Sustained 60 FPS remains open. Profile the visible shop, willow and parked vehicle shadow draws from Mercy Drive under combat load before adjusting visibility.

The motel and hangar silhouettes still repeat, some unlit rooms are dim and a few views pass behind vegetation or signs. The lower river edge and some distant cliff profiles still reflect the survey tessellation. Review those at movement speed before changing the collision-linked geography. Mobile hardware, the lower-end PC targets, multiplayer traversal, complete combat and extreme weather remain unverified. Linux lacks the latency upscaling extension. The controller and headless raid runs also logged retained resources or objects during shutdown. The runtime checks above do not resolve those warnings.

## Reproduction

Run from the project root with the imported project, Godot 4.7.2 on PATH and Pillow for sheet assembly. Use a fresh work directory. `before` and `sites_before` were captured before the visual changes. The old image pairs and single-body trials are preserved in this review. The latter are reused on replay when the temporary trial is absent.

```bash
D="$PWD/.godot/bend-replay"
python tools/environment/bend_stations.py "$D"
regional_review() {
    local folder="$1"
    shift
    godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy \
        res://tools/environment/regional.tscn -- "$D/$folder" badlands "$@"
}
# On the original build, copy sites_after/cameras.json into sites_before
# and run the same two commands with before and sites_before as outputs.
regional_review after states diagnostic support
regional_review sites_after survey preview
mkdir -p "$D/low"
cp Documentation/Environment/Photoreal/Badlands/Pass/Plants/cameras.json "$D/low/"
regional_review low survey low preview
regional_review time select support highway channel mercy_drive porch 150_inside rim terrace lounge
regional_review uhd uhd select support highway channel mercy_drive porch 150_inside rim terrace lounge
godot --path . --disable-vsync --fixed-fps 60 --audio-driver Dummy \
    res://tools/environment/regional.tscn -- "$D/walk_final" badlands high walk
godot --path . --disable-vsync --audio-driver Dummy \
    res://tools/maps/badlands/review.tscn -- "$D/properties" rooms
godot --path . --disable-vsync --audio-driver Dummy \
    res://tools/maps/badlands/review.tscn -- "$D/district" rooms district_review interiors
python tools/environment/bend_review.py "$D" --output "$D/review"
python tools/architecture/verify.py --phase2-from 0cb14b49
python tools/assets/check_catalog.py
LH_SUITES=architecture,badlands_encounters,map_availability,roads,props,modular_props \
    godot --headless --path . --fixed-fps 60 res://tests/test_runner.tscn
for check in drive_check wash_check diner_check river_fittings_check; do
    godot --headless --path . --fixed-fps 60 "res://tools/maps/badlands/$check.tscn"
done
```

The existing survey, compressed routes, wash pages and navigation bake remain in use. No new bake is required. To roll back, restore only the Badlands visual bindings and local sources from the pre-pass tree, then remove the newly unreferenced local assets. Preserve the Woodlands approval record and unrelated development changes. Repeat the same station checks and regenerate the ledger from the matching review.

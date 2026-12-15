# Borealis production and test journal

[Whiteout index](README.md) · [Original brief](Specification.md) · [Survey](Terrain.md) · [Earlier acceptance route](Slice.md) · [Access](Access.md) · [Frame times and hardware](Performance.md)

![First finished elevation pass at the thermal hall](validation/approach.jpg)

[Player view under the canopy](validation/near.jpg) · [Freight yard](validation/valley.jpg)

## Reproducing the tests

Run the Godot 4.7.2 console executable and the [review scene](../../tools/maps/whiteout/review.tscn) from the repository root. Set `$godot` to the local executable. Give each test an empty, writable output directory. It uses a separate test profile. An asset import must finish before the first game launch. These are independent runs. Read both output streams, including Godot script errors. The harness uses a test loadout and suppresses mouse capture. Use a regular Operations deployment for interactive play.

```powershell
$godot = '.\Godot_v4.7.2-stable_win64_console.exe'
$review = 'res://tools/maps/whiteout/review.tscn'
$out = Join-Path $env:TEMP 'whiteout-check'
& $godot --path . --headless --fixed-fps 60 $review -- $out live lift shafts walk hydro_stairs routes surface access
& $godot --path . --headless --fixed-fps 60 $review -- $out live weather commission access
& $godot --path . --headless --fixed-fps 60 $review -- $out live weather populated
& $godot --path . --headless --fixed-fps 60 $review -- $out live weather populated haul
& $godot --path . --headless --fixed-fps 60 $review -- $out live edge surface access
& $godot --path . --headless --fixed-fps 60 $review -- $out live lift
& $godot --path . --headless --fixed-fps 60 $review -- $out rounds
& $godot --path . --headless --fixed-fps 10 $review -- $out endurance
& $godot --path . --headless --fixed-fps 60 $review -- $out endurance native
& $godot --path . --disable-vsync --resolution 1280x720 $review -- $out quick rooms
& $godot --path . --disable-vsync --resolution 1280x720 $review -- $out inside
& $godot --path . --disable-vsync --resolution 1280x720 $review -- $out live weather tablet
& $godot --path . --disable-vsync --resolution 1920x1080 $review -- $out medium short series
& $godot --path . --disable-vsync --resolution 1920x1080 $review -- $out live weather populated dynamic medium
& $godot --path . --disable-vsync --resolution 1920x1080 $review -- "$out/cab" cab
& $godot --path . --disable-vsync --resolution 1920x1080 $review -- "$out/offline" cab outage night quick
& $godot --path . --disable-vsync --resolution 1920x1080 $review -- "$out/hydro" hydro_stairs
& $godot --path . --disable-vsync --resolution 3840x2160 $review -- "$out/fixed" short series
& $godot --path . --disable-vsync --resolution 3840x2160 $review -- "$out/ride" live weather populated dynamic
```

Render output names are stable for side-by-side comparisons. Separate the day, dusk, night and storm output directories when keeping multiple passes. The camera is an off-screen Godot window. Headless mode intentionally omits mesh-only detail. The layout checks use the same underlying solids in both modes.

## After the connected slice

- [Freight raid](validation/haul2.txt) started on foot at Freight verge with a live forecast, both human groups, 70 infected and normal damage. The DPM player walked into G02, searched the inspection office filing cabinet, took an electronics drive, walked out to Lower Mountain Road, completed the countdown and retained the drive in the disposable profile. The trip covered 360.34 m in 141.2 simulated seconds. It used the real spawn, movement, door, search, results and inventory methods. It selected a stocked cabinet from the test data and issued interactions directly at close range. The test did not automate menu clicks or teleport the player. Proximity determines which actors simulate. This route does not guarantee a confrontation.
- [Boundary and surface](validation/perimeter4.txt) tested all 60 combinations of the 20 spawns and three standard destinations on the final terrain. All 1,204 off-site rays missed as intended. Sixteen run-ups with repeated jump input against the easiest rises in four stretches on each side reached at most 584.04 m from the centre along the tested axis. Damage was disabled for these separate attempts. The earlier test lost the character between attempts, then an uninitialized ground contact made its reset unreliable. The retained run initializes the normal controller state at each start and checks for death. [Slope connectivity](../../tools/maps/whiteout/perimeter.py) complements these sampled runs.
- [Track persistence](validation/tracks2.txt) checked [fresh prints](validation/tracks.jpg), [expiry](validation/melt.jpg), pool wrap at 640 instances and faster burial in heavy precipitation. Geometry remains stable as the depth field changes.
- [Full clock](validation/clock3.txt) repeated the accelerated test below at the normal 60 Hz for 180,000 physics steps. The 3,000 s deadline advanced 4.99875 simulated hours with 31 announcement schedules. Core temperature started at 36.99 °C, reached 35.38 °C on the summit and recovered to 37.09 °C under cover. All five prescribed bands occurred. The survivor was moved once to B3 and the population was disabled for the endurance run. The process reported zero orphan nodes after release. This tests time and survival separately from the populated freight run.

- [Furnished traversal](validation/fitnav4.txt) used the DPM player to go from D01 to B3 and back through E02. It covered 616 m in 11,891 physics steps. The same run tested the stairs and 886 local routes, and sampled 5,797 standing clearances. These are separate from the surface insertion checks.
- [Commissioning](validation/chronicle.txt) covered the actual station cable, plan preservation, local alarm and recovery, glass heat loss, cold and thaw, doors, the ladder and an extraction with retained items and discoveries. It exercised the ten record stages by advancing a disposable history, then settled the first live record. This does not certify ten independent player playthroughs.
- [Roster](validation/crew1.txt) used live inhabitants. Placement is seeded. The other route and departure tests turn the population off to isolate geometry and timing. Security, cold and human behaviour need separate play-balance assessment.
- [Departure series](validation/egress1.txt) cycled five raid instances in one headless process. The harness positioned the player at each exit and tested cancellation by leaving the zone, then re-entering and staying through departure. It checked cable availability, card refusal and admission, the three always-open exits and all four profiles. Static memory after release measured 1,328, 1,411, 1,411, 1,411 and 1,411 MiB. Orphan count stayed at zero. This narrow test excludes rendering and long-lived players.
- [Weather endurance](validation/clock2.txt) ran the normal signals at 10 physics ticks per second to the deadline. The test prescribed all five climate bands, moved the survivor from exposed air into B3 after 125 s and checked cooling and recovery, cover accumulation, announcement scheduling, MIA and release. An earlier time-stepping harness had stalled at cleanup. The replacement advances through the tree. The initial run exposed weather ticking during the bake. The production hook now starts the climate on insertion.
- [Audio and map roster](validation/audio1.txt) passed 855 checks. See the [recording credits](../../assets/audio/CREDITS.md) and [station audio builder](../../tools/audio/whiteout.py). These cover availability, loading and registration. Human intelligibility and balance still need listening tests in the final mix.

### FIELD OS

[Physical tablet](validation/tablet.jpg) · [Local camera](validation/gallery.jpg) · [Relief](validation/chart.jpg) · [Explored floor](validation/plan.jpg) · [Timing](validation/liveos2.txt)

The service uses the existing player tablet and station interface. No extra global map is installed. Exploration retains the visited room indices within each wing. A directory records public entries for the connected floor. A plan download preserves the player survey. A local connection enables the station camera, and disconnecting removes access. The terminal fixture used a 227 × 103 feed. The early D01 test measured 47.95 ms mean, 85.92 ms p95, 293.56 ms p99, 461.87 ms worst, with 5.06 ms viewport CPU and 19.65 ms viewport GPU. It missed the provisional frame target.

### Review trail

The [floor register](Floors.html) was exercised in Chromium across all 80 decks and 857 room selections. Each selection returned a highlighted polygon and the register had no negative dimensions. This checks the reference viewer only. The in-game display also requires the service test above.

The first group of room photographs exposed work equipment sitting on the floor, excessive perimeter placement and unused space in wide labs. The second pass uses measured worktop heights and fitted equipment islands. Physical openings and the central inspection aisle take priority. All placements must be checked after any changes to asset dimensions or floor schedules.

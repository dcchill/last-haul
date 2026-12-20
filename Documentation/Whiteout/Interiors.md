# Whiteout interior variation

Apply the mandatory [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

**Borealis Complex · 14 December 2026 · Codex**

In the [first layout pass](RoomLayouts.md), 193 rooms had several copies of the same beige computer setup. Locker doors repeated 117–119, and Rations and Ice making shared the same shelf loads. The new pass keeps common construction across a department and varies the work in progress, wear and personal effects. It changes Whiteout only.

## Walking the rooms

The 16 pairs below use the same standing positions and targets in Godot. The camera is 1.62 m above the floor. The baseline is the previous room layout, captured before these changes.

| Room | Before | After |
| --- | --- | --- |
| Personnel office | ![Earlier Personnel office](validation/interiors/before-personnel.jpg) | ![Revised Personnel office](validation/interiors/personnel.jpg) |
| Handover desk | ![Earlier Handover desk](validation/interiors/before-files.jpg) | ![Revised Handover desk](validation/interiors/files.jpg) |
| Legal intake | ![Earlier Legal intake](validation/interiors/before-records.jpg) | ![Revised Legal intake](validation/interiors/records.jpg) |
| Staff lockers | ![Earlier Staff lockers](validation/interiors/before-lockers.jpg) | ![Revised Staff lockers](validation/interiors/lockers.jpg) |
| Door hardware | ![Earlier Door hardware](validation/interiors/before-latch.jpg) | ![Revised Door hardware](validation/interiors/latch.jpg) |
| Twin 01 | ![Earlier Twin 01](validation/interiors/before-twin01.jpg) | ![Revised Twin 01](validation/interiors/twin01.jpg) |
| Twin 02 | ![Earlier Twin 02](validation/interiors/before-twin02.jpg) | ![Revised Twin 02](validation/interiors/twin02.jpg) |
| Twin 03 | ![Earlier Twin 03](validation/interiors/before-twin03.jpg) | ![Revised Twin 03](validation/interiors/twin03.jpg) |
| Twin 04 | ![Earlier Twin 04](validation/interiors/before-twin04.jpg) | ![Revised Twin 04](validation/interiors/twin04.jpg) |
| Bed and nightstand | ![Earlier Bed and nightstand](validation/interiors/before-sleep.jpg) | ![Revised Bed and nightstand](validation/interiors/sleep.jpg) |
| Living 3 | ![Earlier Living 3](validation/interiors/before-lounge.jpg) | ![Revised Living 3](validation/interiors/lounge.jpg) |
| Serving | ![Earlier Serving](validation/interiors/before-counter.jpg) | ![Revised Serving](validation/interiors/counter.jpg) |
| Research lab | ![Earlier Research lab](validation/interiors/before-lab.jpg) | ![Revised Research lab](validation/interiors/lab.jpg) |
| Rations | ![Earlier Rations](validation/interiors/before-rations.jpg) | ![Revised Rations](validation/interiors/rations.jpg) |
| Ice making | ![Earlier Ice making](validation/interiors/before-ice.jpg) | ![Revised Ice making](validation/interiors/ice.jpg) |
| Ration stock | ![Earlier Ration stock](validation/interiors/before-shelf.jpg) | ![Revised Ration stock](validation/interiors/shelf.jpg) |

### At arm's length

* **A01** has four occupied positions in Personnel. One computer, a [writing lamp](validation/interiors/writing.jpg), a filing tray and a handover desk replace five computers. The [bookcase](validation/interiors/archive.jpg) has missing files, adjustable shelves and labelled spines. The [ridge survey](validation/interiors/survey.jpg) uses Borealis elevations, roads and building footprints.
* **F01** shares bed frames and locker dimensions across the dorms. Bedding, hooks, lamps, pictures and packing vary by room. In Twin 04 someone left a [flask, cup and loose photograph](validation/interiors/flask.jpg) on the nightstand.
* **C02** keeps inspection equipment and gives each multi-bench room one clear [transfer surface](validation/interiors/docket.jpg) with a transit case, docket and sealing tape. **F03** starts the serving line with [trays, mugs and napkins](validation/interiors/cups.jpg). The covered pans come next.
* **B1-05** separates dry provisions from sealed cold bins, water treatment and the compressor. Storage elsewhere uses archive, linen, maintenance or clinical loads. Three arrangements per category break up adjacent racks.

Other lighting checks at 960 × 540 cover [Twin 03 at dusk](validation/interiors/dusk-twin03.jpg), [the lounge at dusk](validation/interiors/dusk-lounge.jpg), [the lab](validation/interiors/plain-docket.jpg) and [writing desk](validation/interiors/plain-writing.jpg) without post-processing, plus [Personnel](validation/interiors/fog-personnel.jpg) and [Twin 02](validation/interiors/fog-twin02.jpg) in fog.

## Construction and source

The [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md), [Woodlands](../Woodlands/README.md) and the revised Station 07 [office](../Woodlands/station07/after-office.jpg), [desk](../Woodlands/station07/after-desk.jpg) and [lockers](../Woodlands/station07/after-lockers.jpg) informed the materials, dimensions and finish. The desks have a 766 mm working surface, drawer pulls, a worn front edge and a cable grommet. Locker banks have vent lips, hinges, replacement paint, scratch marks and individual number plates. Standard fixtures and some departmental equipment intentionally recur.

[Map-local meshes](../../scripts/world/whiteout/furniture.gd) use project materials and the existing per-building batches. The five replacement families keep the original search, collision and story references. New worktop objects have simple solids. The room purposes, search tables and credential rules are unchanged. Appearance is stable across raids. Navigation uses Whiteout revision 27.

The project library and asset catalogue were checked before modelling. All new geometry and printed matter are project work. [The atlas generator](../../tools/maps/whiteout/interior_print.py) uses Pillow, NumPy and the local terrain data. Four unedited Godot dusk views of the array, cable line, ice and ridge supply the photographs. [Print surfaces](../../scripts/world/whiteout/paper.gd) share mipmapped, compressed images. No third-party asset or attribution was added.

## Verification

The [live audit](../../tools/maps/whiteout/layouts.gd) walked the room register on rolls 13–17. Each had 857 furnished rooms and 7,761 placed articles. Computer workstations dropped from 656 to 266. There are 246 other task sets. No room repeated a computer, desk task or transfer bench. The camera positions passed standing clearance.

* Each roll passed 5,797 capsule checks covering 1,006 openings, 124 flights and 857 room centres. Search reachability passed for 319, 323, 325, 324 and 326 active targets respectively. These counts include repeated locations between rolls.
* Roll 13 passed 886 local paths, 106 shaft segments, 15 tile snaps, four actor routes and three player-controller round trips totalling 46.95 m. All 75 existing shift props resolved. Roll 17 included the populated roster.
* Godot compiled 432 scripts. The Whiteout, props and modular prop suites passed 53,645 checks. The catalogue checker returned zero errors and 11 existing warnings. Headless runs still logged Jolt job capacity and navigation edge merge warnings. The route and access checks passed with those warnings.

## Performance

Godot 4.7.2 Forward+, RTX 4090, High, native 1280 × 720, uncapped, clear 10:00, roll 13. Each view warmed for 90 frames and measured 150 intervals. Before and after values are in milliseconds except for calls, primitives in millions and video and texture memory in MiB.

| View | Mean | p95 | p99 | Worst | CPU | GPU | Calls | M prim | Video | Tex |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Personnel office | 1.42 → 1.34 | 1.64 → 1.73 | 1.87 → 1.86 | 2.00 → 2.10 | 0.85 → 0.81 | 1.29 → 1.13 | 809 → 917 | 4.048 → 3.540 | 1179 → 1183 | 825 → 833 |
| Research lab | 1.41 → 1.55 | 1.56 → 1.73 | 1.92 → 1.93 | 1.98 → 2.00 | 0.89 → 1.05 | 1.02 → 0.82 | 1038 → 1118 | 3.195 → 2.821 | 1192 → 1194 | 826 → 834 |
| Twin 02 | 1.46 → 1.51 | 1.68 → 1.94 | 1.88 → 2.28 | 2.05 → 2.50 | 0.97 → 0.97 | 0.77 → 0.74 | 1096 → 1170 | 2.360 → 2.248 | 1185 → 1189 | 826 → 834 |
| Locker latch | 1.50 → 1.63 | 1.68 → 1.80 | 1.73 → 1.86 | 1.81 → 1.86 | 0.97 → 1.05 | 1.45 → 1.41 | 1065 → 1235 | 4.900 → 4.372 | 1181 → 1184 | 825 → 833 |
| Rations shelf | 0.80 → 0.81 | 0.98 → 0.92 | 1.06 → 1.00 | 1.18 → 1.03 | 0.39 → 0.43 | 0.53 → 0.46 | 229 → 359 | 0.894 → 0.755 | 1197 → 1198 | 826 → 834 |
| Ward 1 | 2.01 → 2.08 | 2.29 → 2.54 | 2.49 → 2.75 | 3.27 → 2.81 | 1.32 → 1.45 | 0.84 → 0.78 | 1799 → 1805 | 2.661 → 2.643 | 1194 → 1196 | 826 → 834 |
| Serving | 1.34 → 1.40 | 1.46 → 1.53 | 1.51 → 1.57 | 1.63 → 1.65 | 0.88 → 0.94 | 0.68 → 0.66 | 917 → 928 | 2.161 → 2.159 | 1189 → 1192 | 826 → 834 |
| Legal intake | 1.67 → 1.78 | 1.95 → 2.01 | 2.04 → 2.54 | 2.46 → 2.65 | 1.09 → 1.17 | 1.47 → 1.32 | 1418 → 1563 | 5.187 → 4.641 | 1179 → 1183 | 825 → 833 |

Across 22 matched views the median change in mean frame interval was about **+0.05 ms**. More surfaces added a median 78 draw calls while the median change in primitive count was a decrease of about 116,000. Setup took 7,270 ms before and 7,298 ms after. Peak video memory went from 1,197 to 1,198 MiB and peak texture memory from 826 to 834 MiB.

All 28 revised views, including six extra details, stayed within the [16.67 ms target](../ArtDirection/PERFORMANCE_STANDARDS.md#targets). At 720p the longest interval was 2.81 ms. At native 3840 × 2160 the means ranged from 1.69 to 3.86 ms, with a highest p95 of 4.13 ms, p99 of 4.29 ms and worst frame of 4.39 ms. Peak video memory was 1,620 MiB. These are still camera measurements on one development PC.

## Reproduction

Run from the project root. Add `quick dusk`, `quick plain` or `quick fog` to the rendering command for lighting checks. For the higher resolution run, use `3840x2160` with a fresh destination.

```powershell
$scene = "tools/maps/whiteout/review.tscn"
$dest = "$env:TEMP/whiteout-interiors"
godot --path . --windowed --resolution 1280x720 --disable-vsync $scene -- "$dest/day" layouts interiors
godot --headless --path . $scene -- "$dest/routes" live layouts access props routes shafts room_walk roll=13
foreach ($roll in 14,15,16) {
    godot --headless --path . $scene -- "$dest/$roll" live layouts access "roll=$roll"
}
godot --headless --path . $scene -- "$dest/crew" live populated layouts access roll=17
godot --headless --path . --script res://tests/check_compile.gd
$env:LH_SUITES = "whiteout,props,modular_props"
godot --headless --path . res://tests/test_runner.tscn
py tools/assets/check_catalog.py
```

## Review record

[Checklist](../AssetProduction/QUALITY_CHECKLIST.md) A–D passed for the inspected assets and sampled interactions. Sections E and F remain partial. Small print and fine hardware read best up close. The visual review sampled the map. Flashlight-only lighting, every power condition, motion on lower-end hardware and complete populated raids remain unverified.

| Grounded realism | Silhouette | Materials | Surface detail | Lighting | Scale | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | 2 | 2 | 1 | 1 | 2 | 2 | 1 |

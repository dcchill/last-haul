# Shift change at Borealis

[Schedule](Schedule.md) · [Structural checks](Access.md) · [Floor register](Floors.html) · [Remaining work](README.md)

## Follow the return line

From the south approach, climb to the east apron of D01. The tank jackets, suspended supply lines and two rows of exchangers lead to a central work aisle. Use the southwest inspection ladder to see the upper gallery. The shift desk and fitter's chest are plausible places to look for plant access. Staff no longer answer the night line.

The landing below D01 serves B1-07, B2-07 and B3-07. Follow the headers to the maintenance transfer. The freight lift can be out of service. The enclosed switchback and the second way up via E02 remain usable on every roll. The research transfer is warmer than B1. Sound can disturb dormant infected there. At B3, turn west at the transfer and take the north leg into the Gamma wing. Its consoles and racks are still active.

## Reproduce the checks

Use the project's Godot console executable from the repository root. Replace OUT with an absolute path outside the project. The harness uses a disposable profile. Read stdout **and** stderr. A successful exit alone can miss script errors.

```text
--headless --fixed-fps 60 --path . res://tools/maps/whiteout/review.tscn -- OUT live weather commission access
--headless --fixed-fps 60 --path . res://tools/maps/whiteout/review.tscn -- OUT live lift
--headless --fixed-fps 60 --path . res://tools/maps/whiteout/review.tscn -- OUT live shafts routes walk access
--path . --resolution 1280x720 --disable-vsync res://tools/maps/whiteout/review.tscn -- OUT quick inside
--path . --resolution 1280x720 --disable-vsync res://tools/maps/whiteout/review.tscn -- OUT live weather tablet
--headless --path . --script res://tools/maps/whiteout/chart.gd
```

The traversal fixture suppresses random encounters and uses a neutral climate for reproducibility. The interaction fixture forces Whiteout weather and explicitly creates the two hibernants. The lift fixture forces a working car. Use `populated` to exercise the seeded population. Never use these controlled runs for a balance or live performance claim.

## Recorded integration evidence

[D01 hall](slice/thermal.jpg) · [SD-4 at gallery height](slice/sd4.jpg) · [D01 terminal](slice/desk.jpg) · [Gamma return cabinets](slice/gamma.jpg) · [FIELD OS](slice/tablet.jpg) · [Native feed](slice/gallery.jpg) · [Survey relief](slice/chart.jpg) · [Directory](slice/plan.jpg)

The first camera sat inside its own cover. An offset beyond the casing and a new mount made both exchanger rows visible. The [live raid capture](slice/liveos2.txt) used the normal tablet at the shift desk. Only one 227 × 103 feed was requested every sixth rendered frame. The navigation fixture provided a Plan reader licence for the display check. Acquisition and survival through extraction need separate checks. The mean frame with the tablet open was 47.95 ms, p95 85.92 ms and p99 293.56 ms. The viewport reported 19.65 ms on the GPU. These results show substantial contention and no release margin.

- The lift rode four trips through all levels with maximum vertical separation of 3.76 cm. An occupied sill prevented departure. The D01 ladder connected the 88.12 m and 95.12 m levels in both directions.
- The interaction run tried a locked technical door without access, then tried a plant card, partial travel, full travel and relatching. Breaking one pane removed its collision and lowered the room target temperature. A timed standard departure retained the plant card. The death result lost it.
- A sweep of 64 condition seeds reached four infrastructure profiles and five weather states. Speed multipliers were 1.00, 0.95, 0.90, 0.80, 0.65 and 0.45. The ice sample had reduced grip. With condition seed 13 the thermal sample in Gamma was about 23 °C, B1 about 4 °C, D01 about 10 °C, the reservoir about −14 °C and the western ridge about −29 °C.
- The FIELD OS fixture began without a local connection. At the Gallery terminal it connected by cable, checked for a camera, downloaded a floor, checked the visited wing and stepped away. Connection and access expired. This checks device availability separately from rendering and operator usability.
- Both hibernants entered rest in cold air, investigated a disturbance and resumed activity when warm. The speed checks exercise the response function in isolation. Rig, senses, movement and damage remain the original infected systems.
- Five local security sectors were present. The test advanced D01 through all five stages, checked the barrier and reset and confirmed that a damaged SD-4 remained out of service. Gamma stayed normal. An initial capture showed a transform reset at insertion. Moving the body setup before scene attachment placed the SD-4 at 96.05 m above datum.
- With the first 48 doors, 610 panes and the machinery in place, the Godot character crossed the 105-waypoint route in 11,889 physics ticks over 616.47 m. The 106 shaft queries, 886 room and transfer routes, 5,797 clearance samples, 1,004 ground samples and 1,204 off-site rays passed. Navigation edge warnings persist.

## Visibility trial

[Before](slice/watch3.txt) · [After](slice/watch4.txt) · [Second traversal](slice/cross4.txt) · [Elevator run](slice/lift2.txt)

At 1280 × 720 High on the integrated Iris Xe, the first interior pass still rendered the mountains. Cull exterior roots under at least 5.2 m of cover and show only the occupied level, nearby approach and connecting shafts. Keep simulation and collision independent. Compare identical daytime cameras after settling for 90 frames. Each sample covers 150 post-draw intervals with other applications active.

| Interior | Calls before → after | Primitives before → after | GPU ms before → after | Mean / p95 / p99 / max frame ms after |
|---|---:|---:|---:|---:|
| B1 | 1,071 → 74 | 1,806,683 → 52,567 | 16.74 → 6.51 | 27.11 / 59.98 / 70.58 / 72.47 |
| B2 | 1,838 → 76 | 2,172,395 → 45,930 | 19.16 → 7.14 | 30.17 / 65.36 / 85.54 / 90.36 |
| Gamma | 1,530 → 36 | 2,546,892 → 133,418 | 20.28 → 7.48 | 31.83 / 71.29 / 110.46 / 160.96 |
| D01 | 1,095 → 1,049 | 1,400,222 → 1,374,792 | 15.36 → 20.93 | 32.18 / 51.07 / 127.18 / 165.29 |

Gamma video memory was 449 MiB before and 405 MiB after. Texture memory was 291 and 251 MiB. D01 is above ground and shows no comparable GPU benefit. The CPU and GPU figures cover the viewport. Total frame intervals also include contention, game simulation and synchronization. The long tails require a controlled retest. No release frame-rate target is established here.

## Review notes

Early interior captures exposed an empty rack aisle, a terminal at floor level, an unreadable stair legend and an error in a header's local end coordinate. Fix the repeated unit and verify the result before extending it. Look for blocked interactions after adding furniture. Track loaded near geometry, the number of independent moving leaves, work per stream boundary, cost of a live FIELD OS view, and the impact of cold weather on extraction time. Full-length raid testing remains a separate gate.

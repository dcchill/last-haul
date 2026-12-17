# Woodlands Elementary

[Placement and matched views](index.html) · [Original survey](../newplan.png) · [FIELD OS ground floor](../../../assets/terrain/cove/school/plan.png) · [Performance data](timings.csv)

![Approach from the old bus apron](day/approach.jpg)

## Finding the school

Follow the eastern valley road southeast of Small Town. Turn north at **X 3467, Z −362** onto the concrete access road. The flag and entrance canopy face the bus apron. Visit the assignment easel beside the desk, the issue window under canvas outside, and Nurse 103 across the hall.

### Concrete access road

[Turnoff](concrete/turnoff.jpg) · [Inbound](concrete/inbound.jpg) · [Parking approach](concrete/drive.jpg) · [Outbound](concrete/outbound.jpg) · [Overhead](concrete/site.jpg)

The staffed drive camera measured 19.35 ms per frame after paving and 19.69 ms before. The difference is within ordinary run variation. The added road uses one surface and 4,104 triangles. The route check samples collision every metre along the centre and 2.8 m to either side. A full vehicle run remains unverified.

The updated approach follows a 6.6 m concrete carriageway from the valley road to the asphalt lot. It has flared ends, a shallow crown, transverse joints and darker wheel paths. Rendering and collision use the same surface. The original construction and rain comparisons below predate the paving pass. To reproduce these new views, append `concrete site select drive turnoff inbound outbound site` to the school review command.

The fictional school served the town and scattered farms before the Quarantine War. I chose the meadow between the town service lane and the surveyed bend, roughly 380 m from the town marker. The school is an addition to the [registered valley layout](../cove/README.md). Its datum **X 3460, Z −444** projects to **834.86, 696.29 px** on the original relief. East is +X, south is +Z. The [north-up overhead](rain/site.jpg) includes both roads. The survey itself, original district marks, boundaries, through routes, four insertions and exploration-only raid rules are unchanged.

The graded rectangle spans X 3420–3492 and Z −464 to −412. A 16 m blend respects surveyed roads and water. The 6.6 m drive, two end paths, 20 retained or planted trees and localized understory use the terrain's own clearances and collision stream. The building spans 54 × 26.5 m at its widest points. The 2.7 m central hall connects three outside entrances. Ceilings rise from 3.42 m to 6.8 m in the gym. A two-stall washroom beside the plant keeps the service end usable. The taller block, aid canopy, play yard and kitchen follow the supplied concepts.

## What works in the raid

* Discovery adds the named POI, individual room footprints and drive to the existing chart. At reception, Network offers the 1 MB ground plan within a base radius of 12 m. Use the existing plan reader for indoor positioning. Ordinary device, save and unsynced map rules apply.
* Inspecting the duty desk copies the morning roster and wartime closure. **First watch** then appears in FIELD OS. Read both other current notices to file the optional orientation. It uses saved field copies and grants no gear, allegiance, rewards or campaign progression.
* The issue window pairs the relief schedule with a transfer ledger. The clinic pairs a linen request with Park's note about the fern. Look for the matching reminder on the old blackboard in 105 and the surviving plants in the library. The receivers relay two public archives and the local farm broadcast. Inspecting paper gives no radio credit. See the [evidence matrix](../../Lore/EVIDENCE_MATRIX.md).
* Ten adult duty assignments cover guard, issue, reception, medical, command, maintenance, signals, stores, mess and motor duties. Occupants walk short work routes, check a sheet or stand armed watch. They use the existing militia rig with local cloth colour, Federal Shield and role details. Exterior posts materialize within 48 m and interior posts within 19 m, with a 5 m release margin. Empty population runs omit them.
* The local generator supplies the building lights, terminal displays and reception link. The FIELD OS plant status is read-only. `zone.school.set_local_power(false)` cuts this feed for a local event. The watch keeps it online in ordinary play.

### Integration limits

`woodlands_elementary` and `jcc_east` identify the landmark and owner. [Room data](../../../scripts/world/terrain/school/layout.gd) and posted signs distinguish public, staff and service space. [Field record anchors](../../../scripts/lore/sites.gd) `school_desk`, `school_aid` and `school_clinic` provide the assignment, issue and screening contacts. They expose records today. The game has no compatible Eastern requisition, clinic service or regional reputation contract for these contacts. Staff access is advisory. Stock is scenery with no loot rolls or theft events. Vehicles are parked props.

The duty watch is nonblocking and separate from hostile scav combat and loot registration. It has no damage, threat response, HELIX detection, faction standing, persistent individual schedules or civilian queue. Existing combat populations elsewhere remain in place. No new character allegiance, campaign gate, healing, trade, extraction or global weather rules were introduced.

## In-engine review

| Area | Captures |
|---|---|
| Grounds | [Drive](day/drive.jpg) · [Front doors](day/doorway.jpg) · [Issue canopy](day/relief.jpg) · [Playground](day/playground.jpg) · [Motor pool](day/motor.jpg) |
| Visitor route | [Reception](day/reception.jpg) · [Counter](day/counter.jpg) · [Cross hall](day/hall.jpg) |
| North rooms | [Library and signals](day/library.jpg) · [Mess](day/mess.jpg) · [Kitchen](day/kitchen.jpg) · [Clinic](day/clinic.jpg) · [Supply gym](day/gym.jpg) |
| South rooms | [Billet](day/barracks.jpg) · [Personnel](day/personnel.jpg) · [Stores](day/stores.jpg) · [Principal's office](day/hq.jpg) · [Plant](day/utilities.jpg) · [Washroom](day/washroom.jpg) |
| Dusk | [Apron](day/dusk_approach.jpg) · [Entry](day/dusk_doorway.jpg) · [Desk](day/dusk_reception.jpg) · [Clinic](day/dusk_clinic.jpg) · [Court](day/dusk_gym.jpg) |
| Night | [Apron](day/night_approach.jpg) · [Entry](day/night_doorway.jpg) · [Desk](day/night_reception.jpg) · [Clinic](day/night_clinic.jpg) · [Court](day/night_gym.jpg) |
| Rain climate, 0.75 | [Spur](rain/drive.jpg) · [Asphalt](rain/approach.jpg) · [Entry](rain/doorway.jpg) |
| Live HUD | [Third person](live/third.jpg) · [Inside](live/entered.jpg) · [Opened record](live/roster.jpg) |

## Asset manifest

| Authoring source | New work and reused parts |
|---|---|
| [Building](../../../scripts/world/terrain/school/building.gd) | Stepped brick envelope, slab edges, roof membranes and caps, mullions and blinds, wired-light leaves, lever hardware, brass-coloured and painted signs, suspended ceilings, baseboards, entrance doors and raised letters. |
| [Fittings](../../../scripts/world/terrain/school/fittings.gd) and [rooms](../../../scripts/world/terrain/school/rooms.gd) | Bevelled stock, cases and latches, status terminals, noticeboards, tables, book and carton runs, fern pots, bunk frames and bedding, serving line, suspended lights, curtain tracks, court paint, trusses, hoops and nets, plumbing and washroom fixtures. Valley libraries supply seating, cabinets, appliances, lockers, cots, medical equipment, tools and small hand props. |
| [Grounds](../../../scripts/world/terrain/school/campus.gd) | Bus apron, broken paint, drains, drop-off signs, flag and halyard, swing frame, slide and fence, canopy with seams and sag, rooftop plant, stains, weeds, pickup repaint and bowed truck cover. Reuses the valley pickup, van, workshop tools, bench and bollard models. |
| [Printed surfaces](../../../tools/maps/woodlands/school.py) | [2048² atlas](../../../assets/terrain/cove/school/print.png) with flag, shield, directory, log, school calendar, blackboard, issue cloth, charts, rug, labels, edge deposits, cracks, leaves and creepers. The 1856 × 960 plan is computed from the same room data. Uses project Chakra Petch and IBM Plex Mono fonts. |
| [Record builders](../../../tools/lore/props/sites.py) and [printwork](../../../tools/lore/props/printwork.py) | Three single-surface meshes with individual 1024² printed sheets, pivots at floor centre, inspection focus and speaker points. Desk 4,914 triangles and 4 LODs, aid 4,178 and 2, clinic 9,404 and 6. See the [mesh manifest](../../../assets/lore/props/manifest.json) and [six texts](../../../data/lore/evidence.json). |
| [Watch](../../../scripts/world/terrain/school/watch.gd) | Duty routes, handheld log and spring clip, shirt patches, captain's bars and clinic tab. Uses existing skeletal animation, helmets and M4. |

All new shapes, artwork and copy were authored here. No additional third-party downloads. Reused project resources retain their existing [material](../../../assets/materials/CREDITS.md), [valley](../../../assets/terrain/cove/CREDITS.md) and [loot](../../../assets/loot/CREDITS.md) credits. Wear follows coping runoff, wall toes, verge cracks, wheel paths, exposed fittings and handled paper. Geometry batches by finish with separate interior groups, occluders, distance fades and MultiMeshes for repeated props. Material overrides are local.

## Rendering cost

Godot 4.7.2 Vulkan Forward+ on Intel Iris Xe, High at 1280 × 720, 100% scale, 65° vertical field of view, vsync off. Both fixed passes use the northwest insertion, raid 1, clear 09:30 light, population disabled, no player or HUD, 190 settling frames then 150 measured intervals per view. The frame counters sample the end of each interval series. [CSV](timings.csv) also includes viewport CPU and GPU times, p99, worst interval and memory in MiB.

| Camera | Mean ms before → after | p95 ms | FPS | Draw calls | Texture MiB |
|---|---:|---:|---:|---:|---:|
| [Apron](before/approach.jpg) → [School](after/approach.jpg) | 16.61 → 19.50 | 17.33 → 23.15 | 60.2 → 51.3 | 574 → 1,277 | 359 → 372 |
| [Threshold](before/doorway.jpg) → [Doors](after/doorway.jpg) | 17.32 → 22.99 | 18.11 → 27.77 | 57.7 → 43.5 | 713 → 997 | 359 → 372 |
| [Meadow](before/drive.jpg) → [Drive](after/drive.jpg) | 17.00 → 20.93 | 17.55 → 28.55 | 58.8 → 47.8 | 692 → 1,253 | 359 → 372 |

The three-view mean rose from 16.98 to 21.14 ms. Peak sampled graphics memory rose from 540 to 567 MiB. The first school iteration drew 3.01 million primitives in the apron view. Batching, shorter detail range, thin printed lettering, occluders and reducing interior shadow passes brought that down to 1.24 million. **60 FPS is still out of reach here at High.** Other headless work was active on the host, so these single-run deltas include system load.

The school registers its terrain, chart and record points with the valley. Approaching within 850 m starts one construction step per frame. Inside 445 m the terrain request completes any remaining steps before returning. The distant graphical raid setup sample was 24.42 s before and 23.32 s after. These include renderer work and differ from the headless staged deployment test. Direct camera cuts can hitch while terrain and building resources load. Steady-state samples exclude this cost.

With the watch enabled, the review camera averaged 49.6 FPS on the apron, 41.4 at the doors, 50.8 on the drive, 43.8 at the duty counter and 49.8 on the court. This pass peaked at 660 MiB video and 454 MiB textures. The 24-frame settling window after the jump to 775 m took 6.46 s on that run, including terrain and shader work. A continuous approach could have different frame pacing. The live first-person and third-person captures use the full raid HUD separately.

## Verification

Godot 4.7.2 on Windows. The fresh import completed and all three single-surface record resources packed. The script sweep loaded 572 scripts with zero failures. The subsequent streamed implementation loaded in graphical and headless raids.

| Check | Outcome |
|---|---|
| [Woodlands route suite](../../../tests/test_woodlands_features.gd), roads and day cycle | 442 checks passed. The player walked through the three exterior and fourteen interior openings. Capsule sweeps sampled all ten duty paths. The tests also cover room discovery, plan transfer, power loss and recovery, three reachable inspection targets, six copied records and the orientation state. |
| FIELD OS, fieldwork, evidence reader and profile checks | 512 checks passed using disposable saves. This includes persistence and migration cases. |
| Map availability | 54 checks passed including staged deployment within the existing 10 s test. Eager construction had missed the deadline twice. Disabling the school passed, which prompted the streaming change. |
| Review in raid | All 30 room, exterior, dusk and night frames saved. The 775 m approach check confirmed assembly by the 24th frame at Y 262.86. A separate direct arrival tested a grounded player crossing the front threshold in third person, switching to first person and opening the actual duty record. |
| Asset catalogue | 0 errors, 16 review warnings. |
| Evidence validation | Seven Woodlands sites, fourteen documents and five original radio scripts. The validator accepted the registry and rejected 14 deliberately invalid catalogues. It checks relays against public tier-zero radio transcripts in the same zone. The school dates are local month stamps, including a retained closure copy from October 2033. |
| [In-raid evidence review](../../../tools/lore/review.gd) | Seven stations passed floor, clearance, walking, focus, interaction, FIELD OS, playback and control checks. Save reload restored all 19 Woodlands record IDs. The review visits the originating stations before the school. The route test separately verifies that a school-first visit stores only the six paper records. |
| Repository finish suite | 26,108 checks, 22 failures. The missing wear or sewing resources affect Redline gear, Rook ammunition, HR70 and the airframe kit. These assets are outside this change. The suite also warned about existing scope texture UIDs. |
| Legacy map checker | 171 scenes, 2 errors and 6,469 warnings. It flags the bunker greybox environment and 4,691 project decals against a 2,600 total budget. The school adds no decal nodes or WorldEnvironment. |

The generic map QA runner timed out waiting for a navigation bake in the baseline. Woodlands [uses terrain routing](../../../scripts/raid/raid.gd) and skips that bake. The player and staff checks exercise actual collision in the raid. The live walk begins on the apron after normal deployment. A full drive from insertion, co-op replication, long sessions, continuous storm transitions and other hardware remain unverified.

## Reproduce

Run from the project root with Godot 4.7.2. The generated resources are included. To edit printwork, run `python -B tools/maps/woodlands/school.py` and `python -B tools/lore/props/build.py school_desk school_aid school_clinic`, then Godot with `--headless --path . --import` and `--headless --path . --script res://tools/lore/props/pack.gd`.

For [review](../../../tools/maps/woodlands/review.gd), use `--path . --resolution 1280x720 --disable-vsync res://tools/maps/woodlands/review.tscn -- OUTPUT 1280x720 cove school` with an absolute output folder. Append `static` for fixed unstaffed timing, `quick lead rooms round` for a staged approach and room sweep, `quick rain site` for wet conditions and overhead, or `quick live` for the player walkthrough. Use a different folder each time.

For the occupied samples append `lead rooms round select approach doorway drive counter gym`. Run the game tests with `--headless --path . res://tests/test_runner.tscn` and the environment variable `LH_SUITES` set to `woodlands_features,roads,day_cycle`, then `map_availability` separately.

Check the catalogue with `python -B tools/lore/validate_evidence.py --self-test`. Exercise the seven physical stations with `--headless --path . res://tools/lore/review.tscn -- woodlands`.

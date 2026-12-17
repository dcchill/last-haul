# Whiteout · Borealis Complex

[The Overseer and FIELD OS radio](Overseer.md) covers the B03 deployment, confirmed encounter decisions, controls, receiver contract and validation.

Western Command seeks classified adaptation records at Borealis. Expeditions do not establish permanent occupation. The [current recovery claims](../Lore/EVIDENCE_MATRIX.md#reading-the-records-in-2036) leave the Overseer, the extraction-gated archive and the mountain's geography intact.

[Original production brief](Specification.md) · [Integration audit](Audit.md) · [Art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md) · [Station 07](../Woodlands/station07/README.md) · [Acceptance checklist](../AssetProduction/QUALITY_CHECKLIST.md)

[Current routes and slopes](Footways.md) · [Original terrain atlas](Atlas.html) · [Site selection and performance](Terrain.md) · [Schedule and floor programmes](Schedule.md) · [Floor register](Floors.html) · [Structure and access](Access.md) · [Asset manifest](Assets.md)

[Test journal and reproduction steps](Production.md) · [Connected route](Slice.md) · [FIELD OS view](validation/tablet.jpg)

[Freight lift, H05 stairs and populated performance](Performance.md) · [Landing](validation/lift14/landing.jpg) · [Control panel](validation/lift14/panel.jpg)

[Architecture and field review](Architecture.md) · [Interactive before and after gallery](Architecture.html) · [Rendered performance and route checks](Architecture.md#performance)

[The last shift](ShiftProps.md) covers 75 room-specific props, their locations, Godot comparisons and measured cost.

[Room layouts and fixtures](RoomLayouts.md) covers the 857-room audit, new furniture, player routes, search access and before-and-after captures.

[Interior variation](Interiors.md) compares adjacent dorms, staff offices, serving counters, storage and lab benches and records the follow-up access and performance checks.

[After the evacuation](Aftermath.md) shows the looted surface buildings from the street and inside, with matched Godot views and access and performance results.

![D01 working entrance, stepped exhaust cells and district mains on the approach from the cooling yard](validation/borealis/D01_ridge.jpg)

## Direction

Snowmelt runs off the exposed relay crest through the plant to an impounded eastern valley. The old hydro access road climbed from the freight yards long before Eidolon put its offices above it. An insulated supply and return pair crosses the slope to the old thermal building, then disappears into the rock. The evacuation queue left luggage in the staff quarters, the labs lost containment and the transfer orders stopped. Below both, a warm return line and meticulously serviced racks show that EIDOS kept running.

The player should recognize the summit dishes above the fog, find the exchange by its paired orange mains and return to the lower valley by road or inside the mountain. The security drone and mountain complex sheets supplied with the brief establish scale cues, surface treatment and mood. The written schedule controls IDs. Keep A01 executive, D01 thermal, G04 cable terminal and H01 hydro. The [existing Eidolon prototype](../../scenes/maps/eidolon/eidolon.tscn) stays separate.

A single-player, very high difficulty, 50-minute deployment advances five hours. The Overseer now occupies the summit observatory from insertion. No drivable vehicles, grid controls, destructible ice or structures, direct EIDOS voice, avatar or shutdown. Glass and damageable encounter entities are the exceptions specified in the brief. Keep the heat pack as the only personal heat source. Progression and records must preserve the motive and consequences of the deliberate HELIX sabotage. Treat facility announcements as archived staff recordings.

## Production ledger

Update the evidence together with each implementation. The full acceptance tests are in sections 30–34 of the [specification](Specification.md). A built feature remains open until its checks pass.

| Stage | State | Evidence and remaining work |
|---|---|---|
| 01 Audit and planning | Recorded | Audit, scope, initial test failures and control measurements recorded. Regressions remain a release gate |
| 02 Survey and grading | In progress | Four tiles, exact crop, slopes, six alignments, ice and visual-only scenery built. All 60 insertion-to-exit routes passed after vegetation. DPM walked the approach. Edge warnings and perimeter review open |
| 03 Surface greybox | Built and route tested | 32 enclosed buildings and four open plants above grade. Two repetition warnings. [Floor register](Floors.html) |
| 04 Underground greybox | Built and route tested | 28 buried stations and annexes including A03. [Deck measurements and alternate stair walk](Access.md) |
| 05 Connected slice | Extended after review | [Shift change at Borealis](Slice.md). The revised walk reaches E02 in 616 m. [Physical tablet capture](validation/tablet.jpg). Performance remains open |
| 06 Raid | Integrated and tested | [All five departures](validation/egress1.txt) with cancellation, restricted entry checks and release between raids. [Settlement and death loss](validation/chronicle.txt) |
| 07 Survival | Integrated | [Weather, recovery and deadline](validation/clock2.txt). [Snow, ice, heat loss](validation/chronicle.txt). [Track expiry](validation/tracks2.txt) and [fixed storm samples](Performance.md). Live storm endurance remains open |
| 08 Facility | Integrated | Four profiles, [32 incident sectors](validation/chronicle.txt), local terminals and [four lift trips](slice/lift2.txt). Additional state combinations need playtesting |
| 09 Population | Integrated | [Two human factions, dormant variants and B2 density](validation/crew1.txt). Review behaviour during sustained play |
| 10 Architectural production | Visual review | [Architecture, iterations and scores](Architecture.md). [Boardroom](Architecture.html#A01/briefing), [research lab](Architecture.html#C02/room), [ward](Architecture.html#F04/room) and [freight bay](Architecture.html#G01/freight). [Earlier approach](validation/approach.jpg) |
| 11 FIELD OS and economy | Integrated | Physical screen, wired station, surveyed plans, credentials and retained discoveries tested. Ten successive normal playthroughs unverified |
| 12 Art, sound and narrative | Review | Local surface treatments, signs, room schedules, announcements and [record gate](validation/chronicle.txt). Evaluate live mix, time variants and human readability |
| 13 Validation | In progress | [Populated descent and stair regression](Performance.md). [Test journal](Production.md) records wider scope and open risks |

## Working order

1. Use the supplied elevation data unmodified as the survey datum. Grade only selected cuts, embankments, reservoir, pads and transport alignments. Measure how much terrain changed.
2. Fix the authored transport network and individual floor schedules. Generate repeatable structure from those decisions. Validate door and stair clearance, alternate routes and connection heights before spending the final asset budget.
3. Prove the connected slice with the real player, thermal simulation, loot and raid outcome. Use a specific practical task at each stop. At D01 the shift ends at a leaking return manifold. B1 has a stalled maintenance transfer. B3 has just completed the same transfer automatically.
4. Extend validated construction and systems through the remaining sectors. Track mean, p95, p99, worst frame, load time, graphics memory, calls and primitives on fixed views. Use release targets in §29 separately from observations on the local GPU. Keep unrelated active zones and defaults stable.

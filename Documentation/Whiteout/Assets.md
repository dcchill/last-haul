# Whiteout asset and reuse register

Use the [current art direction](../ArtDirection/LAST_HAUL_ART_BIBLE.md), [office approach](../Woodlands/station07/after-door.jpg) and [near view](../Woodlands/station07/after-office.jpg). Quantities follow rooms and sightlines. Dimensions below are metres. [Programme schedules](../../scripts/world/whiteout/program.gd) retain the prop and container IDs. [Fit checks](../../scripts/world/whiteout/fitout.gd) use the actual imported bounds and collision boxes. The [first worked examples](Slice.md) precede the larger rollout.

| ID | Source or construction | Scale | Finish and handling | Collision and distance | State |
|---|---|---|---|---|---|
| WO-G01 | [USGS](../../data/terrain/CREDITS.md) survey | 1200 × 1200 | Snow, exposed stone, compacted service lanes | 100 height fields, 2 m sample, border-preserving mesh LODs | Working terrain |
| WO-G02 | Same survey, two outer bands | 20 km square less inner square | Slope-masked scree and snow | Scenery only, 10 and 40 m grids, no shadows | Working terrain |
| WO-G03 | [Gravel, asphalt](../../assets/materials/CREDITS.md) and [Snow 02](../../data/terrain/CREDITS.md) grain | World projection | Melt at travel and cut lines. Further ice breakup needed | Uses terrain. No separate collision | First review |
| WO-G04 | Impounded ice | 19,844 m² | Frost islands on blue ice | Solid. Use feature mask for reduced grip | Surface and traction tested |
| WO-V01 | Local instances of [Cove conifers](../../scripts/world/terrain/cove_plants.gd) | Source height 8.2–15.2 before local scale | Bark, needles, accumulated snow on branches | Shared placements for trunk boxes and 80 m batches. Swap at 116 m, fade out at 630 m | First review. Reduce repeated shapes |
| WO-R01 | Four original fractured outcrops | 1.4–9.5 before axis variation | Layered gravel and exposed planes with snow on top | Oriented boxes inside each mass, 740 m batch cutoff | First review. Tighten silhouette match |
| WO-A01 | Concrete panel and insulated return kit | 2.55 m form grid, split storey heights | Form marks, wet returns, slab joints and drip edge | Static shell, openings explicit, long range | Integrated, review ongoing |
| WO-A02 | Swing door and reader built on Door | 1.6 m typical opening, 2.23 m internal leaf | Painted jamb, inset stop, hinge pins, worn pull | Moving panel. Handle and reader near only | Integrated, review ongoing |
| WO-A03 | Window cassette | Variable span × 1.68 | Glazing beads, gasket, frost at corners, sill runoff | Intact pane collision only. Frame retained | Integrated, review ongoing |
| WO-A04 | Stair, gallery, ladder | 1.91 stair, 1.1 guard | Grating, orange steel, chipped rails and boots | Ramp flights, solid landings, fixed guard | Integrated, review ongoing |
| WO-A05 | [Freight cabin and landing trim](../../scripts/world/whiteout/lift_trim.gd) | 3.62 × 3.72 m platform, 2.76 m clear entrance | Folded liners, pallet buffers, exposed grip sections, guarded diffuser, screwed switch plates, status lamps and transfer notice | Moving car and gates retain their original solids. Switch details to 16 m, car trim to 24 m, landing trim to 40 m | [Powered and disabled service](Performance.md) |
| WO-A06 | [H05 stair](../../scripts/world/whiteout/services.gd) | Two 1.91 m flights, 4 m rise | Orange guard, conduit-fed cage lamps, bolted floor and department plates | Solid guard over outbound flight. Lettering to 19 m | [Player ascent](Performance.md) |
| WO-D01 | Exchanger and pump train | 14 m hall, 7 m inspection deck | Clamped jacket sections, flanges, identification plates, cold condensate below returns | Simplified body and supported pipe spans. Small hardware close only | Connected slice tested |
| WO-D02 | Insulated main | 1.64 outside diameter | Bolted saddles, orange jacket, paired return, snow on top | Solid where reachable. Distant route retained | Connected slice tested |
| WO-S01 | Original Gamma bay, server_rack in secondary rooms | 0.75 × 2.32 face | Perforated fronts, liquid rail, cable loop, status strips and engraved bay labels | Preserve container interface. Batch plain bays, local indicators | [Gallery route](Slice.md). Imported secondary rack uses existing material set |
| WO-C01 | Reuse lab, medical and storage catalogs by room | 0.9 bench height | Clean and contaminated sides, tagged sample trays, lock seals | Solid cases with accessible fronts. Small effects within room | [Installed](validation/research_lab.jpg) |
| WO-F01 | Station craft standard for desks and lockers | 0.766 desk height | Drawer seams, chipped latch, paper, cloth and cable management | Root box, chair clearance. Hide desktop detail beyond room | Installed and sampled |
| WO-G05 | Shelf, freight and tool catalogs | 1.2 pallet, 3.6 dock bay | Scraped corner paint, interrupted check-in and straps | Solid stacks, loose details close | Installed and sampled |
| WO-H01 | Turbine and switchyard family | 6 m plant pitch | Heavy cast bases, access panels, gauges, safety paint | Static, never interactively powered | Integrated, review ongoing |
| WO-B01 | Summit dish and tower | 12–18 m aperture | Ribbed rear frame, iced bowl rim, maintenance stairs | Base and access solid. Long-range landmark | Integrated, review ongoing |
| WO-E01 | Original SD-4 visual model per supplied sheet | [Gallery scale](slice/sd4.jpg) | Four duct rings, sensor gimbal, scuffed orange panels, snow on housing | Local entity, separate motion and distant silhouette | Integrated, review ongoing |

The [catalog check](validation/catalog7.txt) reports 11 review warnings. The current set also includes the following original assemblies.

| ID | Unit | Construction | Bounds and use | Status |
|---|---|---|---|---|
| WO-G06 | G04 suspension line | Two sheaves per direction at four structural bents, catenary approximated with ten segments per span. Orange panels, glazed carriage, snow cap | Approx. 3.2 × 4 m gondola. In-bounds footings solid, overhead portion visual. No drive controls | Departure tested |
| WO-P01 | Property plates | Dark enamel with pale lettering, orange clearance index. Bilingual hazard strips | 1.38 × 0.35. Child of fittings, 21 m label cutoff. No independent collision | Installed |
| WO-P02 | Shift log | Steel frame, pinned forms, marked shift header. Sector-specific notice | 1.22 × 0.81. Wall backed, label stops at 8.5 m | Installed |
| WO-C02 | Personnel | Existing animated survivor, runner and brute. Whiteout-local frost overlays and shoulder ice | Existing movement and damage bounds. Active human range 112 m, 145 m hysteresis | [Visual review](validation/escort.jpg) |
| WO-W01 | Tread impressions | 0.16 × 0.355 m planes with alternating instanced transforms | 640 pooled instances, no collision, fade to 95 s at clear weather | [Expiry check](validation/tracks2.txt) |

Production review still needs more individual residential belongings, workplace wear and acoustic variety. The supplied technical images inform fictional appearance. They are not in-game textures.

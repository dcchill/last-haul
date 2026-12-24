# Woodlands · Historic Main Street to East Main

[Matched overview](layout.jpg) · [Survey plan](plan.svg) · [Historic approach and Cary](link.jpg) · [Store entrances](entries.jpg) · [Blocks and deliveries](blocks.jpg) · [Homes](homes.jpg) · [Woodland and water](edges.jpg)

![Road 34 looking along Cary toward the later shops](west_cary.jpg)

## What changed

The [previous town](../town/README.md) already had a street joining the two centers. Cary reaches Road 34 near Z 195, north of the ten historic properties at X −2143, Z 290. The open frontage between the junction and East Main at X −2334 made that connection hard to read on foot. The link now has a continuous walk, two further crossing locations and two intact stores facing across it. The Hotel return stays secondary.

| Original ID | Market X, Z and yaw | Cary X, Z and yaw | Access |
| --- | --- | --- | --- |
| franklin_orchard · Pear & Pine | −2217, 112, 176° | −2228, 185, 0° | Partial, receiving off Storage |
| franklin_view · Stagg Optical | −2203, 113, 176° | −2205, 206.8, 180° | Full, rear footway to Yard |

The [placement ledger](../manifest.csv) reconciles all 51 source IDs with the destination. The other 49 poses are fixed. East Main has 26 premises, Cary 11, Market seven, Franklin three, Hotel two, Shop lane and Exchange one apiece. Access remains nine full, 19 partial, nine conditional and 14 closed. The [runtime survey](../runtime.json) records 209 reachable rooms, 100 storage locations, 48 doors, nine locks and 53 floor plans. The two relocated plans and FIELD OS aerial were rebaked. Storage and the mission remain in disposable practice. Normal Woodlands retains its four insertions.

[Historic buildings and interior checks](retained.jpg) · [Mill, Warehouse and Shops](ruins.jpg) · [Regional context from the previous survey](../town/region.jpg)

The General Store and its neighbors retain their sites and architecture. The three blast bowls retain their centers, rubble and damage profiles. The new handling pads sit outside the scars. No donor interchange, bridge, ramp, pier, signage or interchange grading was transferred or changed. No new POIs, loot, quests or lights were issued.

## Land and street use

- The [district register](../../../../../data/puas/woodlands/district.json) relates each of 208 sites to a street, door line, dimensions, orientation, access and use. The 111 home and 46 block studies keep their keys and sealed collision. Fifty-five centers shifted for clearance and one additional orientation changed. Existing Woodlands porch, sash, cladding and commerce parts now show their closed frontages. They remain studies without interior or production credit.
- Grove breaks at the meadow and Hill stops short of the ridge bend. Two worn tracks retain passage. The resulting 28 local streets and 13 links preserve the external roads, creek crossing and open floodplain. The plan includes grade contours, 96 m navigation cells, property outlines, entries, feeds, planting and drives.
- Fourteen courts and pads, 28 marked spaces, 94 individual drives and 47 timber boundaries follow the available ground. Eight parked cars, two vans, a pickup and 16 handling or discard props use regional libraries. Seven overhead runs have 33 poles. Existing eight pedestrian signals, 15 covers and 52 inlets remain. There are 621 additional canopy placements and 4,006 understory placements in the regional terrain streams.
- The [site survey](../../../../../tools/architecture/puas/cove_sites.py) excludes buildings, protected ground, approach strips and wires from planting as appropriate. Ground, curb cuts and paint share one collision surface. Sealed frontages use the regional material library, 96 m batches and inset occlusion. Equipment uses smaller 64 m cells with shared meshes. Donor shells, openings and condition records are unchanged.

The supplied offline pack informed the work. Staunton and Lexington showed continuous frontage and short back lots. Shinnston connected a spine to working yards. Lewisburg and Iron Gate informed the irregular slope and stream edges. Arlington View showed front walks, driveways and verge utilities. Morgantown provided alley scale. The close commercial, residential, roadside and mill views informed the court sizes and setbacks. The photographs and attribution records remain in the supplied pack. No photographs became game assets. Compare the [approved benchmarks](../../../Benchmark/) and [Woodlands review](../../../../Environment/Photoreal/Woodlands/Pass/README.md).

## Checks and limits

The [pilot](pilot.jpg) exposed a blind loading wall and gaps in the Pine utility run. The corrected [loading bay](loading_bay.jpg) faces the van apron. [Pine](pine.jpg) retains clear walks. A 27.6 cm drop led to a correction in the pavement tessellator for mixed polygon and line results. The live sweep now covers 157 closed approaches and 94 drives with a maximum 19.7 cm rise or drop. The new receiving area displaced one proposed drive. Sizing route searches to the installed mesh resolved incomplete paths at main_1813 and franklin_ferry.

The player walked 1,154.92 m and the SUV traveled 457.43 m at up to 33.02 km/h. Neither lost ground contact. All 37 authored entries passed both ways. The 51-property barrier survey passed. Both forest departures released all 35 regions and 46 stations and both returns restored them and 48 door states. The weather, shelter and hearing exercise passed 386 checks. See the [check record](checks.json).

The frontage contact sheets cover [1–10](fronts-1.jpg), [11–20](fronts-2.jpg), [21–30](fronts-3.jpg), [31–40](fronts-4.jpg), [41–50](fronts-5.jpg) and [51](fronts-6.jpg), in ledger order. [Camera data](fronts.json) accompanies the sheets. Trees, parked vehicles and shadow obscure portions of some doors. The approach survey does not certify each room or qualify the repetitive study fronts as final architecture.

[Final shop approaches, sales floors and receiving](access.jpg) · [Lighting and weather samples](weather.jpg) · [Weather poses](light.json)

The five sets of sealed studies are indexed by the [study cameras](studies.json). See [1–32](studies-1.jpg), [33–64](studies-2.jpg), [65–96](studies-3.jpg), [97–128](studies-4.jpg) and [129–157](studies-5.jpg). These are screening views. Individual close review remains open.

**Open checks** · Two isolated practice runs each passed the first 700 checks, extracted with two plans and restored the profile. On the second admission the stalker tracked for 492 ticks and extraction completed, but check 734 failed both times. The reported contact was 12.00 m and the test requires less than 12 m. The threshold is unchanged. Of 26,331 finish checks, seven failed on missing sewing or wear materials for the Redline cap, wrap, gloves and Rook ammunition, outside this change. All 825 scripts compiled. The six site tests and coverage verification passed.

## Cost and open review

[Before](before.json) and [after](after.json) contain the same 53 Godot stations, including grade-following eyes. Godot 4.7.2, Vulkan Forward+, RTX 4090, native 1920 × 1080 High, 80° FOV, VSync off, clear at 10.25, seed 2979167135, no population. Each station settled for 65 plus 32 frames and measured 100 frames.

| Metric | Before | After |
| --- | ---: | ---: |
| Load in seconds | 9.98 | 10.77 |
| Median station mean in ms | 5.45 | 7.15 |
| Median station p95 in ms | 8.02 | 13.58 |
| Forest p95 in ms | 6.34 | 7.08 |
| Historic core p95 in ms | 19.39 | 19.89 |
| West Cary p95 in ms | 7.38 | 19.35 |
| Deane corner p95 in ms | 16.45 | 14.76 |
| Pine p95 in ms | 2.62 | 10.49 |
| South bank p95 in ms | 3.39 | 8.65 |
| Café interior p95 in ms | 14.21 | 18.41 |
| Median render CPU / GPU in ms | 2.72 / 2.32 | 3.23 / 2.84 |
| Peak draws / submitted primitives | 17,349 / 21.68 M | 18,385 / 22.88 M |

These timings precede the last occlusion and batching adjustment. Other development activity and differing application profiles limit comparison. The cost increase remains open. The updated packet passed the live route, release and return checks. A comparable final timing run, populated rain profile, complete adverse light review and multiplayer remain open.

Reproduce using the [Woodlands commands](../README.md#reproduce). Add `district-sites` to the report run and use a separate `district-drive` run. For regional captures use the arguments in the JSON records with a fresh output folder. Run `python -m unittest tools.architecture.puas.cove_sites_test` and `python tools/architecture/verify.py --phase2-from 0cb14b49`. The historical commit supplies 3,351 absent Phase 2 files temporarily. Linux reports the existing missing latency extension and worn material warning.

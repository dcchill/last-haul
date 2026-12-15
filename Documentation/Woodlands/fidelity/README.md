# Woodlands prop review

[Open the offline viewer](index.html) · [Comparison sheets](SHEETS.md) · [Manifest](manifest.json) · [Frame timings](performance.csv) · [Production guide](PRODUCTION.md)

The revision runs in [the playable scene](../../../scenes/maps/woodlands/woodlands.tscn). Use the normal Woodlands deployment. The viewer opens with the sawmill line. Search by prop or location, change the angle on isolated objects, or open a capture at its original resolution. Search for “Open review” to find outstanding mesh reviews. The [remaining work](#remaining-work) also covers procedural geometry and unverified conditions.

## Vehicle materials

[Original shapes with revised materials](boards/vehicles-01.jpg) ? [Pickup at Hardware](near/pickup_truck.jpg) ? [Van at intake](near/delivery_van.jpg) ? [Farmhouse tractor](after/tractor.jpg)

The current map uses the original green and weathered sedans, pickup, delivery van and box truck at all nine placements. The models retain their wheel and door transforms, UVs, surface divisions and triangle counts. Only Woodlands binds new materials. The original closed cabins retain opaque glazing. Oxidation concentrates on the weathered sedan's lower panels. The farmhouse tractor retains its original 171 geometry calls with farm-specific paint, metals, rubber and lamp finishes.

The site inventory and vehicle comparisons reflect the restored geometry. Earlier iterations, walkthroughs and the original 30-camera timing series predate this change. See [vehicle timings](after/vehicles.txt) for the later run.

## Start at the sawmill

[Original line](before/line.jpg) · [Rebuilt line](after/line.jpg) · [Machine details](boards/mill-02.jpg) · [Neutral lighting](boards/neutral-01.jpg) · [Control face](after/console.jpg) · [End grain](after/endgrain.jpg)

![Mill approach, bay and line, from the same cameras](boards/mill-01.jpg)

The first build concentrated on the existing 20 × 34 m mill. The line keeps its axis and aisle. Thirty-five rolls carry the load through bearing housings to channel rails and nine trestles. The drive has a separate enclosure, mounts and guard. The sloped control face has a rim, switches, labels and a cable return. An extraction hood connects to the suspended duct. The sawn ends use radial grain, with bark following three different longitudinal profiles. The fixtures, worn worktop and sweepings follow the machine and service positions.

The [first pedestal](iteration/milltest_console.jpg), [roller seats](iteration/milltest_bearings.jpg) and [timber](iteration/milltest_endgrain.jpg) were inspected before extending that process to the rest of the valley. Later reviews changed the following details.

- [First equipment pass](iteration/first_filters.jpg) to [installed vessels](after/filters.jpg). Added flanged connections, support and continuous pipe runs. Rebuilt the wheel chocks and corrected the folding table supports.
- [First van](iteration/first_van.jpg) through the [second body](iteration/second_van.jpg) to [the intake](after/van.jpg). The body experiments are archived. The current van uses the original model. Reworked medical cart details and cot frames, including the [ward](after/cots.jpg).
- [Early rack](iteration/first_patch.jpg) through [second rack](iteration/second_patch.jpg) to [finished wiring](after/patch.jpg). Routed individual leads and return bends. Checked shelf contents, shutters, downpipes, curled forms, post feet, stairs, torn timber, weed placement and small floor debris from the nearest sight lines. [Market bins](after/bins.jpg) and [compressed hay](after/lashings.jpg) received another close inspection.

## Inventory and integration

The recoverable source baseline is Git revision `268f09211fb547d693bae2e022ba0cd63942b5d6` plus the [original runtime census](before/census.json) and [captures](before). The [new census](after/census.json) records the same deployed lots. [Zone assembly](../../../scripts/world/zone_woodlands.gd) populates a sparse scene. The [review hook](../../../tools/maps/woodlands/inspection.gd) records source placements, procedural calls and supplied meshes before they are combined. It also walks the constructed lot hierarchies, Station 07, the survey posts and the terrain mesh tables. A new spawn source outside those paths needs an additional hook.

| Coverage | Result |
| --- | --- |
| Static GLB copies | 116 source IDs, 350 placements, 148 blocking. Woodlands uses 111 local geometry overrides and five original road models. Eight copies sit inside Station 07. |
| Streamed plants and rocks | Seven ground variants and five full trees with five far replacements. See the terrain spawn method on each row. Live counts depend on streamed tiles and camera range. |
| Dispatch office | Four approved visible assemblies and one shadow caster retained. The caster has no visible face to photograph. |
| New separate assemblies | 20 named meshes used 238 times, including the workbench, line, vessels and service fittings. Their earlier shapes are visible in the site pairs. |
| Procedural work | 96 groups including the berm and 35 lettering variants. The detailed call-site tables retain the emitting method, line, material, primitive or mesh and counts per lot. The four painted mural strings are under `_mural`. |
| Locations | 52 lot transforms checked, including minor buildings, closures, the bridge, drying yard, main sites, Station 07 and four insertions. |

The asset table holds 158 entries. Of these 94 were rebuilt, 59 substantially refined and five retained. The 138 original entries are still accounted for. A treatment describes what changed. Acceptance is separate. The eight results per row distinguish a reviewed view, a justified exclusion and a failure with a repair. The [review record](../../../tools/maps/woodlands/fidelity/review.json) supplies the visual decisions. A new row without inspection stays open. A location reference can show an assembly in context even when a particular screw or sign is too small to judge there.

The [comparison tool](../../../tools/maps/woodlands/fidelity/report.py) checks GLB mesh names, normals, UVs, tangents, material indices, local texture paths, mip settings, import LOD settings, dimensions and evidence. [Source bounds](../../../tools/maps/woodlands/bounds.gd) verified all 116 original scene envelopes against Godot's importer. Baked dimensions avoid instantiating those source scenes during deployment. The three libraries reuse meshes and physical finishes, with 52 recorded slot bindings including the sill shader. The 2048² transfer atlas and 1024² cut ends use colour maps with assigned roughness. Most hard surfaces use colour, normal and packed AO/roughness maps with a substrate-specific metallic value. See [credits](../../../assets/terrain/cove/CREDITS.md).

The [bale source](../../../scripts/world/terrain/cove_hay.gd) covers both dimensions and three press profiles per size. The [straw maps](../../../tools/maps/woodlands/fidelity/hay.py) come from the same field of bent stems, with fibre colour, height-derived normals and packed occlusion and roughness. [The loft view](after/loft_ties.jpg) shows the compression along the ties.

## Gameplay evidence

- All 52 lot transforms and all 1,437 site collision entries matched. Each per-lot signature covers ordered local shape transforms, debug bounds and parent surface tags. It cannot detect internal vertex differences inside identical bounds, every layer or a live AI path.
- Of 350 placements, 348 match exactly. Two nonblocking items moved at Quarantine. The used wrapper moved 30 cm clear of the aid case and down 8 mm. The flattened grass moved down 5.5 mm to the terrain sample plus 3 mm. All blocking flags match and all fitted dimensions agree within 1 mm. The map plan, terrain generator, shared props and gameplay defaults were left intact by this revision.
- [Ten HUD walks](walks.txt) ended on the floor at the bunker, relay, sawmill, intake, market, store, barn, farmhouse, meadow cabin and Station 07. These are movement tests with the real player from outside each opening. They preceded the final minor surface, sign, cable, bale and loading changes. The later census compares the resulting solids.
- The static review raid reported zero authored enemy spawn definitions, containers and extractions. Cases, lockers, vehicle shells, doors and controls in this inventory are scenery. No separate open, loot or save-state mesh was found for these placements. The review forces the population off for image parity. Normal deployment can populate the map separately. No population, inventory, save or AI logic was changed here.
- The selected headless suites for map availability, Woodlands features, roads, day cycle and Field OS completed 452 checks with zero failures on the isolated run. A prior run under contention failed the 10 s staged deployment limit. The deadline was kept. The full suite run preceded the last barn and stock-ticket refinements. After the last edits the map availability suite passed all 54 checks, including staged deployment, player floor contact, collision probes and four insertions. The bounds verification and final census cover the latest sources.
- Godot 4.7.2 imported the resources and compiled 479 scripts with zero failures. The importer skips the nested Building Studio project as usual. The asset catalog checker reported zero errors and 12 existing catalog status warnings. See the [verification extract](checks.txt).

## Captures and performance

The [sheets](SHEETS.md) cover 113 scene and mill camera pairs, including three neutral mill views, 137 two-angle comparisons and 20 new separate assemblies from both sides. The review also includes 128 placed detail views, 20 supplemental site details, ten dusk views and 20 HUD walk views. The close camera is a diagnostic view, sometimes below normal eye height to inspect ground contact. The approach, interior and walk images provide the gameplay check.

Main comparison settings were Godot 4.7.2 Forward+ Vulkan on Intel Iris Xe, 1280 × 720 at 100% scale, High, 65° vertical FOV, vsync off, clear 09:30, northwest insertion and fixed population. PSX, blocky upscaling, grain, dithering, scanlines and sharpening were disabled on both sides. The code waits 190 rendered frames then samples 150 before readback. Timings are in milliseconds. CPU and GPU are viewport render measurements. Calls and primitives are last-frame monitors. Video and texture estimates use MiB. The close studies, dusk, HUD and neutral views are separate checks.

| Camera | Mean before → after | p95 before → after | Render CPU | Render GPU | Draw calls |
| --- | --- | --- | --- | --- | --- |
| Mill approach | 12.71 → 14.42 | 13.07 → 15.31 | 1.84 → 1.48 | 12.24 → 13.80 | 679 → 731 |
| Conveyor | 15.30 → 16.01 | 15.62 → 16.89 | 2.02 → 1.96 | 14.80 → 15.30 | 681 → 925 |
| Ward | 15.14 → 15.34 | 15.50 → 15.85 | 2.29 → 2.13 | 14.64 → 14.76 | 1,373 → 1,340 |
| Market | 15.89 → 15.50 | 16.27 → 16.43 | 2.61 → 2.70 | 15.46 → 14.79 | 1,469 → 1,583 |
| Northwest forest | 28.81 → 26.87 | 32.19 → 27.75 | 2.01 → 2.14 | 28.06 → 26.18 | 1,036 → 1,124 |
| East gate | 24.26 → 37.42 | 25.27 → 57.62 | 1.57 → 1.50 | 23.68 → 21.77 | 593 → 675 |

Across [all 30 paired views](performance.csv), 23 had a higher mean frame time. The median of per-camera p95 values rose from 20.61 to 21.52 ms. Peak reported video memory rose from 532 to 573 MiB and peak texture use from 369 to 382 MiB. Time from review setup to raid start was 17.63 → 23.47 s in the 26-view run and 43.35 → 18.54 s in the second run. These figures include streaming, cache state and contention. They use a different startup path from the staged headless deployment test.

The [original main](before/profile.txt), [dense](before/dense.txt), [revised main](after/profile.txt) and [dense](after/dense.txt) runs were single sequences on a shared workstation. The first dense run overlapped other work and the east stand had a 367 ms maximum frame. The revised measurements ran serially within this review. Unrelated processes were still active. A [four-camera repeat](after/repeat.txt) measured 17.21 ms at the line, 16.16 at intake, 15.08 at the east street and 22.31 at the east gate. The repeat did not reproduce the gate spike. Both samples are retained. No overall speedup or locked frame rate is established.

The site census counts 589,677 → 1,593,096 full-detail triangles, including repeated copies, and 1,858 → 2,066 surface submissions before visibility tests. These totals exclude the streamed forest. The three new GLBs occupy 20,727,400 bytes in total. Import LODs, shadow meshes, material batches, repeated mesh instances and near-only visibility limit per-frame use. The streamed trees keep their far variants and share index LODs that omit fine roots and twigs. The northwest sample went from 1,586,268 to 776,026 rendered primitives while increasing draw calls. The [barn check](after/barn.txt) followed the last straw material change. The 30-camera series predates those three 768² maps. The three final barn views averaged 13.64–13.93 ms and peaked at 580 MiB video and 383 MiB texture memory.

## Remaining work

The manifest keeps six rows open. Each failed criterion includes the next check or edit. The open work is concentrated in these areas.

| Affected rows | Finding and next check |
| --- | --- |
| [Flattened grass](near/flattened_grass_patch.jpg) and [sedge](after/object_ground_0_0.jpg) | Only scattered tips resolve through the gravel. Conform individual blade bases and check the sedge planes at grazing angles under the forest budget. |
| [Far broadleaf](after/object_tree_4_1_0.jpg) | The reduced crown loses volume. Refit the far coverage and check the transition while moving along the water. |
| `cove_building.gd/_weather` | Regrowth obscures some foundation courses. Confirm the runoff and moss contact at each exposed footing type. |
| [Roller line](after/line.jpg) and [intake](after/intake.jpg) | The line adds 244 draws in the primary sample. The intake exceeded 16.67 ms in one of two runs. Test draw consolidation on small metal groups and separate the shadow cost of the parked vehicles and ward before approving the budget. |

The review did not exercise every tile, seasonal or weather combination, moving transition, arbitrary AI pursuit, occlusion or hit test. A separate populated run showed physics warnings on actor hitboxes. The unpopulated art captures cannot clear those warnings or establish navigation behaviour under combat load. Cold deployment across other hardware, export builds and all combinations of unrelated in-progress gameplay changes remain unverified. The review does not confer project-wide asset approval.

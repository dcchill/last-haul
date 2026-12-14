> Historical reference only. Use the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Everglades audit

Audit date: **2026-12-07**. Consolidation only; no terrain, layout, asset or
encounter edits. Evidence combines scene/source inspection, the existing real-raid
QA harness, automated suites and runtime renders. Play-quality judgments below
remain provisional until a person walks the route.

## Existing map

Blackwater Everglades is a Gulf-coast fishing camp with cold storage, camp
buildings, lodge, ranger aid post, ruined shacks, tidal channels, boats and roads.
Runtime bounds are `Rect2(-212.9, -187.5, 425.8, 375.0)`; north is -Z. There are
five insertion ids, two highway extraction sites and a conditional southeast
airboat extraction. Arriving at a highway end seals that exit. Channels can be
swum; infected use bridges/fords rather than deep water. Hard frost and snowstorm
are banned by the coastal condition roller.

The repository contains **19 Everglades scenes and 56 `.res` mesh resources**.
District scenes separate ground, terrain, vegetation, structures, dressing and
markers. The runtime QA snapshot reports **12 buildings, 63 rooms, 804 pieces,
87 doors, 51 combat spaces and 25,854 navigation polygons**. Scene/node counts
are authoring inventory, not draw calls or unique asset counts.

Buildings: cold store, bait marina, cook shack, family cabin, bunkhouse, boat
shed, Gulf Lodge, ranger station, and the net-shed, smokehouse, roadside and
pier-tip wrecks. Preserve all as the foundation.

## Representative evidence

- [Annotated runtime overview](everglades_baseline/annotated_overview.svg): POIs,
  existing bridges/exits, runtime bounds and proposed benchmark rectangle.
- [Unannotated overview](everglades_baseline/plan_overview.png) and
  [marina aerial](everglades_baseline/plan_marina.png).
- [Interior cutaway](everglades_baseline/plan_marina_interior.png): space and prop
  arrangement only. The harness clips walls/ceilings and produces black section
  artifacts; these are not evidence of broken walls in gameplay.
- [Cook Shack / marina approach](everglades_baseline/marina_approach.png),
  [marina exterior](everglades_baseline/marina_front.png) and
  [store interior](everglades_baseline/marina_store.png): real raid, player-height
  camera frozen for reproducibility; screen treatment off, flashlight in store.
  Enemies remain live: exterior/store captures include contact and damage HUD
  overlays. They establish gameplay context, not clean material review images.
- [Machine-readable QA report](everglades_baseline/qa_report.json) and
  [human-readable findings](everglades_baseline/qa_report.md).

Plan views disable fog, raise ambient light and use a top-down camera; they are
not a lighting approval. Captures use raid 1 / Everglades conditions through
`tests/screenshot.gd` with `LH_ZONE=everglades`. The approach view uses
`raid:-75,0.05,-98,-20,0,FpX`; marina exterior uses
`raid:-28,0.05,-103,50,0,FpX`; store uses
`raid:-57.5,0.05,-118.6,0,0,FpfX`. The y coordinate is the player's feet;
the existing player rig supplies eye height.

## Classification

Retain = preserve the foundation; Refine = local improvement; Rework = focused
production change; Replace = a proven unsuitable element; Missing = absent work
or evidence. No whole-map replacement is warranted by this audit.

| Area/system | Class | Evidence and opportunity |
|---|---|---|
| Geography and POIs | **Retain** | Channels, island, road spine and settlements give distinct regions and multiple route choices. No terrain/layout replacement |
| Terrain quality | **Refine** | Existing river/bank meshes and ground function; aerial shows broad simple ground and sharp land/sand transitions. Improve local shoreline blending and elevation detail in the benchmark only |
| Map boundaries | **Refine** | Runtime bounds and surrounding terrain/tree dressing exist. A complete player boundary sweep and escape-proofing review remain unmeasured |
| Architectural shells | **Refine** | Twelve buildings already define a readable settlement/industrial mix; simple facades, boarded openings and broad roof planes need local depth and believable coastal wear |
| Building interiors | **Rework** | Real rooms, props, doors, loot and lights exist. Prioritize material response, ceiling/wall finish and consistent storytelling in the marina rather than rebuilding all shells |
| Environmental density | **Refine** | Foliage and props populate the map; broad ground and repeated scatter dominate the overview. Group detail around use, access and water, keeping navigation clear |
| Vegetation | **Refine** | Palm-only identity plus marsh/shore vegetation is established. Improve silhouettes, transitions, placement and material consistency; do not add a speculative vegetation catalog |
| Water | **Retain / Refine** | Channels, wading, swimming and nav carving are implemented. Refine shoreline contact, wetness and water/foliage response; retain crossing geography |
| Traversal | **Retain** | Seven authored bridge/ford routes, island access and insertion/extraction rules have dedicated tests; keep their clearance when refining geometry |
| Combat opportunities | **Retain / Refine** | QA identifies 51 combat spaces; room and outdoor spawns use shared infected/scav systems. Human play must judge encounter pacing and meaningful choices |
| Cover distribution | **Refine** | Shelves, vehicles, wrecks and buildings provide existing cover; test entrance exposure and shore crossings at player height before moving anything |
| Sightlines | **Refine** | Roads and water contrast with interiors and vegetation. Validate ranged visibility under fog/dusk and silhouettes through palms; overhead alone cannot prove combat balance |
| Environmental storytelling | **Refine** | Marina evacuation stock, abandoned loading, interrupted meals and ranger aid-post stories are authored. Make arrangements and wear communicate those stories consistently |
| Lighting | **Rework** | Shared overcast sky, district grading and practicals exist. Player-height baseline is dim and muted; integrate v3 material/light treatment as one coherent bounded slice |
| Atmosphere | **Retain / Refine** | Coastal fog and subdued sky carry identity. Preserve humidity/abandonment while improving readability; do not replace the weather system |
| Asset consistency | **Rework** | Map still uses the older look while migrated PBR/kit references exist elsewhere. Apply one consistent v3 treatment to the benchmark before scaling |
| Loot | **Retain / Refine** | Runtime capture reports 120 containers; shared tables work. Map-specific loot tables are not built per the brief; assess whether the slice actually needs them |
| Extraction readiness | **Retain / Refine** | Two highway ends and conditional airboat have countdown/noise rules and insertion restrictions. Maintain real-raid extraction/death/MIA regression coverage |
| Weather and temperature | **Retain** | Coastal climate exclusions and shared thermal integration exist; validate indoor/outdoor transitions and equipment pressure on the benchmark route |
| Environmental audio | **Refine** | Shared Sfx and noise/encounter systems exist. A focused human listening pass for shoreline, structure and extraction cues is still needed |
| Technical performance | **Refine** | Batching, ranges, probe caps and tiled nav exist. Capture below is diagnostic only; profile a repeatable route on target hardware before making budget claims |
| Boat driving / wildlife / new map enemies | **Missing, deferred** | Explicitly not built in the River Map brief; not required for this consolidation or a first extraction slice |
| Approved polished exterior benchmark | **Missing** | Selected marina is a candidate, not approved production quality. E1 creates the first representative finished zone |
| Replacement candidates | **None established** | Do not replace a terrain/layout/system without evidence that a local refinement cannot solve its problem |

## Measured findings and limits

The all-checks QA run (`nav,approaches,geometry,repetition`) launched a real raid
in **8.064 s** and reported **one error, no warnings, no waivers**:
`Dressing/Mooring/Airboat` at approximately (136.24, -0.5, 130.82) had no solid
support within 1.88 m below it. This may be the support checker treating a floating
boat as unsupported; verify its visible waterline and collision before fixing it
or adding a justified waiver. No waiver was added here. The QA process returned
exit 0 despite the reported error, so its exit code alone is not a clean bill.

The final approach render printed **43 fps, 650 draw calls, 807,456 primitives,
10,009 nodes, 120 containers and 55 spawn points**, with 22 infected and two
highway exits in that raid. This is a short diagnostic sample on this machine,
while other validation was running; it is not a stable frame-time benchmark or
minimum-GPU result. The exterior/store samples were 29/28 fps, 1,475/525 draw
calls and 1,066,527/599,738 primitives respectively. Compare against
[performance standards](ArtDirection/PERFORMANCE_STANDARDS.md) on a measured route.

Engine logs also report nav voxel rounding/edge synchronization and resource/RID
cleanup warnings. Do not silently reconfigure navigation or lighting to suppress
them during a preparation milestone. Preserve them as follow-up evidence.

## Validation results

Commands use the repository's Godot 4.7.2 console executable. Retained evidence:
[validation excerpts](everglades_baseline/validation.txt).

| Executed check | Result |
|---|---|
| `--headless --path . --script res://tests/check_compile.gd` | 276 scripts, zero compile failures after refreshing the class cache |
| `--headless --path . --editor --quit` | Editor filesystem and layout initialize, exit 0; no script errors on final run |
| `--headless --path . --quit-after 5` | Main project starts, exit 0; resource cleanup warnings remain |
| `LH_SUITES=map_availability` with `res://tests/test_runner.tscn` | 20 checks, zero failures: sole visible map, stale selection, unknown/missing ids, blocked frozen deployment without incrementing the profile counter, all four preserved scenes instantiate |
| Final `LH_SUITES=loop,map_availability` | 40 checks, zero failures, no script errors: real menu/hub → Everglades raid → extraction, trade/treatment, death, persistence and MIA; availability suite also passes after the real screen lifecycle |
| `LH_SUITES=raid,inventory,profile,loop,map_scene,map_availability,water,everglades,terminal` | 11,309 checks, two failures: existing Perimeter scavenger expectations (13 spawned/authored versus 10 expected) in `test_raid.test_raid_builds_and_navigates` and `test_map_scene.test_every_piece_is_configured`. No map/encounter data was changed. Combined run also logged script errors; see below |
| Final isolated `LH_SUITES=everglades,terminal` | 1086 checks, zero failures; no script errors. Checks include climate/insertion rules, crossings, extraction reachability, swimming/wading, Terminal routes and spawns |
| All-checks Everglades map QA | Real raid loads; one unresolved airboat-support finding. Report inspected despite process exit 0 |
| Runtime captures | Overview, aerial, cutaway and three player-height views generated and inspected |
| `git diff --check`; map/shared asset diff | Whitespace check passes; scenes/maps, scripts/world and tools/maps unchanged; no asset removal by this task |

The initial class-cache refresh encountered missing class registrations and an
intermediate constant-expression error while code was being edited. Final compile
and editor checks supersede those diagnostics. The initial combined test run also
found a stale `Game.main` restoration in the new test; the test now checks instance
validity, and the final loop-plus-availability run verifies that correction.

Water tests in the combined run logged `Runner._perceive` calling
`hostile_targets_for` on a freed raid. The existing `Bed.free_all()` frees its
raid before its agent-owning bed leaves the tree; this is a test teardown
dependency to fix separately, not evidence of clean water-test execution. Engine
cleanup and navigation warnings remain. No full repository suite, human playtest,
complete boundary sweep or target-hardware performance certification is claimed.

## Recommended next goal

Produce **E1: Bait & Tackle Marina benchmark**, with the fixed production boundary
and evidence gates in [GOLD_STANDARD_ZONE.md](GOLD_STANDARD_ZONE.md). Retain the
map foundation, solve the visible local material/light/shoreline issues, and
review one playable route before scaling assets or resuming any frozen map.

# Bunker art validation

2026-12-07. Read with [implementation/materials](ARCHITECTURAL_ART.md) and
[screenshots](ART_SCREENSHOTS.md).

## Checks and results

| Check | Result |
|---|---|
| Baseline bunker tests | 424 checks, 0 failures |
| Fresh baseline rendered walk | 138 checkpoints, 795.14 m, no traversal or capture failures |
| Final compile | 278 scripts, 0 failures |
| Final focused suites: bunker, arch, arch_pro, kit, map_availability | **6,096 checks, 0 failures** |
| Final rendered continuous route | **134 checkpoints, 765.45 m, 14,991 physics ticks / 249.85 simulated seconds**, no traversal or capture failures |
| Visual review | Both floors, all eight empty shop interiors and frontages, hall, stairs, quarters and surface entrance reviewed in rendered Player-camera views |
| Source asset catalog | 130 rows, 0 errors; 2 existing under-review warnings outside this task |
| General look checker, baseline → final | 152 → 1 errors; 214 → 279 warnings, explained below |

The focused suite checks the footprint and room order, floor support, atrium
opening, continuous guardrail collision, roof underside, sealed reserved doors,
actual Player/Jolt traversal, usable quarters, saved materials, visible light
fixtures, distance fades, shadow budget, shopfront presence and expansion seals.
Removing the three expansion visits and the redundant internal return accounts
for the route's four fewer checkpoints. It does not skip any currently accessible
room. All original planning markers are retained.

The full `raid,layouts,map_scene,kit,arch,arch_pro,bunker` run recorded 14,570
checks and four failures. One was the material-family count, corrected from 16
to 17 for the added brick family and rechecked in the clean focused run. Three
failures remain outside bunker content:

- `test_raid.test_raid_builds_and_navigates`: Perimeter has 13 authored scavenger
  spawns against the test's expected 10.
- `test_map_scene.test_every_piece_is_configured`: the same Perimeter spawn count.
- `test_layouts.test_loot_is_reachable`: 24 unreachable Eidolon containers.

Those suites **do not pass cleanly**. Their maps were not changed or regenerated.
This task does not claim to fix them. The changed bunker is not part of those
raid scenes. See [broad suite log](art_evidence/bunker_art_final_tests.log) and
[focused final log](art_evidence/bunker_targeted_final.log).

## QA applicability and explicit exceptions

The skill's raid QA harness constructs registered raid zones and inspects MapPiece
rooms and NPC navigation. The bunker is an isolated ordinary-node Arch scene with
no raid registration, spawns or navigation mesh. Running that harness against a
Perimeter rectangle would not test the bunker. Its area-specific substitute here
is the existing bunker suite plus the actual-controller rendered route and
inspection. NPC pathfinding and combat approaches are not claimed or required.

The unchanged look checker is deliberately **not reported as green**:

- **One existing WorldEnvironment error:** this standalone scene owns its local
  environment, as its greybox already did. It is outside ZoneGrade, and the brief
  explicitly requires other maps' lighting to remain unchanged.
- **272 ordinary-mesh warnings:** these are editable baked Arch/kit meshes with
  actual surface materials, rather than the raid-specific `map_mesh.gd` resolver.
  Attaching that resolver would replace deliberately assigned surfaces. The 144
  original mesh warnings grow with the architectural details; batching contains
  the repeated services.
- **Five light-energy warnings:** hall spots use energy 3.2 to illuminate an 8 m
  high space. The checker's 2.0 ceiling describes legacy indoor omnis. The spots
  have visible suspended fittings and measured short-range cones.
- **Two shadow warnings:** selected hall spots intentionally shape architectural
  depth. Two is below the four-shadowed-practical budget.

All 151 baseline embedded-material/material-override errors are removed. Every
new decal follows the shared texture, cull-mask, alpha and distance-fade rules.
No checker, test threshold, map or baseline was changed to conceal a finding.
The material-family expectation is the necessary explicit addition of brick.

## Visual iterations

1. A northern hall/materials-frontage benchmark established real-scale brick,
   concrete/steel contrast, modest normals and warm practicals. Review revealed
   placeholder collision and the draw cost of separate service segments.
2. The full pass removed all shop planning boxes and collision, batched service
   geometry by floor, externalised material resources, and gave each shop a trim,
   header and signage treatment. First-person review found insufficient warm
   light on the hall floor; suspended downward spots replaced high ceiling omnis.
3. Final inspection confirmed walking-line readability without a flashlight and
   with screen effects off. Surface-door lettering was moved above its stiffener.
   A stationary-camera interpolation reset made close frontage captures reliable.

Two interior reflection probes add a shutdown diagnostic: 7 Texture RIDs leaked
on rendered harness exit. The previous 32 ObjectDB instances / 3 resources remain
in the player harness, and 18 / 3 in compile/build. These are recorded rather than
claimed fixed; no scene parse or runtime script errors occurred in the final runs.
Existing architecture negative-input tests deliberately log `unknown component
nonsense`; kit tests also log navigation voxel/edge warnings. They pass their
assertions and do not introduce bunker NPC navigation.

## Performance

See the comparison table below and the retained
[baseline](art_evidence/performance_before.json) /
[final](art_evidence/performance_after.json) samples. Both use Windows/Vulkan
Forward+, Intel Iris Xe, a 1280 × 720 viewport, render scale 1.0, normal screen
treatment and the same five stationary views. Our comparison runs are sequential,
without `--fixed-fps`; other machine activity was not controlled. Each view warms for 30 frames and
samples 45 frame intervals. Draw calls/primitives include relevant render passes.

| View | Before median ms | After median / p95 ms | Draw calls before / after | Final primitives |
|---|---:|---:|---:|---:|
| HallEntrance | 3.21 | 9.17 / 10.98 | 179 / 337 | 126,080 |
| Materials_Hall | 3.05 | 8.45 / 9.65 | 249 / 480 | 131,292 |
| StartingRoom | 3.51 | 6.85 / 8.21 | 93 / 90 | 8,634 |
| SurfaceReturn | 2.22 | 5.84 / 7.29 | 83 / 93 | 7,134 |
| UpperBalcony | 3.22 | 8.56 / 9.91 | 175 / 356 | 130,074 |

These are short local frame-interval samples, not a sustained GPU benchmark or
minimum-hardware certification. The textured, lit scene costs more than the bare
greybox; that increase is shown explicitly. Draw calls and primitives stay below
the proposed 2,500 / 3.5 million budgets. An earlier balcony sample measured
14.54 ms median / 24.15 ms p95 on this integrated GPU; the final repeat above was
faster. This variability is why a longer target-hardware run is still needed
before shipping, especially after furnishing. Short samples do not certify 60 fps.

No minimum-spec GTX 1660/RX 5600 run, VRAM measurement, lightmap bake, multiplayer
load test or human-operated walkthrough was performed. The automated route does
not prove every possible capsule/collision edge case. Owner review is still needed
for perceived scale, warmth and atmosphere. Detailed furnishing and gameplay are
intentionally deferred.

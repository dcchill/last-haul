# Building and checking the wharf parcel

[Review status](README.md) · [Gallery](index.html) · [Survey replay](Survey.md) · [Planning inputs](Programs.md) · [Source and licence audit](Sources.md)

## Reproduce without changing the installed lot

Use an imported checkout. The measurements used Linux, Python 3.13 with GeoWorld dependencies, Blender 5.3.1, Fontconfig with Liberation Serif and Sans Bold, and Godot 4.7.2 Flathub. Run at the repository root. For a native engine set the environment variable `GODOT` to its executable for the rehearsal and lifecycle tools.

```sh
python -m tools.architecture.puas.check
python -m tools.architecture.puas.rehearse
python -m tools.architecture.puas.rehearse --variant --capture
python -m tools.architecture.puas.lifecycle
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m unittest \
  tools.architecture.puas.test_boundary tools.architecture.puas.test_plan \
  tools.architecture.puas.test_furnish tools.architecture.puas.test_allocation \
  tools.architecture.puas.test_frontage tools.architecture.puas.test_check -v
python tools/architecture/verify.py
python tools/architecture/verify.py --phase2-from 0cb14b49
```

[Rehearsal](../../../tools/architecture/puas/rehearse.py) uses a temporary project, symlinks, and the existing import cache. It imports only the study GLB before linking shared runtime assets. It prints the retained proof directory under `.godot`. The base rehearsal checks the GLB, sorted plan and assembly against the installed bytes, then bakes fresh dependencies and walks the building. The four-bay rehearsal sets the staff door center to 1.83 m from the axis instead of 2.25 m. It compiles 35 openings, builds a different collision mesh and [walks it](variant/walk.txt). It keeps the same ID for the same design site. Neither run overwrites the original recipe or installed parcel. Multithreaded export varied six tangent components by about 0.0001. Using one Blender thread produced identical bytes on this machine. Recheck on a different toolchain.

## Author and install an iteration

1. Keep the [survey and placement](Survey.md) bound to the imported road IDs, raster transform and existing neighbors. Supply real lots and feature paths to the boundary checker. Re-screen and revise affected [program entries](../../../data/puas/richmond/program.json) whenever the pinned map changes. Never substitute a fixture ID for a real lot.
2. Edit [the input](../../../data/puas/wharf.json) under version control. Every override needs a value and reason. The [plan](../../../tools/architecture/puas/plan.py) accepts three or four upper bays and a staff entrance that clears neighboring fixtures. Check the extents, elevations, declared room links and swings. The [fitting rules](../../../tools/architecture/puas/furnish.py) recompute stock and real search stances from the same rooms. Inspect rejection messages for the offending key. The scene refuses stale compiler inputs, manifest and GLB hashes.
3. Run the following to **replace the installed review output** after preserving its last working revision. The editor import step scans the project. Review unrelated local edits before running it. Existing survey, allocation and shared GLBs are inputs only.

```sh
blender --background --factory-startup --threads 1 --python-exit-code 1 \
  --python tools/architecture/puas/build.py
flatpak run org.godotengine.Godot --headless --path . --import
flatpak run org.godotengine.Godot --headless --path . res://scenes/puas/wharf.tscn -- puas-bake
flatpak run org.godotengine.Godot --headless --path . --script res://tests/check_compile.gd
```

4. Retest the route, regenerate the matched evidence, inspect before replacing the captures, then run the verifier. For rollback restore the recipe, compiler, [parcel outputs](../../../assets/puas/), [PEDS resource and receipt](../../../addons/peds/examples/), [local scripts](../../../scripts/world/puas/) and corresponding review record from the same working revision. Reimport. Removing the opt-in launch from use requires no save conversion.
5. Each new family needs a versioned program, licensed inputs, geometry and fixture rules, footprint and access validation, matched proof and a new review disposition. Use the same plan for geometry, collisions, nav, FIELD OS and searches. Check [signatures](../../../tools/architecture/puas/review.py) against unchanged neighbors and both pilot groups. Stable IDs for a building, room, door or search should survive a trim or seed change. For a real rename, preserve an explicit old-to-new mapping and test old and new saves before enabling the new ID. No city save migration exists yet.
6. Only the partial review recipe is enabled. An additional class must pass its room reachability graph and its actual runtime states. A conditional doorway needs a real registered prerequisite, obtainable before the gate, with persistence, denial, unlock, reentry and safe exit tested. The planning sheet labels are questions for design review. They cannot open doors.

## Godot evidence

```sh
scene=res://scenes/puas/wharf.tscn
for tier in puas-detail puas-low puas-off
do
  flatpak run org.godotengine.Godot --headless --path . --fixed-fps 60 "$scene" -- puas-test "$tier"
done
mkdir -p .godot/wharf-route
flatpak run org.godotengine.Godot --path . --fixed-fps 60 --disable-vsync --resolution 1920x1080 \
  "$scene" -- puas-test puas-detail "puas-route=$PWD/.godot/wharf-route"
flatpak run org.godotengine.Godot --path . --disable-vsync --resolution 1920x1080 --audio-driver Dummy \
  "$scene" -- puas-capture res://.godot/wharf-study puas-detail
flatpak run org.godotengine.Godot --path . --disable-vsync --resolution 1920x1080 --audio-driver Dummy \
  "$scene" -- puas-capture res://.godot/wharf-benchmark puas-detail bench front threshold rear sales roof
```

The [capture tool](../../../scripts/world/puas/capture.gd) uses a HUD-free inspection camera. For the other image sets repeat the study command in fresh directories with `dusk front threshold sales receiving office delivery` and `night front threshold sales receiving office delivery rear` after the tier. Retain the matching `frames.json`. Compare each view at full size. For the benchmarks replace `puas-detail` with `puas-off` at High or `puas-low low` for Low. The review refuses to start inside an active raid. The real [walk](../../../scripts/world/puas/walk.gd) uses the player and normal interaction inputs.

| Verification | Observed result |
|---|---|
| [Generator and geography](results/generator.txt) | 57 tests passed with the local GeoWorld import. Includes geometry, blocked portals, unreachable objectives, changed source data, duplicated designs, unauthorised assets, licence mismatches, allocation drift and stale exports. |
| [Architecture verifier](results/architecture.txt) | The ordinary command passed the Richmond checks and stopped on the absent historical Phase 2 file `before/perimeter.json`. The supported historical option filled 3,351 missing files in a temporary directory and passed with 529 coverage rows. [31 existing unit tests](results/replay.txt) also passed in that historical context. |
| [Scripts](results/compile.txt) and [lifecycle](results/lifecycle.txt) | 768 scripts compiled. Seven isolated Linux tests cover abandonment, window closure, unload, hinge pause, duplicate admission, invalid bounds and missing bindings. A prior exit could leak the detached parcel or clear an unrelated raid. The runtime now checks ownership, tears down the scratch save and restores the prior profile. |
| [Three headless tiers](results/modes.txt) and [Vulkan](results/gpu.txt) | 696 assertions per tier and 710 graphical. Walked 104.5 m. A test actor initially fouled the returning delivery door. Moved the stop clear and retested both swings. Linked office route opens at 95°. Closing the rear link changes the route from 1.90 to 36.63 m. |
| Navigation | Initial bake admitted high surfaces on furniture, steps and the van. Projected obstructions removed 29 stray high vertices. Pruned two isolated strips. Tested 147 vertices, 177 polygons, and 198 graded rays and paths. Nav synchronization measured 1–2 ms headless and 54 ms in Vulkan. |
| Economy and state | The three searches yielded three stacks in total at seed 175011. Reopening each in third person created no stock. Tested FIELD OS plan installation, a single patrol, test extraction, reload and replay protection. The cabinet heading truncates and the stowed rifle can separate from the pack in the existing third-person view. Keep both UI and fit reviews open. |
| Wider checks | [Asset catalogue](results/catalog.txt) returned zero errors and 16 warnings. [Shared finish check](results/finishes.txt) reported seven failures among 26,331 checks for Redline cap, wrap, gloves and Rook ammunition. No changes to these assets. Linux lacks compatible builds of the latency upscaler and native scav extension. These startup diagnostics persist. Native population stress and Windows are unverified. |

## Timings

Godot 4.7.2 editor executable in game mode, Linux, i7-14700K, RTX 4090, Forward+ Vulkan, 1920 × 1080 window, VSync disabled, clear 15.45 h, SDFGI off. Capture driver uses dummy audio. Five fixed cameras in a deployed lot with the player hidden and no patrols. Each warmed for 190 frames then sampled 600 post-draw intervals. Renderer CPU and GPU counters overlap. Frame percentiles below are per view, rounded to hundredths of a millisecond.

| [High with PEDS](results/on.json) | Mean | P95 | P99 | CPU render | GPU | Draw calls |
|---|---:|---:|---:|---:|---:|---:|
| Front | 3.00 | 4.01 | 4.74 | 1.62 | 2.01 | 3,708 |
| Threshold | 3.47 | 4.32 | 4.96 | 1.83 | 2.88 | 4,037 |
| Sales | 3.05 | 3.83 | 4.35 | 1.59 | 2.58 | 3,641 |
| Rear | 2.30 | 3.18 | 3.56 | 1.25 | 1.92 | 3,767 |
| Roof | 2.22 | 3.07 | 3.30 | 1.21 | 1.65 | 3,456 |

High averaged 2.81 ms across 3,000 frames, roughly 356 FPS over 8.43 s of samples. Longest interval 11.68 ms. Maximum observed video allocation 1,092 MiB, engine heap 563 MiB. Process start to the capture harness was 6.99 s. [High without PEDS](results/off.json) averaged 2.65 ms. [Low with reduced PEDS](results/low.json) used 0.67 scale and averaged 2.63 ms with one 22.95 ms sales interval. The isolated assets and PEDS bundle occupy about 11.7 MiB excluding common assets and imported caches.

Against [initial shadow costs](results/unscreened.json), [per-panel occluders](results/per_panel.json) and [combined occlusion](results/combined.json) saved too little work on one building. Both slowed the trial, with the per-panel run also using verbose logging. Neither was retained. Instead the small grocery goods and price slips use the shelf contact map without additional shadow passes. Matched draw calls fell from 22,040 to 18,609 summed over five views. Lighting, shelf geometry, contents and global quality settings remain intact. An intermittent capture shutdown warning traced to a playing thermal rain loop. Freeing the inspection raid before exit cleared it on all six final runs.

These figures cannot establish a city budget. Cold-cache and sustained memory, animated traversal, full AI load, close building groups, day-cycle weather, occlusion across lots, skyline transitions, streaming and lower-end hardware remain unmeasured. Profile the first connected streets before accepting a density target.

## Connected district

Use the [downtown procedure](Downtown.md) for the multi-building deployment. The [district record](downtown/reviews/51/README.md) covers contacts, barriers, access, weather and the loaded route. The single-wharf checks above give no coverage for those sites.

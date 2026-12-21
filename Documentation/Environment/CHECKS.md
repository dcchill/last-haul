# Review, reproduction and rollback

Use [the captured test output](checks.txt), [the regional viewer](index.html) and the separate [Badlands](Badlands/README.md), [Woodlands](Woodlands/README.md) and [workplace](Interiors/README.md) reviews together. The capture harness builds live scenes with an isolated profile. The compiled revision, previous working tree and historical evidence are different inputs.

## Results

| Check | Outcome and unresolved conditions |
|---|---|
| Compile | 674 scripts, zero failures. |
| Historical register | 528 records across eight maps, 74 ancillary structures, 178 scene entries, 1,775 historical pairs and 4,812 historical frames. Fifteen architecture tests passed against the archive-assisted tree. The strict local check still stops on missing evidence. |
| Placement and economy | The room probe reported 883 Perimeter, 18 Terminal, 128 Eidolon and 126 Everglades rooms with zero failures. The allocation run checked 7,840 rolls with zero failures. Every recorded item list and search coordinate matches before and after. |
| Regional clearance | 1,232 checks, zero failures. Both lane strokes, nine apron approaches and opening cuts for both wall axes and signs. The first headless probe ran at a distant spawn with no terrain collision tile loaded at Main Street. The corrected probe streams nearby ground and plants before testing. This is a collision sample with a 1.78 m tall, 0.32 m radius capsule. |
| Badlands | [971 wash and round-trip checks](Badlands/checks/walk.txt) on the final welded data, 1,718 regional proof checks, 453 expedition checks across four journeys. The final bake removed 12 zero-area triangles. See the [regional checks](Badlands/README.md). Basins are fixed per raid. The new hiking lines are outside the AI navigation graph. |
| Woodlands | [80 feature checks](Woodlands/lanes.txt), including the 227 m shop loop and 539 m rainy walk, chart, fords, cabin receiver and exploration contract. A Vulkan device loss occurred during one grass streaming run. The repeat passed. Reproduction and lower-hardware coverage remain open. |
| Interiors | Whiteout navigation, 332 searches and weather extraction, Everglades movable drawers, transfer, ground pickups, extraction and reload, and 134 bunker walkthrough stops. [Results and caveats](Interiors/checks.txt). |
| Co-op | Both peers passed raid and trade on Badlands and Everglades. The Badlands repeat also compared all eight water surface elevations to the millimetre. Both peers reported the 300 mm stage and identical levels, along with matching household inventory. Cooperative traversal of the new paths and exhaustive paired searches remain open. |
| Events | 247 checks and zero failures across the Badlands encounter and world event suites. The roll log includes a Woodlands camp, Everglades horizon and Whiteout transmission. Ambient birds, crickets, stream and drip cues use existing audio systems. Static shop and kitchen dressing makes no assertion about a live squad. Animal behavior and wider simulation-driven traces remain open. |
| Broad gameplay run | 26,957 checks and four failures. Badlands staged deployment exceeded 30 seconds under concurrent load. Wet braking returned 24.2 m against 23.2 m. The two checks passed together in a separate run of 1,236 checks. The squad target and brute charge failures recurred on both the original and revised scripts, two of twenty in each focused run. They remain unresolved. |
| Broad art run | 70,855 checks and nine failures. Weapon and infected mesh adaptation failed, Redline cap, wrap and glove sewing and wear data were absent, and Rook ammo lacked wear data. The narrower repeat also included the shared chair distance-fade failure. Both builds returned the same ten failures in 1,343 checks. No shared equipment assets were changed for this review. |
| Shutdown and timing | Both survey runs reported seven texture RIDs at shutdown. The isolated availability run reported 28 ObjectDB instances. The broad run also reported navigation merge and voxel rounding warnings. Streaming stalls and these warnings remain open even where assertions passed. |

## Reproduce

Run from the project root. The commands use `godot` for the Godot 4.7.2 console executable. This Windows checkout used `py -B` for Python 3.13. The regional audit uses Pillow for readback and the remaining verification code uses the standard library.

```powershell
godot --headless --path . --script res://tests/check_compile.gd
godot --headless --path . res://tools/environment/clearance.tscn
godot --headless --path . res://tools/architecture/allocations.tscn
godot --headless --path . res://tools/architecture/placements.tscn -- perimeter terminal eidolon everglades
godot --headless --path . res://tools/maps/badlands/wash_check.tscn -- walk
godot --headless --path . res://tools/environment/interiors/searches.tscn
py -B tests/coop/run.py --godot godot 2 --raid --trade --badlands
py -B tests/coop/run.py --godot godot 2 --raid --trade
py -B tools/architecture/verify.py
py -B tools/environment/audit.py
```

The checkout was already missing 3,351 files under `Documentation/Architecture/phase2`, starting with `before/perimeter.json`. The remaining ZIP does not cover that history. The strict verifier and the corresponding test therefore fail with the current disk-only input. The optional mode below uses the named Git tree in a temporary directory and fills absent files only. Live files take precedence. All normal comparisons and the historical capture index still run. The archived check leaves deleted working-tree files alone.

```powershell
py -B tools/architecture/verify.py --phase2-from 0cb14b49406924258f1ffa4bea42949f06176552
py -B tools/environment/audit.py --recorded-scope
```

The strict environment audit checks the full runtime diff. After unrelated edits appear, `--recorded-scope` checks the original receipt and prints outside edits. It cannot establish a fresh global freeze. Do not update evidence to absorb unrelated changes. The [source receipt](runtime.csv) predates the concurrent optics edits. The original script comparison used a separate temporary tree of the pinned scripts, shaders and tests with the same imported assets and the new capture tools. It did not replace the working tree.

For additional captures use a fresh review folder and retain the earlier evidence. The location after `--` is relative to `Documentation/Architecture`. The following names are examples for a new batch.

```powershell
godot --path . --disable-vsync res://tools/architecture/survey.tscn -- ../Environment/recheck photos extended perimeter terminal eidolon woodlands whiteout everglades badlands
godot --path . --disable-vsync res://tools/environment/material_review.tscn -- ../Environment/streets photos woodlands badlands lighting lots
godot --path . --disable-vsync res://tools/environment/material_review.tscn -- ../Environment/fixtures photos woodlands badlands detail
godot --path . --disable-vsync res://tools/environment/material_review.tscn -- ../Environment/walls photos woodlands badlands close
godot --path . --disable-vsync res://tools/environment/material_review.tscn -- ../Environment/diffuse photos badlands overcast
godot --path . --disable-vsync res://tools/environment/material_review.tscn -- ../Environment/bench photos woodlands badlands profile
godot --path . --disable-vsync res://tools/environment/material_review.tscn -- ../Environment/bench_4k photos woodlands badlands profile uhd
```

Run the render jobs serially. The `profile` batch includes the alternate tree-obstructed approaches and water connections. Use `py -B tools/environment/gallery.py` to rebuild the offline viewer from the reviewed folders. The ledger generator accepts `--write` after visual review. Keep the prior register separate from changes in the new columns.

## Rollback and interfaces

There is no save conversion. Preserve external edits and user deletions. Use the [runtime manifest](runtime.csv) to identify individual changes and the [catalog](../../tools/architecture/catalog.json) to find each owner. Revert the caller and its changed implementation together in a dedicated change. Remove a new helper only after its references are gone. Retain review evidence when evaluating a rollback.

1. Restore the previous River Bend palette, shader, street assembly, frame and interior methods together. Remove the local cladding helper after restoring the assembly. The construction cut list and source search schedule have not moved.
2. Revert the wash registration, terrain, sandstone and runtime files as one group with the matching bake and generation tools. The original river and nav delivery are separate. See the [Badlands procedure](Badlands/README.md).
3. Revert the Cove frontage, building and settlement code together to drop the lanes and local finish bindings. Revert backcountry, water dispatch and zone registration with the Woodlands feature tests. Keep the two regional board resources while either map still refers to them.
4. Restore the Whiteout room and finish scripts with the corresponding navigation revision and rebuild its cache. The bunker and Blackwater edits each have a local owner. Follow the [workplace rollback](Interiors/README.md).
5. Re-run compilation, placement, item conservation and protected comparisons. Review any changed records before regenerating the register. Preserve profile, service and quest identifiers.

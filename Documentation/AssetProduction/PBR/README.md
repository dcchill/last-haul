# Last Haul PBR pilot review

The [version 1.1 wear checks](Wear/README.md) cover three assets and the compressed atlas preview. The [original Checkpoint study](Checkpoint/README.md) and the seven pilots below preserve the version 1.0 baseline.

**16 December 2026 · Internal review · All seven jobs require operator review.** The [CLI and handoff guide](../../../tools/asset_pipeline/README.md) covers setup, reruns, Studio, release gates and withdrawal. No live materials, model paths, gameplay logic or saves were replaced. Keep these captures internal until source clearance.

[Compare all pilots](pilots.jpg) · [Five durability states](conditions.jpg) · [Inventory inspection](inventory.png) · [48 copies](stress.png) · [Material swatches](swatches.jpg) · [History anchors](history.jpg) · [Catalog](catalog.json) · [Frame and geometry records](results.json) · [Dry-run counts](discovery.json)

![Original, staged neutral and staged side light](pilots.jpg)

## Captures and cost

Each linked sheet pairs original on the left with staged on the right. Rows show neutral, raking and warmer approach views. Same model instance, framing and lighting within each pair. Captures use Godot 4.7.2 Forward+, Vulkan, Intel Iris Xe, 640 × 480, 2× MSAA, VSync disabled. Orthographic studio framing varies with bounds. The vehicle close-ups target the cabin. The helmet runs in the game project. The other six jobs run against the actual GLBs and imported textures in separate minimal projects, without game autoloads or live material remappers.

Values are before → staged. CPU and GPU are viewport render ms averaged over 100 frames following 12 warmup frames per measurement. Draws and rendered primitives are viewport counters at the end of each block. Texture delta is the renderer's texture memory change in MiB. All pairs retained the same draw and primitive counts. Absolute measurements across projects are not comparable. The [raw report](results.json) includes device, FPS context, p95, p99, worst frame, memory, source hashes, UV warnings and selected bindings.

| Pilot | Maps and size | CPU ms | GPU ms | Draws | Primitives | Texture delta |
|---|---|---:|---:|---:|---:|---:|
| [Steel helmet](helmet_steel.jpg) | Wear 512 | 0.627 → 0.682 | 2.695 → 2.679 | 3 | 2,666 | +1.56 |
| [Roadblock](roadblock.jpg) | Base, normal, ORM 1024 | 0.164 → 0.205 | 0.486 → 1.060 | 7 | 286 | +18.38 |
| [Medical case](medical_case.jpg) | Base, normal, ORM 512 | 0.141 → 0.216 | 0.443 → 0.903 | 10 | 927 | +4.69 |
| [Kestrel paint](kestrel.jpg) | Base, normal, ORM 1024 | 0.185 → 0.347 | 0.850 → 1.366 | 72 | 14,102 | +18.38 |
| [Hunter rig](rig_hunter.jpg) | ORM 512 | 0.099 → 0.160 | 0.385 → 0.731 | 3 | 1,816 | +1.56 |
| [Handlamp](lamp.jpg) | Wear 1024 | 0.110 → 0.118 | 0.476 → 0.908 | 5 | 4,954 | +6.13 |
| [Kestrel glazing](glazing.jpg) | Normal, ORM 512 | 0.271 → 0.227 | 1.338 → 1.035 | 65 | 12,482 | +3.13 |

The largest sampled static increase was 0.574 ms on the barrier. Check tile reuse, shader cost and compression before placing many copies. Lossless test imports cost more than a compressed runtime pack. The manifest byte estimate describes the raw mip chain. It excludes renderer allocations and can be smaller than the measured delta. Background work and driver compilation can affect these short runs. No broad performance approval follows from this test.

## Condition test

![Steel shell at 100, 75, 50, 25 and 0 percent](conditions.jpg)

The actual helmet shell comes from the loot mesh substituted by ItemModels. Its existing shader supplies static wear, edge response, UV2 material codes and normal detail. The additional linear mask uses object-space projection to keep the pattern fixed through rotation and repair. The variant retains the original shader's finish and adds primer, metal and polishing on the rim and crown. All five condition states, recovery to full condition, independent copies, ItemStack JSON serialization, Loadout equip and unequip, transfer to InvGrid, worn model binding, inspection rendering and static restoration ran in the test scene. No live damage, repair, network, raid pickup, save-file migration or persistent profile operation was exercised.

The 48-copy comparison used **2.7994 → 2.8567 GPU ms (+2.05%)**, 0.491 → 0.503 CPU ms, 3 draws, 32,834 primitives and 111,516,032 texture bytes in each block. The mask was already resident during the static block. The difference tests drawing many copies, while the single-model row includes initial mask allocation. The measured increase met the 5% pilot target in this run. The adapter is opt-in and remains disabled in normal gameplay. Hardware targets, real raids and renderer alternatives need separate measurements.

## Art review and outstanding gates

Used the [Station 07 desk](../../Woodlands/station07/after-desk.jpg), [verge](../../Woodlands/station07/after-verge.jpg), [worn goods](../../Loot/wear/goods-pair.jpg) and [worn gear](../../Loot/wear/gear-pair.jpg). See [the checklist](../QUALITY_CHECKLIST.md). Source construction, rough silhouettes and clearances were preserved, including imperfections in the old case and barrier.

* The helmet's first top projection stretched across the rim. Three-axis projection removed the vertical streaks. The largest chips read mainly in inspection. The unchanged shell carries prior wear even at 100%.
* The barrier gained visible aggregate and moisture breakup. Its existing crack and warning strip still look schematic. The case retains readable markings and latches, but mottling across the lid needs a handling-specific pass. Neither prop has a unique contact atlas.
* The lamp's first reveal traced too much of the edge. A higher threshold and lower contribution reduced the bright lines. It still needs a first-person check beside the actual equipment and a side-by-side Parallax review.
* The Kestrel finish is quieter after reducing broad variation. The canopy remains transparent. Check panel joints and cockpit visibility with game lighting, animation and operational effects before adoption.
* The rig retains its authored cloth and webbing. Collapsed UV triangles made normal replacement inappropriate. The roughness-only change is subtle and the imported hardware appears bright. This is loose gear. A skinned garment with animation remains untested.
* The [swatches](swatches.jpg) and [history comparison](history.jpg) are analytic shading aids. The latter uses seed 210 for clean, service and neglected variants. Most exposed differences are subtle. Numeric validation does not establish that all 59 recipes meet the art bar.

## Run record

| Check | Evidence and limits |
|---|---|
| Python | 13 tests passed, covering deterministic outputs, channel and control guards, UV rejection, changed-only behavior, pressure, missing tools, handoff waiting, a synthetic approval transaction and conflict-safe rollback in temporary storage. |
| Repeatability | The lamp reproduced eight of eight map hashes and the separate signed geometry mask. Two changed-only library runs each reused 59 entries. |
| Blender and Ucupaint | 5.3.0 and 3.0.2. Real image import, editable single layer, packed working files and CPU Cycles AO on temporary hero atlases. A factory-startup medical case run saved a native Principled fallback with Ucupaint unavailable. |
| Material Maker | 1.8 Blender preset exported the vendor sample as a control and the original project grain. Several export attempts exited with 0xC0000005. Three early jobs completed through the CPU fallback. All final jobs reused the validated original grain export. No vendor sample output is distributed. |
| Studio | InstaMAT Studio 3.2.0.0 present. No verified automation licence or executable. An earlier Kestrel job reached AWAITING_STUDIO and resumed through the automated alternative. Manual Studio export and licensed SDK execution remain unverified. |
| Godot | Isolated imports and mip chains passed. The final game compile reported 521 scripts with zero failures after concurrent project class changes settled. An editor refresh also logged a latency extension DLL copy error. Subsequent pilot renders completed. |
| Existing checks | Catalog checker reported 153 rows, 16 warnings and zero errors. Baseline finish suite reported 22 failures in 25,508 checks. Graphical inventory verifier reported 37 failures in 3,372 checks. These include absent Redline sewing or wear materials and missing finish or source checks on ammo_rook, rocket_hr70 and kit_airframe. No pilot ID appeared in those failures. |
| Rollout | 1,940 scene and asset containers discovered. Vehicle batch preview only. No live publish, rollback, class migration or mass conversion. |

The remaining work includes independent source clearance, artist and operator review, broader recipe differentiation, editable per-effect authoring, measured padding and tangent validation, automatic UV repair after consumer review, additional character and functional device tests, runtime compression, handheld and inventory icon checks, map lighting, fog, torch, weather, performance on target GPUs and long-run stability. Existing test failures block a game-wide acceptance claim.

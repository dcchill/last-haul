# Deane Market and Harbor Griddle

[Review full frames and details](index.html) · [Settings and camera matrices](manifest.json) · [Prior disposition ledger](../README.md#prior-work-and-disposition)

**Keep the current build.** All three tests failed the full-frame visual gate. The ceiling light source is better understood. The wider fidelity gap remains open. [Decision and remaining checks](decision.md) · [Run the study](replay.md)

## Diagnostic record

Freeze at fbad3133. No change to the approved store or game. The [opening records](../../../../scripts/world/terrain/cove_deane.gd) set shadows above a 7 m range. Only the 8.65 m throw qualifies. [Rejected control](../replay/paired) forced openings 0 and 2 on after the baseline, then off. Re-scoring the archived matched poses reproduced 586 more draws and roughly 967k more submitted primitives at both resolutions. That is render work evidence beyond a settings diff. Only 5.49% of entrance pixels and 1.04% of aisle pixels moved more than eight levels on average across RGB. The walk looks away from both lamps on return. No reason to repeat that trial. The owner's compressed images alone cannot establish switch state.

The [earlier walk](../A.mp4) and [trace](../A.csv) locate the exterior on return. Recreate tick 876 with the original yaw and 1.64 m eye offset. The still survey snaps the grade, so ambient is .782 versus .714 in transit. The interior uses the original market_in camera. Both views use High at native 1920 × 1080, vertical 80°, clear 10:15, exposure 1.27, 11 cells at entry, raid 13, seed 2979167135. Godot 4.7.2 Flathub Vulkan Forward+ on RTX 4090. No population or equipped view. Preserve the existing comparison's [prior decisions](../README.md), including the deferred fleet.

The first expanded write was interrupted. The successful Vulkan extraction groups 12,093 placements by 509 mesh and material combinations with 593 material identities. Include mesh bounds intersecting an 80 × 50 × 72 m box around the site and MultiMesh origins within 55 m. Include off-camera neighbors, both street fronts, racks, boards, overhead structures and terrain. The export uses source meshes and visible instance counts. It does not reproduce exact runtime LOD, visibility ranges, cast flags, procedural vertex motion, distant scenery or every decal. Positions and bases use the site inverse and Godot to Blender axis conversion. Check window corners, pole, wire and shelf registration.

Cycles 5.3.1 CPU, 24 samples with denoising and five bounces, AgX with log2(1.27) stops, linear shading, sun 3.03 along the recorded axis. No added lamps. The original constant sky proxy of 3.03 and transparent panes provide continuity with the [neutral fixture](../g1.png) and [path-traced control](../o1.png). A second bracket uses .782 exterior energy and straight transmission with Fresnel reflection at IOR 1.5. These change together and cannot isolate the glass contribution. Neither sky reproduces the dynamic hemisphere. Godot uses a separate interior grade, SSAO, opening spots and contact masks. No SDFGI on High. Equal AgX labels do not guarantee identical transforms. Godot saved display JPEGs. Cycles saved PNG and local linear EXR for the second bracket.

UVs, normals and surface slots travel through GLB. Transfer available base maps, tint, packed green roughness, normal maps, metal values and plant alpha where mapped. Approximate floor and street projections. Missing channels, painted coats, shader wear, contacts, foliage, sign text, road layers, custom glass, vehicle finishes and atmospheric perspective limit interpretation. Unmapped surfaces can be grey. The road's obvious repeating cracks, missing markings, pale vehicles and blank background limit the exterior. No absolute illuminance inference.

## Findings before prototypes

The interior darkens strongly with distance from the opening in both brackets. The ceiling patch above unpowered fixtures drops out. The second bracket crushes most interior detail. Neither is a target grade. Tray repetition and empty runs survive both. In the earlier equal-grey fixture the room loses nearly all depth [without SSAO](../ambient.png), while path tracing retains tier and window separation. Aperture visibility deserves testing. Across the road the silhouette and openings register, but panes read as flat pale rectangles in Godot and as dark recesses in Cycles. The street shadow returns at lower sky energy. This is insufficient evidence of a sun bug or engine ceiling.

The supplied Yonghui shelves separate shaded undersides from lit lips. The office and St Louis photos show alternating light and shade along window bays. Covington, Staunton and the broken factory glazing show variation between sky reflection and recesses. Photo pack integrity passed all 36 entries. Use its manifest and credits locally for study only. The [Short](https://www.youtube.com/shorts/CA2CMM5tihk) played in a private virtual display. Samples at roughly one second intervals confirm the earlier [timestamp table](../README.md). Bright bands cross the passage floor and stairs around 20–25 s. A localized patch moves across the darker doorway, followed by a return to daylight. The optic occupies much of the vertical frame. Cuts, recording exposure, compression and crop prevent timing, shader or engine inference.

## One-variable trials

1. Test angular visibility through the three primary openings on the actual receiving surfaces. Compute projected aperture area from local position and normal, and weight diffuse environment response through IRRADIANCE. Preserve direct lights, stock masks and specular terms. Existing shelf RADIANCE affects reflections, and the floor has local contact masks. Neither represents the solid angle of windows. Expect an entrance-to-rear gradient. Kill if only minor shading changes, leaks or broad unmotivated darkness remain. Per-fragment arithmetic and hand-maintained aperture positions are the main risks.
2. If the street remains unresolved, test parallax in glass using a captured opposing elevation projected onto a world plane and sampled along the reflected ray. Existing glazing uses rim, film and sky. The earlier costly room probe lacks this second plane. Preserve transmission and wear. Kill if the opposite elevation stays unreadable, slides, clips or needs a live second scene render. One static texture per elevation risks stale lighting and scene state.

No equivalent implementations found in the world scripts or shaders at this revision. Use disposable instance overrides and the documented [spatial shader outputs](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html). Evaluate each separately.

### Third trial decision after the first two

[Primary ray hits](receivers.csv) in the original bounded export explain why trial 1 missed the large bright patch. At u=.23, v=.11 and u=.72, v=.18 the hit is aged drywall on a separate seven-material mesh with PBR, outside trial 1's three shader families. Both points lie within two spot cones. The rear plaster sample lies in none. Cone membership establishes potential influence, not measured brightness. The tray metal has its own shelf shader. Reject the assumption that a change to the shell covers the suspended ceiling.

Try a static transfer map for the ceiling alone. Replace the six opening spots on this receiver with spatially integrated incident light from sampled front and side apertures. Account for intervening geometry with ray tests. The first experiment weighted existing environment fill without checking obstructions. This one replaces direct proxy illumination on isolated geometry. Compare against both original lighting and a no-spill control. Keep the same PBR inputs and ordinary lighting elsewhere. Reject if the patch simply disappears into darkness, if the integral contributes little over removal alone, or if grid, seams or motion become distracting. Budget one small RGB map and a receiver split, with invalidation on site changes. No second GI system.

## Results

**Window area · FAILED.** The [neutral pair](index.html) shows how much direction the environment term can supply in isolation. In production this test reached 107 slots with 49 distinct materials. It applied only to the sales floor, weathered surfaces and coatings. Tile contrast collapses in the middle aisle and the box looks detached. There is no continuous solution at the rear boundary. The ceiling remains independently lit. At 1440p, entrance and tray mean absolute channel changes were 5.43 and 5.57 of 255. Large visible change in the wrong places. Do not extend the hard cutoff or the three unoccluded disks.

**Reflection plane · FAILED.** Three glass overrides, Harbor, Wick and Elm. [Isolated signal](projection.png) shows that the mirrored storefront exists on Harbor. The glass shader blends most of it away after specular response and transparency. At play distance the upper windows still read as uniform rectangles. At 1440p the street and close pane differences average .97 and 1.28 of 255, with .87% and 1.12% above eight. Temporal noise and cell churn contribute. Reject this display-referred static texture, which also captures foreground objects and cannot follow weather or moving traffic. The texture and mip chain alone occupy roughly 8–11 MiB depending on RGB storage. No additional live scene render was used. The isolated debug output was captured after timing.

### Cost of failed candidates

[1440p survey](pilot.json) · [4K survey](uhd.json) · [Entry samples](entry.csv) · [Street samples](road.csv) · [4K entry](entry4k.csv) · [4K street](road4k.csv)

RTX 4090, High native, virtual X11, dummy audio. Six ABBAAB blocks per pose, 12 settling frames and 40 measured frames per block, 120 samples per side. Times in ms. Total is time between consecutive post-draw signals. CPU and GPU are median viewport counters, excluding work outside that viewport. The still pairs include a move to the closer position between shots. One cell retired at the tray and returned near the pane. Timings below use stable ten-cell entry and eleven-cell street blocks. The first run had a shader argument collision and was discarded. The corrected version shares shader programs and ran without shader errors. First-use render CPU counters reached 736 ms on entry, so the warm medians omit serious setup costs.

| Pose | Total median / p95 / p99 / worst | GPU | CPU | Draws |
|---|---|---:|---:|---:|
| 1440 entry A | 50.11 / 54.88 / 55.51 / 55.87 | 11.06 | 4.33 | 9467 |
| Window B | 49.37 / 53.86 / 54.72 / 55.46 | 10.27 | 4.35 | 9477 |
| 1440 street A | 45.97 / 50.51 / 54.81 / 55.26 | 7.13 | 4.32 | 8183 |
| Reflection B | 46.32 / 48.70 / 49.17 / 49.61 | 7.29 | 4.34 | 8183 |
| 4K entry A | 96.39 / 102.17 / 103.59 / 104.85 | 20.51 | 4.33 | 9462 |
| Window B | 95.45 / 102.23 / 103.89 / 104.90 | 20.37 | 4.44 | 9478 |
| 4K street A | 90.24 / 97.95 / 103.53 / 110.32 | 13.89 | 4.57 | 8182 |
| Reflection B | 86.02 / 105.32 / 120.52 / 154.11 | 11.36 | 4.55 | 8182 |

The 4K street tail worsens despite a faster median. No reliable speedup. Shared allocations remained approximately 2.85–2.87 GB at 1440p and 3.12–3.14 GB at 4K across toggles. Both sides keep trial resources resident. No frame budget of 16.67, 11.11 or 8.33 ms was demonstrated. Virtual presentation, capture load, concurrent background CPU work and driver caching confound total time. No claim about normal display throughput or 1/1.5 ms incremental budgets. No additional shipping cost because no runtime path was installed.

### What drives the bright ceiling

**Mapped ceiling · FAILED visual gate.** The [control](ceilingoff.png) excludes the six opening spots from the 13.67 × 9.47 m suspended drywall surface. The [original](ceiling0.png) centre sample drops from 101.4 to 72.7 display luma. The [mapped version](ceiling1.png) returns to 91.3. At the [closer bay](bay0.png) the corresponding sequence is 126.0, [70.0](bayoff.png) and [110.4](bay1.png). Those are display levels, not linear photometry. Overhead light is partly attributable to the window proxies. The dark control reveals the remaining bright metal grid. The stairwell in the reference video has a different solar path and no equivalent suspended grid.

[Blender bake](transfer.py) traces 72 rays per front-left, front-right and side rectangle at each of 72 × 50 ceiling samples with the original site export. It integrates projected solid angle through local obstructions. The 43,200-byte RGB float map feeds the [disposable panel test](third). The panel and other six surfaces are split the same way on both sides. A uses the original light masks, B replaces the spots on the panel alone. The trial passes the computed reflected diffuse term through the shader's emission output, multiplied by actual daylight energy and albedo. This is an approximation without GI feedback. The aperture rectangles, site-only occluders, color at setup, no time-varying visibility and independently lit rails prevent a general solution. The existing contact, floor and light programs remain intact.

The patch shifts toward the window at close range. Broad surfaces and the aisle still look nearly unchanged at the entrance and on return. Mean absolute channel change is 3.03 levels at entry and 9.97 looking up at the bay. The 1440p initial switch showed a 782 ms viewport CPU sample. Splitting and switching live meshes is not a deployable implementation. [Setup](tiles.json) · [1440p samples](ceiling.csv) · [4K samples](ceiling4k.csv).

| Ceiling test | Total median / p95 / p99 / worst ms | GPU | CPU | Draws |
|---|---|---:|---:|---:|
| 1440 A | 44.21 / 59.93 / 62.72 / 94.14 | 4.45 | 4.43 | 9465 |
| 1440 B | 42.37 / 44.39 / 46.32 / 50.85 | 4.04 | 4.35 | 9466 |
| 4K A | 83.87 / 86.50 / 89.37 / 91.25 | 8.58 | 4.29 | 9463 |
| 4K B | 84.18 / 86.24 / 88.85 / 90.95 | 8.94 | 4.31 | 9462 |

[4K setup](tiles4k.json). GPU delta +0.36 ms at 4K. Both sides retained 3,125,645,008 bytes in the same process. Check the [three return walks and decision](decision.md) before considering any further work. The budget result alone cannot justify the change.

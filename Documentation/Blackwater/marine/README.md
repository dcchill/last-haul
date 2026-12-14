# Blackwater waterfront

Open the [player-height comparison](index.html) and use the slider to inspect the same view before and after. The gallery includes 14 pairs, six additional day views and seven dusk views. The [airboat](after/fan.jpg), [skiff](after/skiff.jpg), [net rack](after/rack.jpg), [pots](after/pot.jpg), [outboard](after/workshop.jpg) and [buoys](after/floats.jpg) cover six rebuilt models across 69 authored placements. The extraction boat still depends on raid conditions.

## Construction

The [Blender source](../../../tools/props/blender/kinds_everglades.py) builds the open shells from cross sections, including the bottom, chines, ribs and rails. Paired planks support the skiff seats. The extraction boat has curved propeller blades, bent cage stock, a raised seat and separate engine assemblies. The outboard sits on a braced stand. The pots have inward-facing wire entrances, the rack carries a gathered diamond net, and the floats have bands and recessed collars. Existing materials and vertex shading place wear on handled edges and darken joints and ground contact. All six passed the source bounds, triangle, material, attachment and face checks. Existing collision shapes and interaction data remain in place.

The [shore models](../../../scripts/world/terrain/blackwater_shore.gd) replace palmettos, cattails, cypress knees, driftwood batches, two lily groups, floating sedge and duckweed. Plants use 32 m cells and fade at 39–85 m depending on size. The outboard substitution applies to exterior batches and the marina's textured instances. [Near palms](../../../scripts/world/terrain/blackwater_trees.gd) have new tapered stems and dry fronds. Distant tree meshes are unchanged. The beach blends sand into surrounding soil at the edges. Rebuilding [ground cover](../../../tools/maps/everglades/bake_cover.gd) cleared 285 placements near equipment and left 266,487 plants in 1,432 groups.

## Measurements

[Frame samples](frames.csv) were recorded in Godot 4.7.2, Vulkan Forward+, RTX 4090, High, native 1080p, seed 3, clear weather, 09:30. Each camera warmed for 70 frames before 100 timed frames. The five rows marked `before_plants` came from a separate run after the boat export and before the vegetation work. Headless checks overlapped parts of the revised capture session. Cache state, camera order and background load limit timing comparisons.

| Camera | Calls before → after | Primitives before → after | p95 ms before → after |
|---|---:|---:|---:|
| Landing approach | 1,118 → 1,103 | 4,061,834 → 3,954,007 | 15.23 → 17.48 |
| Fan | 1,341 → 1,340 | 4,343,526 → 4,231,303 | 22.75 → 24.69 |
| Skiff | 246 → 230 | 550,922 → 528,149 | 11.09 → 5.16 |
| Crab pots | 1,319 → 1,308 | 1,040,308 → 1,168,703 | 5.56 → 5.62 |

The landing exceeded 16.67 ms at p95. Peak sampled graphics memory increased about 19 MiB. Load time was 10.86 s before and 11.73 s after. Both day runs reported seven texture RIDs on shutdown.

## Checks and limits

All 375 scripts compiled. The prop suite passed 38,403 checks and the Everglades suite passed 490 with `--headless --fixed-fps 60`. Other runs stalled or reported unreachable crossings, spawns and exits, consistent with the [earlier navigation issue](../README.md). The successful run still logged navigation edge warnings. No navigation settings changed.

The [quality checklist](../../AssetProduction/QUALITY_CHECKLIST.md) review covered approach, close, indoor and dusk lighting. Remaining checks include low-end hardware, packaged builds, sustained traversal through fade distances, other weather, isolated lighting and a full HUD playthrough. The captures sample the waterfront and wetlands. Other interiors, distant trees and hand-built structures may still contain simplified assets.

Run the [review scene](../../../tools/maps/everglades/review.tscn) with a fresh absolute output folder.

```powershell
godot --path . res://tools/maps/everglades/review.tscn -- "$env:TEMP/shore-day" marine
godot --path . res://tools/maps/everglades/review.tscn -- "$env:TEMP/shore-dusk" marine sample dusk
```

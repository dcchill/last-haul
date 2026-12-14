# Low preset and restored inventory previews

The [Godot capture scene](../../../../tools/weapons/raid_review.gd) serialized each selected ItemStack to JSON, restored it and compared the serialized result before equipping the restored item in a temporary review profile. These sessions left existing user saves untouched. The check covers the item serializer in memory. Loading a whole saved raid from disk remains a separate test.

The Low runs use the default items. The High runs use the first compatible alternate selection from the catalog. The [run log](runs.csv) records each preview's part count, changed slots, actual viewport scale and frame statistics. Comparing these rows directly mixes a graphics change with an equipment change. Use the High default views in the individual reports for matching loadouts. All twenty complete sets in this table used one RTX 4090. The separate Intel check below yielded one frame.

| Capture | P9 through M4 | Parallax through Vektor |
| --- | --- | --- |
| Low, forest and desk | [Locations](low-place-1.jpg) | [Locations](low-place-2.jpg) |
| Low, player and floor | [Poses](low-player-1.jpg) | [Poses](low-player-2.jpg) |
| High alternate, forest and desk | [Locations](saved-place-1.jpg) | [Locations](saved-place-2.jpg) |
| High alternate, player and floor | [Poses](saved-player-1.jpg) | [Poses](saved-player-2.jpg) |

## Findings

All twenty item payloads survived the JSON comparison. Each run produced twelve frames. The viewport reported 0.67 scale on Low and 1.0 on High. Texture memory ranged from 258 to 269 MiB on Low and 326 to 348 MiB on the High alternate previews. Small markings fade in the reduced forest views. In the interior, warm light still distinguishes the lacquered wood from the dark painted material.

The [AK camera comparison](ak-view.jpg) shows an obstruction across the center of the alternate player view. It appears in both the earlier rainy preview and the restored preview. The default does not show the obstruction. The later [camera follow-up](../Outfitter/README.md) shows the corrected view and a separate HD comparison.

## Integrated graphics follow-up

[Matched Low captures](intel.jpg) compare the earlier RTX 4090 Vulkan frame with an Intel UHD 770 Direct3D 12 frame. The left column shows the full screen. The right column uses the same native pixel crop. Both used Godot 4.7.2 with a 1920 × 1080 output and 0.67 render scale. The pale Parallax casing, fine dark seams and silhouette remain visible. The two renderer paths and different capture sessions limit the comparison.

Windows recorded a fault in the Intel Vulkan driver igvk64.dll version 32.0.101.7088 before the first frame. Direct3D 12 produced the Intel image and then stopped responding before timing finished. Subsequent renderer launches stalled during startup. There is no valid Intel frame-time distribution or evidence that the art caused the driver fault. The [project hardware targets](../../../ArtDirection/PERFORMANCE_STANDARDS.md#targets) remain unverified on their named devices.

A later Direct3D 12 probe on the RTX 4090 completed a short assembly check. The full Woodlands run reached raid startup but stalled before motion sampling. The Microsoft Basic Render Driver also reached raid startup and timed out after 100 seconds without producing the requested frame. Neither attempt supplied new rendered evidence. The earlier complete RTX 4090 captures remain the latest graphical baseline.

## Continuous movement

[Headless motion results](simulation.csv) cover the ten restored defaults in one Woodlands deployment. Each item spent 480 physics steps in alternating forward and backward movement, starting from the same position. The player traveled 22.98 to 23.09 m per item. The runner checks that the item survives the JSON round trip and the player retains the restored selection. A headless run cannot demonstrate frame rate, shading, animation smoothness or absence of visual clipping.

Pass an absolute output directory in place of OUTPUT. The graphical mode requests eight seconds of motion per item and defers the final screenshot until sampling ends. It has not yet returned a complete timing file on this system. The headless mode writes only simulation results.

```text
godot --headless --path . --fixed-fps 60 res://tools/weapons/raid_review.tscn -- OUTPUT rifle_parallax low motion
godot --path . res://tools/weapons/raid_review.tscn -- OUTPUT rifle_parallax low motion
```

[Equipment review](../README.md)

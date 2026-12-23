# Meridian in Godot · Art comparison

23 December 2026 · [Reference audit](../Benchmark.md) · [Capture scene](../../../tools/weapons/meridian_compare.gd) · [Pairing tool](../../../tools/weapons/meridian_compare.py)

Each pair shows the last factory M4 at left and the unregistered Meridian at right. Each half preserves the original 1920 × 1080 frame. The comparison tool adds captions above both images.

| Studio and FIELD OS | Woodlands |
| --- | --- |
| [Right profile](right.webp) | [First person](first.webp) |
| [Left profile](left.webp) | [Third person from the side](third.webp) |
| [Three-quarter view](quarter.webp) | [Chase camera](chase.webp) |
| [Receiver detail](detail.webp) | [Direct sun on Road 31](road.webp) |
| [Inventory inspection](inventory.webp) | [Inside Station 07](entered.webp) · [Night](night.webp) |

## Conditions

The [FIELD OS preview](../../../scripts/field_os/preview.gd) provides the lighting, camera and backdrop. Fixed orthographic heights preserve apparent scale between subjects. The wide profiles and inspection use 0.535 m, three-quarter uses 0.46 m and the receiver study uses 0.215 m. Both specimens share the same poses, background tint and camera shift for each pair. Inventory retains the default backdrop. Studio images use a darker gray. Only the detail frame deliberately crops the exterior.

The review scene puts each visual on the same MCX pose, hides the original meshes and HUD and keeps the player, gloves, body and cameras live. The retired M4 uses the retained Cransh scene, factory barrel, handle with its original material adjustment and front sight. Its measured geometry matches the archived loader. The Meridian uses the imported receiver, magazine, reflex and cap. In this capture the receiver file still held the magazine mesh. The repeat command now reads it separately at its authored socket. This stage checks visual fit. Item ownership, animation events, aiming and attachment changes require the registered build.

The outdoor run uses the northwest insertion at 09:30, seed 1647517155, clear weather and no population. The player walks in both camera modes and visits Road 31, then walks through the dispatch door. The indoor night frame uses 22:00. Wind, foliage motion and idle sway advance during each run. The chase view shows the rear silhouette. The side view is more useful for hand contact.

## Repeat

Run the graphical captures from the project root after import. Use separate absolute output folders. The Python 3 pairing utility needs Pillow with WebP support.

```sh
OUT="$(mktemp -d)"
godot --path . res://tools/weapons/meridian_compare.tscn -- "$OUT/m4" m4 route
godot --path . res://tools/weapons/meridian_compare.tscn -- "$OUT/raw" raw route
python tools/weapons/meridian_compare.py "$OUT/m4" "$OUT/raw" "$OUT/pairs" --lighting
```

## Measured viewport cost

Godot 4.7.2, Vulkan Forward+, RTX 4090, High, native 1080p, 80° player camera, uncapped and VSync off. The scene collects 150 consecutive first-person frame intervals after 100 warm frames. Image readback follows the timed section. CPU and GPU times cover viewport rendering. Counts and memory are end-of-sample snapshots. Setup records elapsed time to raid start.

| Specimen | Mean / p95 / p99 / max ms | CPU / GPU ms | Calls | Primitives | Video / textures MiB | Setup s |
| --- | --- | --- | ---: | ---: | --- | ---: |
| M4 | 7.12 / 7.96 / 8.04 / 8.27 | 0.96 / 7.05 | 1,390 | 2,904,639 | 1,366 / 955 | 10.76 |
| Meridian | 7.66 / 8.59 / 8.74 / 8.88 | 1.02 / 7.59 | 1,383 | 2,929,856 | 1,367 / 955 | 13.28 |

No sampled frame exceeded 16.67 ms. These are short whole-scene samples with other work running on the same machine. The +0.54 ms mean cannot be attributed solely to geometry. Linux reported the unavailable latency upscaling extension. Upscaling was disabled. Lower-tier hardware and long sessions remain untested.

The first Meridian test used 1,094 MiB of texture memory. The retest after GPU compression and mipmaps returned to 955 MiB. The revised assembly contains 56,718 triangles on nine surfaces. All nine have tangents and imported LODs. Six use normal and shared packed ORM maps, with separate glass and indicator surfaces.

## Corrections and retest

Isolated material and pose checks helped narrow the revisions. The first studio pass showed cloudy mottling across broad panels, weak contrast inside the handguard slots and a repeated mark on the inside of the optic. The shoulder view lacked definition at the rear. The revision reduced variation across the panels, darkened the recesses, isolated the mark to the outside and added rear trim and an indicator. All eleven views were repeated with the same framing.

On the rerun both profiles preserve the open stock, slot rhythm and readable manufacturer marks. The angled view separates the grip texture, case lips and stock pad. Direct sun produces a bright highlight along the rail. In the darker desk view the rear indicator still reads as a small light, with no obvious halo. In third person the shoulder masks much of the weapon from behind. The side frame shows the support hand and reveals the pitch of the magazine. At close range the narrow seam above the receiver lettering still loses some definition. See the [visual decision](../Art.md) for the weighted review.

# Meridian in Godot · Equipped review

23 December 2026 · [Visual decision](../Art.md) · [Pre-registration frames](../Phase1/README.md) · [Inventory and gunsmith](../Bench/README.md) · [Review scene](../../../tools/weapons/meridian_compare.gd)

## Matched renders

Each pair shows the cached [Cransh M4](../Benchmark.md) at left and the registered `rifle_meridian` at right. Both halves retain the original 1920 × 1080 frames, lighting, camera and crop. The same Woodlands seed, insertion, player and weather keep the setting consistent. Idle sway and wind advance in real time.

| Studio and FIELD OS | Woodlands |
| --- | --- |
| [Right profile](right.webp) | [First person](first.webp) |
| [Left profile](left.webp) | [Third person from the side](third.webp) |
| [Three-quarter view](quarter.webp) | [Chase camera](chase.webp) |
| [Receiver detail](detail.webp) | [Direct sun on Road 31](road.webp) |
| [Inventory inspection](inventory.webp) | [Station 07](entered.webp) · [Night](night.webp) |

All five studio bounds match the approved views. Separating the magazine and enabling the in-game optical glass preserved the silhouette, finish and lettering. The equipped assembly retains 56,718 triangles across nine surfaces, all with tangents and LODs. Six have normal and packed ORM maps.

## Live equipment

| Action | First person | Third person |
| --- | --- | --- |
| Movement | [Walk](walk.webp) | [Walk](third_walk.webp) |
| Aim | [Factory reflex](aim.webp) | [Shoulder](third_aim.webp) |
| Inspect | [Raised receiver](inspect.webp) | [Side view](third_inspect.webp) |
| Reload | [Release](reload.webp) · [Return](seat.webp) | [Pouch](third_pouch.webp) · [Return](third_seat.webp) |
| Switch | [Lower](holster.webp) · [Sidearm](secondary.webp) · [Draw](draw.webp) | [Sidearm](third_secondary.webp) · [Draw](third_draw.webp) |

The first equipped pass placed the dot low in the window. Centering the sight marker fixed the view. A second pass found the right thumb crossing the grip during inspection. The adjusted thumb now stays visible through inspection and both reload samples. In third person, inspection retains the low carry. The starter carrier briefly obscures the left wrist during reload, also seen on the stock MCX. A second angle shows the glove bringing the magazine back from the pouch.

The scene asserts weapon identity, camera handoff, pose state, travel, switch and recovery. Both reloads reached 31 rounds including the chamber. A shot separates the two checks. A separate [factory pickup](pickup.webp) on the dispatch floor displayed “Take Vektor PC-9 Meridian”.

## Light and optics

- At Station 07 compare [daylight](approach.webp), [dusk](dusk.webp) and [flashlight](torch.webp). The rear indicator stays distinct in the dim room.
- [Sentinel](sentinel.webp) and [Spectre](spectre.webp) reached full aim with powered displays, visible mode and battery. The [wet road](rain.webp) and [entrance](wet_entry.webp) combine a fog front with measured rain and surface wetness of 0.8.
- The [4× optic](scope.webp) run also fits a vertical grip, flash hider and rail covers. See the [profile](fitted.webp) and [support hand](support.webp).

## Frame cost

Godot 4.7.2, Vulkan Forward+, RTX 4090, High, native 1080p, 80° camera, uncapped, VSync off. Each run measures 150 first-person frames after 100 warm frames. CPU and GPU timings cover the viewport. Counts and memory are sample-end snapshots. Setup covers entry into the raid.

| Build | Mean / p95 / p99 / max ms | CPU / GPU ms | Calls | Primitives | Video / textures MiB | Setup s |
| --- | --- | --- | ---: | ---: | --- | ---: |
| Reference M4 | 7.12 / 7.96 / 8.04 / 8.27 | 0.96 / 7.05 | 1,390 | 2,904,639 | 1,366 / 955 | 10.76 |
| Equipped Meridian | 7.30 / 8.20 / 8.41 / 8.56 | 1.14 / 7.22 | 1,382 | 2,929,856 | 1,356 / 944 | 12.34 |
| Final hand pose | 7.21 / 7.88 / 8.19 / 8.48 | 0.96 / 7.13 | 1,382 | 2,929,856 | 1,356 / 944 | 35.24 |

No sampled frame exceeded 16.67 ms. The final load overlapped another deployment. All runs disabled upscaling. The last two used a linked Linux project that omitted the unavailable latency extension. Lower-tier hardware, populated raids and long sessions remain unmeasured here.

## Repeat

Run after import with a graphical display. Reuse the original M4 folder if cached. The pairing script uses Python 3 and Pillow with WebP support.

```sh
OUT="$(mktemp -d)"
SCENE=res://tools/weapons/meridian_compare.tscn
godot --path . "$SCENE" -- "$OUT/m4" m4 route
godot --path . "$SCENE" -- "$OUT/live" rifle_meridian route
python tools/weapons/meridian_compare.py "$OUT/m4" "$OUT/live" "$OUT/pairs" --lighting --live
godot --path . "$SCENE" -- "$OUT/sentinel" rifle_meridian route part_ar_sentinel
godot --path . "$SCENE" -- "$OUT/wet" rifle_meridian route rain part_ar_spectre
godot --path . "$SCENE" -- "$OUT/fitted" rifle_meridian route part_combat_4x part_grip_vertical part_flash_hider part_rail_covers
godot --path . "$SCENE" -- "$OUT/control" rifle_mcx route
```

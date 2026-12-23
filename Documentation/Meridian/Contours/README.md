# Meridian grip and stock

[![Previous and revised PC-9 in the bunker gunsmith](compare.png)](compare.png)

[Grip close-up](compare_grip.png) · [Stock close-up](compare_stock.png) · [Overhead comparison](top.webp) · [Full gunsmith view](Game/gunsmith.webp) · [Packed source](../PC9.blend)

The owner's rear view exposed the flat back of the grip and the sharp shoulders of the stock. The new grip swells gently into the palm, narrows at the top and rolls over the heel. The checkered panels follow the curved sides. Light now travels across the crown of the stock and around the rim of the pad. The open brace, angled badge, amber strip and broad side flats keep the silhouette from the [original profiles](../Art.md).

The first three comparisons show the original Meridian at left and the revision at right. I matched the supplied angle by eye, then fixed the gunsmith preview at 149° yaw and 13° elevation for both captures. Each rear panel uses the same 1,066 × 823 region from a 1,920 × 1,080 Godot frame.

## Corrections

- Two corners of the old stock frame broke through the curved shell. I lowered those edges and rounded the brace openings. I ended the crown at a distinct seam to keep the highlight clean in the overhead view.
- The first insert met the grip at a shallow angle, leaving a [sawtooth border](insert.png). The revised lip turns down into the grip. I inspected both faces at full size after import.
- In first person an inner ring crossed the rounded collar. I pulled that surface inside and rebaked occlusion. [Matched crops at 3×](collar.png) show the patch on the left and the repair on the right in sunlight, shade and artificial light.

## Matched review

23 December 2026 · Codex · receiver revision `92f64f203cc1` · [original assembly](../Phase2/README.md) · [review scene](../../../tools/weapons/meridian_compare.gd)

The following pairs show the [retired Cransh M4](../Benchmark.md) on the left and the revised equipped PC-9 on the right. Each frame retains its native 1,920 × 1,080 pixels. The same camera, lighting and crop apply to both sides. The M4 uses the MCX pose. The PC-9 uses its regular hand placement. Wind and idle sway vary between runs.

| Form and materials | Player views | Close inspection |
| --- | --- | --- |
| [Left](M4/left.webp) | [First person](M4/first.webp) | [Grip](M4/grip.webp) |
| [Right](M4/right.webp) | [Third person](M4/third.webp) | [Reverse](M4/reverse.webp) |
| [Three-quarter](M4/quarter.webp) | [Chase](M4/chase.webp) | [Crown](M4/top.webp) |
| [Receiver](M4/detail.webp) | [Road 31](M4/road.webp) | [Stock](M4/stock.webp) |
| [FIELD OS](M4/inventory.webp) | [Station 07](M4/entered.webp) | [Shoulder pad](M4/butt.webp) |
| | [Night](M4/night.webp) | |

**Visual review passed at 93/100.** These scores reflect a visual judgement under the [weapon art standard](../../../.agents/skills/last-haul-weapon-art-standard/SKILL.md).

| Category | Score | Weight | Evidence |
| --- | ---: | ---: | --- |
| Concept resemblance | 97 | 20% | Both side profiles retain the open frame, markings, panel breaks and flared heel. The rear curvature follows the owner's revision request. |
| Geometry and shading | 95 | 20% | Continuous backstrap and crown highlights. The ribs turn around the edges of the pad and the cutouts keep their depth. |
| Material realism | 91 | 20% | Faint scratches on the cheek surface, a polished heel and a darker matte pad remain distinct under the bench lamp. Fine wear fades in shade. |
| First-person fidelity | 91 | 20% | The collar stays smooth on the road and indoors. The thumb stays on the grip through inspection and magazine seating. |
| Arsenal consistency | 94 | 15% | The Vektor marks, checkering and curved seams hold up beside the Cransh detail views. |
| Rendering efficiency | 82 | 5% | The new shape costs 7,872 more triangles at full detail. It keeps the same surface count and texture sheets. |

## Equipped checks

[Hand placement](Game/contact.jpg) · [Inspection](Game/inspect.webp) · [Reload](Game/seat.webp) · [Walking](Game/third_walk.webp) · [Pouch](Game/third_pouch.webp) · [Return stroke](Game/third_seat.webp) · [Pickup](Game/pickup.webp)

[Tablet](Game/tablet.webp) · [Rotated inspection](Game/turn.webp) · [Reflex](Game/aim.webp) · [Sentinel](Game/sentinel.webp) · [Spectre in rain](Game/rain.webp) · [Wet grip](Game/wet.webp) · [4× with vertical grip](Game/fitted.webp)

All 161 hand contexts passed the automatic joint and contact checks. Visual checks sampled the poses above. A [small gap under the bend of the thumb](thumb.png) opens during reload. The thumb pad and palm stay in contact. The columns show the original, intermediate and final poses. The starter carrier still obscures the support wrist briefly during the pouch exchange.

The gunsmith preview accepted all 14 optics at their default stops. Both inventory icons were baked again from the actual item. The weapon, attachments, grip and third-person suites passed 88,910 assertions. All 25,123 assembly records and 42,460 refits matched. The reviewed changes to the scale files are the receiver digest and a 0.000121 scene-unit reduction in the overall bounding length at the pad. The sockets, moving parts, hand targets, gameplay data and animations stayed unchanged.

## Source and cost

I revised the [original game art](../Art.md#provenance) in Blender 5.3.1 through Blender MCP. No new outside assets were used. I repacked the replacement islands at a target density of 3,014 texels per scene metre, rebaked local occlusion and the handled finishes, and kept the three 4K sheets. The source reopens with eight editable objects. All three packed maps match the runtime PNGs byte for byte.

The revised [receiver](../../../assets/weapons/meridian/receiver.glb) has 51,686 triangles including the folded sights. The assembled factory view went from 56,718 to 64,590 triangles. All nine visible surfaces have tangents and automatic detail levels. Six use the normal and ORM maps. The [seven automatic versus full-detail samples](levels.csv) retain between 97.98% and 99.995% silhouette overlap. One point of amber light disappears at the farthest sample.

The 13,132 replacement triangles have no degenerate geometry, collapsed UVs or zero tangents. The retained body and charging handle still contain 158 collapsed UV triangles and 53 zero tangents, also found in the original export. These lie outside the new surfaces. The broader finish check still reports the [seven unrelated Redline and Rook failures](../README.md#verification-and-limits). Godot repeated the existing navigation warnings and seven texture handles at bench shutdown.

### Warm frame cost

Back-to-back Woodlands deployments on an RTX 4090, Godot 4.7.2 Vulkan Forward+, High, native 1080p, 80° field of view, VSync and upscaling off. Each run measured 150 frames after 100 settling frames. The samples include the full viewport. Setup measures entry to the empty raid.

| Build | Mean / p95 / p99 / max ms | CPU / GPU ms | Calls | Primitives | Video / textures MiB | Setup s |
| --- | --- | --- | ---: | ---: | --- | ---: |
| Previous | 6.20 / 9.05 / 10.65 / 10.70 | 1.79 / 5.47 | 1,382 | 2,929,856 | 1,382 / 970 | 13.42 |
| Revised | 5.86 / 6.70 / 6.99 / 9.51 | 1.17 / 5.79 | 1,382 | 2,937,728 | 1,382 / 970 | 8.91 |
| Revised repeat | 6.86 / 11.83 / 12.18 / 12.29 | 0.94 / 6.79 | 1,382 | 2,937,728 | 1,382 / 970 | 11.89 |

No sampled frame exceeded 16.67 ms. Other validation processes shared the machine, and frame times varied between runs. The clearest measured change was the extra geometry. Lower-end hardware and long populated sessions remain untested.

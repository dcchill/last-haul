# West End masonry variation

The 51-property [West End deployment](../sites/README.md) now uses four exposed-brick PBR families. The [lot palette](../../../../../scripts/world/terrain/cove_brick.gd) assigns three additional scans to 30 properties. Eleven use Red Brick 03, eleven use Factory Brick and eight use Brick Wall 10. The remaining 21 keep the original mixed red brick. Limewash, render, stone and wood retain their authored finishes. The material choices follow common clay brick construction, pressed shopfronts and working masonry on the existing surveyed lots.

The [source credits and tile spans](../../../../../assets/puas/woodlands/brick/CREDITS.md) document the three 1K scans and their matched diffuse, OpenGL normal and packed AO/roughness/metallic maps. The same finish applies across a building's exposed-brick slots. The PEDS receiver uses its original surface family, condition masks and instance state. The Woodlands placement adapter supplies the material during shell construction, including subsequent visits. The standalone Richmond deployment uses its existing palette.

## Godot review

[Matched frontages 1–10](fronts-1.jpg) · [11–20](fronts-2.jpg) · [21–30](fronts-3.jpg) · [Camera records](fronts.json)

[Street and service elevations](streets.jpg) · [Entrances and regional controls](details.jpg) · [Lighting states](weather.jpg)

The 30 frontage pairs match the prior [frontage stations](../sites/fronts.json) in eye position, basis, time, FOV, cloud cover, wetness, wind and shadow range. Review the wider [street stations](streets.json) and the [weather samples](weather.json). Pear & Pine's pressed red jamb and the dark-fired Copper Pot wall are visible together at the entrance, while Pine Lamp Works and Franklin Coil show the warmer factory masonry. The dark scan also reads under shop lighting. The General Store and forest control views were repeated.

Some long party walls retain their existing repetitive geometry. Vehicles and shade still obstruct parts of the frontage survey, including the Wick Lighting station. Individual close inspection of every wall and room, prolonged wet-weather play and multiplayer remain open. The existing site and gameplay review remains open.

## Runtime and cost

Godot 4.7.2, Vulkan Forward+, RTX 4090, High, native 1920 × 1080, clear at 10.25, no population. The runtime installed all 51 properties and 225 thermal volumes. All 826 scripts compiled with zero failures. The architecture source verifier passed with the regenerated coverage records and temporary historical Phase 2 evidence. The Linux latency extension remains unavailable.

Ten 100-frame street stations matched the previous [site survey](../sites/after.json). Median station measurements were:

| Metric | Previous | Masonry variation |
| --- | ---: | ---: |
| Mean frame time | 9.61 ms | 8.84 ms |
| P95 frame time | 16.58 ms | 16.22 ms |
| GPU time | 2.90 ms | 2.83 ms |
| Texture residency | 1,116.0 MiB | 1,128.0 MiB |

The recordings are short and were taken in separate sessions. The timings show no clear regression in this sample. The three 1K PBR families add approximately 12 MiB of reported texture residency. The short four-frame frontage previews are for visual comparison.

Reproduce from the imported project using the [regional survey](../../../../../tools/environment/regional.tscn) and the arguments stored in each camera record. Run the [architecture verifier](../../../../../tools/architecture/verify.py) with `--phase2-from 0cb14b49` to restore the historical Phase 2 evidence temporarily.

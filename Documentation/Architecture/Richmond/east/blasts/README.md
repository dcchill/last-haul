# Eastern Downtown blast sites

The three marks on the owner's green overlay locate fictional ruins. The mill occupies the northwestern parking area. The other two centers sit off the service lanes to leave the primary roads open. The [layout](../../../../../data/puas/richmond/blasts.json) uses local metres. The [district map](../footprints.svg) shows each impact and its rubble perimeter.

| Site | Diameter | Center depth | Day and night | Collision review |
| --- | ---: | ---: | --- | --- |
| Mill | 50 m | 7.84 m | [Facade](0_front_day.jpg) · [Approach](0_approach_day.jpg) · [Night](0_front_night.jpg) | [Overhead](0_overhead_day.jpg) · [Rim](0_rim_day.jpg) |
| Shops | 28 m | 4.09 m | [Facade](1_front_day.jpg) · [Approach](1_approach_day.jpg) · [Night](1_front_night.jpg) | [Overhead](1_overhead_day.jpg) · [Rim](1_rim_day.jpg) |
| Warehouse | 34 m | 4.89 m | [Facade](2_front_day.jpg) · [Approach](2_approach_day.jpg) · [Night](2_front_night.jpg) | [Overhead](2_overhead_day.jpg) · [Rim](2_rim_day.jpg) |

The supplied Richmond HABS warehouse studies, including Ellet, Todd and Lawrence views 01 and 02, informed the brick piers, window spacing and surviving return walls. Shockoe commercial references informed the shop cornice and damaged awning. The mill has a banded stack and the warehouse has a twisted loading truss. These are static exterior obstacles. No searchable containers, loot or interior volumes were added.

The first mill test hid most of the facade behind a uniform rim. The revision varied the bank, broke up the slab spacing, raised the surviving mill corner and added collapse at the street openings. The navigation exclusion extends beyond the bowl to cover scattered rubble. The original street tiles remain available in the full district.

## Rebuild

With the imported project openable by Godot, run these commands from the project root using the local Godot executable. The terrain builder reads the original street collision and emits only changed tiles and the three ruin meshes. Rebuild the eastern routes after any change.

```sh
godot --headless --path . --script res://tools/architecture/puas/blast_bake.gd
godot --headless --path . res://scenes/puas/east.tscn -- city-bake city-routes-only puas-detail
godot --path . res://tools/architecture/puas/blast_review.tscn -- city-capture puas-detail city-stream
```

The review writes matched views to `temp/blast` and checks a navigation path between opposite sides of each crater. Performance samples cover 60 frames at each daylight approach.

## Godot checks

The revised eastern navigation mesh passed all three detours. Minimum horizontal distances from the impact centers were 34.02 m, 19.60 m and 23.60 m respectively. The final route bake passed the Coil mission and Halyard pass walk. Finch, Chandler, Exchange and Garnet passed before the navigation buffer was widened. Live infected pursuit at each rim and adverse weather remain unverified.

The 8.6 MiB damage scene contains the replacement tiles and 174,573 generated triangles for the three sites. These figures include the rebuilt ground surfaces. The following measurements are for the complete view on an RTX 4090, Godot Forward+ at 1920 × 1080. No matched baseline was recorded.

| Approach | Mean frame ms | 95th percentile ms | Draw calls |
| --- | ---: | ---: | ---: |
| Mill | 4.16 | 4.46 | 278 |
| Shops | 4.17 | 4.52 | 1810 |
| Warehouse | 4.18 | 4.84 | 2319 |

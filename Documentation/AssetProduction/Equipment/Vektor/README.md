# Vektor M45

[Three studio views](lineup.jpg) and [player comparisons](lineup-game.jpg) place the Vektor between the Hornet and the supplied Parallax. The baseline is the existing fictional Last Haul asset. Its molded gray-green silhouette is part of the item description.

## Visual decisions

I compared [Pine and Slate](concepts.jpg). Pine keeps the broad gray-green shell readable in shadow while the darker inset separates the overlapping contours. Rust-colored inspection paint and a simple V distinguish this line from the Hornet's ochre graphics. The first pass exposed shell patches through two panels. Adjusting the panel surfaces, rebaking occlusion and rechecking both profiles removed those patches. I also toned down the mottled metal and moved small type clear of the raised border.

At the nearest playable distance most of the side artwork disappears. The [desk comparison](detail.jpg) shows the last texture revision. The shallow V impression uses color, roughness and normal data on the existing surface. It stays legible in forest shade and catches the desk lamp. Its silhouette stays unchanged during the animation checks.

## Evidence

- [Profiles and quarter](studio.jpg), [rear, top and perspective](shape.jpg), [clay, textured and wireframe](surface.jpg)
- [Forest, approach and desk](woodlands.jpg), [night, flashlight and movement](light.jpg)
- [ADS, reload and inventory](pose.jpg), [chase, profile and pickup](world.jpg)
- [Default and two alternate builds](variants.jpg). Each alternate changed six slots. One run used rain.
- [Distance comparison](comparison.png). The first three samples retained full geometry through 1.65 m. The last used 2,912 triangles at 16.65 m with 98.55% silhouette overlap.

The old split assembly had 43,396 triangles. Both revised layouts use 19,266 and share one 2K set of albedo, normal and packed occlusion, roughness and metallic textures. All seven visible surfaces have tangents, normal maps and automatic LODs. Both layouts retained their original node names, hierarchy and transforms. The test suite compares imported texture resources across layouts. The duplicate split maps and import records were backed up and retired after checking for references. The local backups and working scripts are under ~/.codex/backups/last-haul/vektor.

## Deployment samples

Godot 4.7.2 Forward+, RTX 4090, 1080p High. Each sample covers 150 warmed frames across the entire viewport. Concurrent rendering affected CPU timings. These figures cannot establish a speed improvement.

| View | Mean ms | p95 ms | GPU ms | Calls | Texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Baseline | 4.35 | 7.54 | 1.42 | 1,083 | 319 |
| Revised | 4.46 | 6.18 | 1.37 | 1,083 | 325 |
| Alternate in rain | 1.95 | 2.49 | 1.30 | 1,100 | 326 |
| Reverse order | 1.97 | 2.48 | 1.29 | 1,096 | 326 |

The flashlight view is bright on the pale finish. Rain and the shaded third-person view conceal fine print. Additional hardware tiers, long moving scenes and all possible accessory combinations remain unverified.

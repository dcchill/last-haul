# Woodlands art review

Open [review.html](review.html) locally. This is a static exterior study. All geometry and texture maps were created for this preview. The current comparison is the local standard model with existing workspace changes, including the split asset. The experimental HD asset was excluded.

[Rama's museum photograph](https://commons.wikimedia.org/wiki/File:AK_47-IMG_6584-black.jpg) informed the silhouette and color. [George E. Koronaios's Athens museum photograph](https://commons.wikimedia.org/wiki/File:Soviet_automatic_rifle_AK_47_at_Athens_War_Museum_on_November_22,_2022.jpg) is an additional reference link. No photos are bundled or used as textures.

## Review evidence

Blender 4.5.3, 27,016 triangles, six exported material surfaces, nine original 1536 px maps. The Blender file includes packed images. The static GLB uses runtime GLTFDocument loading within the review scene. It has no production rig or LODs.

Godot 4.7.2, Vulkan Forward+, High, RTX 4090, 1080p. Each view settled 190 frames and sampled 150. See [measurements](godot.log) for CPU, GPU, primitives, memory and percentiles. Both models were resident throughout. Memory and load time are not isolated.

| View | Mean ms current → preview | p95 ms | Draw calls |
|---|---|---|---|
| Forest | 1.80 → 1.78 | 2.15 → 2.10 | 713 → 677 |
| Office | 2.11 → 2.11 | 2.39 → 2.42 | 1229 → 1168 |
| Road | 1.95 → 1.97 | 2.29 → 2.33 | 1300 → 1264 |

The small timing differences are inconclusive. The single static mesh simplifies draw submission. The roadside view is suspended for profile inspection. Fixed camera studies omit hands, animation and customization. Lower-end performance, movement, alternate weather, actual pickup placement, production import and gameplay tests remain open. The dark finish loses detail in forest shade. The rear wood grain and highlights are clearer under the office light. Catalog validation returned zero errors and ten warnings on existing entries.

## Reproduce

Run surfaces.py with NumPy and Pillow, then study.py in a fresh background Blender process with factory settings. The script clears the Blender scene. Run preview.tscn from the project in Godot with user arguments consisting of this directory's absolute path, 1920x1080 and quick. The review uses a separate temporary profile and overwrites local captures.

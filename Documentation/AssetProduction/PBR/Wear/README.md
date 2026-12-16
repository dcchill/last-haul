# Shared wear pipeline 1.1

16 December 2026 · Local review · Godot 4.7.2 Forward+ on Intel Iris Xe

[Use the shared wear pass](../../../../tools/asset_pipeline/README.md#reusing-the-wear-pass) · [Both timing samples, job IDs and validation records](results.json) · [Original Checkpoint study](../Checkpoint/README.md)

These comparisons show the original on the left and the staged finish on the right. The source meshes, gameplay and live textures are unchanged.

| Comparison | What to inspect |
|---|---|
| [M4 mixed atlas](rifle_m4_carbine.jpg) | The metal catches broken highlights. The polymer stays duller. The markings are visible in the close view. All 14 surfaces received overrides in the studio, inventory and Woodlands at Northwest Ridge. |
| [Anodized lamp](lamp.jpg) | Fine marks interrupt the finish while the ochre transfer remains readable. One mask controls the existing material. |
| [Molded medical case](medical_case.jpg) | The lightly used shell shows restrained fading. Its metal channel stays at zero and the red markings retain their original materials. |

The M4 study records 17 collapsed UV triangles skipped in mask generation and 118 negative Z pixels corrected in the staged normals. The original occlusion channel matched the generated PNG byte for byte before GPU compression. Desktop S3TC imports used mipmaps on all three 2K textures. The extra texture allocation fell from 72.75 MiB in the previous uncompressed preview to 12.5 MiB. Both previews retain the original materials alongside temporary overrides.

## Repeat measurements

Each studio block used 12 warmup frames and 100 samples. Times below are mean viewport milliseconds for the second run, original → staged. Both runs kept the same geometry, draw and primitive counts within each pair.

| Asset | Draw calls | Primitives | CPU ms | GPU ms | Extra textures |
|---|---:|---:|---:|---:|---:|
| M4 | 25 | 25,677 | 0.473 → 0.481 | 1.546 → 1.541 | 12.50 MiB |
| Lamp | 5 | 4,954 | 0.118 → 0.134 | 0.466 → 0.731 | 6.12 MiB |
| Medical case | 10 | 927 | 0.089 → 0.139 | 0.498 → 1.149 | 4.69 MiB |

The M4 runs at 1440 × 840 in the main project. The other two use isolated 640 × 480 projects. GPU timing varied across runs. The first M4 sample went from 1.837 to 2.698 ms. Both prop previews increased GPU time in both samples. Measure a representative populated scene before adopting these materials more widely.

All 20 pipeline tests passed. The M4 remains review-only pending source clearance. Only the M4 received an inventory and player-view check. The other two comparisons cover neutral light, grazing light and approach distance. Other hardware, night, precipitation and sustained gameplay performance remain unverified.

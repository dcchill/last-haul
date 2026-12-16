# Checkpoint M4 wear study

These are the original study captures. See the [version 1.1 comparisons](../Wear/README.md) for the shared generator and compressed texture measurements.

16 December 2026 · Local review · Godot 4.7.2 Forward+

[Full model](neutral.jpg) · [Detail](detail.jpg) · [Woodlands](woodlands.jpg) · [Measurements and hashes](results.json)

![Studio comparison with the original on the left and the staged finish on the right](comparison.jpg)

The existing Last Haul model keeps its silhouette, markings and colors. The supplied photograph guided the finish. Broken silver highlights follow raised metal edges. Fine, grouped scratches interrupt the darker flats, while rubbed polymer stays more diffuse. The first pass looked cloudy and the second produced too many bright cuts. The final pass keeps fewer deep marks, narrower scratches and patches of intact coating.

[Opposite side, grazing light and approach](lighting.jpg) · [Inventory and player view](game.jpg)

The Woodlands comparison uses the same Northwest Ridge player pose in morning light at the Low preset and 67% render scale. Foliage shaders continue to move. The edge highlights still read in shade. The finest marks are easiest to see in the studio close-up. Rain, night, motion and optional HD art remain untested.

## Reproduction and scope

Use the [Checkpoint commands](../../../../tools/asset_pipeline/README.md#checkpoint-m4-wear-study) with seed 7401 and strength 1.25. This review uses job `rifle_m4_carbine-cf642bb98549` under `staging/asset_pipeline/jobs`. It contains the PNG captures, `maps/`, logs and `editable.blend`. Ucupaint contains the imported color layer. The Python adapter and cached Material Maker pattern reproduce the procedural work.

The three temporary 2048² maps are base color, tangent normal and packed occlusion, roughness and metallic. All 14 matching surfaces received local overrides in the studio, inventory preview and player view. Other artwork stays on its own materials. The original occlusion channel matches byte for byte. The staged normal map corrects 118 grazing source pixels. Mask generation skips 17 collapsed UV triangles and preserves the original mesh and UVs. The source GLB has 22,239 triangles.

This is a static cosmetic test. No live replacements, gameplay changes or shared material edits were made. Keep the study in review pending visual approval and the [existing source rights review](../../Equipment/Checkpoint/README.md).

## Verification

Godot loaded the maps in an isolated import project. The studio retained the same model transforms, mesh identities, 25 draw calls and 25,677 rendered primitives at 1440 × 840. The preview holds the original textures alongside uncompressed staged textures with mipmaps, adding 72.75 MiB of texture memory. Release compression and memory remain unverified.

Timings use 100 frames per block after 12 warmup frames on Intel Iris Xe, with 2× MSAA and post-processing disabled. The first sample overlapped the headless tests. The [recorded repeat](results.json) ran after they finished. Mean viewport CPU time went from 0.465 to 0.457 ms and GPU time from 1.369 to 2.217 ms. The uncompressed preview and timing variation limit how well this predicts gameplay cost.

All 13 pipeline tests passed. The six headless game suites reported 9,355 checks and zero assertion failures. They also logged resource UID and navigation warnings, 25 leaked objects, five retained resources and an allocator error at shutdown. These diagnostics remain unresolved. The staged studio and Woodlands runs exited cleanly.

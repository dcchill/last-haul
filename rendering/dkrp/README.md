# Dithered Impressionism prototype

> This document describes existing assets and implementation choices. For new visual work use the [current art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and the approved Woodlands reference.

This renderer is opt-in through the shader lab and playable Project Eden art benchmark. The main game and other maps require a separate integration after visual approval.

## Run the previews

```powershell
$godot = '.\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path . res://rendering/dkrp/tests/shader_lab.tscn
& $godot --path . res://rendering/dkrp/tests/eden_preview.tscn
```

Use **F5** to open Graphics settings, **F6** to open the shader lab controls, and **F7** to toggle DKRP. Graphics settings save independent Kuwahara and dither switches and strength sliders. Strength is a percentage of the active profile, with 0% equivalent to that effect being off. The lab controls provide presets, lighting, camera positions, sight selection, split comparison, PNG capture and GPU pass timings. Lab profile save and load use `user://dkrp_custom.tres`. The starting [Dithered Impressionism profile](profiles/dithered_impressionism.tres) is a Godot resource.

The lab stages concrete, brick, oxidized steel, a Meshy outboard motor, a procedural bench, a workbench and microscope, mixed-resolution material samples, reeds, palms, water, loot, a runner and scavs. Its range lanes place scavs at 5, 12, 25, 50, 100 and 150 m from the fixed camera. The range view disables fog for that comparison. Eden uses its authored fog and existing benchmark asset instances.

| Preset | Filter buffer | Sectors | Base radius cap in filter pixels |
| --- | --- | ---: | ---: |
| Off | Bypass | 0 | 0 |
| Low | Half | 4 | 2 |
| Medium | Half | 4 | 3 |
| High | Half | 8 | 4 |
| Ultra | Full | 8 | 5 |

The revised profile uses radius scale 2.0 and anisotropy 0.90. Close, coherent texture stretches the outer samples along the surface tangent, with the extra reach fading by the equivalent of 28 m at the reference camera FOV. The preset still controls the base radius and sample budget. Radius scale 1.0 and anisotropy 0.75 reproduce the previous painterly treatment.

## Rendering and compatibility

1. Godot 4.7.2 Forward+ supplies linear HDR color, reverse-Z depth and the encoded normal and roughness buffer to the preview camera's pre-transparent callback.
2. The half-resolution structure tensor estimates tangent and coherence from scene luminance gradients. The Kuwahara pass gathers overlapping anisotropic sectors, rejects geometry discontinuities and weights sector means by variance. Wider kernels use a bounded set of screen-stable taps.
3. Reconstruction samples the filtered buffer with depth and normal weights at the internal 3D resolution. It restores the original pixels according to silhouette, projected feature size, distance, luminance and near-camera protection. The result stays in HDR for Godot's existing tonemapper. The pass also writes a display dither weight into an R8 texture.
4. The existing canvas screen shader uses the weight after scene tonemapping and grading. It blends luminance rounding with Bayer or a static tiled blue-noise rank texture. The UI then draws above the screen shader. No temporal buffers or previous frames are sampled. [Godot 4.7 compositor ordering and normal buffer](https://docs.godotengine.org/en/4.7/classes/class_compositoreffect.html)

The effect uses frame-local scene buffers and its own reusable intermediate textures. There is no identity or hostility input. Occluded surfaces cannot contribute to the geometry mask. The geometry buffers do not supply material or entity categories, so the 0.75 maximum environmental blend and geometry-based suppression approximate the requested surface targets. Per-category blend ceilings for character interiors and loot remain unverified.

The scope SubViewport retains its existing rendering path. In the preview, aim-down-sights bypasses DKRP across the camera at default optic protection. This covers iron sights, illuminated reticles and magnified or thermal displays with the same rule. Opaque geometry closer than 1.35 m is protected by depth. Alpha water, glass and weapon effects render after the Kuwahara pass. Display dithering follows the opaque protection underneath them, so general transparent objects do not have their own display mask.

The preview bypasses DKRP under MSAA because a second multisample resolve can replace the color produced before transparency. FXAA and SMAA remain available through existing graphics settings. Compatibility and headless have no applicable RenderingDevice. The compositor skips multiview. Infection pulses and glitches draw in the existing HUD. The Night Vision trait adjusts camera exposure through Godot's built-in post-processing and has no separate optic feed.

## Reproduce the review

Use the preview scenes with a writable output directory on a graphical session. Omitting the optional mode captures the scene with matched Off and High views, lighting changes, dither only, split and two alternate intensities.

```powershell
$out = 'C:/Users/dsmar/Documents/Last Haul DKRP Review'
& $godot --path . --resolution 1920x1080 res://rendering/dkrp/tests/eden_preview.tscn -- "--dkrp-capture=$out/eden"
& $godot --path . --resolution 1280x720 res://rendering/dkrp/tests/shader_lab.tscn -- "--dkrp-capture=$out/optics" --dkrp-optics
& $godot --path . --resolution 1280x720 res://rendering/dkrp/tests/shader_lab.tscn -- "--dkrp-capture=$out/verify" --dkrp-verify
& $godot --path . --resolution 1280x720 res://rendering/dkrp/tests/shader_lab.tscn -- "--dkrp-capture=$out/motion" --dkrp-motion
& $godot --path . --resolution 3840x2160 res://rendering/dkrp/tests/shader_lab.tscn -- "--dkrp-capture=$out/perf-4k" --dkrp-perf
```

The performance run uses an identical fixed lab camera for Off and High. Each run warms for 12 frames and samples 45 uncapped frame intervals. GPU timestamps span the three compute passes. Wall-frame intervals include the scene and CPU, the normal prepass and display composition. The recorded internal width and height come from the RenderingDevice buffers.

## Measured performance

Godot 4.7.2 Forward+, Vulkan, Intel Iris Xe. All figures are medians in milliseconds. The table records the original profile before the stronger Kuwahara revision.

| Internal resolution | Off wall frame | High wall frame | High compute GPU | RTX 4090 compute target |
| --- | ---: | ---: | ---: | ---: |
| 1920 × 1080 | 20.04 | 28.83 | 9.47 | <1.5 |
| 2560 × 1440 | 32.06 | 52.30 | 20.52 | <2 |
| 3840 × 2160 | 48.23 | 88.11 | 38.52 | <4 |

The bounded outer gather reduced the measured 4K compute median from 76.63 ms to 38.52 ms on this adapter. All three measurements exceed the numerical targets on Iris Xe. RTX 4090 timings are pending because the development session exposed only Iris Xe.

The revised profile measured 10.24 ms median compute at 1080p in the same lab workload on Iris Xe. The revised Eden captures and twelve matched clear-range poses completed. The 25 m, 50 m, 100 m and 150 m targets remained visible in the range comparison.

## Validation for visual approval

- The Forward+ capture harness completed the lab and Eden runs, all four active presets, Off, the diagnostic views, the odd-sized 1281 × 721 resize and the MSAA bypass. The graphical lab with its debug panel also booted.
- Five fixed aim-down-sights pairs were pixel-identical at default optic protection, including white-hot thermal imaging. The existing graphical thermal occlusion test separately passed, including concealment behind a wall. The lab also captured the weapon light and held muzzle flash with DKRP active.
- The clear-range comparison kept the 25 m and 50 m targets visible. The sampled regions at 100 m and 150 m were pixel-identical in the starting pose. Twelve matched camera and actor poses provide a motion check. This stage uses translated and rotated models and has no combat AI.
- The baseline Eden traversal and interaction smoke test passed. The isolated art-direction suite passed 71 checks. The broader suites did not complete cleanly. The thermal suite hit a fixture setup error and the water suite logged a freed-instance call. Baseline and DKRP Eden boots emitted the same seven texture RID warnings at shutdown.
- Native-resolution concrete, tiling and pavement make the wider strokes easiest to see. Bright and dark materials, outdoor foliage, water and glass have screenshot coverage. Sustained combat and the live infection HUD still need gameplay coverage. The preview does not classify all foliage, loot or character interiors by material or entity category.

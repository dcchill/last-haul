# DLSS

DLSS Super Resolution and DLAA are offered as the **DLSS** upscaler choice (Display / Graphics > Screen, and the main menu settings). They come from the third-party GDExtension [godot-latency-upscaling](https://github.com/M-Rocchinotti/godot-latency-upscaling) in `addons/latency_upscaling/`. Stock Godot 4.7.2 has no DLSS: its scaling modes are bilinear, nearest, FSR 1, FSR 2 and MetalFX, and no compositor hook runs after its temporal upscale.

Status: wired up, **not yet run on an NVIDIA GPU**.

## How it works

- The addon installs an in-process Vulkan layer at start-up and registers the `LatencyUpscaling` singleton. With an RTX GPU and NVIDIA's runtime installed, it puts the root viewport in Godot's FSR2 mode at the size DLSS asks for and runs DLSS in place of FSR2 inside Godot's frame. Godot's tonemap, glow and auto exposure then run at output size on the DLSS image.
- `ScreenFx` (`scripts/core/screen_fx.gd`) drives it. It reaches the singleton through `Engine` (`ScreenFx.dlss_addon()`), so the game parses and runs where the addon is missing.
  - The DLSS choice (`upscaler` = 4) sets the root viewport to FSR2 at the render scale. That is the fallback wherever DLSS cannot run (no addon, no RTX GPU, no runtime) or stops.
  - `_apply_dlss()` sets `dlss_quality` from `Game.settings.dlss_quality` and sets `dlss_enabled` only for the DLSS choice. The addon enables DLSS on its own by default, so every other choice switches it off explicitly. Blocky upscale and F8 (treatment off) also switch it off.
  - While DLSS runs, it sets the render size per mode, and the render scale setting does not apply. Approximate sizes at 1920 × 1080 output: DLAA 1920 × 1080, Quality 1280 × 720, Balanced 1114 × 626, Performance 960 × 540, Ultra Performance 640 × 360.
- Settings menus show `ScreenFx.dlss_status()`, the addon's own status line (`active (...)`, `off: <reason>`, `unavailable: <reason>`).
- The addon's NVIDIA Reflex is turned off in `project.godot` (`latency_upscaling/reflex/mode=0`). Reflex was not part of this change, and it conflicts with the existing `Engine.max_fps` limiter.
- Only the root viewport is upscaled; sub-viewports (scopes, thermal views) are not.

## Setup on a machine that builds or tests DLSS

1. The addon: release v1.0.0, `godot-latency-upscaling-v1.0.0.zip`, SHA-256 `a562dd3724ada310f98a0e6d6330de42cdf3ee6e6e65cabddb58fa26185f6dc4`, MIT. Unzip so that `addons/latency_upscaling/` sits at the project root. The repository's "Download ZIP" has no DLLs.
2. NVIDIA's runtime (Streamline 2.14.1 and `nvngx_dlss.dll`) is not in the addon or this repository. Enable the **Latency & Upscaling** plugin (Project Settings > Plugins). It shows NVIDIA's licences and downloads the runtime into `addons/latency_upscaling/bin/nvidia/` (git-ignored) only after you accept the NVIDIA RTX SDKs licence. It records who accepted.
3. Restart the editor after adding the addon. The Vulkan hook is installed only at process start.

Requirements to run DLSS: Windows x64, Vulkan Forward+, GeForce RTX 20 series or newer, driver 512.15 or newer. Elsewhere the addon does nothing and reports why.

## Exports

The Windows export carries the runtime in `nvidia/` beside the executable while the plugin is enabled, the runtime is installed and `latency_upscaling/dlss/enabled` is on (the default). An export for any other platform must exclude `addons/latency_upscaling/*`.

## First test on an RTX machine

- Pick DLSS and each mode, and check that the status line reads `active (...)`.
- Look for ghosting on foliage, chain-link and thin wires, on the flashlight, and on aiming down sights through scope sub-viewports.
- Check that teleports and zone loads do not smear. The addon resets DLSS history on camera switches and large jumps. Call `ScreenFx.dlss_addon().reset_dlss_history()` on cuts it misses.
- Compare frame time with FSR 2.2 at the same render size.
- If the addon misbehaves, `GODOT_LATENCY_UPSCALING_DISABLE=1` turns it off completely without removing it.

## Before shipping

NVIDIA's licence requires end-user terms at least as protective of NVIDIA, attribution to the DLSS SDK, NVIDIA's prior approval for any use of the NVIDIA marks, and a notification to NVIDIA before a commercial release (https://developer.nvidia.com/sw-notification). See `addons/latency_upscaling/THIRD_PARTY_NOTICES.md`. The addon also patches `godot.exe`'s imports in memory, so test it with any anti-cheat before release.

# Texture Stylizer

> This optional tool preserves a legacy workflow. Keep native PBR detail and mipmapped world filtering for new production work unless an asset-specific use calls for this treatment. See the [current art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md).

Standalone CLI for explicit texture-channel processing and read-only Godot inventory. Each trial preserves source bytes and publishes output in a fresh folder. It never installs textures into the game.

## Setup and use

From the repository root, with Python 3.10 or newer:

```powershell
python -m pip install -r tools/texture_stylizer/requirements.txt

# Decode, validate and process without writing files.
python -m tools.texture_stylizer assets/textures/wood.png --channel albedo --dry-run

# Create an isolated trial outside the project.
python -m tools.texture_stylizer assets/textures/wood.png --channel albedo --resolution 256 --output "$env:TEMP/lhts-trials"

# Read-only JSON inventory; individual scan errors produce exit code 1.
python -m tools.texture_stylizer.inventory .

python -W error::DeprecationWarning -m unittest discover -s tools/texture_stylizer -v
```

Direct invocation of `trial.py` and `inventory.py` also works. Exit codes: 0 success, 1 processing/scan failure, 2 invalid CLI syntax, 130 cancellation. Dry-run validates processing and returns the predicted output hash; it does not check output permissions or disk space.

## Processing contract

Choose channels from material bindings, not filenames. Color spaces and material roles are not inferred. Accepted inputs: single-frame 8-bit PNG/JPEG/WebP in RGB, RGBA, L, LA or palette mode. Normal maps require RGB/RGBA. ICC profiles, EXIF rotation, higher bit depth, animation and images above 16,777,216 pixels are rejected. Bake orientation and convert profiled color images to untagged sRGB externally first; never color-convert data maps.

`--resolution` limits the longest dimension. Aspect ratio is retained to the nearest integer pixel; images are never enlarged. Output is RGBA PNG. Alpha is sampled independently using nearest sampling.

| Channel | Behavior |
| --- | --- |
| `albedo` | Nearest resize, subtle noise reduction and color quantization. |
| `normal` | Decode, scale XY, average components, renormalize, encode. OpenGL +Y; use `--flip-normal-y` for Y conversion. |
| `roughness` | Box resize and optional median blend of linear data. |
| `metallic` | Nearest resize preserves discrete sampled classes. |
| `ao` | Box resize of linear data. |
| `orm` | Red AO, green roughness, blue metallic processed independently. |
| `passthrough` | Nearest resize only; exact RGBA pixels at unchanged dimensions, without original metadata/encoding. |

Defaults: detail reduction **0.15**, color simplification **0.33**, normal strength **0.6**, roughness simplification **0.5**, resolution **256**. Strengths accept finite values from 0 to 1. Set `--detail-reduction 0` to disable noise reduction, or `--color-simplification 0` to disable quantization. `--flip-normal-y` requires `--channel normal`.

Engine v3 enables a subtle 15% blend with a 3x3 median noise filter by default, after nearest resizing and before color quantization. It smooths opaque albedo only and protects differences above 32 byte levels; textures containing transparency skip this filter. This reduces existing noise rather than adding grain. Low-contrast lettering can still soften. Engine v2 had disabled smoothing; the original experimental strength was 0.65.

## Outputs and recovery

Every trial folder contains the original bytes (`original.<extension>`), `processed.png` and `manifest.json`. The manifest records SHA-256 hashes, filenames, dimensions, source format/mode, explicit channel/profile, normal convention, engine and Pillow/NumPy versions, and UTC creation time. Identical source bytes, parameters and runtime versions produce identical PNG bytes; trial identifiers/timestamps differ.

Direct reuse of a managed `processed.png` is rejected. Renaming or copying it bypasses this provenance check; start from the original.

Write failures and Ctrl+C remove staging output. Completed trials remain untouched. Folder publication prevents partial results during normal operation; power loss or forced termination can leave `.lhts-*` staging directories. Remove abandoned staging folders only when no job is running. Power-loss durability is not guaranteed. Originals are never overwritten, so no restore/install command is needed.

## Production boundaries

This CLI supports isolated standalone processing. Artwork still requires visual approval under the [art bible](../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md). There is no GUI, batch scheduler, preset library, GLB writer, automatic asset replacement or Godot import mutation.

Nearest alpha preserves sampled values, **not total cutout coverage**. Downsampling can remove thin foliage and labels. Atlas padding, seamless tiling, texel density, normal response and shimmer require asset-specific Godot checks. Use consistent dimensions across a material set. Arbitrary packed maps, two-component normals and shader-specific linear albedo detail need separate preparation.

Inventory lists images under `assets/`, literal `res://` references and standard GLB material slots. It skips `.git`, `.godot` and `__pycache__`; UIDs, dynamic/transitive references and extension bindings remain unresolved. An empty reference list does not prove that a texture is unused.

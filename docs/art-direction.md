# Art direction: implementation notes

The creative authority is [design/01_ART_DIRECTION_BIBLE.md](design/01_ART_DIRECTION_BIBLE.md): grimy PS2-era survival horror, built from restrained geometry, texture-led detail and atmosphere. This page explains how the game implements that look, and where to change it.

## Surfaces

**Materials.** `Mats.get_mat(key)` ([scripts/art/mats.gd](../scripts/art/mats.gd)) is the only material source for code-built meshes (`MeshKit`). A material is defined in two places:

- **`DEFS`** gives the palette tint, roughness, metallic value and mode.
- **`TEX`** gives the photo texture, its repeats per metre and its detail mix.

Material modes:

| Mode | Built as | Used for |
|---|---|---|
| `world` | `shaders/surface.gdshader`, world-space triplanar | Architecture and ground |
| `obj` | `shaders/surface.gdshader`, object-space triplanar | Props |
| `flat` | `StandardMaterial3D` | Paint, stains, flat accents |
| `glass` | `StandardMaterial3D` | Glass, chain-link |
| emissive | `StandardMaterial3D` | Lamps, screens, fire |

Tints are desaturated by `DESAT`, except the functional `ACCENTS`, which keep their colour.

**Surface shader.** For each pixel, the shader computes:

```
albedo = tint × (photo detail × 2) × grime
```

- The photo detail is normalised to mid-grey, so the tint keeps control of hue.
- Grime combines three things: large blotches, vertical water streaks on walls, and darkening at the foot of walls.
- A negative mip bias keeps detail crisp.

MeshKit meshes have no UVs, and their walls are single quads. Vertex-colour grime, which the bible describes, would need subdivided walls. The shader computes the grime per pixel instead, which gives the same result.

**Textures.** The textures in [assets/textures](../assets/textures) are CC0 ambientCG photos. [CREDITS.md](../assets/textures/CREDITS.md) lists each source.

To change or add a texture:

1. Download the ambientCG `<id>_1K-JPG.zip` into its own folder.
2. Add a row to `SETS` in [tools/textures/prep_textures.gd](../tools/textures/prep_textures.gd).
3. Run:

   ```
   godot --headless --path . --script res://tools/textures/prep_textures.gd -- <download dir>
   ```

4. In the new `.png.import` file, set `compress/mode=2` and `mipmaps/generate=true`.

Never use nearest filtering on textures.

## Imported models (infected, survivors, weapons)

The cmodel GLBs use flat-shaded per-face palettes. They are adapted in engine rather than re-exported:

- `InfectedModels._matte` (`kind` "infected" or "survivor") and `WeaponModels._matte` desaturate the palette with `Mats.weathered_palette` and switch to linear filtering. Every face samples the centre of its swatch, so swatches don't bleed into each other.
- They add `Mats.grime_pass(kind)` as the material's `next_pass`. This is a multiply-blend shader ([shaders/grime_pass.gdshader](../shaders/grime_pass.gdshader)) that adds object-space grime and caked filth low on the body.
- Infected also get sickly yellow-green mottling, dried stains, a darker value and a damp sheen.
- Infected meshes render on `GrungeDecals.CHARACTER_LAYER` (bit 12), so world decals never paint onto them. Bits 10 and 11 belong to the DPM first-person body.

## Story decals

[scripts/world/grunge_decals.gd](../scripts/world/grunge_decals.gd) runs once per build and places Godot `Decal` nodes.

**Placement:**

- **Rooms:** each room is seeded by its position, so a room shows the same history every raid.
  - Most rooms get floor grime.
  - Leaks, drips and streaks run down solid wall. Placement uses `Interiors._solid_spans`, so nothing crosses a door or window.
  - Clinical and contamination recipes get blood pools, or drag smears that point at the door.
  - The odd scorch mark.
- **Facades:** leaks down the outside of every `bld` footprint.

**Budget:** `MAX_DECALS` (2600) caps the total. Decals fade from 32 m, so only a few dozen draw at once.

**Textures:** decal textures are RGBA images. The `DECALS` table in the same prep tool builds them from CC0 masks, and recolours those masks for blood and scorch.

## Atmosphere

**Environment.** `ZonePerimeter._environment()` sets up:

- dense exponential depth fog in the zone's colour
- weak sky ambient
- AgX tone mapping and SSAO
- bloom only on real lights (threshold 0.9)
- thin volumetric haze, so flashlight and practical beams read

**Per-zone grade.** [scripts/world/zone_grade.gd](../scripts/world/zone_grade.gd) blends a mood for each district by camera position, with 35 m soft edges.

Each mood sets:

- fog colour and density
- ambient level
- haze
- screen grade

Districts: campus (clinical green), neighborhood (grey-green), office park (grey-blue), city blocks (yellow-brown).

The camera counts as indoors when it is inside a furnished room, or when a ray finds a slab overhead. Indoors, the mood switches by room recipe:

- interior (yellow-brown)
- clinical (cold green)
- contaminated (red-black)

Dusk darkens every mood toward near-black fog. The grade node also emits indoor dust motes and a sparse outdoor ash drift.

**Practical lights:**

- **Ceiling fixtures:** `BuildingKit.light()` shifts near-white light toward a stale fluorescent green-yellow at 85% energy. About a third of ceiling and emergency fixtures flicker ([scripts/world/flicker.gd](../scripts/world/flicker.gd)).
- **Streetlights:** every third one is a sodium practical (`ZonePerimeter.prop`).
- **Flashlight:** warm, with visible falloff and volumetric fog energy, so the beam shows.

## Screen treatment

`ScreenFx` (autoload, [scripts/core/screen_fx.gd](../scripts/core/screen_fx.gd)) renders the 3D view at `render_scale` (default 0.5) with bilinear upscaling. [shaders/screen_fx.gdshader](../shaders/screen_fx.gdshader) then applies, in order:

1. optional blocky upscale
2. unsharp-mask sharpen
3. zone grade
4. contrast S-curve, eased in deep shadows, plus a light black crush
5. film grain on the internal pixel grid, heavier in the dark
6. vignette
7. optional scanlines
8. 24-level ordered dither

MSAA is off by design.

**Settings** (in `Game.settings`, shown in the menu):

| Setting | Default |
|---|---|
| `post_fx` | on (F8 toggles) |
| `render_scale` | 0.5 |
| `blocky_upscale` | off (opt-in) |
| `sharpen` | 0.6 |
| `grain` | 0.65 |
| `dither` | 0.8 |
| `scanlines` | 0 |
| `flicker` | 1.0 (0 = steady lights) |
| `haze` | on |

The HUD sits above the effect layer and stays sharp.

## Review

```
godot --path . --position -4000,-4000 res://tests/screenshot.tscn -- raid:x,y,z,yaw,pitch,FLAGS out.png
```

`--position -4000,-4000` keeps the window off-screen.

Review flags:

| Flag | Effect |
|---|---|
| `F` | Freeze the camera |
| `f` | Flashlight on |
| `e` | Spawn infected |
| `D` | Dusk |
| `O` | Fog weather |
| `X` | Screen treatment off |
| `K` | Blocky upscale |
| `p` | Print performance, dressing stats and the nearest decals |

Review every look change with `X` as well. The bible requires assets to read with post-processing off.

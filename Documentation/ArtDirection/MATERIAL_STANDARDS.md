> Supersession (2026-12-07): [Cinematic Low-Poly Biopunk v4](LAST_HAUL_ART_BIBLE.md) overrides conflicting numbers, texture filtering, proportions and visual guidance below. This text records the legacy production system; frozen maps retain it. New adoption is opt-in through the Eden benchmark.

# Material standards

Part of the [art bible](LAST_HAUL_ART_BIBLE.md). Values are **PROPOSED** unless marked. Materials give Stylized Low-Poly Realism its physical believability: they add surface richness to simple geometry without turning it into noise. Phase 2 built the library; what testing changed is listed in sections [11](#11-changes-from-phase-2-testing) and [12](#12-changes-from-the-version-3-revalidation).

## 1. What exists now

- `Mats.get_mat(key)` ([mats.gd](../../scripts/art/mats.gd)) is the only material source for code-built and Blender prop meshes. **DECIDED: it stays.** New families are added behind it, so map and prop data don't change.
- [surface.gdshader](../../shaders/surface.gdshader) samples **one colour detail map** triplanar, normalised to mid-grey, then applies tint and procedural grime. No normal, roughness or ambient-occlusion maps.
- 19 ambientCG sets at 512 px (two at 256) in `assets/textures`, colour only.
- MeshKit meshes and most prop GLBs have no usable UVs.

So the biggest gain for the least rework is adding normal and ORM maps to the triplanar path. The full PBR versions of the 19 sets we already use are CC0 and free to fetch.

## 2. Texel density and resolution

| Use | Texel density | Texture size |
|---|---|---|
| Tiling architecture and ground | 512 px/m (floor of 256) | 1K covering about 2 m |
| Large flat surfaces seen far away (roofs, asphalt) | 256 px/m | 1K covering about 4 m |
| Medium and large props | 512 px/m | Families; 512 unique, 1K for large |
| Small props and clutter | 512 px/m | Shared 2K atlas; 512 unique |
| Hero assets | 1,024 px/m | 2K |
| Characters and infected | about 512–1,024 px/m, highest on head and hands | 1K body, 512–1K gear; 2K for bosses |
| First-person weapon and arms | 1,024–2,048 px/m where the camera is close | 1K–2K |

- **No 4K textures in the game.** Download higher sources if useful, but import at these sizes.
- Linear filtering with mipmaps. **DECIDED, existing rule:** nearest filtering is for the UI canvas only.

## 3. Maps and formats

Standard set per family:

| File | Content | Colour space | Import |
|---|---|---|---|
| `<name>_albedo` | Base colour, no baked light. Shared families store detail around mid-grey, tinted by the shader | sRGB (tiling families: read as data) | VRAM compressed, high quality |
| `<name>_normal` | Tangent normal, **OpenGL (+Y)** | Linear | Normal map (Godot compresses RG) |
| `<name>_orm` | R ambient occlusion, G roughness, B metallic | Linear | VRAM compressed |
| `<name>_mask` (optional) | R wear, G grime, B tint area | Linear | VRAM compressed |
| `<name>_emission` (optional) | Emitters only | sRGB | VRAM compressed |

- ambientCG: use `NormalGL`. Poly Haven: use `nor_gl` and the `arm` map, which is already ORM-packed.
- Displacement maps are not shipped. Use them in Blender to bake if needed.
- Export already targets S3TC and BPTC.

Approximate GPU memory with mipmaps: 1K set of three maps about 3–4 MB, 2K set about 12–16 MB.

## 4. PBR value rules

| Property | Rule |
|---|---|
| Albedo | sRGB 30–240. Fresh snow and charcoal are the only things near the ends. Most surfaces sit at 60–180 |
| Metallic | 0 or 1. In-between only through a mask at paint, rust or dirt edges. Rust, paint and dirt are non-metal |
| Roughness | Never a single flat value on a surface larger than 0.5 m |
| Normal | Subtle; it supports the low-poly form and never fakes a different one. If the surface looks embossed under the flashlight, halve it |
| AO | Cavities only. No directional shading |
| Detail frequency | Broad variation first, mid-size wear second, fine grain barely. No crawl or sparkle at 5 m |

## 5. Core families

These cover most of the world. All are built; ground is three families (`asphalt`, `soil`, `gravel`) and contamination is a variant.

| Family | Albedo (sRGB, mid) | Roughness | Metallic | Existing `Mats` keys it replaces | Candidate source |
|---|---|---|---|---|---|
| Painted industrial metal | tinted, 60–170 | 0.40–0.70 | 0 (1 at chips) | `metal_olive/grey/blue/white/yellow/red/black` | ambientCG Metal041B; Poly Haven painted metals |
| Bare steel | 150–180 | 0.30–0.60 | 1 | `steel`, `steel_dark`, `metal_galv`, `chrome`, `brass` (tint) | Poly Haven metal plates |
| Stainless steel | 170–200 | 0.20–0.40 | 1 | new | ambientCG (research) |
| Concrete | 100–160 | 0.70–0.95 | 0 | `concrete*`, `sidewalk` | Concrete034/031; Poly Haven worn floor and cracked wall |
| Painted drywall and plaster | tinted, 120–200 | 0.70–0.90 | 0 | `plaster*`, `siding_*`, `panel_mauve` | Plaster007, PaintedPlaster016 |
| Ceramic tile | 150–210 | 0.15–0.40, grout 0.85 | 0 | `tile`, `tile_white` | Tiles107 |
| Plastic and polymer | tinted | 0.35–0.65 | 0 | `plastic_*`, `polymer*` | Shared noise-based roughness |
| Rubber | 35–60 | 0.75–0.95 | 0 | `rubber` | research |
| Fabric | tinted | 0.80–1.0 | 0 | `fabric_*`, `canvas`, `tarp*`, `mattress`, `leather` | Fabric026 |
| Glass | tinted, alpha | 0.02–0.25 | 0 | `glass*` | Shader parameters plus grime mask |
| Wood | 70–160 | 0.40–0.80 | 0 | `wood*`, `plywood` | Planks023A, WoodFloor041 |
| Ground (asphalt, soil, gravel) | 50–130 | 0.80–0.98 | 0 | `asphalt`, `dirt`, `gravel`, `grass*`, `sand` | Asphalt025C, Ground037/079S/080, Gravel023 |
| Rusted metal (surface that is mostly rust) | 60–130 | 0.80–0.95 | 0 | `rust*` where present | Rust009 |
| Biological | tinted, 60–170 | 0.25–0.75, varied | 0 | organic tissue keys | Unique maps; research |
| Dirt, grime and contamination (layer) | 40–110 | 0.85–1.0 dry, 0.10–0.30 wet | 0 | shader grime, decals | SurfaceImperfections003, Leaking006/012A/017B |

Other existing keys (foliage, water, emissives, decals) keep their own shaders until their asset group migrates. The `biological` family covers new organic tissue.

## 6. Variants

A variant is **parameters and masks over one texture set**, never a new full set.

| Variant | How |
|---|---|
| Clean | Base maps |
| Aged | Roughness raised, albedo slightly shifted and desaturated, fine dust on up-facing faces |
| Dirty | Grime mask darkens and roughens cavities, floor line and drip paths |
| Damaged | Edge and chip mask reveals a second layer (primer, bare metal, substrate) |
| Weathered | Streaks on vertical faces, sun fade on top and south faces |
| Rusted | Rust layer blended by mask: orange-brown albedo, roughness 0.8+, metallic 0, its own normal |
| Contaminated | Dry dark growth inside a wet, darkened rim, heaviest at the floor line |

- Key form, settled in Phase 2: `pbr_<family>[_<colour>][@variant]`, for example `pbr_metal_painted_olive@rusted`. Leaving out the colour gives the family default; `@clean` is the same as no suffix. The `pbr_` prefix keeps new keys apart from existing ones such as `concrete`, `rubber` and `tile_white`.
- Per-instance variety comes from vertex colour or instance uniforms, not duplicate materials. MultiMesh instances can't each have their own material.
- Modular prop conditions (`worn`, `damaged`, `abandoned`, `contaminated`) map onto these variants.
- Existing `Mats.still` (no vertex wobble) becomes the only behaviour once PSX effects are removed.

## 7. Trim sheets, atlases and decals

**Trim sheets** (2K, tiling horizontally, 512 px/m, so each sheet spans 4 m):

| Sheet | Strips, as height in metres (pixels) |
|---|---|
| `trim_institutional` | Skirting 0.10 (51) · chair rail 0.12 (61) · door frame face 0.08 (41) · window frame 0.08 (41) · ceiling edge 0.10 (51) · corner guard 0.10 (51) · cable trunking 0.12 (61) · stainless kick plate 0.30 (154) |
| `trim_industrial` | Steel angle 0.08 (41) · I-beam flange 0.20 (102) · checker plate edge 0.15 (77) · hazard stripe 0.15 (77) · duct seam 0.40 (205) · rubber bumper 0.20 (102) · weld seam 0.05 (26) |

Leave 8 px padding between strips. Unused height is reserved for later strips; don't rearrange a shipped sheet.

**Atlases** (2K): `atlas_signage` (MedTac and Eidolon signs, labels, hazard and wayfinding marks), `atlas_clutter` (paper, packaging, small debris), `atlas_devices` (screens, keypads, gauges, ports).

**Decals:** keep the existing `Decal` workflow, add normal and ORM to damage decals where it reads. Keep the current budget of about 2,600 per map with distance fade, and re-measure after adding maps.

## 8. Unique textures

Allowed for: characters, infected, first-person weapons, hero assets, signage, and imported assets whose quality depends on their own maps. Even then, downscale to the table in section 2 and repack to ORM. Calm scan-derived detail until it sits beside the shared families. Existing tintable scav texture sets stay tintable.

## 9. Files and provenance

```
assets/materials/<family>/<name>_{albedo,normal,orm}.png   # shared families (new)
assets/third_party/<source>/<asset_id>/                     # imported assets, with LICENSE.txt
```

Every third-party map gets a catalog row and a line in the folder's `CREDITS.md`. Extend [prep_textures.gd](../../tools/textures/prep_textures.gd) to build full sets instead of writing a second tool.

## 10. The library as built (Phase 2)

| Piece | Where |
|---|---|
| Definitions: families, colours, variant parameters, per-family wear response | [pbr_materials.json](../../data/pbr_materials.json) |
| Material builder and key parser | [pbr_lib.gd](../../scripts/art/pbr_lib.gd); `Mats.get_mat` forwards `pbr_` keys to it |
| Shaders | [pbr.gdshader](../../shaders/pbr.gdshader), [pbr_glass.gdshader](../../shaders/pbr_glass.gdshader) |
| Textures and credits | [assets/materials](../../assets/materials/CREDITS.md) |
| Download and build | [fetch_ambientcg.py](../../tools/textures/fetch_ambientcg.py), then `prep_textures.gd -- <download_dir> --pbr` |
| Test scenes | `tools/realism/review.tscn`, views `materials[:sun|overcast|interior|flashlight]` and `colours` |

Families: `metal_painted`, `steel`, `stainless`, `concrete`, `drywall`, `tile`, `plastic`, `rubber`, `fabric`, `glass`, `wood`, `asphalt`, `soil`, `gravel`, `biological`. Each takes the seven variants.

Projection is chosen by the caller, one shader for all three: world triplanar (architecture), object triplanar (meshes without UVs) and mesh UVs where one unit is one metre (Blender assets, props, door leaves).

Per surface, the only instance uniform is `floor_y`, the floor height used for the dirt line.

## 11. Changes from Phase 2 testing

| Standard said | Built | Why |
|---|---|---|
| Add PBR sampling to `surface.gdshader` | Separate `pbr.gdshader` | Existing materials and maps keep exactly their current look |
| Keys `<family>_<colour>` | `pbr_` prefix | Collisions with existing `Mats` keys |
| PNG texture sources | JPEG at quality 93, VRAM compressed on import | Library is about 5 MB in the repository and 27 MB in video memory |
| Albedo imported as sRGB | Normalised albedo is read as data, then multiplied by twice the tint | Reading it as sRGB made every surface far too dark |
| One wear mask per set (`_mask`) | One shared mask for all families: chips, rust patches, grime | Variants stay parameters; one texture instead of ten |
| Normal maps as downloaded | Depth scaled per family, 0.22 (painted metal) to 1.0 (tile) | Full strength looked embossed under the flashlight, as section 4 warns |
| Trim sheets and atlases | **Not built** | Trim modules use library materials, which was enough for the prototypes. Build the sheets when a pilot area shows repetition or draw-call cost that they would fix |
| `mip_bias` to be tested at 0 | `surface.gdshader` untouched; the new shader applies no bias | Not compared side by side |

## 12. Changes from the version 3 revalidation

| Change | Why |
|---|---|
| Families `wood`, `asphalt`, `soil`, `gravel`, `biological` | Missing core families. `biological` has a wetness parameter |
| Variant `contaminated` | The contamination layer, and a home for the modular `contaminated` condition |
| `dirty` grime 0.8 → 0.52; streaks weaker and wider | Walls read as camouflage on low-poly forms |
| Wood and biological chip less; biological and gravel calmer | Chips read as spattered paint |
| Authored sets for `plastic`, `fabric`, `biological`, `stainless` ([author_maps.py](../../tools/textures/author_maps.py)) | The downloaded ones read alike, or like mossy paint. Default colours changed to blue, tan and flesh; plain steel darker |
| Thresholded and gloss masks read coarser, with edges widened by pixel footprint | Mould, wet tissue and glass scratches speckled and crawled at 5 m |
| Existing characters, held weapons and props are rematerialed with their own maps on a new atlas ([remat.py](../../tools/realism/blender/remat.py)) | Library surfaces alone added little to flat-coloured models. Geometry, weights and rigs are untouched |

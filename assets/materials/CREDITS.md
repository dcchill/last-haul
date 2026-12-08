# PBR material credits

Downloaded maps come from [ambientCG](https://ambientcg.com), released under **CC0 1.0** (public
domain). No attribution is required; it is recorded here for provenance. Downloaded
2026-12-05 as 1K JPG sets (wood and ground added later the same day). Four sets are original work, listed at the end.

Rebuild with:

    python -I tools/textures/fetch_ambientcg.py <download_dir>
    godot --headless --path . --script res://tools/textures/prep_textures.gd -- <download_dir> --pbr

Each family holds `_albedo` (detail normalised to mid-grey, except rust, which keeps its
colour), `_normal` (OpenGL) and `_orm` (occlusion, roughness retargeted per family, metallic).

| Folder | ambientCG asset |
|---|---|
| `brick` | [Bricks071](https://ambientcg.com/view?id=Bricks071), Lennart Demes, CC0 1.0; 1K JPG maps downloaded and licence rechecked 2026-12-07. Normalised albedo, OpenGL normal, packed AO/roughness/metallic. Source tile approximately 1.45 m; 0.69 repeats/metre. Used by the isolated bunker. |
| `metal_painted` | [Metal046B](https://ambientcg.com/view?id=Metal046B) |
| `steel` | [Metal032](https://ambientcg.com/view?id=Metal032) |
| `stainless` | [Metal009](https://ambientcg.com/view?id=Metal009) |
| `concrete` | [Concrete034](https://ambientcg.com/view?id=Concrete034) |
| `drywall` | [PaintedPlaster017](https://ambientcg.com/view?id=PaintedPlaster017) |
| `tile` | [Tiles107](https://ambientcg.com/view?id=Tiles107) |
| `plastic` | [Plastic010](https://ambientcg.com/view?id=Plastic010) |
| `rubber` | [Rubber004](https://ambientcg.com/view?id=Rubber004) |
| `fabric` | [Fabric030](https://ambientcg.com/view?id=Fabric030) |
| `rust` | [Rust009](https://ambientcg.com/view?id=Rust009) |
| `wood` | [Planks023A](https://ambientcg.com/view?id=Planks023A) |
| `asphalt` | [Asphalt025C](https://ambientcg.com/view?id=Asphalt025C) |
| `soil` | [Ground079S](https://ambientcg.com/view?id=Ground079S) |
| `gravel` | [Gravel023](https://ambientcg.com/view?id=Gravel023) |
| `shared/wear_mask` | R [PaintedMetal004](https://ambientcg.com/view?id=PaintedMetal004) metalness · G [PaintedMetal006](https://ambientcg.com/view?id=PaintedMetal006) roughness · B [SurfaceImperfections003](https://ambientcg.com/view?id=SurfaceImperfections003) colour |

Glass has no maps: it is shader parameters over the shared wear mask.

## Authored sets

Original work for Last Haul, generated from seeded noise by `tools/textures/author_maps.py`
(no third-party source). Rebuild with `python tools/textures/author_maps.py`.

| Folder | Used by family |
|---|---|
| `plastic_moulded` | `plastic` |
| `fabric_canvas` | `fabric` |
| `tissue` | `biological` |
| `stainless_brushed` | `stainless` |

The `plastic`, `fabric` and `stainless` folders (the ambientCG sets above) are no longer used
by the library. They are kept until the authored sets are accepted.

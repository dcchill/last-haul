# PBR material credits

Every map comes from [ambientCG](https://ambientcg.com), released under **CC0 1.0** (public
domain). No attribution is required; it is recorded here for provenance. Downloaded
2026-12-05 as 1K JPG sets.

Rebuild with:

    python -I tools/textures/fetch_ambientcg.py <download_dir>
    godot --headless --path . --script res://tools/textures/prep_textures.gd -- <download_dir> --pbr

Each family holds `_albedo` (detail normalised to mid-grey, except rust, which keeps its
colour), `_normal` (OpenGL) and `_orm` (occlusion, roughness retargeted per family, metallic).

| Folder | ambientCG asset |
|---|---|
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
| `shared/wear_mask` | R [PaintedMetal004](https://ambientcg.com/view?id=PaintedMetal004) metalness · G [PaintedMetal006](https://ambientcg.com/view?id=PaintedMetal006) roughness · B [SurfaceImperfections003](https://ambientcg.com/view?id=SurfaceImperfections003) colour |

Glass has no maps: it is shader parameters over the shared wear mask.

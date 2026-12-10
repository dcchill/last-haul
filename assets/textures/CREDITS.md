# Texture credits

The textures in the ambientCG table come from photo-sourced materials on
[ambientCG](https://ambientcg.com), released under **CC0 1.0** (public domain). No
attribution is required; it is recorded here for provenance.

`tools/textures/prep_textures.gd` builds each file from the 1K JPG colour map
(`https://ambientcg.com/get?file=<id>_1K-JPG.zip`). It downscales the map, mostly
desaturates it and normalises it to a mid-grey mean, so the material tint in
`scripts/art/mats.gd` supplies the hue and the photo supplies pattern, stains and
wear.

| File | ambientCG asset |
|---|---|
| `concrete.png` | [Concrete034](https://ambientcg.com/view?id=Concrete034) |
| `concrete_stained.png` | [Concrete031](https://ambientcg.com/view?id=Concrete031) |
| `plaster.png` | [Plaster007](https://ambientcg.com/view?id=Plaster007) |
| `paint_peel.png` | [PaintedPlaster016](https://ambientcg.com/view?id=PaintedPlaster016) |
| `brick.png` | [Bricks071](https://ambientcg.com/view?id=Bricks071) |
| `tile.png` | [Tiles107](https://ambientcg.com/view?id=Tiles107) |
| `asphalt.png` | [Asphalt025C](https://ambientcg.com/view?id=Asphalt025C) |
| `rust.png` | [Rust009](https://ambientcg.com/view?id=Rust009) |
| `metal_worn.png` | [Metal041B](https://ambientcg.com/view?id=Metal041B) |
| `wood.png` | [Planks023A](https://ambientcg.com/view?id=Planks023A) |
| `wood_floor.png` | [WoodFloor041](https://ambientcg.com/view?id=WoodFloor041) |
| `carpet.png` | [Carpet012](https://ambientcg.com/view?id=Carpet012) |
| `fabric.png` | [Fabric026](https://ambientcg.com/view?id=Fabric026) |
| `roof.png` | [RoofingTiles013A](https://ambientcg.com/view?id=RoofingTiles013A) |
| `ground.png` | [Ground037](https://ambientcg.com/view?id=Ground037) |
| `dirt.png` | [Ground079S](https://ambientcg.com/view?id=Ground079S) |
| `gravel.png` | [Gravel023](https://ambientcg.com/view?id=Gravel023) |
| `sand.png` | [Ground080](https://ambientcg.com/view?id=Ground080) |
| `grime.png` | [SurfaceImperfections003](https://ambientcg.com/view?id=SurfaceImperfections003) (grime mask: white is clean, black is grime) |

`rock_face.png` uses the CC0 [Rock Face](https://polyhaven.com/a/rock_face) diffuse map by
Greg Zaal and Dario Barresi, kept at 1024 px, desaturated, and normalised to mid-grey.

## Story decals (`decals/`)

Built by the same tool's `DECALS` table from the alpha masks of CC0 ambientCG
materials. They are recoloured, so blood and scorch come from the stain and drip
shapes, not from separate blood sources.

| File | Mask source |
|---|---|
| `leak_stain.png`, `blood_pool.png` | [Leaking006](https://ambientcg.com/view?id=Leaking006) (opacity; leak colour from its colour map) |
| `drips.png`, `blood_smear.png` | [Leaking017B](https://ambientcg.com/view?id=Leaking017B) (displacement) |
| `drips_b.png` | [Leaking012A](https://ambientcg.com/view?id=Leaking012A) (displacement) |
| `streaks.png` | [Leaking012A](https://ambientcg.com/view?id=Leaking012A) (roughness, inverted) |
| `grime_patch.png`, `scorch.png` | [SurfaceImperfections003](https://ambientcg.com/view?id=SurfaceImperfections003) (opacity) |

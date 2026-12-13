# Custom finish review

The original color override replaced the whole surface material. Across four colors, 56 of 90 catalog IDs lost normal mapping on a merged surface. The revised version reuses the original atlas maps for normals, occlusion, roughness and metallic variation. The selected color still replaces the original paint and its printed markings. The shared color resources stay unchanged. Glass, rubber and indicator materials keep their existing selection rules.

## Studio evidence

Blender rendered two views of four representative Godot exports for each color. Each pair shows the earlier version on the left and the revised version on the right. The revised panels show more variation along the edges and recesses. The difference is clearest on the dark coating. The small teal indicators retain their color.

[Black](black.jpg) · [Olive](olive.jpg) · [Tan](tan.jpg) · [Worn](worn.jpg)

## Catalog evidence

[360 before and after measurements](coverage.csv) cover the four colors on all 90 IDs. The route also tests items with no recolorable surfaces. Each color produced the following totals across separate loose previews.

| Metric | Earlier | Revised |
| --- | ---: | ---: |
| Triangles | 349,390 | 349,390 |
| Merged surfaces | 205 | 205 |
| Surfaces with automatic detail levels | 203 | 203 |
| Surfaces with normal maps | 132 | 188 |
| Smooth glass and indicator surfaces | 17 | 17 |

Each before and after geometry fingerprint matched. The default catalog and assembly measurements remained byte-identical to the published reports. Recoloring merges compatible surfaces that share the same maps. The default set therefore has more surfaces than the colored previews. These counts do not measure scene draw calls. The cached materials reference existing textures. The additional map sampling cost has not been timed.

Run the following command with an absolute output directory. Repeat for black, olive, tan and worn in separate directories. Omit `--measure` and append individual catalog IDs to export selected previews for Blender.

```text
godot --headless --path . res://tools/weapons/review.tscn -- OUTPUT --parts --measure --finish=tan
```

## Restored first-person variants

[Player material checks](player.csv) cover four Parallax color variants in separate temporary Woodlands raids. Each serialized item restored three accessory selections. The player model reported 14 visible surfaces using the selected color in every run. All 14 retained a normal map and shared packed texture for occlusion, roughness and metallic response. This count covers separate player meshes. The loose previews above merge surfaces. The olive session also reported eight leaked objects and four resources still in use at exit.

Use a different absolute output directory per run. Replace tan with black, olive or worn. The first command checks the loaded player model without drawing images. The second requests a daylight frame. Omit `still` for the full capture route.

```text
godot --headless --fixed-fps 60 --path . res://tools/weapons/raid_review.tscn -- OUTPUT rifle_parallax variant finish=tan roundtrip
godot --path . res://tools/weapons/raid_review.tscn -- OUTPUT rifle_parallax variant finish=tan roundtrip still
```

The [renderer stall](../TierReview/README.md#integrated-graphics-follow-up) prevented a new rendered raid comparison. The [earlier variant captures](../Signal/README.md) predate the fix. The revised colors still require a player-camera inspection under gameplay lighting.

[Equipment report](../README.md)

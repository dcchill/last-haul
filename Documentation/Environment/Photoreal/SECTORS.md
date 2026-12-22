# Regional coverage by camera origin

[Sector inventory](sectors.csv) · [Badlands](before/badlands/manifest.json) · [Woodlands](before/woodlands/manifest.json) · [Whiteout](before/whiteout/manifest.json)

| Map | Sectors | Clear stations | Room tags | Holdouts | Sectors with an eye | Without |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Badlands | 275 | 23 | 5 | 8 | 16 | 259 |
| Woodlands | 60 | 23 | 3 | 8 | 11 | 49 |
| Whiteout | 225 | 23 | 5 | 8 | 17 | 208 |

Only baseline `*_clear` camera origins count. X increases east and Z south in metres. West and north bounds are inclusive. Aerial, interior and underground cameras count at the same X/Z as the terrain. Room tags reflect supplied metadata and may be incomplete. Holdouts are a subset of the clear stations. An eye can look into a different sector. This GIS inventory makes no visual approval, visibility, traversal or quality claim. A blank cell means the source did not supply that metric.

* **Badlands** preserves the [256 m cordon survey](../Badlands/coverage.csv), including flight reserves, routes and the historical 20,593 groundcover records. The revised [wash stream](../../../data/terrain/river_bend_washes.gz) contains 156,089 plant origins and 46,889 talus origins in 3,818 batches, of which 2,964 carry plants. Each transform counts once. Each batch counts in every sector containing at least one of its origins, so group columns cannot be summed for unique totals. The six family columns follow [wash flora](../../../scripts/world/badlands/wash_flora.gd). Counts omit the base vegetation stream, material detail and visibility culling.
  The coarse flight reserve sectors contain 113 wash origins. Across all sectors, 0 lie inside the [generator's](../../../tools/maps/badlands/washes.py) open exclusion rectangle between X −1508 and −1020 and Z −564 and 1396. This check covers origin coordinates alone. Mesh footprints and flight clearance require live checks.
* **Woodlands** preserves the [survey grid](../Woodlands/sectors.csv), clipped edges, original records, classifications and route protection policies. Its forest mask and road and stream cells describe the source survey. Live placements would require a separate runtime inventory.
* **Whiteout** partitions the [deployed near field](../../../data/terrain/whiteout_height.gz) into 80 m squares. The 601 × 601 signed heights have 2 m spacing and centimetre precision. Mean grade uses finite differences on the whole surface before slicing. The last row and column include the outermost +600 m samples. Each road, ice and yard count includes every nonzero byte of its respective RGB channel, including blended fringes and overlaps. Mask presence does not determine walkability, rendered snow cover, structure occupancy or protection. Distant rings are excluded.

Run `python tools/environment/regional_coverage.py` with NumPy to refresh both files. Add `--check` to compare without writing.

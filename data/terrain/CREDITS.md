# Terrain data

Woodlands heights and map image: U.S. Geological Survey, 3D Elevation Program,
1 meter DEM, tiles x24y394 and x24y395, TN Eastern 2 B16 (2016). Public domain.
Built by `tools/maps/woodlands/build_dem.py`.

Whiteout survey, runtime height bands, masks and planning atlas use four user-supplied
[USGS 3DEP 1 metre DEMs](https://data.usgs.gov/datacatalog/data/USGS%3A77ae0551-c61e-4979-aedd-d797abdcde0e),
CO DRCOG 2020 B20, UTM 13N, x42/x43 and y441/y442. USGS public domain data.
See the [file hashes](../../Documentation/Whiteout/survey.json) and
[derivation and local alterations](../../Documentation/Whiteout/Terrain.md).

Whiteout's near-field snow uses [Snow 02](https://polyhaven.com/a/snow_02) by
Rob Tuytel, Poly Haven, CC0. The three unmodified 1K JPEGs in
`assets/terrain/whiteout` supply diffuse, ambient occlusion and OpenGL normals.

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

## Badlands

The Ellis AFB terrain and relief chart use the two supplied U.S. Geological
Survey 3DEP one-third arc-second tiles, n37w116 (2020) and n37w115 (2005).
The elevation data is public domain. The cropped map database includes
airfield paving, roads, water and buildings © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)
under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/), via the
17 December 2026 Geofabrik US West extract. See the
[survey and rebuild notes](../../Documentation/Badlands/README.md).

The following [Poly Haven assets](https://polyhaven.com/license) are CC0 1.0.
Each includes the original 1K diffuse, OpenGL normal and packed ambient
occlusion, roughness and metalness JPEGs in `assets/materials/badlands`.

| Surface | Author | Terrain use |
|---|---|---|
| [Gravelly Sand](https://polyhaven.com/a/gravelly_sand) | Dario Barresi | Alluvial fans and wash beds |
| [Dry Ground Rocks](https://polyhaven.com/a/dry_ground_rocks) | Rob Tuytel | Stony hardpan |
| [Rock Face 03](https://polyhaven.com/a/rock_face_03) | Dario Barresi and Rico Cilliers | Steep slopes and talus |

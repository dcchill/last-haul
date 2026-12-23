# Terrain data

Woodlands heights and map image: U.S. Geological Survey, 3D Elevation Program,
1 meter DEM, tiles x24y394 and x24y395, TN Eastern 2 B16 (2016). Public domain.
Built by `tools/maps/woodlands/build_dem.py`.

Whiteout survey, runtime height bands, masks and planning atlas use four user-supplied
[USGS 3DEP 1 metre DEMs](https://data.usgs.gov/datacatalog/data/USGS%3A77ae0551-c61e-4979-aedd-d797abdcde0e),
CO DRCOG 2020 B20, UTM 13N, x42/x43 and y441/y442. USGS public domain data.
See the [file hashes](../../Documentation/Whiteout/survey.json) and
[derivation and local alterations](../../Documentation/Whiteout/Terrain.md).

Whiteout's archived near-field snow used [Snow 02](https://polyhaven.com/a/snow_02) by
Rob Tuytel, Poly Haven, CC0. The three unmodified 1K JPEGs in
`assets/terrain/whiteout` supply diffuse, ambient occlusion and OpenGL normals.
[Current winter surface credits](../../assets/terrain/whiteout/CREDITS.md) cover
the survey-aligned roads, windrows, snowpack, lake, ridges and trees.

## Badlands · River Bend

The [current survey](../../Documentation/Badlands/redrock/survey.json) uses USGS 3DEP public domain 1/3 arc-second elevation data from n39w110 for the world, drainage and field map. The [terrain report](../../Documentation/Badlands/redrock/README.md) identifies the comparison tiles and local changes. Roads, bridges, airport, settlements, channels and rock formations are fictional. [Nine Poly Haven sources](../../assets/third_party/CREDITS.md#badlands-red-rock-study) contribute four 2K material sets and five scanned rock forms under CC0. The shoulder and dry ground also use Gravelly Sand and Dry Ground Rocks credited below.

## Earlier Owens Valley build

The previous basin, distant terrain, drainage and relief chart use public domain
U.S. Geological Survey [3DEP](https://www.usgs.gov/3d-elevation-program)
one-third arc-second seamless elevation data from n37w119 and n37w118.
The [survey manifest](../../Documentation/Badlands/geo/survey.json) records the five
comparison tiles, download links, dates and SHA-256 checksums. The fictional
roads, structures, airfield and municipal works are original Last Haul content.
See the [Owens Valley build and review](../../Documentation/Badlands/geo/README.md).

**Legacy Nevada survey.** The archived terrain and relief chart used the two supplied U.S. Geological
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

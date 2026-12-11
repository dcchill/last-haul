# Last Haul GeoWorld

Standalone Windows tool: real elevation (USGS GeoTIFF etc.) + OpenStreetMap → one **aligned**, engine-independent
map package (16-bit heightmap, masks, GeoJSON, local-coordinate geometry, manifest, validation report).
No Godot, no QGIS, no paid services. Not part of the game build.

## Use
1. `setup.bat` (once: creates `.venv`, installs numpy, rasterio, pyproj, shapely, scipy, Pillow, osmium).
2. `launch.bat` → **Source**: pick the `.tif` tiles (adjacent tiles merge) → **Terrain**: tick "Select crop", drag a
   rectangle on the preview, set playable width, resolution → **Features**: tick layers, optionally
   *Fetch features for preview* → **Generate**. A package appears in `generated_maps/<name>/`.

CLI (same pipeline):
```
.venv\Scripts\python -m geoworld inspect --dem a.tif b.tif
.venv\Scripts\python -m geoworld generate --dem a.tif b.tif --name cades_cove --crop-work=241000,3938000,249000,3946000 --width 2000 --resolution 2048
```
Use `--opt=-83.9,35.5,...` style (with `=`) for arguments starting with a minus sign. Exit code 3 = validation failed.
Tests: `.venv\Scripts\python -m unittest discover -s tests`.

## Data sources (in order)
cache → Geofabrik regional `.osm.pbf` (downloaded once into `cache/regions/`, resumable, MD5-checked, then extracted
to a small cached JSON) → OSM API 0.6 tiles → Overpass (opt-in) → `--osm-file` manual import. `--offline` uses only
what is on disk. Certificates are always verified. Source files are SHA-256 hashed before/after and never modified.
Plain PNG/RAW heightmaps need bounds, elevation range and orientation (asked in the GUI); nothing is guessed.

## Coordinates (also in manifest.json)
Local metres: **x east, z south, y up**, origin = NW corner of the area (`--origin center` available).
Pixel (col,row) ↔ local (col·mpp_x, row·mpp_z); +z grows down the image. Godot's -Z north in Last Haul needs a z
mirror on the game side only. Every file derives from one `GridSpec` (`geoworld/grid.py`), serialised in the manifest.
Height: `elevation_m = min + png/65535·(max−min)`; `game_y = (elevation_m − y_offset)·vertical_scale`.
Horizontal compression = `1/sx`; both axes use the same scale unless `--stretch` is used.
Road/waterway widths: `width.real_m` (source `tag` = from OSM, otherwise a configurable estimate) and `game_m`
(real × `--width-scale`, default 1 so roads are not shrunk by compression).

## Output
`terrain/` heightmap_16bit.png, elevation.tif (float32 GeoTIFF), hillshade.png · `vectors/` GeoJSON (lon/lat) ·
`geometry/` roads/waterways/buildings.json (local x,y,z; original + simplified lines, intersections, crossing
*candidates*, drainage warnings) · `masks/` aligned 8-bit PNGs (+trails, vegetation_exclusion, vegetation_suitability) ·
`previews/` · `reports/` validation.json, sources.json (attribution, licences, dates), processing.log · `manifest.json`.
Layers not requested are not written; layers with no source data are empty and listed under `missing_or_incomplete`.
Terrain is never carved. Bridges are only reported where OSM tags them.

## Validation (reports/validation.json)
Sizes/modes of heightmap, masks, GeoTIFF; manifest reproduces the grid; local↔lon/lat reversible; corners not
mirrored; uniform scale; 16-bit precision; terrain re-sampled from the *original* files correlates with the heightmap
(and beats mirrored/rotated alternatives); vectors inside the map and valid; GeoJSON equals local geometry; roads,
water and buildings land on their masks; sources unchanged. Failure ⇒ "VALIDATION FAILED", non-zero exit.

Licences: OSM data © OpenStreetMap contributors, ODbL. USGS 3DEP data public domain (credit USGS).

# Richmond survey and South 19th Street fit

[Overhead map](boundary.svg) · [Source trace](../../../data/puas/richmond/trace.json) · [Boundary](../../../data/puas/richmond/boundary.json) · [Planning inventory](../../../data/puas/richmond/sites.json) · [Wick & Vale lot](../../../data/puas/richmond/wharf_lot.json)

**One review site.** The street geometry and elevation samples come from the geographic import. The property boundary, retained walk, kerb and replacement building are original design choices. This survey has no cadastral data. All 39 street spans defining the perimeter use estimated widths. The placement and the remaining candidates need curb and gameplay review before approval.

![Inner edges of East Broad, 21st, East Canal and 9th, including the dashed continuation to Cary](boundary.svg)

## Limits and coordinates

The street trace follows the inner carriageway of East Broad from 9th to 21st, 21st to East Cary, the East Canal corridor back to 9th, and 9th to East Broad. **East Canal ends at South 14th.** The dashed limit runs from that mapped terminal to the mapped junction of South 21st and East Cary. This stays on the inner side of a line through the terminal parallel to the surveyed 9th–12th span. The final cut also reserves the terminal half-width of 3.5 m. Dock Street stays outside. No street was added along the cut.

The [boundary compiler](../../../tools/architecture/puas/boundary.py) reads road IDs and inclusive first and last indices into GeoWorld’s original vertices. It verifies names, joins, orientation, consistent transforms and a single closed polygon after reserving each road’s half-width. Gaps, incompatible alignments and crossed segments stop compilation. Review changes against the saved boundary before deploying an updated survey. Keep the approved street limits fixed.

* **Area** is 662,268.72 m² inside the estimated street edges. The map shows only the interior and bounding corridors. The enclosing rectangular GeoWorld acquisition window supplies context for clipping and overlap checks.
* **CRS and origin** are NAD83 / UTM zone 18N, EPSG 26918, centered, 1:1 in metres. From projected easting E, northing N and elevation H, Godot uses `(E − 285252.7836169, H − 0.31341663, 4157055.8727601 − N)`. Positive X is east, positive Z is south. Keep the full transform in the boundary file.
* **Survey provenance** is the supplied 1 m USGS tile and an OpenStreetMap API 0.6 extract from 24 December 2026 01:12 UTC. The boundary file carries the DEM checksum, source URLs, licence information, map transform, original spans, closed ring, road survey digest and boundary ID. The local GeoWorld import keeps the full source and validation records.

## Capacity and site selection

The [screening tool](../../../tools/architecture/puas/sites.py) retains whole outlines. It drops ten crossings and tests against all nearby structures, road widths and railway corridors. The photo of [East Cary at 14th](photos.csv) informed the attention to close street walls, pavement width and adjoining heights. The photos supply no coordinates.

| Survey check | Result |
|---|---:|
| Whole OSM outlines inside the cut | 327 |
| At least 100 m², 4 m minimum oriented dimension, no mapped overlap, accessory or construction exclusion | 245 |
| Clear straight approach to a named street | 209 |
| Also a clear approach to an opposing road or service lane | 66 |
| Also contains the 9 × 14 m shop rectangle | 38 |

The screen casts perpendicular rays from the oriented envelope to the nearest mapped corridor within 30 m. It checks a clear 0.84 m strip, tangent within 20°, grade-level access and a second route on the opposite side. The scan skips unfit envelopes, bridges and incompatible approaches. Endpoint rises use the terrain at the actual wall and estimated curb. These geometric filters suggest space for 200 distinct designs. They cannot establish a 200-building census or prove legal access, circulation, support or commercial use.

| OSM source | Front / rear gap to mapped outline | Perimeter relief | Finding |
|---|---:|---:|---|
| East Cary, way/225274642 | 3.45 m / unresolved | 1.09 m | The rectangular shop fits in plan. No clear straight rear link for receiving. |
| East Main, way/207703625 | 5.50 m / 16.75 m | 0.39 m | The existing 10.48 m narrow dimension cannot accommodate the shop plus two 2 m side clearances inside this outline. |
| South 19th, way/426916243 | 6.03 m / 9.16 m | 1.22 m | Two clear approaches, room for a narrower detached shop and a retained walk. The original OSM footprint is marked apartments. The new druggist is fictional. |

## Wick & Vale · s19_wharf

The [site compiler](../../../tools/architecture/puas/wharf_site.py) fits a 13 × 43.71 m property between South 19th (way/6038398) and a service loop (way/749357732). The 9 × 14 m design lies wholly inside the selected source outline. Only that outline is superseded. Against the remaining survey the plot clears the nearest building by 9.40 m and the nearest unrelated roadway by 2.63 m. Its closest edge lies 69.55 m inside the perimeter. The entire local 40 × 80 m elevation patch lies inside by at least 55.35 m.

* Shopfront center at finished floor is `(283.02059, 10.38, 386.87436)` with Godot yaw +51.72531°. The customer approach faces southeast. The delivery court faces northwest.
* The original flat test pad could not follow the changing elevations across this site. A first 8 m setback and 10.25 m floor reversed the fall on the high side. A 10 m setback and 10.38 m floor keep the walk 30 mm below the threshold. Retained side edges support the stair and leave a clear opposite return. The back wall is 19.71 m from the rear edge on axis.
* Profile stations repeat every 0.5 m with additional road bends where present. The source road vertices remain fixed. Intermediate heights come from the GeoWorld raster, including pavement crossfall. At the curb the assumed rise is 90 mm. [The mesh builder](../../../tools/architecture/puas/grade.py) rolls this down at the delivery opening. The two roadway strips cover the immediate review setting.
* Across 17,512 support samples the nominal walks and aprons stand 84–646 mm above the terrain. Longitudinal slopes run outward at 0.97–8.28% in front and 0.39–4.28% in back. A separate check of 47,320 points on compiled apron triangles includes the lowered rear entry. The minimum difference was −0.72 mm at the pavement seam, within the 1 mm coordinate tolerance. The raster cannot resolve kerb construction or tie elevations to millimetre accuracy.

## Reproduce the survey

Use [GeoWorld](../../../tools/geo/README.md) from revision `c6b74936` with its existing Python dependencies. The run used Python 3.13, Shapely 2.2.0, rasterio 1.5.2 and pyproj 3.8.0. Use the ignored package directory for the raw survey. The original acquisition used `--providers osm_api`. The offline replay below uses the same cached extract, `osm_api_551795745124_eb9885.json`. On a fresh machine restore the cache first or omit `--offline` to acquire a new survey and review any changes to road IDs or geometry.

```bash
(
  cd tools/geo
  uv run --python 3.13 --with-requirements requirements.txt python -m geoworld generate \
    --dem "$HOME/Downloads/USGS_one_meter_x28y416_VA_Sandy_2014.tif" \
    --name richmond_survey --crop-lonlat=-77.443,37.526,-77.418,37.545 \
    --origin center --features roads,railways,buildings --providers osm_api --offline
)
package=tools/geo/generated_maps/richmond_survey
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python \
  -m tools.architecture.puas.boundary "$package" data/puas/richmond/trace.json \
  "$package/puas" --sites --wharf
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python \
  -m unittest tools.architecture.puas.test_boundary -v
```

The primary and independently regenerated cached imports passed 21 GeoWorld checks each. The boundary, planning inventory, lot and overhead map matched byte for byte. All 12 [parcel and GIS tests](../../../tools/architecture/puas/test_boundary.py) passed. Tests requiring GIS dependencies or the raw local package report skips when unavailable. Preserve the saved outputs until the comparison passes.

For new sites, pass `--lots` with an array of [parcel records](../../../tools/architecture/puas/parcel.py). Order the corners front-left, front-right, rear-right, rear-left, each in world x,y,z. Use world x,z for footprints. Give each replacement its source ID and reason. The original retained outlines, setbacks, frontage, back lane, supported grade, party walls and all other lots still constrain the fit. For separate gameplay checks, pass `--features` with records containing `id`, `kind` and `xz`. A `point` takes one coordinate pair. A `route` or `polygon` takes successive pairs. The check covers the complete segment or enclosed area. Production navigation, actor and quest bounds still need runtime testing.

## Sources

Street geometry, mapped outlines and their derivative data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), licensed under the [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Preserve the attribution, link and database licence with these derivatives and include the required visible attribution before public release. Terrain comes from the U.S. Geological Survey, [3D Elevation Program](https://www.usgs.gov/3d-elevation-program/about-3dep-products-services). The source tile remains untouched. The original photographic studies remain outside the game.

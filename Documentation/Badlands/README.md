# Badlands

Start with [River Bend](redrock/README.md), the current **Operations → Badlands** map. Open the [offline Godot gallery](redrock/index.html#towns) locally for the highway, river crossings, Ellis airfield and room inspections. See [towns, dunes and road repairs](redrock/towns.md) and [deployment and QA](redrock/deployment.md) for route checks, save migration, build commands and open work.

The [interior survey](redrock/interiors/README.md) covers the deployed room plans, [matched Godot comparisons](redrock/interiors/index.html), navigation and rendering costs.

## Earlier Owens Valley build

The [Owens Valley survey](geo/README.md), [district plan](geo/plan.html) and [radio inspections](geo/expeditions.md) document the previous basin. Its build scripts write historical coordinates.

## Legacy Nevada survey

The [earlier Ellis AFB implementation](IMPLEMENTATION.md) used the regional survey below. The original coordinates, performance figures, screenshots and commands describe that build.

Open `tools/geo/generated_maps/badlands/index.html` locally, or extract `tools/geo/generated_maps/badlands.zip` and open the enclosed `index.html`. Choose **Lake Las Vegas** for a close view of all three layers. The [GeoWorld tool](../../tools/geo/README.md) keeps its large outputs and source cache outside Git. These captures and check reports are retained with the project.

[Full survey](overview.jpg) · [Shoreline and streets](shore.jpg) · [GeoWorld validation](validation.json) · [Coordinate comparison](vector_alignment.json)

![Badlands shaded relief, roads, settlements and water](overview.jpg)

## Coverage

The two supplied USGS 3DEP files cover adjoining tiles at 115° W. The 2020 western tile takes priority in the 12-column overlap with the 2005 eastern tile. The full rectangular UTM 11N grid measures 181.55 × 114.80 km at real scale. Its 8,192 × 5,180 cells cover about 22.16 m each. The projected margins outside the survey occupy 4.40% of this rectangle. The viewer clips them, the GeoTIFF marks them as NoData and the 16-bit PNG fills them from the nearest valid elevation. Use `terrain/nodata_mask.png` when importing.

| Layer | GeoWorld export |
|---|---:|
| Road segments | 185,380 |
| Building footprints | 361,763 |
| Waterway lines | 10,353 |
| Water polygons | 1,172 |

The chart shows 10,269 surface water features. The other 1,256 lines are underground or culverted. **Seasonal** toggles the subset of 8,858 surface lines and 336 polygons marked intermittent or seasonal. The standard water mask combines surface features. Use `reports/water_tags.csv` to recover those distinctions by ID.

![Lake Las Vegas with individual building footprints, access roads and shoreline](shore.jpg)

## Verification and limits

All 23 required checks and nine GeoWorld tests passed. All 4,610,841 exported vertices agree between GeoJSON and local geometry within 0.71 mm. This checks format conversion only. Terrain height samples differed from the original surveys by 1.10 m on average across the 391 valid test points. Both source hashes were unchanged.

GeoWorld issued one drainage warning covering 691 lines that rose more than 3 m in mapped order. Of 5,781 crossing candidates, 3,485 have no resolving tag. Check those records before creating flow or bridge geometry. Channel elevations follow the terrain, and building polygons carry sparse height information.

Godot 4.7.2 loaded the three feature masks at full grid size and rendered the shaded relief offline. The detailed relief took 58.7 s to generate. Godot logged a certificate-store warning on exit. The local image outputs were verified. Offline Chrome checks covered seven locations, layer visibility, pan, zoom, coordinate display and desktop and mobile layouts. The chart uses regional density at small scales and vector footprints up close.

These results cover the original GeoWorld data package. The smaller raid uses a cropped survey, hand-placed buildings and its own road network.

## Sources and rebuild

U.S. Geological Survey 3D Elevation Program, public domain. Roads, buildings, water and place data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). The local subset comes from the Geofabrik US West extract dated 17 December 2026. The package records provenance in `reports/sources.json`.

To reproduce the core layers with the cached regional subset, run the following from `tools/geo`. This uses a separate output directory. The interactive chart and additional water and coordinate reports are review files for the original build.

```powershell
.\.venv\Scripts\python.exe -m geoworld generate --name badlands_rebuild --offline `
  --dem "$HOME\Downloads\USGS_13_n37w116_20201210.tif" "$HOME\Downloads\USGS_13_n37w115_20050401.tif" `
  --resolution 8192 --features roads,buildings,waterways,waterbodies --osm-file cache/badlands/basin.osm.pbf
```

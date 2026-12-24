# Eastern Downtown

See the [condition pass](condition/README.md) for the matched abandonment views, coverage and remaining checks.

Run `./tools/architecture/puas/play_downtown.sh` from the imported project. The [eastern scene](../../../../scenes/puas/east.tscn) starts at Deane Market. The [original review](../Downtown.md) remains available through `res://scenes/puas/downtown.tscn`.

![Playable boundary and building locations](footprints.svg)

The owner's second red overlay replaces the first. Its western limit follows the highway from Broad toward the Canal alignment. The trace is approximate. It cuts the 66.23 ha survey to 30.01 ha. The player boundary, walking mesh and FIELD OS roads use the smaller area. Terrain continues beyond it for distant views. The [three blast sites](blasts/README.md) reserve damaged blocks for rubble and detours.

The [coverage ledger](coverage.csv) pairs each property with its source and surveyed lot. The [district manifest](../../../../data/puas/richmond/east.json) keeps 31 original placements and reuses 18 of the 20 western designs. Basin Dry Stores and Moss Dairy remain in the original scene because no suitable free sites were found. Each reused design preserves its trade identity, seed and access class. The relocated briefs use the new frontage, grade and footprint. See the [lot checks](lots.json) and [paired Godot frontage captures](views/). The local Richmond reference set covers Shockoe Slip commercial fronts, Shockoe Bottom mixed use and HABS warehouses and interiors.

## Review results

Godot loaded 49 buildings, 202 rooms and 94 storage locations. Nine buildings have full access, 17 partial access, nine require credentials and 14 are sealed. The street mesh has 48 regions and 36,409 polygons. The final Godot capture run reported 206 ms for navigation setup.

Before the blast sites were installed, the placement review found no unresolved lot conflicts. The joint probe checked 948 views and the barrier audit cast 23,670 rays. The relocated sites passed their walking or sealed insertion checks. Harbor's revised upstairs dining layout clears the passage. Garnet issues its pass at Freshet. Halyard uses Orchard, where the return walk follows the till before turning. The Coil mission passed from Deane. The full visual review, adverse weather and individual walks for all retained sites remain open. Sparse blocks and exposed side walls need further review. These are review placements with no production credit.

Run `python -m tools.architecture.puas.east` with the GeoWorld dependencies to check the polygon, roads, asset hashes, parcels and pass issuers. Add `--prepare` to create an isolated study from the retained buildings and the [18 briefs](../../../../data/puas/richmond/east/).

Street and footprint data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0. Elevations use the supplied USGS 3DEP one-metre tile.

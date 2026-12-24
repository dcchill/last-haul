# Blackwater furniture

[Close views](details.jpg) · [Approaches](approach.jpg) · [Placement ledger](placements.csv) · [Revisions](tuning.jpg)

The Everglades raid uses 11 models for its eight armchairs, six sofas and three coffee tables. The [room selections](../../../../../scripts/world/terrain/blackwater_parlor.gd) draw from the [River Bend collection](../../Badlands/Furniture/README.md). Each sheet pairs the original room on the left with the same view after the change.

| Site | Details to inspect |
| --- | --- |
| [Family Cabin](family_cabin.jpg) | A quilt over a timber daybed, a wooden rocker by the boarded window and a worn turquoise table. The bedroom has a pale oval chair between two open doors. |
| [Gulf Lodge Motel](gulf_lodge.jpg) | Faded red upholstery and exposed timber feet beside the walnut lobby table. Rooms 2 and 5 have club chairs with different finishes. Room 4 has a curved upholstered back. |
| [Wildlife Ranger Station](ranger_station.jpg) | The settee beside the break room door has a green cover and wear along the cushion fronts. |
| [Bait & Tackle Marina Store](bait_marina.jpg) | The office rocker sits between the bookcase and the paneled wall, away from the radio operator's chair. |
| [Gulf Cold Storage](cold_store.jpg) | The manager has creased leather on a swivel base, a buttoned sofa and a closed ledger on the inlaid table. |
| [Eden Headquarters](headquarters.jpg) | A long buttoned sofa in the staff room. The director has a plywood swivel chair and a roll-arm sofa with carved trim. |

## Review and corrections

The [General Store views](../../../../Architecture/Benchmark/), [farmhouse](../../Woodlands/Pass/after/farmhouse_inside.jpg), [meadow cabin](../../Woodlands/Pass/after/meadow_cabin_table.jpg), [Station 07 desk](../../../../Woodlands/station07/after-desk.jpg) and [wear comparison](../../../../Loot/wear/near-pair.jpg) guided the review. The manufactured home and Tallahassee hotel in the [photo register](../../references.csv) informed the window clearances and entrance views.

The first cabin trial made the white bedding and saturated turquoise tabletop stand out against the worn boards. A warmer cloth and muted paint kept the floral pattern and exposed edges visible. The seven cabin cameras ran again before the other rooms changed. The first regional pass put heavy carved arms in both staff spaces. The second pass moved that piece to the director's office and used lighter frames in the mess and staff room. The [revision sheet](tuning.jpg) shows both passes.

The three tops support their existing cups at 426 mm. The cabin keeps its loose item area free. The guest book occupies the clear side of the lobby table. The drawer fronts, rocker and swivel base are fixed scenery. The [camp fixtures](../../../../../tools/maps/everglades/fixtures.gd) and [Eden generator](../../../../../tools/maps/eden/dress.gd) use the same furniture scripts as the deployed scenes and editor previews.

## Field checks

- The [room review](../../../../../tools/maps/everglades/parlor_review.gd) matched all 17 transforms and checked floor contact, tabletop height, body positions and dimensions. The original solid pieces keep their ballistic properties. Eden retains both 2.4 × 0.8 × 0.9 m plank volumes and its non-solid desk chair. In-memory generator checks reproduced all 17 pieces.
- The seed-one survey matched the original JSON byte for byte across 15 buildings, 194 containers, four loose items and 273 stacks. All 30 room cameras and 11 closer views cleared a 320 mm radius standing capsule. An early bedroom camera touched the duffel and another faced a door leaf. Both baseline and revised views use the corrected hall and bedside positions.
- All 30 room cameras ran in morning fog, at night and with a camera spotlight. The [cabin and motel](homes.jpg) and [workplaces](staff.jpg) show all 17 placements. The unlit rooms at the motel and Eden still need a light at night. The [camp survey](../../../../../tools/maps/everglades/camp_review.tscn) repeated 220 room and exterior views. Several old Eden survey cameras face partitions. The dedicated room views cover the furnishings there.
- [Timing samples](profile.csv) use Godot 4.7.2 Forward+, High, 1280 × 720, RTX 4090 and 120 frames per view. Median draw calls rose from 1,914.5 to 1,923. Median primitives rose from 3,399,233 to 3,425,435. The median of the 30 mean frame times was 4.165 ms before and 4.166 ms after. This run predates the [grass projection fix and retest](../Pass/Ground/README.md#performance-and-limits). The worst frame was 2.84 s in the new cabin run and 2.82 s in a [second original cabin run](cabin-baseline.csv). Other hardware, populated raids and export builds remain unverified.
- The camp generator's `--camp --check` passed the plan and collision comparisons for all 12 shells. Nine baked exterior meshes differ from regeneration on this Linux build. The original `6cc729e2` scenes produced the same mismatches for Family Cabin, Gulf Lodge, marina, cook shack, ranger station, cold storage, net shed, smokehouse and tip shack. Those shells remain unchanged and their mesh checks stay open. The host also reports missing Linux latency and scav extensions, two existing UID fallbacks and seven texture RIDs at shutdown.

Run the review scene with `-- ../../.godot/black-parlor/day photos everglades profile check` to write the placement ledger, timing samples and day views. Use another directory for each pass and replace `profile check` with `detail`, `night`, `torch` or `fog`. Owner review remains open.

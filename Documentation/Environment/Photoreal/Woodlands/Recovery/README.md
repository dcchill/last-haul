# Woodlands recovery · Checkpoint A

**Accepted for use in Woodlands.** [Compare the six matched pairs](index.html) · [Capture records, timings and controller walks](frames.json) · [Approved store](../../../../Architecture/Benchmark/) · [Credits and rebuilds](../../../../../assets/terrain/cove/CREDITS.md)

The owner rejected the [Phase 2 rollout](../Phase2/README.md) at `70a4e09b`. Leave the General Store and its four original views intact. This page preserves the local trial as tested. The owner requested the rest of Woodlands, including exteriors. See the [current Woodlands pass](../Pass/README.md) for regional deployment, remaining limits and the separate owner decision required before work on Badlands or Whiteout. All protected properties, maps and unrelated gameplay remain outside this recovery.

## Source and site ledger at checkpoint A

The [live terrain](../../../../../scripts/world/terrain/dem_terrain.gd) selects four fixed 248 m planting areas from [cove_recovery.gd](../../../../../scripts/world/terrain/cove_recovery.gd). Their centers in world X/Z metres are (−1204, −875), (−402, −1877), (−298, −184) and (1634, −2609). Ground materials feather over 228–268 m. These areas apply in playable raids on every graphics tier. The other Phase 2 plant and soil bindings remain live outside the trial. The two Main Street properties use the existing street landscape.

Paths below start at [assets/terrain/cove](../../../../../assets/terrain/cove/), [scripts/world/terrain](../../../../../scripts/world/terrain/) or [shaders](../../../../../shaders/). The [catalog](../../../../AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) and [credits](../../../../../assets/terrain/cove/CREDITS.md#woodlands-corrective-benchmark--checkpoint-a) record the 14 CC0 acquisitions, approved reused scans, original builds, authors and inputs. Blender MCP was unavailable on localhost port 9876. The project Blender 5.3.1 background pipeline built the original models from [editable scripts](../../../../../tools/maps/woodlands/).

| Site and rejected source | Local replacement at checkpoint A | Inspection and correction |
|---|---|---|
| Roads 03 and 07, field and farm. `cove_woodlot.SOIL` grass_ground, forest_leaves_02, forest_ground_06, gravel_floor_03, gravel_road, asphalt_02 and mossy_rock | `woodlot/recovery/` sparse_grass, forest_leaves_04, forest_ground_05, gravel_ground_01, stony_dirt_path, worn_asphalt and rock_face_03 via `cove_recovery.SOIL` and `cove_recovery.gdshaderinc`. Retain gravel_stones in wet channels. | [Wooded road](index.html#road_07). The initial continuous twin stripes looked painted. Intermittent wheel pressure now breaks up the aggregate across a shared road and shoulder blend. Rechecked asphalt, gravel edge and farmhouse drive. |
| Fan crowns in `woodlot/woodlot.glb` fir0, fir1, hardwood0 and their three-view cards | `canopy/canopy.glb` ridge_hardwood, hemlock, forked_maple, pasture_hardwood, pasture_maple. `cove_canopy.gd` binds matched eight-bearing color and normal bakes to each far mesh. | [Field edge](index.html#plain). Revised forks, gaps, rooted shoots and anchored wind. Survey transforms still drive collision and both tree bands. The far meadow still shows regular trunk spacing. Fine twigs soften near the roughly 100 m transition. |
| Angular grass, sod2 distance band and isolated shrub groups in `cove_woodlot.BED` | `woodlot/recovery/understory.glb` basal0–2, pasture0–2, pasture_far, bloom and edge_brush. `cove_understory.gdshader` uses stem height, wind and wetness. Keep the detailed fern, nettle, stump and deadfall scans. | [Meadow](index.html#plain). Overhead checks exposed crossed grass panels. Modelled clumps now take over at foot level with a staggered 4.2–7.8 m fade. Changed coppice shoot inclination and leaf normals. Restored frond shadows on gravel at higher settings. Some nearby leaf sprays still read flat edge-on. |
| Ridge Lookout. Enlarged `woodlot.glb` stone0–2 and rectangular reservation | `understory.glb` talus0–6 and scree from rock_moss_set_02. `cove_outcrop.gd` fits several blocks per ledge and builds solid collision from the same triangles. Other crossings keep their original rocks. | [Lookout](index.html#lookout). Replaced the straight clearing in `cove_backcountry.gd` with a walking line. Checked exposed faces, contact and trail width at ground level. Full summit traversal remains open. |
| Farmhouse. Boxy `fleet.glb::tractor` at `70a4e09b` | Same node rebuilt by `fleet.py` and `fidelity/farm_tractor.py`, 39,452 → 91,488 triangles. `cove_fittings.gd` binds five farm finishes to `cove_tractor.gdshader`. Retain five other fleet meshes only for existing sites pending their own review. | [Tractor](index.html#farmhouse_tractor). Rolled hood, grille, hub fasteners, tread, steering, castings, fuel lines and exhaust. Grass crossed the step on the first inspection. `cove_building._tractor` now places the wheel wear and flattened bed with the machine. Rechecked hood, controls, side, rear and drive. |
| Cove Diner. Glossy `main_street.glb::diner_booth`, bar chairs, oak floor, sparse table sets and repeated ceiling lamps | `cove_commerce._lunch_room` and `cove_building.prop` bind `lunch_room.glb`, `lunch/` oxblood, linen_top, marble_tile and `cove_diner_floor.gdshader`. Retain front, glazing, kitchen equipment and 4.64 m counter. | [11 × 10 m room](index.html#cove_diner_inside) and [booth](index.html#cove_diner_table). Three welted booths, two two-tops, five stools, dish return, pass, menus and individual checks. Fixed wood through the cushion, intersecting dishes and foliage through the wall. Downward booth lamps keep light on the laminate. The central aisle and service side stayed passable. |

Terrain color uses sRGB. OpenGL normals and packed AO/roughness use linear data, mipmaps and anisotropic sampling. World repeats follow the scan widths from 1.5 to 3 m. Bedrock blends projections across steep slopes. Mesh UVs stay on the original fractured surfaces. The narrow field and road trials do not qualify an entire route, stream system, cultivated parcel or kilometre sector. See [properties](../../../../Architecture/coverage.csv) and [sectors and roads](../../../../Architecture/structures.csv).

### Reference checks

Study only. The supplied Woodlands photographs and their `SOURCES.csv` remain in the owner's reference pack. The following comparisons guided the revisions.

- `deep_woods`, `tall_hemlocks`, `fern_understory` and the field studies `meadow_tree_edge`, `cooper_road_trail`, `vista` show distinct crown levels and irregular openings. The field is clearer between trees than the photographs, especially on Low.
- `fern_carpet`, `riparian_ferns` and `cades_meadow` show clustered fronds and mixed grass lengths. The improved roadside bed still forms a fairly continuous edge in places.
- `forest_floor`, `leaf_litter`, `cracked_asphalt`, the gravel pair `fire_road_crossing` and `gravel_cabin_road`, and the paved pair `paved_road` and `abandoned_pavement` guided litter scale, broken edges and loose aggregate. `rock_talus` and `forest_drainage` guided ledges and runoff. Deep drainage cuts remain untested here.
- The [Ford 641](https://www.classic.com/veh/1961-ford-641-work-master-diesel-nw77ZPn/) and [601](https://www.auctionohio.com/auctions/13112/lot/357845-ford-601-tractor) informed wheel offsets, exposed engine and operator platform. The [Virginia Beach diner](https://businessyab.com/explore/united_states/virginia/virginia_beach/classic-diner-757-467-3000.html) and [Keystone restaurant](https://keystonetractorworks.com/restaurant/) informed counter workflow, table spacing and vinyl construction. The previously reviewed booth did not fit. Poly Haven and Sketchfab did not yield a suitable rights-cleared tractor. No material from these studies ships in the game.

### Open after this checkpoint

This was the handoff at checkpoint A. The [regional review](../Pass/README.md) follows the remaining bindings below, the original ordinary routes, second installations and adverse conditions.

| Evidence | Binding and next action |
|---|---|
| `motor_service_lift` | `cove_town._garage` and `_garage_fitout`, `fleet.glb::car_green`, `sitework.glb`. Rebuild the car, lift, shop equipment and work zones. Check the other four vehicle bodies at their own sites. |
| `farmhouse_inside`, `meadow_cabin_table`, `hay_barn_inside` | `cove_building._inside`, `cove_frontage.farm_rooms/cabin_rooms`, `valley_props.glb`, `main_street.glb`, `cove_building._barn_details` and `cove_hay.gd`. Keep useful sofa, hearth and barn spans. Rework domestic furnishings, household traces, framing joints, hay and equipment. Preserve the Meadow PEDS pilot. |
| `pharmacy_evening_west`, `pharmacy_stock`, `cove_diner_approach` | Retain the improved storefronts and stock layout. Revisit `cove_commerce._stock`, `main_street.glb::dispensary`, repeated lettering, fleet truck, `cove_building._regrow` and sidewalk weeds. The diner interior trial leaves those exterior issues open. |
| `eidolon_bunker_bank_rear` and remaining sectors | Survey landscape bindings on the bank separately without changing the protected structure. Recheck legacy `cove_woodlot` soil, species, vegetation and stone assignments beyond the trial, including drive transitions, field rows, channel edges, distant ridges and road ends. |

## Matched review and cost

[Review](index.html) uses the six supplied 1920 × 1080 WebPs verbatim on the left and unmodified Godot JPEGs on the right. Phase 2's [recorded poses and lighting](../Phase2/frames.json) match the new baseline run and candidate at all ten timed stations. The scene is the live Woodlands raid with a fixed survey camera, seed 2979167135 and no population. Godot 4.7.2, Forward+ Vulkan, RTX 4090, Ultra, native resolution, vertical FOV 80°, 10:15 clear, exposure 1.31 and 200 m shadows. The diner uses new local lights. Global lighting and grading are unchanged. Inspected all six delivered views at full resolution, both road surfaces, both approaches and the drive. Also sampled near-detail, late sun, overcast, night, ungraded and Low (0.67 scale) views. Alternate lighting checks preceded the final fern-shadow retest in clear weather.

Each time is in milliseconds for 100 warm frames at one station. The first six rows are the owner review. The last four are controls or secondary views. These short runs include background load and cannot isolate individual changes.

| Station | Mean before → after | p95 before → after | GPU before → after | Calls before → after |
|---|---|---|---|---|
| road_07 | 6.80 → 9.73 | 11.38 → 16.96 | 6.02 → 8.17 | 1575 → 1519 |
| plain | 4.74 → 7.73 | 6.38 → 11.58 | 4.48 → 6.50 | 1023 → 1075 |
| lookout | 6.69 → 10.35 | 8.28 → 17.61 | 6.88 → 8.59 | 1624 → 1573 |
| farmhouse_tractor | 10.74 → 6.33 | 24.45 → 8.64 | 4.34 → 5.42 | 1443 → 1493 |
| cove_diner_inside | 7.78 → 8.15 | 11.92 → 11.79 | 8.03 → 6.15 | 2350 → 2896 |
| cove_diner_table | 12.31 → 9.06 | 17.84 → 16.52 | 17.64 → 8.36 | 6784 → 7379 |
| road_03 | 6.42 → 9.25 | 10.45 → 14.41 | 5.92 → 7.96 | 1459 → 1363 |
| farmhouse_drive | 5.34 → 8.63 | 8.75 → 13.29 | 4.58 → 5.57 | 2877 → 2964 |
| general_store_approach | 7.33 → 9.15 | 7.57 → 17.38 | 7.24 → 7.46 | 4126 → 5248 |
| cove_diner_approach | 8.49 → 7.02 | 23.64 → 15.16 | 5.91 → 5.14 | 2441 → 2967 |

Across the six review positions, median mean frame time rose from 7.29 to 8.61 ms, median p95 from 11.65 to 14.16 ms and median reported video memory by 314 MiB. Road 07, Lookout and the General Store approach exceeded 16.67 ms at p95. The store's own kit and lighting are unchanged. The adjacent diner and resident Woodlands assets affect the shared scene budget. Before wider use, profile canopy and fern shadows, resident textures and Main Street lighting on target hardware. Sustained 60 fps is unverified.

### Checks and limits

- [Source verifier](../../../../../tools/architecture/woodlands.py) and 17 architecture tests passed, including simulated rollbacks of the trial. The ordinary verifier stops at the missing historical `phase2/before/perimeter.json`. The repository's temporary Git option supplied 3,351 missing historical files from `0cb14b49` with live files taking precedence. The asset catalog passed with 16 existing warnings.
- Clean external regeneration matched all 31 understory and terrain files, the canopy GLB and all 11 diner maps byte for byte. Fleet and diner GLB re-exports matched scene data, indices, positions, UVs and normals. Blender rounded some tangent components differently by up to 0.000101. The checked-in fleet retains the original five sibling meshes and their tangents.
- Godot compiled 703 scripts. Woodlands, architecture, roads and player body passed 2,284 assertions. Map availability passed 1,306. The 60 Hz controller reached all 17 diner stops in 1,194 ticks and 19 store stops in 2,469 ticks on the ground. Tractor reload and four collision rays matched the existing 2.25 × 1.70 × 3.49 m blocker. The player stopped at the nose and walked both sides at ±2 m. Decorative fixtures add no loot or interactions. Four insertions, no active raid supplies or extractions, existing doors and exploration rules remain.
- The separate finish suite has seven unrelated failures among 26,325 checks for Redline cap, wrap and gloves sewing/wear and Rook ammunition wear. This Linux checkout lacks the native scav and upscaling extensions. Map availability also logged UID fallback and resources in use at exit. A Drifter interrupted an earlier populated tractor probe. Populated, multiplayer, long-distance streaming, continuous navigation, vehicle driving and shipping-platform performance remain unverified.

### Reproduce

Run the [rebuild commands](../../../../../assets/terrain/cove/CREDITS.md#rebuild) only when regenerating. Use a fresh external capture directory for each run. The baseline is the unmodified `70a4e09b` checkout. The [capture tool](../../../../../tools/environment/regional.gd) selects the same existing stations for both versions.

```sh
python tools/architecture/verify.py --phase2-from 0cb14b49
python tools/assets/check_catalog.py
godot --headless --path . --script res://tests/check_compile.gd
LH_SUITES=woodlands_features,architecture,roads,player_body godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
LH_SUITES=map_availability godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy res://tools/environment/regional.tscn -- /tmp/wood-review/matched woodlands range roads select plain road_03 road_07 lookout farmhouse_drive farmhouse_tractor cove_diner_approach cove_diner_inside cove_diner_table general_store_approach
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy res://tools/environment/regional.tscn -- /tmp/wood-review/detail woodlands range roads select preview diagnostic states recovery_states gravel_edge pasture_detail pasture_trunk ridge_detail farm_hood road_07 plain lookout farmhouse_tractor cove_diner_inside cove_diner_table
godot --headless --path . --fixed-fps 60 res://tools/environment/regional.tscn -- /tmp/wood-review/diner woodlands market walk diner
godot --headless --path . --fixed-fps 60 res://tools/environment/regional.tscn -- /tmp/wood-review/store woodlands market walk
```

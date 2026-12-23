# Woodlands · Checkpoint B

[Compare the new gameplay views](index.html) · [Original approved store](../../../../Architecture/Benchmark/) · [Accepted local trial](../Recovery/README.md) · [Capture data](frames.json) · [Properties](../../../../Architecture/coverage.csv) · [Routes and structures](../../../../Architecture/structures.csv)

**Owner approved, 23 December 2026.** This pass at `44f92dde` is the regional visual standard. Preserve the captures and use separate records for later work. The owner authorized Badlands. The performance, visibility and gameplay limits below remain open.

Start with [Pharmacy at 16:21](index.html#pharmacy_evening_west), [Farmhouse approach](index.html#farmhouse_approach), [inside Hay Barn](index.html#hay_barn_inside), [Motor Service](index.html#motor_service_lift), [the forest](index.html#forest) and [Road 07](index.html#road_07). The viewer compares the 16 supplied rejections from `70a4e09b` with original Godot captures. Thirteen further views show other approaches, details and travel. The comparison uses the same camera and light settings at each pair. No retouching or grading was applied.

## Live deployment

The [zone](../../../../../scripts/world/zone_woodlands.gd) still deploys four starts and exploration rules. Doors, closed premises, map identifiers, chart, dormant storage and the Meadow Cabin PEDS pilot retain their previous roles. There are no active raid supplies or exits. The ledger includes 26 settlement lots, ten further houses, six Valley sites, the school, Station 07, five crossings or closures and the Covered Market alias for Small Town. No new searchable props. The approved General Store, its stock, its verge, its ground treatment and its four reference files are unchanged. Neighbouring buildings, distant trees and the cost of the shared scene can affect a store view.

Paths below refer to the [terrain builders](../../../../../scripts/world/terrain/), [Cove assets](../../../../../assets/terrain/cove/), [shaders](../../../../../shaders/) and [editable sources](../../../../../tools/maps/woodlands/). The [source checks](../../../../../tools/architecture/woodlands.py) and [kit checks](../../../../../tools/architecture/woodlands_kits.py) follow the live scripts through installed meshes, finishes, texture channels, imports and distance bands. Retired library entries can remain on disk for earlier work. The [credits](../../../../../assets/terrain/cove/CREDITS.md) trace the 14 CC0 trial acquisitions and project materials. The new assemblies are original. Blender MCP was unavailable, so the existing background pipeline used Blender 5.3.1.

| Rejected family | Replacement, site check and retest |
|---|---|
| Repeated shop signs, shelves and loading walls | [Main Street record](Shops.md). `cove_commerce` fits `merchants.glb` to each business. Checked Pharmacy lettering, stocked returns, grilles, loading hoods, meters, drains, paving edges and alley lighting. Cove Diner keeps the accepted `lunch_room.glb` booths and fitted service lane. See [counter](index.html#pharmacy_stock) and [diner entrance](index.html#cove_diner_approach). |
| Uniform houses, empty parlour, flat porches and isolated ruin posts | [Dwellings record](Homes.md). `cove_residence`, `cove_frontage` and `homestead.glb` fit domestic rooms to openings and activities. Inspected rear service access, thresholds, chimney flashing, roof edges and remaining wall courses. Compare the [farmhouse](index.html#farmhouse_inside) and [Meadow table](index.html#meadow_cabin_table). |
| Plain fleet silhouettes, lift and equipment | [Vehicle and workshop record](Fleet.md). `cove_town` fits `motor_service.glb` to both bays. Revised five stationary road vehicle meshes in `fleet.glb`, retaining the approved [tractor](index.html#farmhouse_tractor). Checked the other installations at Hardware, Barber, school, mill, drying yard, market and intake. |
| Bare barn, repeated cross doors, stacked hay and plain tower | `cove_grange`, `grange.glb`, `cove_hay` and the threshing floor replace the former barn fittings. Rechecked the [threshold](index.html#hay_barn_jamb), [feed gear](index.html#hay_barn_gear), second door installations and [chapel](index.html#chapel_approach). Details below. |
| Trial circles with legacy tree and grass outside | The five `cove_canopy` species now use the same seeded placements in the full tree, eight-bearing far mesh and collision plans across Woodlands. `cove_recovery` replaces the old rough grass, sod and shrubs with basal0–2, pasture0–2, pasture_far, bloom and edge_brush. `cove_woodlot` retains detailed ferns, nettles, twigs, stumps and deadfall. Rechecked the meadow, ordinary wooded roads, uplands and the live rain walk. |
| Repeated ground, slab drives, rectangular turf and old outcrops | `dem_terrain` and `cove_recovery.gdshaderinc` use sparse_grass, forest_leaves_04, forest_ground_05, worn_asphalt, gravel_ground_01, stony_dirt_path and rock_face_03 across the region. The wet channel retains gravel_stones. Fitted drive, earth and grit now share the new sources. Checked [paving](index.html#road_03), [gravel](index.html#road_07), the curb and [farm](index.html#farmhouse_drive) with field rows, cut ends and wheel wear. Talus0–6 and scree replace stone0–2 at ledges and crossings. Check [Lookout](index.html#lookout) and [Headwaters](index.html#headwaters). |

The [trial reference notes](../Recovery/README.md#reference-checks) identify the owner's Woodlands studies used again here. In particular, compare the fern carpet and forest litter at the bank, the gravel cabin road and abandoned pavement at Roads 03 and 07, and the meadow edge and talus at the farm and Lookout. Study images were never imported.

### Farm, service doors and chapel

The [Virginia barn examples](https://www.shenandoahsheds.com/barns) informed the vertical boards, sliding leaves and roof vent. The [Barboursville stable](https://www.superiorbuildings.net/job/12-stall-stable-in-barboursville-va-edm22010) informed the bracing, loft and unobstructed centre. The [equipment catalogue](https://www.hogslat.com/Global/Catalogs/HogSlat2025/29/) informed the scale of the feed cart. The [Bedford church study](https://www.joinmychurch.com/churches/Ebenezer-Church-Bedford-Virginia-United-States/93773) informed the clapboard and spire.

The 15 × 19 m [Hay Barn](index.html#hay_barn_approach) has a 4 m opening, timber bents, purlins, loft tackle, a hay hood and a vented cap. The rails, troughs and feed cart leave the centre lane usable. Compressed two-string bales measure about 1.10 × 0.48 × 0.66 m. The retest caught crossed grain on the siding, overlapping stacks and missing chaff. Vertical battens, fitted tiers with grounded solids and corrected straw indexing now leave wear at the doors and loose material beside the lane. Check both sides of the hanging track, its stops and pulls at hand height. The 9 × 8 m Equipment Shed and 10 × 8 m Roadside Garage use closed variants. The 10 × 15 m chapel remains closed. Checked the flashed tower, four louvred faces, masonry base and grave markers from the street and lot edges.

### Site corrections

- The [bunker bank](index.html#eidolon_bunker_bank_rear) had open seams at both wing walls. `cove_bunker._wing_fill` closes the ground with matching collision triangles. Both returns were rechecked visually and with eight physics rays. The protected structure and its interior stay intact.
- Six windbreak trees crossed the school eaves and glazing. Moved the planting back and repeated the rear, gym and clinic views. Lapped the intake tent eave and checked its seam at the original close camera.
- Raised the northwest dispatch above the repeater. At the southeast post the bench cut into the uphill side and its footprint was registered too late for the initial stream. Set it downhill, fitted the four legs to grade, reserved it before priming and checked the underside against six ground samples.
- At six seconds in the northeast rain walk, a dense clump hid the entire player. `cove_recovery.edge_brush` now leaves shorter shoots on the margins of all four existing clearings and blends back to mature growth by 28 m. The repeated [rain frame](index.html#step_06) shows the player and terrain. Tree positions, collision, rain and camera are unchanged.

## Survey and tests

The [original stations](../Phase2/frames.json) were replayed in the live Woodlands raid with population disabled. Godot 4.7.2, Vulkan Forward+, RTX 4090, 1920 × 1080 Ultra, 80° FOV, raid seed 2979167135 and sampling seed 714023. Static survey cameras match all 14 recorded fields including orientation, lighting, wind, wetness and shadow range. The moving rain survey matches its five archived fields at each second and records player feet, grounding, rain and graphics changes separately. The 12 Low comparisons retain the static sightlines with the preset's shorter shadows and 0.67 rendering scale. Earlier views remain in the record when a later run supplies a corrected station. The `source` map identifies which run supplies each sheet image.

- The [Godot feature tests](../../../../../tests/test_woodlands_features.gd) and architecture, roads, player body, map availability and inventory suites passed 12,393 checks. Godot compiled 705 scripts. The tests exercise plot and route clearance, bank collisions, movement, rain, reloads, vegetation distance changes, repeatable tree and ground plans across 60 sectors, retained storage and PEDS. The General Store controller reached 19 grounded stops in 2,469 ticks. The diner controller reached 17 in 1,194 ticks. After the school paint correction, 344 checks in the Valley route and kit tests passed, including local and shared vehicle colours. See the kit records for the separate residential, Pharmacy and Motor Service checks.
- The source verifier passed with historical evidence restored temporarily. Its ordinary command stops at the absent historical `Documentation/Architecture/phase2/before/perimeter.json`. Its Git option fills 3,351 missing historical files temporarily from `0cb14b49`, giving working files precedence. All 20 architecture tests passed, including simulated mesh, material, import and fallback regressions. The asset catalog reported zero errors and 16 existing warnings.
- Outside the Woodlands suites, `test_distance_fade.test_shared_meshes_are_left_alone` failed on surface 0 in both this build and the prior scripts from `70a4e09b`. The fixed-clock Eidolon layout test reported 24 and 59 unreachable containers on separate runs. It passed on the normal clock. Navigation timing is a possible cause. The separate finish checks previously reported seven Redline clothing and Rook ammunition failures. These remain open.
- This Linux installation lacks the native scav and latency upscaling extensions. Godot also logged existing UID fallbacks, navigation warnings and resources in use at shutdown. The checks leave populated play, multiplayer, prolonged streaming, every road end, continuous off-trail movement, shipping builds and lower-end performance open.

### Cost of the full scene

The [rejected build measurements](../Phase2/frames.json) use the `after` entry at each of 18 clear stations. The current [time run](frames.json) uses 100 frames at each identical viewpoint after settling. The table reports the median across those stations. The GPU reading is the viewport sample at capture. Other weather and preview shots are visual checks only.

| Metric | Rejected build | Checkpoint B |
|---|---:|---:|
| Mean frame time | 8.31 ms | 9.64 ms |
| 95th percentile frame time | 12.48 ms | 14.18 ms |
| GPU time | 6.27 ms | 8.00 ms |
| Draw calls | 2,242 | 2,278 |
| Rendered primitives | 3.53 million | 4.46 million |
| Reported video memory | 1,736 MiB | 2,032 MiB |

Six stations exceeded 16.67 ms at the 95th percentile, up from three. The wooded road reached 21.71 ms, the store approach 20.00, the sales floor 19.87, Station 07 office 18.29, forest 17.29 and Valley approach 16.73. Sustained 60 fps remains unverified. Profile canopy and ground-cover overdraw, shadow passes and Main Street draw calls on target hardware. Check long transitions through both tree bands, repeated fleet plates, regular spacing on distant meadows and the separate Meadow PEDS budget before performance sign-off.

### Image index

The 501 matched views include all 60 one-kilometre sectors, 20 paved and 20 gravel road stations, ordinary paths, repeat installations, adverse light and the 15 rain frames. The 40 additional views include detail and obstruction checks. The Low run and two controller walks add 48 frames. The sheets use uncropped reductions of the original captures.

Keep the original obstructed A3, A7, B7, C3 and E2 frames. The adjacent eye positions clarify the first four. E2 remains dense and dark at ground level. A higher view also intersects branches. The cross-slope view shows the hillside and trunks, and the ford shows the separate open crossing in the same sector. Check E2 on foot in motion before closing its visibility review. The roof inspections include lower angles at Ridge, Hunting and Forestry where the original overheads caught foliage.

- Property exteriors · [01](sheets/places-01.jpg) [02](sheets/places-02.jpg) [03](sheets/places-03.jpg) [04](sheets/places-04.jpg) [05](sheets/places-05.jpg) [06](sheets/places-06.jpg) [07](sheets/places-07.jpg) [08](sheets/places-08.jpg) [09](sheets/places-09.jpg) [10](sheets/places-10.jpg) [11](sheets/places-11.jpg) [12](sheets/places-12.jpg) [13](sheets/places-13.jpg) [14](sheets/places-14.jpg)
- Late sun and driveways · [01](sheets/streets-01.jpg) [02](sheets/streets-02.jpg)
- Interiors and details · [01](sheets/rooms-01.jpg) [02](sheets/rooms-02.jpg) [03](sheets/rooms-03.jpg) [04](sheets/rooms-04.jpg) [05](sheets/rooms-05.jpg) [06](sheets/rooms-06.jpg)
- Paths, services and survey posts · [01](sheets/routes-01.jpg) [02](sheets/routes-02.jpg) [03](sheets/routes-03.jpg) [04](sheets/routes-04.jpg)
- Sectors · [01](sheets/sectors-01.jpg) [02](sheets/sectors-02.jpg) [03](sheets/sectors-03.jpg) [04](sheets/sectors-04.jpg)
- Roads · [01](sheets/roads-01.jpg) [02](sheets/roads-02.jpg) [03](sheets/roads-03.jpg)
- Light, weather and rain walk · [01](sheets/conditions-01.jpg) [02](sheets/conditions-02.jpg)
- Supplemental views · [01](sheets/extra-01.jpg) [02](sheets/extra-02.jpg) [03](sheets/extra-03.jpg)
- Low preset · [01](sheets/low-01.jpg)
- Store walk · [01](sheets/market-01.jpg) [02](sheets/market-02.jpg)
- Diner walk · [01](sheets/diner-01.jpg) [02](sheets/diner-02.jpg)

### Reproduction

Run from the repository root after import. The [regional scene](../../../../../tools/environment/regional.gd) and [Woodlands stations](../../../../../tools/environment/woodlands.gd) use the original archived cameras. The following replay uses the saved arguments, including the extra roof, vehicle, slope and post views. Select a single run in the loop for a targeted retest. Use a fresh capture parent and set `GODOT` to your executable if necessary. The [assembly tool](../../../../../tools/environment/woodlands_review.py) rewrites this review from the completed runs and the supplied reference pack.

```sh
export CAPTURES="$PWD/.godot/woodlands-replay"
export GOAL="$HOME/Downloads/Last_Haul_Ultra_Corrective_Recovery_Goal"
python - <<'PY'
from pathlib import Path
import json, os, subprocess
review = Path("Documentation/Environment/Photoreal/Woodlands/Pass/frames.json")
for name, run in json.loads(review.read_text())["runs"].items():
    directory = Path(os.environ["CAPTURES"]) / ("woods" + name)
    command = [os.getenv("GODOT","godot"), "--path", ".", "--resolution", "1920x1080",
               "--disable-vsync", "--audio-driver", "Dummy"]
    if "walk" in run["args"]:
        command.extend(["--fixed-fps", "60"])
    subprocess.run(command + ["res://tools/environment/regional.tscn", "--",
                              str(directory), *run["args"]], check=True)
PY
python tools/environment/woodlands_review.py "$CAPTURES" "$GOAL" --output .godot/woodlands-review
python tools/architecture/verify.py --phase2-from 0cb14b49
python tools/assets/check_catalog.py
"${GODOT:-godot}" --headless --path . --script res://tests/check_compile.gd
LH_SUITES=woodlands_features,architecture,roads,player_body,map_availability,inventory \
  "${GODOT:-godot}" --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
```

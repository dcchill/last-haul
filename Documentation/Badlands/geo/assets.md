# Badlands asset search and reuse

Reviewed 19 December 2026 against the [art bible](../../ArtDirection/LAST_HAUL_ART_BIBLE.md), [Station 07 verge](../../Woodlands/station07/after-verge.jpg), [worn equipment comparison](../../Loot/wear/near-pair.jpg) and the [earlier wash view](../sentinel/wash.jpg).

## Project assets

[The lookup tool](../../../tools/assets/find_asset.py) checked the kit, props, modular props, model audit, acquisition catalog and research gaps before external searches. The catalog validator reported 158 rows, zero errors and 16 pre-existing review warnings. These are reuse options for the district builders. A registry key alone neither places an asset nor establishes that it passes visual review.

| Need | Existing source or decision |
|---|---|
| Sand, gravel, hardpan and fractured rock | Keep [Gravelly Sand, Dry Ground Rocks and Rock Face 03](../../../data/terrain/CREDITS.md#earlier-owens-valley-build), catalog PH-BAD-01 to 03. Dario Barresi, Rob Tuytel, and Dario Barresi with Rico Cilliers respectively. Use the original diffuse, normal and ARM maps, the existing ground blend and the five embedded [outcrop variants](../../../scripts/world/badlands/districts.gd). Retain dry alluvium instead of introducing shoreline mud or clay across the basin. |
| Rocks, scree, cut blocks and riprap | Small talus in the six-slot stream stays decorative. Keep large outcrops on the collision and route cutout path. Independent gabion, quarry block and bank repair mesh searches remain open. See the isolated rock trial below. |
| Sage, grass and deadwood | Adapt the native Badlands [plant builder](../../../scripts/world/badlands/vegetation.gd) for batched coverage. Kit alternatives for localized detail include `dry_grass_tufts`, `grass_tuft_sparse_dry`, `grass_tuft_windswept`, `dead_shrub` and `broken_branches_and_twigs`. Reserve `waterside_reeds` for standing water. The dry wash needs no wetland strip. |
| Roads, maintenance and drainage | Existing `highway_guardrail`, `road_sign`, `drainage_grate`, `concrete_road_barrier`, `chain_link_fence` and `fence_gate`. Keep the existing road kit interfaces. [Modular Pipes](https://polyhaven.com/a/modular_pipes) by Kuutti Siitonen, Poly Haven CC0, has small plumbing fittings. An open corrugated road culvert with a headwall still needs its own profile. |
| Airfield, salvage and transport | Use the original [airframes](../../../scripts/world/badlands/airframes.gd), `fuel_tanker`, `military_truck`, `pickup_truck`, `utility_trailer`, `tool_trolley`, `industrial_workbench` and `cable_spool`. The existing `wheel_chocks` measure 0.65 × 0.16 × 0.33 m, 408 triangles. Check against each tire. Kit also has `oil_drain_pan`, `air_hose_reel` and `work_light_tripod`. |
| Utility, solar and aggregate | Reuse the district solar rows with `power_distribution_cabinet`, `cable_bundle`, `electrical_panel`, `industrial_generator`, `industrial_water_tank`, `water_pump` and `conveyor_section` where needed. No separate tracker, inverter or weighbridge selected. |
| Housing, office, triage and laboratory | Existing `building_awning`, `rainwater_collector`, `bus_stop_shelter`, `duffel_bag`, `steel_locker`, `sleeping_cot`, `office_desk`, `medical_stretcher`, `quarantine_curtain`, `iv_stand`, `oxygen_rack`, `sample_rack` and `mod_bench_lab`. Keep in-room equipment and occupied aisle tests separate from landscape validation. |

## Basin vegetation

The [BLM Alabama Hills overview](https://www.blm.gov/programs/national-conservation-lands/california/alabama-hills-national-scenic-area) and [basin reference photographs](references.md#basin-vegetation-and-drainage) guide rock and brush spacing. The [Inyo County vegetation classifications](https://www.inyowater.org/wp-content/themes/rttheme16child/documents/Greenbook.pdf#page=149) and [Owens Valley overview](https://www.blm.gov/sites/default/files/documents/files/Library_California_CulturalResourceSeries_ColevilleBodieBentonOwensValley.pdf#page=45) guide the fictional plant mix. These publications were consulted for habitat descriptions only on 19 December 2026. The placements are art direction, not a field survey.

The local foliage pipeline already has canopy, shrub, tuft and stone meshes, including a distant tree substitute and solid trunks. [Didelta spinosa](https://polyhaven.com/a/didelta_spinosa) by Jenelle van Heerden, Poly Haven CC0, has a different habitat and 695k source triangles. [Sagebrush (Desert)](https://www.indieforgestudio.com/3d-assets/sagebrush-desert/) by Indie Forge Studio, listed CC0, has a cushion silhouette and 846 triangles. Both were screened out before download. Adapting the existing plant meshes preserves the binary layout, shadow controls, collision and quality thinning. No generated registry or shared defaults changed for foliage.

The [local shader](../../../scripts/world/badlands/brush.gdshader) varies crown lean by world location, holds woody bases fixed and bends grass and leaf tips. Each of the four leafy forms uses its own 256² mipmapped cutout. The willow uses the existing [Woodlands maps](../../../assets/terrain/cove/CREDITS.md) from [Pine Bark](https://polyhaven.com/a/pine_bark) by Dimitrios Savva, Poly Haven CC0. Grain and relief follow the circumference of each branch, with localized darkening at the roots. Talus uses world projection at 2.7 m per repeat and packed roughness on the fractured faces.

| Slot | Form and habitat | Span X/Y/Z in metres at unit scale including roots | Triangles | Isolated Godot views |
|---|---|---|---:|---|
| 0 | Red willow, damp channel pockets | 5.33/4.69/4.72 | 1,140 | [Before](foliage/willow-before.jpg) · [5 m](foliage/willow.jpg) · [1.5 m trunk](foliage/trunk.jpg) |
| 1 | Big sagebrush, upper fan | 1.80/1.16/1.46 | 231 | [Before](foliage/sage-before.jpg) · [1.5 m](foliage/sage.jpg) |
| 2 | Desert saltbush, lower fan and flats | 1.19/0.60/1.01 | 168 | [Before](foliage/saltbush-before.jpg) · [1.5 m](foliage/saltbush.jpg) |
| 3 | Rubber rabbitbrush, disturbed terraces | 1.11/1.06/1.04 | 210 | [Before](foliage/rabbitbrush-before.jpg) · [1.5 m](foliage/rabbitbrush.jpg) |
| 4 | Talus, chipped slabs and fragments | 1.09/0.49/1.21 | 166 | [Before](foliage/talus-before.jpg) · [1.5 m](foliage/talus.jpg) |
| 5 | Indian ricegrass, open pockets | 0.68/0.55/0.73 | 96 | [Before](foliage/ricegrass-before.jpg) · [1.5 m](foliage/ricegrass.jpg) |

| Lighting | Before | Current |
|---|---|---|
| Clear at 15 m | [Previous set](foliage/distance-before.jpg) | [Six forms](foliage/distance.jpg) |
| Diffuse at 5 m | [Previous set](foliage/diffuse-before.jpg) | [Shrub height](foliage/diffuse.jpg) |
| Dusk at 5 m | [Previous set](foliage/dusk-before.jpg) | [Low sun](foliage/dusk.jpg) |

The [fog check at 15 m](foliage/fog.jpg) confirms the contrast difference between the three shrub forms and the canopy. View distances are horizontal from the first row. The flat test isolates 16 instances per form at 2 m intervals, one MultiMesh per form plus the canopy substitute. Camera height 1.6 m, vertical field of view 58°, VSync and screen effects off, 960 × 540, Godot 4.7.2 Vulkan Forward+, RTX 4090. At 15 m, 45 warm frames and 120 consecutive post-draw intervals gave 21 draws on both runs and 98,682 → 93,466 pass-inclusive primitives. Mean/p95/p99/worst in ms were 1.061/1.794/1.826/2.159 before and 0.404/0.494/0.551/0.594 after. Concurrent development and short runs make timing differences inconclusive. Setup was 42 → 49 ms. Camera and mesh tests exclude live raid cost, GPU memory and navigation.

The tilted talus cap and side projection fix the earlier stretched stone edges. Grazing views can expose the leaf cards and fine grass loses contrast at distance. One underlying mesh per slot still limits variation.

### In-map review

These views use the [Godot review runner](../../../tools/maps/badlands/review.gd) with a temporary camera list in a Badlands raid. High preset, 1280 × 720, 65° vertical field of view and 1.64 m eye height. Day captures use 9.7 h, 40 settling frames and 24 post-draw samples. Dusk repeats the two closer cameras at 17.4 h.

| Subject | Day, 15 m | Day, 5 m | Day, 1.5 m | Dusk, 5 m | Dusk, 1.5 m |
|---|---|---|---|---|---|
| Red willow | [Canopy](foliage/willow_far.jpg) | [Approach](foliage/willow_mid.jpg) | [Roots](foliage/willow_close.jpg) | [Crown](foliage/willow_mid_dusk.jpg) | [Trunk](foliage/willow_close_dusk.jpg) |
| Big sagebrush | [Fan](foliage/sage_far.jpg) | [Approach](foliage/sage_mid.jpg) | [Sprays](foliage/sage_close.jpg) | [Silhouette](foliage/sage_mid_dusk.jpg) | [Twigs](foliage/sage_close_dusk.jpg) |

To reproduce, offset the camera horizontally from the stem by the distance in metres times (sin θ, cos θ) in X/Z. Willow is at (−333.29, −901.94), θ = 0.69 rad, sage at (−1485.01, 579.26), θ = 1.1 rad. Aim at the stem X/Z, at heights above the ground under the camera of 2.30, 2.32 and 1.02 m for willow and 0.89, 0.80 and 0.56 m for sage, from far to near.

The willow roots meet the bank and the sage silhouette reads against the fan at 5 m. At 1.5 m the willow root facets are visible and the finest sage twigs can disappear for a few pixels when viewed edge-on. These two samples do not establish foliage transitions at speed, contact across every slope or cover visibility across the map.

## Research gap · freestanding rock at the toe of a wash

The generic `rock_formation` has four cover variants. Badlands already has embedded ledges and small talus. For a standalone weathered block between those scales, evaluate one source first. None of these candidates is approved for the game.

| Source and credit | Licence checked 19 December 2026 | Reference size and proposed use | Status |
|---|---|---|---|
| [Boulder 01](https://polyhaven.com/a/boulder_01), Rico Cilliers, Poly Haven | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 1.8 m wide, wash shoulder above a seasonal channel | Rejected for scatter, source and material trial only |
| [Rock Face 01](https://polyhaven.com/a/rock_face_01), Dario Barresi, Poly Haven, catalog PH-062 | CC0 1.0 | 7.1 m wide, embedded face | Discovery only |
| [Rock Face 02](https://polyhaven.com/a/rock_face_02), Dario Barresi and Rico Cilliers, Poly Haven | CC0 1.0 | 4.9 m wide, sheltered bedding | Discovery only |

[Poly Haven's asset terms](https://polyhaven.com/license) permit commercial use, modification and redistribution without mandatory attribution. These terms cover the models and maps. Site preview renders are excluded. Credit the authors and document any changes when integrating.

### Prototype decision

Downloaded only `boulder_01` on 19 December with [the project fetcher](../../../tools/kit/fetch_polyhaven.py) in the external LastHaulRevamp sources cache. SHA-256 of the concatenated glTF, BIN, OpenGL normal, diffuse and ARM files in that order is `4f078b68a328f8b8c153316d34d98c29aa47e9dae0ec3e1962186774f9496646`. The local file references resolve to one binary and three 1024² JPEGs. One static mesh, one double-sided material, 67,042 vertices, 66,122 triangles, 350 texels/m by UV area, 2.94 MB binary plus approximately 16 MiB for three raw RGBA8 mip chains. No supplied tangents, collision, distance fade or alternate mesh levels in this glTF. Measured X/Y/Z spans are 1.27/1.00/1.83 m with 7.4 cm below the origin.

| Original | Local Rock Face 03 with 2.7 m triplanar projection |
|---|---|
| [![Source review](boulder-source.jpg)](boulder-source.jpg) | [![Material trial](boulder-local.jpg)](boulder-local.jpg) |

Read each sheet left to right. Day with a 1.8 m scale rod, 1.5 m close view, 5 m diffuse, 15 m fog, 1.5 m dusk and untextured reverse. Camera distances are horizontal from pivot. The overhang and fissures survive the clay test. The local projection reduces colour contrast on ridges. Its angular split profile suits broken stone better than the rounded foothill silhouette. There are no moving or handled parts.

Godot 4.7.2, Vulkan Forward+, RTX 4090, 768 × 432, VSync off, 35 warm frames then 120 post-draw intervals. At 1.5 m with shadows, showing one source mesh took the test from 5 to 10 draws and 10 to 330,620 pass-inclusive primitives. Mean/p95/p99/worst times in ms were 0.198/0.306/0.421/0.436 hidden and 0.234/0.342/0.388/0.392 visible. The material trial had the same counts. Timing differences are too small to extrapolate. High geometry cost, missing proxies and a recognisable repeated outline rule out this file for mass placement. No second scan, prop registry entry, distributed model, collision or in-map approval. A future single landmark would need a distinct fit, optimized geometry and an in-place review.

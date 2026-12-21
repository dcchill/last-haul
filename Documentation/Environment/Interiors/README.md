# Workplaces in Whiteout, Everglades and the bunker

The [placement review](iterations.csv) covers eight plant rooms, seven worktops and six trader counters across 13 rows of the architectural register. It names each failed check, first build, correction, approach and close retest. These are fixture reviews. Full property and architectural acceptance remains open.

| Godot view | Before | First build | Corrected | Other lighting |
|---|---|---|---|---|
| B1-04 filtration | ![Bare return](before/B1-04_filtration_near.jpg) | ![Wrong ID plates](trial/B1-04_filtration_near.jpg) | ![Filter IDs](after/B1-04_filtration_near.jpg) | ![Night approach](after_dark/B1-04_filtration_route.jpg) |
| B1-08 heat distribution | ![Wall](before/B1-08_heat_distribution_route.jpg) | ![Exchanger](trial/B1-08_heat_distribution_route.jpg) | ![Task strip](after/B1-08_heat_distribution_route.jpg) | ![Night gauges](after_dark/B1-08_heat_distribution_near.jpg) |
| Gulf Cold Storage dispatch | ![Desk](before/cold_store_Office_Desk0_near.jpg) | ![Hidden lower text](trial/cold_store_Office_Desk0_near.jpg) | ![Loading rail](after/cold_store_Office_Desk0_near.jpg) | ![Battery light](after_dark/cold_store_Office_Desk0_route.jpg) |
| Gulf Lodge manager | ![Desk](before/gulf_lodge_Office_Desk4_near.jpg) | ![Plain fobs](trial/gulf_lodge_Office_Desk4_near.jpg) | ![Numbered fobs](after/gulf_lodge_Office_Desk4_near.jpg) | ![After hours](after_dark/gulf_lodge_Office_Desk4_near.jpg) |
| Bunker provisions | ![Cartons](before/bunker/Counter_FoodEast.jpg) | ![First pan](trial/bunker/Counter_FoodEast.jpg) | ![Formed pan](after/bunker/Counter_FoodEast.jpg) | Fixed indoor light |
| Bunker medical | ![Clear counter](before/bunker/Counter_Medical.jpg) | ![Generic marks](trial/bunker/Counter_Medical.jpg) | ![Dispensary entries](after/bunker/Counter_Medical.jpg) | Fixed indoor light |

## References and limits

Used the project architecture skill and its three references at SHA-256 `8138e4f178604b2be2465cc20629e2a5d979253af31bb9a4e6af30d9d4595b0b` for the main skill file. The [Station 07 desk](../../Woodlands/station07/after-desk.jpg), [lockers](../../Woodlands/station07/after-lockers.jpg) and [lower wear comparison](../../Loot/wear/near-pair.jpg) set the target for handled edges, joint shadows, fastening and material separation.

* **Filters and heat transfer.** The [PRM dual skid](https://shop.prmfiltration.com/products/dual-bag-filter-housing-skid-2-size-flat-plate-lid-304-ss) informed the paired bodies, removable lids, frame, seals and valve access. [Metal027](https://ambientcg.com/a/Metal027) informed surface breakup. Whiteout uses two local meshes on 1.48 × 0.88 m bases. The exchanger has 22 clamped plates. The duplex has bolted seats, separate ID plates and rubbed handwheels. Back-wall penetrations have flange hardware. The lighting follows existing power groups. Aisles stay open. Some wall spans remain plain, especially in B1-08. D03's window bay was left clear.
* **Freight, accounts, returns and guest desks.** The [kitchen reference](https://www.nps.gov/places/tour-kitchen.htm) informs the grouping of used surfaces and implements. The revised Station 07 desk guides the drawer hardware, lamp and paper scale. The existing 1.40 × 0.70 m desk sets the footprint. Occupied hooks, filed papers and low trays vary with room use. The manager's freestanding rack has braced feet. The cold-store manager's perimeter and faceted plant remain weak. Unlit night desks can be hard to read.
* **Scales, records and rule.** A [mechanical portion scale](https://www.webstaurantstore.com/cardinal-detecto-pt-1000srk-1000-g-stainless-steel-mechanical-portion-control-scale-with-rotating-dial/308PT1000SRK.html) informed the sprung platform, customer dial and isolators. Materials has a flat tray. Provisions has a formed bowl replacing one decorative carton. Four shops have ruled registers with distinct entries. The fitting edge has brass graduations. The other two shop counters were retained for comparison. Small entries require a close view.

These are original procedural meshes using existing [PBR definitions](../../../data/pbr_materials.json) and [credited project resources](../../../assets/materials/CREDITS.md). Reference photos were for study only. No new texture imports, shared material changes, door edits, reward tables or save format changes in this pass. Whiteout alone has new collision and a local revision bump from 29 to 30. For rollback remove the local fixture entries, finish connections and fitout opt-ins together and invalidate that navigation cache again. The Everglades worktops and bunker joinery can be reverted independently.

## Runtime checks

The [console excerpts](checks.txt) record the runs. The clear daytime and night survey files matched byte for byte against each map's baseline, including exact item placement and quantity. [Whiteout](after/whiteout.json) retained 332 sources and 604 stacks. [Everglades](after/everglades.json) retained 194 searches, four loose placements and 291 stacks. The guest and cage desks remain scenery.

* Whiteout roll 13 passed 886 paths, 5,797 capsule checks, 1,006 openings, 124 flights, 857 room centres, 106 shaft segments and three room round trips. Roll 1 passed 332 searches with 30 empty. A separate live run took scrap from the workbench chest and extracted at Lower Mountain Road.
* Everglades opened each of the five equipped searchable desks twice through ordinary focus and hold input, including an empty dispatch desk. The test sampled nearby navigable floor and repositioned the player between sites. Four other searches with transfers, four surface pickups, South Highway Roadblock extraction and inventory reload passed.
* The [bunker controller walk](walk/walkthrough.json) covered 765.45 m across 134 stops including all eight trader markers. This checks movement. It does not exercise purchases or prove co-op synchronization.
* Verified the register keys, local image links, all 192 JPEG files and the matched camera positions. The default `py tools/architecture/verify.py` run stopped on the absent historical `Documentation/Architecture/phase2/before/perimeter.json`. The original deleted evidence was left untouched.

## Matched performance

Godot 4.7.2 stable, Windows, Vulkan Forward+, RTX 4090. The two outdoor maps used the High preset, 1280 × 720, 65° camera at 1.58–1.62 m, clear roll 1, 09:42 and 22:00. Each daylight view had 24 warmup and 100 measured post-draw intervals. Night views had 12 samples for inspection only. The bunker used the existing staffed harness at 3840 × 2160, 0.67 render scale, 30 warmup and 45 measured process intervals. Values below are medians across matched daytime views, with baseline first. Primitives are Godot's submitted primitive counter.

| Sample | Draw calls | Primitives | Per-view p95 ms | VRAM MiB | Texture MiB | Zone build ms |
|---|---|---|---|---|---|---|
| Whiteout [16 before](before/whiteout.csv) / [after](after/whiteout.csv) | 566 → 578.5 | 883298 → 911832 | 1.29 → 1.48 | 1271.58 → 1277.18 | 931.10 → 933.10 | 7545 → 7010 |
| Everglades [14 before](before/everglades.csv) / [after](after/everglades.csv) | 1663 → 1674 | 3382576 → 3385610 | 2.99 → 3.06 | 2068.72 → 2073.24 | 1669.49 → 1669.49 | 7768 → 8139 |
| Bunker [8 counters before](before/bunker/fronts.json) / [after](after/bunker/fronts.json) | 354 → 361.5 | 163695 → 164012 | 2.61 → 2.67 | Unmeasured | Unmeasured | Unmeasured |

**Open performance defect.** A single Everglades frame took 3752 ms before and 3744 ms after. In a separate [trace](checks.txt), three ProtonScatter patches reported completion during frame 286 (4429 ms) and the fourth during frame 673 (2691 ms). Scatter remains unchanged. The matched frame medians conceal these stalls. The [earlier measurements](repeat/) include competing workloads and an intermediate bunker build. Timing varies and these are stationary views. Godot also logged navigation raster edge and rounding warnings, a Jolt job warning and seven leaked texture RIDs at renderer exit. Long raids, networked play, lower-end hardware and the full day/weather range remain unverified here.

## Replay from the project root

Use the 4.7.2 console executable for `godot`. The commands write fresh evidence under `.tmp`. The optional `trace` flag observes scatter completion times.

```powershell
godot --path . --resolution 1280x720 --disable-vsync res://tools/environment/interiors/review.tscn -- ../../.tmp/interior-day photos whiteout everglades check trace
godot --path . --resolution 1280x720 --disable-vsync res://tools/environment/interiors/review.tscn -- ../../.tmp/interior-night photos whiteout everglades check night
godot --path . --resolution 1280x720 --disable-vsync res://tools/bunker/review.tscn -- res://.tmp/interior-hub --fronts --aisle --staffed --jpg
godot --headless --path . --fixed-fps 60 res://tools/bunker/review.tscn -- res://.tmp/interior-walk
godot --headless --path . --fixed-fps 60 res://tools/environment/interiors/searches.tscn
godot --headless --path . --fixed-fps 60 res://tools/maps/whiteout/review.tscn -- res://.tmp/interior-routes live layouts access props routes shafts room_walk roll=13
godot --headless --path . --fixed-fps 60 res://tools/maps/whiteout/review.tscn -- res://.tmp/interior-search live search_all roll=1
godot --headless --path . --fixed-fps 60 res://tools/maps/whiteout/review.tscn -- res://.tmp/interior-haul live weather haul roll=1
```

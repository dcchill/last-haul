# Badlands field records

General Harlow's orders list two movements on the same page. Follow the patients from Mercy Springs to Camp Haven, then compare the Proving Grounds timestamps with the receipt at Site 09. Separate records at the airfield, power station and quarry help reconstruct where the second convoy went during the Ellis Incident in 2035.

## Recovering the evidence

Each station has two papers and a radio. Inspect it with **F** to keep copies of all three in **FIELD OS → Field Guide → Records**. These copies survive a failed extraction and take no inventory space. A public transmission starts within six metres with clear sight to the speaker. The Site 09 archive requires manual playback.

The [cargo list and loot tables](../../data/badlands_items.json) describe the physical items. At deployment the driver's suitcase holds the Ellis Incident records beside the bed in the first Mercy Springs cottage. Named courier crates hold one objective each at Ellis, Site 09, the range and Haven. Scavengers can take them. The recorder, relay and survey book can turn up in the other three districts' stores. Search Site 09 and the Proving Grounds for the [array blueprints](../../assets/ui/items/large/bl_blueprint.png), a tradeable document with no crafting unlock.

## In-game views

Each pair shows the approach and the view from reading distance. Times in milliseconds and draw counts follow that same order. Cargo links open the large inventory icons.

| Location | Evidence | Cargo | First-person captures | Frame ms | Draws |
| --- | --- | --- | --- | ---: | ---: |
| Ellis AFB, HQ | Harlow's movement orders | [West JCC orders](../../assets/ui/items/large/bl_west_orders.png) | [Approach](records/bl_ellis_approach.jpg) · [Close](records/bl_ellis_close.jpg) | 59.62 / 25.50 | 882 / 831 |
| Mercy Springs, first cottage | Names and lost belongings | [Ellis Incident records](../../assets/ui/items/large/bl_ellis_records.png) | [Approach](records/bl_mercy_approach.jpg) · [Close](records/bl_mercy_close.jpg) | 21.63 / 20.05 | 883 / 839 |
| The Boneyard, first stripping bay | Tail 18 and its missing seal | [Cargo plane recorder](../../assets/ui/items/large/bl_aircraft_recorder.png) | [Approach](records/bl_boneyard_approach.jpg) · [Close](records/bl_boneyard_close.jpg) | 26.05 / 23.64 | 346 / 307 |
| Sunfield, inverter | Shared power feed | [Transfer relay](../../assets/ui/items/large/bl_sunfield_relay.png) | [Approach](records/bl_sunfield_approach.jpg) · [Close](records/bl_sunfield_close.jpg) | 27.47 / 19.52 | 352 / 335 |
| Blackrock Quarry, crusher | Weigh ticket | [Survey book](../../assets/ui/items/large/bl_quarry_plans.png) | [Approach](records/bl_quarry_approach.jpg) · [Close](records/bl_quarry_close.jpg) | 28.71 / 28.38 | 315 / 184 |
| Eidolon Site 09, intake | Missing signature on dispatch 09-41 | [Research data](../../assets/ui/items/large/bl_eidolon_data.png) | [Approach](records/bl_site09_approach.jpg) · [Close](records/bl_site09_close.jpg) | 59.01 / 30.48 | 1182 / 1123 |
| Proving Grounds, range control | Clock drift in the timing array | [Prototype telemetry unit](../../assets/ui/items/large/bl_prototype.png) | [Approach](records/bl_range_approach.jpg) · [Close](records/bl_range_close.jpg) | 35.77 / 20.12 | 594 / 579 |
| Camp Haven, evacuation ward | Patients from the third coach | [Triage roll](../../assets/ui/items/large/bl_haven_triage.png) | [Approach](records/bl_haven_approach.jpg) · [Close](records/bl_haven_close.jpg) | 61.82 / 17.05 | 511 / 508 |

## Verification

The [field review](../../tools/lore/review.gd) ran in the Badlands raid on Godot 4.7.2 with Intel Iris Xe, Vulkan Forward+, 1280 × 720, clear day. For these captures the player switched to first person after spawning. The review placed the player 2.85 m from each desk, or 1.96 m at Mercy to clear the coffee table. It tested a short walk and placed the player 1.32 m from the desk for interaction. The Mercy captures predate the move of household supplies to a wall-side duffel and the replacement of the shipping crate with the driver's suitcase. See the [updated cottage](implementation/bedroom.jpg).

All eight stations passed the floor, clearance, interaction, reader focus, playback, stop and control-return checks. Reloading restored all 24 distinct records. The test used the dummy audio driver, so listening on speakers is still unverified. These views cover local movement during daylight. They leave longer routes, other weather and loose items dropped on the terrain untested. Some interiors are dark and have bare adjacent walls. Read the full text in FIELD OS.

Three-frame samples include the entire scene under concurrent test load. They do not isolate the cost of the desks. The eight assemblies total 77,222 triangles at highest detail, with one material surface each, native LODs and a 62 m visibility limit. The nine pickup meshes total 22,794 triangles at highest detail. The Godot inspection camera supplied the artwork for both icon sizes.

The [fieldwork tests](../../tests/test_fieldwork.gd), reader and inventory suites passed 7,461 checks. All nine new inventory cells rendered in the [loot verifier](../../tools/loot/verify.gd). The full catalogue reported 11 failures across existing Redline headwear and gloves, Rook ammunition, the HR70 rocket and the airframe kit. The new regional tables use other items. All 71 weighted entries resolve to item definitions and rendered inventory cells.

## Sources and rebuild

The [record catalogue](../../data/lore/evidence.json) supplies the physical print and spoken text. The [assembly layouts](../../tools/lore/props/sites.py) reuse service furniture with local signage and printed stock. The [Station 07 desk](../Woodlands/station07/after-desk.jpg) and [lower wear comparison](../Loot/wear/goods-pair.jpg) guided construction and finishes. [Pickup geometry](../../tools/loot/badlands.py) uses the [loot studio](../Loot/README.md).

Run these commands from the project root. Follow the [assembly packing steps](../../assets/lore/props/CREDITS.md) and import the resulting assets into Godot.

```powershell
python -B tools/lore/props/build.py bl_ellis bl_mercy bl_boneyard bl_sunfield bl_quarry bl_site09 bl_range bl_haven
.\tools\lore\voice.ps1 -Zone badlands
python tools/lore/mix.py badlands
python tools/lore/validate_evidence.py --self-test
```

The eight offline Vorbis mixes use synthesized Microsoft David and Zira voices. The decoded tracks span 7.8–11.92 seconds with peaks of 0.81–0.85 and RMS levels of −16.3 to −14.8 dBFS. [Audio credits and rights](../../assets/lore/radio/CREDITS.md) describe the process and outstanding commercial clearance.

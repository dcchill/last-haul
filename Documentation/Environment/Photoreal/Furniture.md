# Seating and tables in Everglades and Whiteout

[Compare four rooms at gameplay distance](furniture.jpg) · [Everglades field record](Everglades/Furniture/README.md) · [Whiteout field record](Whiteout/Furniture/README.md)

The two regions use the [River Bend furniture](Badlands/Furniture/README.md) at 129 existing positions. The [shared library](../../../scripts/world/regional/parlor.gd) fits four chair designs, four sofa or daybed designs and three low tables. It retains the imported meshes, materials and LODs. Each region chooses its own finishes and tabletop items. The pieces are fixed scenery.

| Installation | Buildings | Rooms | Armchairs | Sofas and daybeds | Low tables |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Everglades](Everglades/Furniture/placements.csv) | 6 | 11 | 8 | 6 | 3 |
| [Whiteout](Whiteout/Furniture/placements.csv) | 11 | 37 | 53 | 38 | 21 |

In the [Family Cabin](Everglades/Furniture/family_cabin.jpg) the floral quilt, timber rocker and worn painted table belong together. [Gulf Lodge](Everglades/Furniture/gulf_lodge.jpg) mixes mismatched guest chairs with a red lobby settee. At Eden the director gets the carved sofa and the staff room gets buttoned leather. The original collision bodies stay in place, including the two wider sofas and the nonblocking desk chair.

Borealis offices share swivel chairs, inlaid tables and paperwork. Families have rockers, daybeds and open books. A pilot in the [underground reading room](Whiteout/Furniture/retest.jpg) showed why a quilt would suggest sleeping quarters. The revised room has a buttoned sofa and two reading chairs. Seats follow the exact deck height. The [second installations and approaches](Whiteout/Furniture/rooms.jpg) include both lower decks.

## Gameplay and cost

The before and after survey files matched byte for byte for each map on raid roll 1. The [survey register](furniture-surveys.json) gives their SHA-256 digests and counts. Together they cover 75 buildings, 526 searchable containers, four loose items, 878 loot stacks, 26 starts and six exits. To repeat the survey from the repository root, run the following command against each revision with separate output folders.

```sh
godot --headless --path . --fixed-fps 60 res://tools/architecture/survey.tscn -- ../../.godot/furniture-check everglades whiteout
```

Godot 4.7.2 passed 4,567 checks in the architecture, Everglades, Eden, Whiteout and Badlands encounter suites. The placement audit covered 126 Everglades rooms and 1,029 rooms on three other maps. All eight layout and loot reach checks passed on the normal game clock. With the clock fixed to 60 FPS, the Eidolon reach test reported 48 containers outside navigation range. [Prior runs](Woodlands/Pass/README.md) also recorded this timing issue. The River Bend test retained 579 collision boxes at 139 sites. Ten repeated River Bend views showed no visible change. The [source checks](../../../tools/architecture/regional_furniture.py) verify model families, authored scene bindings, regeneration paths and the placement sheets. Use `python tools/architecture/verify.py --phase2-from 0cb14b49` to supply missing historical evidence from Git.

On an RTX 4090 the four sampled Whiteout approaches used 6–14 additional draw calls and 76–85 MiB more video memory. Across 30 [Everglades views](Everglades/Furniture/profile.csv), the median of the per-view means went from 4.165 to 4.166 ms. Isolated 1.8–2.8 second stalls occurred in the opening cabin sequence with both sets of furniture. These short measurements leave populated runs, other hardware and exports open.

The host lacked the Linux latency and scav extensions. Godot also reported navigation edge merges and resources still in use at shutdown. Forced storm particles could cross Whiteout interior cameras. Nine Everglades camp shells differed from regenerated geometry on the original scenes and on the revised scenes. The separate material audit still reports seven missing wear or sewing assets on Redline clothing and Rook ammunition. Wider regional work and owner review remain open.

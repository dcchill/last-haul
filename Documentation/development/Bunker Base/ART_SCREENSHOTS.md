# Bunker architecture screenshots

The reference photographs are [bunker_base.jpg](bunker_base.jpg) and
[bunker_base2.jpg](bunker_base2.jpg). The geometry follows the two approved floor
plans, with the already-approved 44 m length and continuous eastern balcony.

## Before and after

These five stationary Player-camera views use matching locations and targets.
They are useful visual comparisons; continuous walking is validated separately.

| Location | Greybox | Architecture pass |
|---|---|---|
| Hall length | ![Before](art_before/Materials_Hall.png) | ![After](art_comparison/Materials_Hall.png) |
| Arrival into hall | ![Before](art_before/HallEntrance.png) | ![After](art_comparison/HallEntrance.png) |
| Balcony | ![Before](art_before/UpperBalcony.png) | ![After](art_comparison/UpperBalcony.png) |
| Starting room | ![Before](art_before/StartingRoom.png) | ![After](art_comparison/StartingRoom.png) |
| Surface access | ![Before](art_before/SurfaceReturn.png) | ![After](art_comparison/SurfaceReturn.png) |

## Permanent shopfronts

Stationary close views from the main hall. Interior rooms deliberately remain empty.

| Shop | Architecture |
|---|---|
| Materials | ![Materials](art_fronts/Front_Materials.png) |
| Arms | ![Arms](art_fronts/Front_ArmsDealer.png) |
| Gunsmith | ![Gunsmith](art_fronts/Front_Gunsmith.png) |
| Random goods | ![Random goods](art_fronts/Front_RandomGoods.png) |
| Food / supplies | ![Food west](art_fronts/Front_FoodWest.png) |
| Food / provisions | ![Food east](art_fronts/Front_FoodEast.png) |
| Apparel / armor | ![Apparel](art_fronts/Front_ApparelArmor.png) |
| Medical | ![Medical](art_fronts/Front_Medical.png) |

## Continuous actual-controller route

The 134-checkpoint route includes every shop's customer and staff positions, the
medical treatment approach, both flights in both directions, full clockwise and
counterclockwise balcony circuits, and the starting quarters. No teleporting
between checkpoints. The three future expansion rooms are sealed in this phase.

![Hall and both storeys](art_screens/Materials_Hall.png)

![Stair return landing](art_screens/ReturnLanding.png)

![Balcony overlooks the public hall](art_screens/UpperBalcony.png)

![Starting quarters: mattress only](art_screens/StartingRoom.png)

[Machine-readable route evidence](art_screens/walkthrough.json).
The route images preceded the final surface-door lettering adjustment; the
comparison view above includes that correction. Collision and traversal are identical.

## Cutaways and post-processing check

![Ground cutaway](art_screens/Floor1_Top.png)

![Upper cutaway](art_screens/Floor2_Top.png)

![Hall with post-processing disabled](art_nofx/Materials_Hall.png)

![Balcony with post-processing disabled](art_nofx/UpperBalcony.png)

Top views are diagnostic cutaways with a raised ambient level. They are not normal
gameplay lighting. [Validation and limits](ART_VALIDATION.md).

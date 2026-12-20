# Weapon attachments

See the [current rail placement audit](../../AssetProduction/Equipment/AttachmentReview/Rails/README.md) for compatible mounts, movement controls and gameplay captures. The original catalog below covers 90 attachments, including the 62 library models.

- [CATALOG.md](CATALOG.md): every part, what takes it and what it does
- [BALANCE.md](BALANCE.md): configuration test results and performance
- [TEST_RESULTS.md](TEST_RESULTS.md): automated tests, in-game checks and what was not checked

## Using it

Right-click a weapon in the inventory and choose **Modify**. Pointing at a part previews the model and the new numbers (green is better, yellow worse). In a raid a swap takes a few seconds and makes noise, and drawing or reloading the weapon spoils it with nothing moved. Barrels, handguards, stocks, mounts, grips, modules and sensors need the bunker.

**P** switches lasers and the stabiliser on and off. The new parts are in no loot table or trader, so use the dev console (backquote key): `give part_scope_nv`.

## Where things are

| What | Where |
|---|---|
| Balance numbers and limits | `tools/weapons/attachments/build_catalog.py`, which writes `data/attachments.json`, the placement files beside each model and the catalog |
| Stat calculation | `scripts/inventory/weapon_stats.gd` |
| Fitting, compatibility, cascades | `scripts/inventory/weapon_parts.gd` |
| Placement on the guns | `scripts/inventory/weapon_rails.gd` defines adjustable mounts and clearance. `scripts/art/weapon_models.gd` places the models and markers. |
| Furniture a part can hide | `tools/weapons/attachments/split_hosts.py` writes `<model>_split.glb` beside the AK-47, Vektor M45 and Model 700 models, which are not modified |
| Tests | `tests/test_attachments.gd` (`LH_SUITES=attachments`) |

## Rules

A weapon's numbers are: its definition, then platform baselines and missing-part penalties, then every attachment's percentages multiplied together and limited, then conditional effects (bipod, laser, stabiliser) with their own limits. The result does not depend on fitting order, and removing a part restores the numbers exactly.

## Persistence

Save version 7. Older AK-47s and Model 700s get their wooden furniture as parts. An AK saved with a sight or grip also gets the railed cover or short tactical handguard that now carries it, free. The old save is kept as `<save>.v6.bak`.

## Deviations from the brief

Decided by the owner:

1. **Nothing drains.** Battery figures are stored but unused, so the enhanced module's battery saving does nothing.
2. **Aim sway raised** from 0.0075° to 0.05°, and aiming now drains stamina, so sway and fatigue modifiers can be felt.
3. **AK rails are required.** Sights need the side mount or railed cover; grips and lights need a tactical handguard.

Made during implementation:

4. Where the brief and the old numbers differ, the brief wins. The old aimed-spread bonuses on optics, the slim handguard and the Galil modern handguard are gone. The laser gives -12% hip spread while on instead of the old multiplier. A deployed bipod gives -25% vertical recoil and -60% sway in place of the old recoil multiplier.
5. The 20" barrel keeps its tighter aimed spread and narrower sight picture as platform identity.
6. Factory M4 and M16 numbers moved slightly because the carry handle now costs 2% ergonomics.
7. AK and Model 700 weight and value moved from the gun into the factory furniture; factory totals are unchanged.
8. "Heat-handling penalty" is read as the spread a hot barrel adds.
9. The IR module works at dusk when switched on, and shows no visible dot.
10. Only the oil-can suppressor wears out (120 shots).
11. The compact SMG suppressor fits the two SMGs; the heavy brake, precision suppressor and 8–16× scope fit rifles only. Foregrips do not fit the M-77. Only the Galil's modern and long handguards have an under rail.
12. Attachment optics do not wear or need servicing. Only the M-77's built-in optic does.
13. The micro red dot model has a solid tube. The game drops its two end caps when loading it; the model file is unchanged.

## Limits and open items

- The HD weapon set has no separate furniture, so furniture parts do not hide anything there.
- Scavengers use weapon definitions, not attachment stats.
- Loot and trader placement of the new parts is a separate task, as the brief asked.

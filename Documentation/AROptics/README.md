# AR holographic optics

Sentinel identifies visible people, infected and machines. Spectre adds a manually selected pulse through one eligible light barrier. Both put the reticle and all sensor information in the glass. Losing the weapon in a raid costs the player the fitted sight.

| | Northline AR-1 Sentinel | Eidolon AR-2 Spectre |
| --- | --- | --- |
| Hardware | Compact recognition camera | Reinforced enclosure, separate sensor array and sealed power pack |
| Controls | Holographic and recognition | Holographic, recognition and scan |
| Inventory | Epic, 2 × 1, 350 g | Experimental, 2 × 1, 550 g |
| Base value | $20,000 | $95,000 |
| Continuous recognition | 8 hours | 6 hours |
| Continuous scan | Unavailable | 45 minutes |
| Editable source | [Sentinel](../../tools/weapons/attachments/source/ar_sentinel.blend) | [Spectre](../../tools/weapons/attachments/source/ar_spectre.blend) |
| Packed runtime asset | [Sentinel GLB](../../assets/weapons/attachments/optics/ar_sentinel.glb) | [Spectre GLB](../../assets/weapons/attachments/optics/ar_spectre.glb) |
| Model review | ![Northline controls and recognition module](sentinel_final.png) | ![Eidolon enclosure and electronics](spectre_final.png) |

## Using the sights

Fit the optic on a compatible top rail. Hold aim to look through it. **O** toggles power and **N** cycles modes. The default is visible recognition. The backslash key flips a compatible magnifier. The [controls and service guide](Equipment/README.md) covers the three reticles, four colors, brightness, labels, sealed pack, repair parts and costs. Inputs can be rebound.

A unit carries its settings and wear from one weapon to another. Only switching power on starts the maker sequence. Scan requires a deliberate selection after powering down, stowing, detaching or settling a raid. At zero power the player can still look through the clear window. Weapon Maintenance in the quarters recharges the unit. Damaged Spectre scanners also need an Eidolon photonic processor.

The [acquisition and market report](ECONOMY.md) lists the eligible sites, guard and boss pools, one-time campaign roll and live DeCay rules. Previewing a sight at the bench reserves no stock. The [sensor report](SENSING.md) explains the visibility tests, surface rules and measured behavior under load.

## Permanent design standard

1. **Keep the two roles distinct.** Sentinel can only classify what is in sight. Spectre can also report an intermittent, coarse, unverified return. Firmware cannot grant a hardware capability. Adding another tier requires explicit approval. Keep FIELD OS, thermal imaging, route guidance, HELIX analysis, ammunition, faction, health and aim correction outside the system.
2. **Start from evidence.** Search for commercially usable equipment, confirm the original creator, modification and distribution terms before download, and keep a [source and modification ledger](../../assets/weapons/attachments/optics/CREDITS.md). Retain attribution in the game and distributions. Inspect the imported surface normals, UV seams, texture resolution, optical path, moving parts and mounting reference via Blender MCP. Qualify the common assembly in Godot before developing the second enclosure.
3. **Make operation legible in the model.** Leave finger clearance at the marked power and mode pads. Protect apertures behind a lip. Show the load-bearing rail interface, joints, seals, battery access, captive hardware and serials. Wear belongs on handled edges and cap rims. Dirt collects at seams and under the shroud. Check markings from both sides. Preserve quiet, physically plausible anodized, coated, polymer, rubber and optical finishes. Regenerate every inventory size from the final geometry.
4. **Use one physical scale.** Author in the project rail frame. Validate the actual mounted model, provider, sight markers, eye relief and partner clearance at every allowed position. Extend the existing [rail solver](../../scripts/inventory/weapon_rails.gd) and catalog. Never stretch geometry to fit a particular host. Keep unsupported slots inaccessible. Verify reattachment, reach and grip recovery, scope flip, shoulder transition, ordinary sight behavior and shot direction.
5. **Constrain every pixel.** Project the [lens shader](../../scripts/player/ar_lens.gdshader) on the active local window only. A raised magnifier uses the existing exit pupil, camera and scope texture. Display exactly one image. Clear marks immediately on loss of sight, power, camera ownership or aim. Recheck world visibility each frame. Keep discovery bounded, reuse the shortlist and limit returns to three. Test intervening bodies, foliage, protected geometry and a second barrier. Keep scan manual, power-hungry and uncertain.
6. **Keep the equipment at risk.** One attachment owns charge, condition and configuration. Save preferences, never a live scan. Use native transfers, loss rules, server settlement and paid service. Do not add stock guarantees. Simulate a combined supply budget across eligible raids, the market and one-time rewards. Verify contested purchases, failed writes, refunds and reloads before release.
7. **Review the result in play.** Repeat matched first-person and external views after corrections. Compare actual capture pixels as well as sensor output. Run the [validation matrix](VALIDATION.md) with varied lighting and real actors. Keep unreviewed placements, unsupported platforms and untested conditions explicit.

## Source and integration

The original [EOTech XPS2-1 holographic scope by 3DGunsmith](https://sketchfab.com/3d-models/eotech-xps2-1-holographic-scope-85bafd78f4ca4b8c85d8cc63637cd37d) is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The catalog entry is `SF-AR-XPS2`. The [credit record](../../assets/weapons/attachments/optics/CREDITS.md) identifies the archived file, checksum, author, terms and changes. The original product marks and baked red dot were removed.

The existing compact holographic sight provided the catalog and magnifier contract. Its always-on behavior could not retain individual charge. The existing thermal sight stores some values on the weapon. For these two units, [ItemStack](../../scripts/inventory/item_stack.gd) instead serializes the physical part's own firmware, battery and optical condition. [PlayerWeapons](../../scripts/player/player_weapons.gd) owns one local [display](../../scripts/player/ar_display.gd) and drives the support-hand channel. Holstered, stashed, dropped and previewed models have no recognition loop. The host checks the guest's weapon handle and settles charge and wear. The native market, workbench, stash, field case and loot paths transfer the same item.

The packed Blender 5.3.1 files retain editable components and textures. Use a separate Blender process per source. These commands replace the corresponding derived GLB, markers and three Cycles icon sizes. Import in Godot and rerun validation before accepting new bindings.

```sh
blender -b tools/weapons/attachments/source/ar_sentinel.blend -P tools/weapons/attachments/export_ar.py
blender -b tools/weapons/attachments/source/ar_spectre.blend -P tools/weapons/attachments/export_ar.py
godot --headless --path . --import
```

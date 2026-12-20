# Bunker gunsmithing

In personal quarters, use **U** to enter build mode and **Tab** to open the catalog. Select Workshop and place Gunsmithing Workbench 1. Finalize with **F** after the timer. Keep a mechanic's tool roll from Materials in carried inventory, furniture storage or the stash. Installation consumes scrip and leaves the roll intact. Use **E** in build mode to manage upgrades.

| Tier | Installation | Presets | Parts fee | Unlocks |
| --- | ---: | ---: | ---: | --- |
| 1 | 150 | 5 | 10% | Catalog, lists, purchasing and assembly |
| 2 | 400 | 20 | 5% | Handling simulation |
| 3 | 900 | Unlimited | 0% | Same-model batches, names, coatings and attachment finishes |

[Build definitions](../../../../data/build/buildables.json) control ingredients, duration, progression, fees and limits. The first bench uses three lumber, three scrap metal and four hardware. Dismantling follows the standard material recovery rules. Installation fees are spent on finalization.

## Use

Press **F** at a completed bench. Owned weapons appear first. Reference weapons support planning and presets even after losing the original. Their estimates assume factory equipment. Acquire a compatible weapon to place an order.

* Select a slot and search by attachment name. **Fits** filters against the current build. Hover for full names and refusal reasons. Inspect blocked equipment loose. Remove obstructing parts before fitting a replacement. Unload before changing a magazine.
* Drag to turn, right-drag to pan, scroll to zoom and double-click to reframe. **Lamp** adjusts the shade. **Bench / studio** switches the background.
* The last unfinished design per weapon model follows the profile. Save named alternatives in Presets. Select a row to load, rename, copy, compare or delete. Compare shows the selected preset against the current draft. Import and export use versioned JSON on the clipboard.
* Lists use the same references. The bench checks ownership when opened and on refresh. A budget of zero removes the cap. The order includes the selected weapon followed by matching weapons in inventory order up to the batch count. Check the individual weapon numbers before confirming.
* The range uses a private model and a temporary item. Hold left to fire or right to aim. The target simulates groups using weapon cadence, spread, recoil, recovery, aim time and heat. It does not simulate downstream ballistics or award progression.

## Integration

[Order planning](../../../../scripts/gunsmith/order.gd) uses WeaponParts, ItemDB, BuildInventory and Trading. Installed parts stay in place when possible. Loose parts come from carried grids, bunker containers and the settlement stash, including nested containers. Removed parts return to the stash or bunker containers. The order is repriced on confirmation. A stale ticket, duplicate weapon, invalid part or unavailable source blocks the order. The transaction restores original grid entries, item instances, finishes, names, provenance and currency on capacity or save failure. Change signals follow a successful write.

Trading currently exposes one shared price and unrestricted quantities for stocked attachments. Items without a shop offer remain acquisition-only. FIELD OS deCay has a presentation hook and no connected purchase provider. The order service excludes it. A future provider needs an authoritative offer, reservation and rollback contract. Clipboard exchange is local. No network request or remote inventory access is implemented.

## Godot review

The cabinet, lamp, bench equipment and fixtures are original [MeshKit geometry](../../../../scripts/gunsmith/dressing.gd) with project materials. The studio and physical display use existing weapon assets. The lamp pivots around the upper hinge. Drawer pulls, vise jaws, oil bottles, pegboard fasteners and scuffed timber surround the rubber pad. The range console and parts bins appear with upgrades.

[Empty room](empty.jpg) · [Approach](approach.jpg) · [Close view](near.jpg) · [Tier 3](upgraded.jpg) · [Studio](studio.jpg) · [Bench](bench.jpg) · [Range](range.jpg)

Godot 4.7.2 Forward+, RTX 4090, 3840 × 2160 viewport. Captures are reduced for review. The same approach camera reported 3,553 draws and 616,596 primitives before placement, then 3,567 draws and 632,090 primitives at tier 1. These single-frame counters include the scene and HUD. The empty bunker already emitted shader instance allocation errors. The runner also reported resource leaks on shutdown. Frame-time stability, lower-end hardware, co-op and a full raid cycle remain unverified.

Run the [transaction](../../../../tests/test_build.gd) and [hub](../../../../tests/test_build_world.gd) tests from the project root. Set the optional capture folder only for a rendered run. The folder must exist.

```powershell
$env:LH_SUITES = "build,build_world"
$env:LH_TESTS = "gunsmith"
& $godot --headless --path . res://tests/test_runner.tscn
$env:LH_SMITH_CAPTURE = $env:TEMP
& $godot --path . res://tests/test_runner.tscn
```


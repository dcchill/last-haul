# Operator apparel review · 25 December 2026

See [Operator equipment and saved kits](Operator.md) for the subsequent trouser, boot, belt, armor, finish and module work, including the raid and persistence checks.

**Earlier visual review.** The [catalog ledger](apparel.csv) covers all 58 clothing, armor, rig, helmet and pack records plus the fixed trouser and boot mesh. The eight garment tests exercise the preview actor directly. Use the named kits to check matching UI, ownership and statistics. The extra JCC clothing records are the respirator and goggles. At that point the catalog contained no separate fingerless glove, trouser or boot item.

## What changed

* The Heavy side capture reproduced the supplied black calf patch. The old 220 mm lateral mask bisected a calf reaching 248 mm. Vertex and fragment paths now share a 300 mm envelope in the rest pose. Front and side captures show both hems continuous to the boot. The underlying pocket mesh and triangulated folds still need art work.
* The Riverbed upper layer in Heavy was the selected parka rendered on the work shirt. Loft, baffles, cuffs and a raised collar now distinguish it from the thinner shell. Harness pressure reduces loft to 32 percent. The gear bridge uses the same depth and the pack translates intact. Endpoints on individual straps still need dynamic checks. The ribbed hat and cap previously overhung the scalp. The first wrap crossed the cheek and eyes. The follow-up headwear pass below revises the wrap, hats and JCC head equipment.
* The equipped meshes omit skin beneath the gloves. Empty glove slots now restore original skin on both skeletons. The first pass colored the back of the wrist because the torso mask overlapped the cuff. The repeated shell view shows skin meeting the binding. Both glove items retain the fitted tactical mesh, with differential grip finish and insulated wrist padding. No animation, ownership, stat or save schema changes.
* Private photo studies used the cargo pocket, kneeling and hem views, contrasting sleeves, palm and dorsal panels, shell versus insulated bulk, cap fit and textile seams in the supplied reference index. No reference images entered shipping assets. The comparison still shows a shared shirt cut, limited depth in the closures and thin shoulder construction. Icons remain the earlier inventory art.

## Authoring and reproduction

Use [the body and hand sources](../../assets/survivor/README.md) and [rights record](../../assets/survivor/hands/CREDITS.md). Keep the original Blender files, metre scale, rest pose, joint order, four normalized influences and independent left and right digit chains. Rebuild fitted gloves from separate bare exports with the existing fitter. The two recovered resources contain geometry only. To regenerate from the project root with Godot 4.7.2, use a working tree with the original history and a rendering device.

```sh
mkdir -p .godot/apparel
git show d22419c3:assets/survivor/buzzcut.glb > .godot/apparel/body.glb
git show 71f77e07:assets/survivor/hands/fists.glb > .godot/apparel/arms.glb
godot --script tools/survivor/recover_hands.gd -- .godot/apparel/body.glb .godot/apparel/arms.glb
mkdir -p .godot/apparel/fitted .godot/apparel/raid
LH_STUDIO_REVIEW=1 LH_SUITES=wardrobe LH_KIT_CAPTURE="$PWD/.godot/apparel/fitted" godot res://tests/test_runner.tscn
LH_APPAREL=1 LH_OUTER=cloth_parka LH_GLOVES=cloth_gloves godot --resolution 1920x1080 res://tests/screenshot.tscn -- raid:0,1,0,0,-6,p "$PWD/.godot/apparel/raid/hold.png"
```

For new garments register the real item slot, issue tint and thickness in [FieldCloth](../../scripts/art/field_cloth.gd). Preserve the UV atlas. UV2 carries rest X/Y and CUSTOM0 carries depth on surface zero. Keep the full body, lower view and arms caches separate. Check the forearm seam in both rigs. Use the head frame for fitted crowns and rigid brims, neck frame for raised collars and spine mount for packs and carriers. Verify both standalone and layered variants. Avoid stretching plates. Check world pickups and icons independently. Keep photos, local motion and review captures private.

## Evidence and limits

Godot 4.7.2 Forward+, RTX 4090, 1920 × 1080. Local capture directories under `.godot/apparel` include `before` and `fitted` for the wardrobe, `prior` and `raid` for the parka, `bare` for the shell, and `light` for the short shirt. Inspection and reload samples target 22, 50 and 80 percent of duration. These are sampled frames, with small timing differences. The review uses the perimeter raid and the existing game FOV. It does not reconstruct the supplied outdoor location or establish continuous finger contact.

The parka ready samples measured 1,625 versus 1,624 draws, both 3,193,160 primitives and 30,736 versus 30,737 nodes. Instantaneous rates of 97 and 146 FPS are single observations under varying load. No speedup conclusion. Repeat with frame tails, memory, lower hardware and NPC cohorts before performance approval. The Linux build reported the unavailable latency upscaling extension and existing navigation bake warnings.

The rendered wardrobe suite includes bounds, weights, repeated swaps and four kit transactions. Bounding boxes only reject gross displacement. Full pose sweeps, interactions, adverse light, independent NPC fitting, per-item strap and pocket construction, restart and persistent raid-cycle proof, icon parity and final art approval remain open.

The private comparison gallery is at `.animation-local/apparel-review/index.html`. It contains 55 native frames. The rendered test groups reported 395 wardrobe, 353 survivor/body/helmet and 806 equipment checks. The earlier headless grip, third-person, inventory, profile, Redline and wardrobe run reported 11,622 checks. All four runs reported zero failures. The headless run preceded the final harness fit adjustment and skips rendering-specific assertions.

## Headwear follow-up

The local [head fit code](../../scripts/art/head_fit.gd) fits worn copies to the 1.618 m head joint and its 22 mm forward offset. The beanie follows the brow and nape. The cap sits lower behind the ears. The boonie has a smaller, curved brim. The worn G-2 has a narrower frame, shallower cups and slimmer strap and the R-4 elastic follows the crown. The loose pickups retain their original shapes. The [wrap](../../scripts/art/neckwear.gd) blends the lower folds toward the neck rotation around the head joint. Earlier passes showed hair through the beanie, an interrupted lower respirator strap, a nose breakthrough and an overextended nape fold. Those defects were absent in the final sampled portraits.

Open the private gallery at `.animation-local/apparel-review/headwear/index.html`. It compares the original and revised front, quarter, side and rear views, plus two turned poses on the revised rig. The stills sample the wardrobe actor with its solved head and neck pose. Continuous motion, other body shapes and every jacket pairing remain unverified. Worn meshes are cached per item. The wrap updates one rotation parameter per pose. First-equip cost was not benchmarked.

```sh
mkdir -p .godot/apparel/headwear
LH_SUITES=wardrobe LH_TESTS=head_fit LH_HEAD_FIT="$PWD/.godot/apparel/headwear" godot --resolution 1920x1080 res://tests/test_runner.tscn
```

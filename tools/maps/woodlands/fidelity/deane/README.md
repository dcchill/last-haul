# Deane market kit

Run from the repository root in an idle, low-priority worker. The game needs no network connection. [Source pins](sources.json) contain the model pages, creator, license, checked date, hashes and original metre envelopes. Recheck the creator's terms if replacing a source. All six originals are CC0 1.0. Keep the staging folder outside imports. Use Node 24.19 and Python with Pillow 13.0 and NumPy 2.5.5 to reproduce this build.

```sh
root="$PWD"
work="$root/.godot/deane-build"
mkdir -p "$work"
(cd "$work" && npm install --ignore-scripts --no-audit --no-fund \
  @gltf-transform/core@4.5.1 @gltf-transform/extensions@4.5.1 \
  @gltf-transform/functions@4.5.1 @loaders.gl/textures@4.5.5 \
  meshoptimizer@1.3.0 pngjs@7.0.0)
export OPENBLAS_NUM_THREADS=1
python tools/maps/woodlands/fidelity/deane/stage.py "$work"
```

The last line is the staged source directory. The cache covers source contents, lockfile, decoder, packing script, versions and mode. Verify all outputs against the local manifest on reuse. The decoder transcodes KTX2 textures, resolves meshopt data, expands repeated wheel transforms and flattens static nodes. The packer drops collapsed triangles and unused vertices, keeps authored normals and seams, groups like finishes using linear vertex colours, retains separate lenses and glazing, and fits the existing fleet pivots. Keep unlit crossing masks, the wood and equipment materials, and the two shopping groups separate. No long guy wire or duplicate trolley row crosses the player route. The through-pole crop needs a separate hardware continuity review before further use.

Add `--raw` for an isolated comparison before grouping and texture resizing. It still adapts pivots, removes out-of-scope elements and disables powered lamps. The initial diagnostic captured the five street sources before adding the trolley set. Do not install the raw output.

## Validate the import

Compare the staged files against `assets/terrain/cove/deane`. Keep the checked-in sidecars with their sources. On a rebuild import the candidate with Godot 4.7.2 in an isolated project at the same resource paths. Use tangent generation, surface deduplication, shadow meshes, mesh LODs and no embedded lights, animation or collision. Use VRAM compression, mipmaps and OpenGL normal imports. Normal map indices are 5 for walk-signal, 1 and 4 for transformer-utility-pole, 2 for family-sedan and pickup-truck, 1 for delivery-van, and 1, 4 and 6 for shopping-trolley-set. Retain alpha on the basket and trolley cutouts. A change to the survey or placement recipe also requires the site bake.

```sh
godot --headless --script res://tools/assets/check_import.gd -- res://tools/maps/woodlands/fidelity/deane/budgets.json
godot --headless res://tools/architecture/puas/cove_bake.tscn -- sites-only
python tools/assets/check_catalog.py
python tools/architecture/verify.py --phase2-from 0cb14b49
```

The static kit check complements `tools/assets/audit_models.py`. Supply a JSON file with an asset and one entry per mesh node as in [budgets.json](budgets.json). The report includes imported vertex counts, per-surface index reductions, final index counts, material slots, alpha surfaces and referenced maps. Totals multiply by expected placements, including both paint variants. Individual surfaces may stay at full detail. Only the bodies of the cart and basket share a 1024-pixel colour map above the basket's 512-pixel allowance. Reject duplicate loads, missing dependencies, unexpected physics, changed dimensions or excesses. Verify actual placement counts, navigation, visible cuts and transitions separately in the [review](../../../../../Documentation/Environment/Photoreal/Woodlands/Deane/README.md).

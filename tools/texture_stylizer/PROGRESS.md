# Last Haul Texture Stylizer progress

Updated 2026-12-08. The standalone CLI has been hardened for isolated processing; game-wide migration and visual approval remain outstanding. See [README.md](README.md) for setup, commands and limits.

## Completed

- Shared input validation across API, CLI and dry-run: format/mode, ICC, orientation, animation, pixel limit, finite strengths and explicit normal conventions.
- Engine v3 uses nearest albedo resizing and subtle 0.15 noise reduction by default. Smoothing protects strong edges and skips cutouts; `--detail-reduction 0` disables it. Normals remain vector-filtered and renormalized; ORM channels remain independent.
- Trial publication retains original bytes and records source/output hashes and runtime versions. Write failure and Ctrl+C clean up staged output. Dry-run fully processes without writes.
- Module and direct-script entry points work. Processing and inventory errors return nonzero exit codes.
- Inventory rejects malformed GLB structures and invalid indices, checks its root, prunes excluded folders and reports traversal errors.
- Regression tests cover actual CLI calls, validation, channel behavior, reproducibility, source preservation and failure cleanup.
- Read-only repository inventory: 471 standalone images, 448 GLBs, zero scan errors. Temporary trials exercised wood, worn metal, concrete and an AK47 normal map. No project asset was replaced.

## Remaining visual/adoption work

The earlier wood trial exposed blur from Lanczos resizing and the strong default median blend. Engine v2 removed both defaults. At the owner's request, engine v3 enables a subtler 0.15 noise-reduction blend. Regression tests verify its strength and that disabling it retains exact nearest sampling. This is not an approved in-engine visual benchmark.

Atlas padding, cutout coverage, seamless tiling, density, shader-specific channel meanings and distance stability need representative Godot renders. Inventory remains a lower bound: dynamic paths, UIDs, extension bindings and transitive dependencies are unresolved.

GUI, batch/preset management, color-managed inputs, GLB rewriting and transactional game-asset installation are separate features. Art-policy gates still apply to benchmark approval, an Everglades pilot and wider adoption. The CLI exposes no replacement operation.

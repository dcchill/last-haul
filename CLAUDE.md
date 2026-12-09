> Art authority (2026-12-07): [Cinematic Low-Poly Biopunk v4](Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) supersedes conflicting visual rules below for the opt-in Eden benchmark. Production resources and all maps outside Everglades remain frozen; large-scale conversion requires owner visual approval. Exception approved by the owner (2026-12-08): the generated infected and five textured props (`data/textured_models.json`, `tools/meshy/adapt.py`) replace the old models on all maps. Textured props have UVs, so they are drawn as instances and never merged through `MeshKit`.

# CLAUDE.md

> Production priority: **Everglades First**. Everglades is the sole active extraction map; Perimeter, Terminal and Eidolon are frozen. Preserve their content and fix only shared compatibility issues. Validate availability through Raid.ZONE_STATES; normal hub/deployment uses active ids. Older multi-map priorities below are deferred. See [current policy/roadmap](Documentation/EVERGLADES_FIRST.md).


This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Last Haul is a first-person extraction survival-horror game in Godot 4.7.2 (GDScript, Forward+, Jolt): prepare in a hub, deploy to a zone, scavenge and fight infected, extract or die, repeat with persistent progression.

## Commands

Run from the repo root. `godot` means the Godot 4.7.2 **console** executable.

```powershell
# All tests (exits 0 on success)
godot --headless --path . res://tests/test_runner.tscn

# Selected suites: names are the test_*.gd files without the prefix
$env:LH_SUITES='raid,ai'; godot --headless --path . res://tests/test_runner.tscn

# Fast compile check of everything under scripts/ and tests/
godot --headless --path . --script res://tests/check_compile.gd

# Needed after adding a class_name script or importing new assets
godot --headless --path . --import

# Render a view to PNG (list of views in tests/screenshot.gd)
godot --path . --position -4000,-4000 res://tests/screenshot.tscn -- <view> <out.png>

# Re-bake inventory icons after changing an item or its model (omit the id for all), then --import
godot --path . --position -4000,-4000 res://tools/icons/bake_item_icons.tscn -- <item_id>

# PBR kit and prototype props: rebuild (data/kit.json), then --import; review renders
blender -b --factory-startup -P tools/kit/blender/build.py
godot --path . --position -4000,-4000 res://tools/realism/review.tscn -- <view> <out.png>

# Regenerate data/props.json from tools/props/catalog.py and build_registry.py
python tools/props/build_registry.py

# Map QA and map look-convention check (full loop in the last-haul-maps skill)
godot --headless --path . res://.claude/skills/last-haul-maps/scripts/map_qa.tscn -- --out <dir> [--zone everglades] [--building <name> | --area x0,z0,x1,z1]
python .claude/skills/last-haul-maps/scripts/check_look.py
```

There is no linter. For screenshot views, `LH_ZONE` picks the map (`perimeter` by default, `everglades`, `terminal`) and `LH_PARTS` fits weapon parts. In `raid:x,y,z,yaw,pitch,FLAGS` views, `D` is dusk, `O` fog, `f` flashlight, `X` screen treatment off.

## Tests

The framework is custom. `tests/run_tests.gd` holds an **explicit list of suite files**, so a new `tests/test_*.gd` must be added there or it never runs. A suite is a `RefCounted` with `var t`; every method named `test_*` runs (may `await`), asserting through `t.check(cond, msg)` and `t.eq(a, b, msg)`. There is no single-method filter, only `LH_SUITES`. Tests and harnesses point `Profile.save_path` at a throwaway file; do the same in any new harness so the real save is untouched.

## Architecture

**Flow.** `scenes/main.tscn` (`scripts/core/main.gd`) is the persistent root and swaps menu → creator/hub → raid → results via `show_screen`. Almost everything, UI included, is built in code. Autoloads: `ItemDB` (definitions), `Profile` (the only state surviving a raid, with versioned saves and `SaveMigration`), `Sfx`, `Game` (screen flow, input map in `Game.ACTIONS`, settings), `ScreenFx` (post-processing and render scale). Input actions are defined in code, not in `project.godot`.

**Raid.** `scripts/raid/raid.gd` is one disposable deployment: it builds the zone, bakes tiled navmesh (cached per zone for the session), spawns player and infected, and returns a result that the profile applies. Nothing in the stash may alias a raid inventory or editable definition. Raid conditions are rolled from the raid number; conditions, loot and encounters vary, but **geography never does**.

**Simulation and co-op.** No netcode exists. Thermal simulation (`scripts/thermal/`) holds no presentation and takes randomness as input, so a future host could own it. `docs/networking.md` is the co-op plan.

**Data-driven content.** Item behaviour, loot, props, HELIX, thermal, sounds and progression are defined in `data/`. Gameplay code reads definitions through the DB classes and does not hardcode behaviour by item id. `data/props.json` is generated; don't hand-edit it. Item ids `rifle_m4`, `rifle_m16` and `ammo_556` must stay unused, because old saves refund them.

**Maps.** `Zone` → `ZoneOutdoor` (sky, fog, sun, `ZoneGrade` district moods) → `ZonePerimeter`, `ZoneEverglades`, `ZoneTerminal`. Geography is Godot scenes under `scenes/maps/` made of `MapPiece` nodes (`scripts/world/map/`): `@tool` previews in the editor, and at raid start the zone calls `emit()` on each and removes it, so gameplay must not keep references to map pieces. Bump `Zone.GEOMETRY_VERSION` after any geometry change. Zone dispatch is a set of `match` statements in `raid.gd`. See `docs/map_editing.md`.

**Generated maps.** `scenes/maps/shipping_terminal/` is generated by `tools/maps/terminal` (`layout.gd`, `specs.gd`, `dressing.gd`) and rebuilding overwrites it: change the generator, not the scenes. Verify with `res://tools/maps/terminal/check.tscn` (`-- --quick` skips the real-time checks). The terminal tools reuse `tools/maps/everglades/gen.gd` and `shells.gd`, so edits there affect both. The Everglades generator also overwrites its scenes; read `Documentation/development/Everglades/brief.md` before running it. The perimeter map is edited as scenes.

**Architectural blocks.** `scripts/arch/` (`Arch*` classes) is a hybrid block system: about 80 components in seven groups and four kits from `data/arch/catalog.json` (generated by `tools/arch/build_catalog.py` from `tools/arch/fam_*.py`, with `.tres` copies from `tools/arch/export_resources.tscn`), plus drop-in JSON in `data/arch/authored/` that needs no code. Handcrafted kit modules and procedural generators join through typed sockets whose kinds are catalog data (`ArchAssembly.snap`), are validated, and are built into a few nodes (`ArchBuilder`: batching, detail ranges, chunks, occluders). `ArchLayout` builds from a wall graph, `ArchEditorModel` and `tools/arch/editor.tscn` are the editor, `ArchBuilding` places a saved building in a scene. `ArchDemo` and `ArchFacility` (a two-storey MedTac facility) are the demonstrations; nothing in maps or raids uses the system yet. See `Documentation/ModularSystems/` (`ARCH_BLOCK_SYSTEM.md`, `ARCH_PRODUCTION.md`, `ARCH_AUTHORING.md`); tests are `tests/test_arch.gd` and `tests/test_arch_pro.gd`; `tools/arch/validate_authored.tscn` checks every component at its range ends.

**Bunker construction.** `scripts/build/` (`Build*` classes) is the persistent furniture and interior-finish system for the personal quarters (build mode on U). Data is in `data/build/` (drop-in JSON in `data/build/authored/`); every operation goes through `BuildService`, state is `Profile.bunker` (save version 6), and `bunker_hub.gd` wires it up. Guide and report: `Documentation/development/Bunker Construction/`; tests are `tests/test_build.gd` and `tests/test_build_world.gd`; the dev console command is `bunker`.

**Realism assets.** `pbr_<family>_<colour>[@variant]` keys (`data/pbr_materials.json`, `PbrLib`, via `Mats.get_mat`) and kit modules and props (`data/kit.json`, `KitLib`) are new and not yet used by any map. `data/kit.json` is generated by `tools/kit`; third-party props are rebuilt as described in `Documentation/AssetProduction/ASSET_PIPELINE.md`.

**Models.** Props are built in code with `MeshKit` (`scripts/art/`), with `Mats.get_mat(key)` the only material source. Characters and weapons are GLBs built by scripts in `tools/` and adapted in engine. Read `assets/weapons/README.md` before rebuilding any weapon: some pipelines overwrite hand-built models. Sounds are recorded CC0/CC-BY material added through `RECIPES` in `tools/audio/build_sfx.py`; don't synthesise audio. New assets need their credit in the matching `CREDITS.md`.

## Conventions that bite

- Coordinates: x east, −z north, metres, ground at y = 0.
- Two faces in different materials must not share a plane (keep ≥ 2 mm apart). Baked meshes and ground marks use `Mats.still`, because PSX vertex wobble cracks walls.
- Textures use linear filtering with mipmaps; Nearest is only for the UI canvas (`UITheme.apply_root`). Don't enable MSAA or a project-wide Nearest filter.
- UI uses `UITheme` helpers; a character missing from the bitmap font needs a glyph in `UITheme.GLYPHS`.
- Don't use `TIME` in the sky shader or set its material parameters per frame (it rebuilds the ambient map).
- Line endings are LF.

## Documentation

- Creative authority: `docs/design/00_MASTER_GAME_DESIGN_BIBLE.md` and its supporting documents; they supersede older notes in `docs/` and at the root.
- Art direction is migrating to Stylized Low-Poly Realism (low-poly geometry, PBR materials, realistic light): `Documentation/` (start at its README) is the authority for new art, replacing `docs/design/01_ART_DIRECTION_BIBLE.md`. `docs/art-direction.md` and the map and model skills still describe the current build's look; use them to maintain unmigrated areas. Search free assets and record licences before modelling (`Documentation/AssetProduction/ASSET_PIPELINE.md`; check with `python tools/assets/check_catalog.py`).
- Per system: `docs/{map_editing,props,thermal,helix,progression,art-direction,scav-ai}.md` and `docs/DPM/` (player movement and body, `scripts/dpm/`).
- Partly stale: `docs/world-generation.md` describes a removed pipeline (don't follow it), and `docs/architecture.md` and `docs/networking.md` describe classes and `request_*` contracts (`RaidAuthority`, `InventoryTransactions`, voxel destruction) that aren't in the code, and link docs that don't exist. Code wins.
- Use the `last-haul-maps` skill for any change to a map's layout or look, with `environment-naturalization` for terrain and outdoor composition.

> **Visual authority** · [Grounded survival realism](Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) applies to all future work. Start with the [approved Woodlands captures](Documentation/Woodlands/README.md). Previous Eden, low-poly and retro briefs are historical. Preserve unrelated content and gameplay.

Apply the mandatory [architecture and environmental loot standard](Documentation/ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

> Use the **revised [Station 07 captures](Documentation/Woodlands/station07/README.md)** as the detail standard for buildings, interiors, furniture, equipment and props. Open the closest revised view before modelling or writing a generator or asset prompt. Specify how the object is built, what gets handled, where wear collects and what the player sees up close. Adapt those details to the local setting. Check the result in Godot from the approach and the nearest playable view.

> **Model the actual shape.** Use boxes for blockouts and genuinely rectangular parts. For curved forms, build continuous surfaces with the taper, thickness and changing contours of the real object. See the bathtub and sinks in [kinds_home.py](tools/props/blender/kinds_home.py) for worked examples. Check the silhouette and openings without textures. If the object still reads as stacked boxes, revise the geometry before adding finishes or generating variants.

# CLAUDE.md

> **Production scope** · Everglades is the primary extraction map. Woodlands is deployable for exploration. Perimeter, Terminal and Eidolon remain frozen. Verify availability through Raid.ZONE_STATES and follow [production policy](Documentation/EVERGLADES_FIRST.md).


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

**Simulation and co-op.** No netcode exists. Thermal simulation (`scripts/thermal/`) holds no presentation and takes randomness as input, so a future host could own it. `Documentation/networking.md` is the co-op plan.

**Data-driven content.** Item behaviour, loot, props, HELIX, thermal, sounds and progression are defined in `data/`. Gameplay code reads definitions through the DB classes and does not hardcode behaviour by item id. `data/props.json` is generated; don't hand-edit it. Item ids `rifle_m4`, `rifle_m16` and `ammo_556` must stay unused, because old saves refund them.

**Maps.** `Zone` → `ZoneOutdoor` (sky, fog, sun, `ZoneGrade` district moods) → `ZonePerimeter`, `ZoneEverglades`, `ZoneTerminal`. Geography is Godot scenes under `scenes/maps/` made of `MapPiece` nodes (`scripts/world/map/`): `@tool` previews in the editor, and at raid start the zone calls `emit()` on each and removes it, so gameplay must not keep references to map pieces. Bump `Zone.GEOMETRY_VERSION` after any geometry change. Zone dispatch is a set of `match` statements in `raid.gd`. See `Documentation/map_editing.md`.

**Generated maps.** `scenes/maps/shipping_terminal/` is generated by `tools/maps/terminal` (`layout.gd`, `specs.gd`, `dressing.gd`) and rebuilding overwrites it: change the generator, not the scenes. Verify with `res://tools/maps/terminal/check.tscn` (`-- --quick` skips the real-time checks). The terminal tools reuse `tools/maps/everglades/gen.gd` and `shells.gd`, so edits there affect both. The Everglades generator also overwrites its scenes; read `Documentation/development/Everglades/brief.md` before running it. The perimeter map is edited as scenes.

**Architectural blocks.** `scripts/arch/` (`Arch*` classes) is a hybrid block system: about 80 components in seven groups and four kits from `data/arch/catalog.json` (generated by `tools/arch/build_catalog.py` from `tools/arch/fam_*.py`, with `.tres` copies from `tools/arch/export_resources.tscn`), plus drop-in JSON in `data/arch/authored/` that needs no code. Handcrafted kit modules and procedural generators join through typed sockets whose kinds are catalog data (`ArchAssembly.snap`), are validated, and are built into a few nodes (`ArchBuilder`: batching, detail ranges, chunks, occluders). `ArchLayout` builds from a wall graph, `ArchEditorModel` and `tools/arch/editor.tscn` are the editor, `ArchBuilding` places a saved building in a scene. `ArchDemo` and `ArchFacility` (a two-storey MedTac facility) are the demonstrations; nothing in maps or raids uses the system yet. See `Documentation/ModularSystems/` (`ARCH_BLOCK_SYSTEM.md`, `ARCH_PRODUCTION.md`, `ARCH_AUTHORING.md`); tests are `tests/test_arch.gd` and `tests/test_arch_pro.gd`; `tools/arch/validate_authored.tscn` checks every component at its range ends.

**Bunker construction.** `scripts/build/` (`Build*` classes) is the persistent furniture and interior-finish system for the personal quarters (build mode on U). Data is in `data/build/` (drop-in JSON in `data/build/authored/`); every operation goes through `BuildService`, state is `Profile.bunker` (save version 6), and `bunker_hub.gd` wires it up. Guide and report: `Documentation/development/Bunker Construction/`; tests are `tests/test_build.gd` and `tests/test_build_world.gd`; the dev console command is `bunker`.

**Realism assets.** `pbr_<family>_<colour>[@variant]` keys (`data/pbr_materials.json`, `PbrLib`, via `Mats.get_mat`) and kit modules and props (`data/kit.json`, `KitLib`) are new and not yet used by any map. `data/kit.json` is generated by `tools/kit`; third-party props are rebuilt as described in `Documentation/AssetProduction/ASSET_PIPELINE.md`.

**Models.** Trace the prop key through [props.gd](scripts/art/props.gd) before editing. Props can use textured imports, modular parts, Blender GLBs or procedural `MeshKit` geometry. For the `PropModels` branch, edit the [Blender generator](tools/props/blender/build_props.py) or its kind definitions. The procedural drawing in that branch supplies collision and surface information. Characters and weapons are GLBs built by scripts in `tools/` and adapted in engine. Read `assets/weapons/README.md` before rebuilding any weapon: some pipelines overwrite hand-built models. Sounds are recorded CC0/CC-BY material added through `RECIPES` in `tools/audio/build_sfx.py`; don't synthesise audio. New assets need their credit in the matching `CREDITS.md`.

## Conventions that bite

- Coordinates: x east, −z north, metres, ground at y = 0.
- Two faces in different materials must not share a plane (keep ≥ 2 mm apart). Baked meshes and ground marks use `Mats.still`, because PSX vertex wobble cracks walls.
- Textures use linear filtering with mipmaps; Nearest is only for the UI canvas (`UITheme.apply_root`). Don't enable MSAA or a project-wide Nearest filter.
- UI uses `UITheme` helpers; a character missing from the bitmap font needs a glyph in `UITheme.GLYPHS`.
- Don't use `TIME` in the sky shader or set its material parameters per frame (it rebuilds the ambient map).
- Line endings are LF.

## Documentation

- The [master design bible](Documentation/design/00_MASTER_GAME_DESIGN_BIBLE.md) and supporting documents govern gameplay and lore.
- Use [production standards](Documentation/README.md) and the [QA checklist](Documentation/AssetProduction/QUALITY_CHECKLIST.md) for models, generators, assets, prompts and scenes. Compare in Godot at player distance. Check existing and licensed assets before modeling and record provenance. Run `python tools/assets/check_catalog.py` for catalog changes.
- Per system: `Documentation/{map_editing,props,thermal,helix,progression,art-direction,scav-ai}.md` and `Documentation/DPM/` (player movement and body, `scripts/dpm/`).
- Partly stale: `Documentation/world-generation.md` describes a removed pipeline (don't follow it), and `Documentation/architecture.md` and `Documentation/networking.md` describe classes and `request_*` contracts (`RaidAuthority`, `InventoryTransactions`, voxel destruction) that aren't in the code, and link docs that don't exist. Code wins.
- Use the `last-haul-maps` skill for any change to a map's layout or look, with `environment-naturalization` for terrain and outdoor composition.

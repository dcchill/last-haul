# Bunker construction: developer guide

A persistent, first-person building system for the personal quarters. Players place furniture as
ghosts, pay materials at confirmation, wait out a timestamp timer (offline too), finalize by hand,
and may move, upgrade, dismantle or refund any piece. This page explains how it fits together and
how to extend it. Results and limits are in [REPORT.md](REPORT.md).

The [gunsmithing workbench](gunsmith/README.md) adds a three-tier workshop station, weapon planning and confirmed assembly.

## Where things are

| Concern | File |
|---|---|
| Data: furniture, categories | `data/build/buildables.json`, drop-ins in `data/build/authored/*.json` |
| Data: wall/floor/ceiling finishes | `data/build/finishes.json` |
| Data: rooms and expansion | `data/build/rooms.json` |
| Definitions API, validation | `scripts/build/build_defs.gd` (`BuildDefs`) |
| Saved state, recovery | `scripts/build/build_state.gd` (`BuildState`, saved under `"bunker"` in the profile) |
| Rules (the only code that decides what is a legal pose) | `scripts/build/build_validator.gd`, geometry in `build_geo.gd` |
| Materials: take, refund, deposit, aggregate view | `scripts/build/build_inventory.gd` |
| Every operation (place, finalize, cancel, relocate, dismantle, upgrade, finish, transfer) | `scripts/build/build_service.gd` |
| Scene: pieces, skins, seals, timer | `build_world.gd`, `build_piece.gd`, `build_surface_target.gd` |
| First-person tool: aim, ghost, input | `build_mode.gd` |
| World visuals: grid, footprint, brackets, ghost materials | `build_vis.gd`, `shaders/build/*.gdshader` |
| HUD: top bar, toolbar, selected-object panel, toasts, tips | `build_hud.gd` |
| Thumbnails (cached SubViewport renders) and the interactive 3D preview | `build_thumbs.gd`, `build_preview.gd` |
| Visual catalog (cards, filters, details) and its category icons | `build_catalog.gd`, `build_icons.gd` |
| Windows: catalog, manage, storage, container | `build_ui.gd` |
| Capabilities (storage, light, placeholders) | `build_caps.gd` |
| Models for new furniture | `build_models.gd` (existing props are reused by name) |
| Dev tools (debug builds) | `build_dev.gd`, `bunker` console command |
| Hub wiring | `scripts/world/bunker_hub.gd` (`_setup_build`) |

## Rules that hold everywhere

* **One entry point.** UI, input and dev tools call `BuildService`. It returns
  `{ok, reason, code}` and either does everything or nothing. Services plan first, then apply.
* **Truth is the saved state.** Scene nodes are a rendering of `Profile.bunker`; `BuildWorld.sync()`
  is idempotent. Never keep gameplay state on a node.
* **Records, not recipes, drive refunds.** Each piece stores the exact items consumed
  (`consumed`), so refunds return what was paid even if a recipe changes later.
* **Time is a timestamp.** A job stores `start`/`done`; progress is computed from the clock, so
  offline time counts. A clock set backwards never waits longer than the job (`_clamp_clock`).
* **Containers are independent inventories.** The "bunker storage" list is a view over carried
  items, containers and the stash (`BuildInventory.sources()`); it never holds a second copy.
* **Architecture is frozen.** The greybox is not edited. Finishes are skin quads 3 mm off the
  wall; expansion rooms are opened by freeing the existing seal node at runtime.

## How to...

### 1. Add furniture
Add an entry to `data/build/buildables.json` (or a new file in `data/build/authored/` with the same
`"buildables"` key; no code needed). Required: `name`, `category`, `model`, `method`, `cost` (or
`trader`/`requires`), `variants` (at least one), `placement`. Reuse an existing prop with
`"model": {"prop": "<kind>"}`, or add a model to `build_models.gd` and use `{"custom": "<name>"}`.
Run `bunker validate` in the dev console, or `LH_SUITES=build`. `BuildDefs.validate()` rejects a
missing model, an impossible footprint, an unknown material and a duplicate id.

### 2. Add a variant
Add to `variants`: `{"name", "overrides": {"<surface name>": "<material key>"}, "cost": {...}}`.
Overrides replace materials by the mesh surface name; `cost` is added to the base cost.

### 3. Add a recipe or blueprint
`"recipe": {"basic": true}` is known from the start. `{"blueprint": "<item id>"}` needs that item
(category `blueprint`, `"blueprint": {"recipe": "<buildable id>"}` in `data/items.json`) studied
once; the paper is consumed and the recipe kept. A `"requires": {"extracts": n}` entry locks a piece on profile
progress (`BuildService.progress_lock`). Add the blueprint item to a loot table to make it findable.

### 4. Add a restoration piece
`"method": "restoration"`, `"requires": {"extracts": n}` for the progress lock, and a cost containing an
item tagged `restorable` (for example `eq_damaged_terminal`).

### 5. Add a purchased piece
`"method": "purchase_only", "trader": {"shop": "Materials", "price": 2400}`. It appears in that
shop's "furniture" box (`scripts/ui/hub.gd`), is bought through `Trading.buy_furniture`, and is
delivered packed (an entitlement in `Profile.bunker.owned`). Placing it is free.

### 6. Add an upgrade
In the source piece: `"upgrades": [{"id", "target", "name", "duration", "cost"}]`, and make the
target `"method": "upgrade_only"`. The upgrade happens in place: the piece keeps working while it
is under way, the footprint is checked at the larger size, and cancelling refunds in full.

### 7. Add a storage piece
Give it a capability `{"type": "storage", "w": 6, "h": 4, "title": "..."}`. The container is created
when the piece completes and follows the piece (relocation moves it whole). Dismantling needs the
contents to fit elsewhere; if they cannot, nothing changes.

### 8. Add a capability
Add the type to `BuildCaps.TYPES`, return its action from `BuildCaps.interactions`, and handle it in
`BuildWorld.activate`. Capabilities that are not built yet (crafting, computer, radio, medical) show
an honest placeholder panel.

### 9. Add a finish
Add to `data/build/finishes.json`: `categories` (wall/floor/ceiling), `material` (a `Mats` key),
`duration`, `cost_per_m2` (fractional rates, rounded up per surface) and optional `variants`.

### 10. Add or change an expansion room
Edit `data/build/rooms.json`. Bounds, protected doorways, and surfaces are generated from the
parameters. `requires: {room, cost}` is a provisional price. `seal` names the greybox node that is
removed when the room opens. `bunker room quarters_2` unlocks one for testing.

### 11. Use the dev tools (debug builds only)
Open the dev console and run `bunker`:
`materials [n]`, `recipes`, `furniture <id> [n]`, `room <id>`, `complete` (finish all timers),
`inspect` (ids, phase, parent, container), `storage` (aggregate view), `validate`, `reset confirm`.

### 12. Test and measure
`LH_SUITES=build,build_world` runs the construction tests. `test_build.gd` covers rules and
transactions on the service; `test_build_world.gd` runs the real hub scene, including the physical
architecture check, input routing and windows. The performance test prints a `PERF {...}` line.

## Controls (bunker quarters)

| Key | Action |
|---|---|
| U | toggle build mode (B is already "dive") |
| Tab | catalog (inventory outside build mode) |
| LMB / RMB | confirm / cancel the tool |
| Wheel, `,` `.` | rotate (Shift = 1 degree) |
| Arrows, PgUp/PgDn | nudge 10 cm (Shift = 2 cm) |
| Y / K | grid snap / surface snap |
| R / E / Del | relocate / manage / dismantle or cancel the aimed piece |
| Backspace | reset nudges and rotation |
| F | finalize or use the aimed piece |

## Save format

`Profile.SAVE_VERSION` is 6. The `"bunker"` block holds `instances`, `containers`, `recipes`,
`owned`, `rooms`, `finishes`, `surface_jobs`, `seq`, `last_seen`. Loading never throws away player
property: furniture whose definition was removed is kept (shown as unknown, still dismantlable),
unreadable records go to `quarantine`, parent cycles are cut, removed variants fall back to the
default. `BuildService.audit()` reports inconsistencies.

## Presentation layer (build mode UX)

The rules above are unchanged; this layer only draws and routes input.

* **Grid.** `BuildVis` owns one quad per kind (grid, footprint) and one line mesh (corner brackets). The
  grid shader (`build_grid.gdshader`) computes lines per pixel from the same plane coordinates that
  `BuildGeo.snap()` rounds, so lines are the snap positions: floor and ceiling use the room's origin and
  the furniture's step, walls use the wall's tangent and 0.1 m vertical steps (`BuildMode.WALL_STEP`),
  supports use world coordinates. It is depth tested (hidden behind walls and furniture), limited to the
  room or the support's top, and fades with distance from the camera and from the aim. Visibility
  (`Game.settings.build_grid_visible`, key G) is separate from snapping (Y); spacing cycles with `]`.
* **Ghosts.** Translucent, depth-writing `build_ghost.gdshader` materials per surface, tinted by state
  (valid, invalid, building, ready) and cached per look in `BuildVis`. They are shared with the unfinished
  pieces in the world. Preview nodes are plain `MeshInstance3D`s: no collision, no change to real materials.
* **HUD.** `BuildHud` rebuilds a panel only when its signature changes (mode, target, validity, stock,
  whole seconds left). Stock is re-read at most four times a second. World interaction labels and the
  hub hint are hidden while building.
* **Thumbnails.** `BuildThumbs` renders each look once (definition + variant, or a finish material) in a
  reusable SubViewport with studio light and a three-quarter camera framed from the model's bounds. Results
  are cached for the session; new furniture is picked up the first time it is asked for. Headless runs have no
  renderer and return null. `BuildPreview` is the interactive preview (drag, wheel, double click).
* **Review.** `tools/build_shots/shots.tscn` renders scenarios to PNG (see its header), including a contact
  sheet of every thumbnail. `tests/test_build_ui.gd` covers material sharing, grid/snap agreement, filters,
  toasts and cleanup.

Controls added: G grid on/off, ] grid spacing, mouse wheel in finish mode cycles colours.

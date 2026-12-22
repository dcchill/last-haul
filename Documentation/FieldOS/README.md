# FIELD OS implementation and review

Open **Operations** with F2. The [survivor campaign guide](../Replayability/README.md) covers Dispatch, Projects, Inquiries, Intel and Journal. Deployment retains each region’s local assignments. Accept and file personal work in your own bunker.

In a deployment, the [FIELD OS radio receiver](../Whiteout/Overseer.md#authoring-a-transmission) can play voice messages with a compact signal trace and subtitles. It leaves the tablet stowed. The Audio settings control radio volume and subtitles. [First-person view](../Whiteout/validation/overseer/first.jpg) and [third-person view](../Whiteout/validation/overseer/third.jpg) show the overlay.

FIELD OS runs in the bunker and during deployments. Start with [the approach](approach.jpg), [Home](home.jpg), [Inventory](inventory.jpg), [Navigation](navigation.jpg) and [Medical](medical.jpg). [Before](before.jpg) and [after](after.jpg) show the surrounding raid. These are Godot captures from the Everglades review scene.

## Controls and workflow

For the latest frames see the [player experience review](../UI/usability/validation.md). The table gives factory keys. Set a character's tablet shortcuts inside FIELD OS Settings. Main menu → Settings → Bindings handles grouped movement, equipment, ability, vehicle, construction and aircraft actions. The Interface tab sets desktop scale, tablet reading distance and reduced motion. Graphics changes preserve the character's tablet keys.

| Default | Action |
| --- | --- |
| F5 | Resume the last app or stow the tablet |
| Tab or I, M, F1, F2 | Open Inventory, Navigation, Medical or Operations. Repeat the shortcut to close |
| Escape | Leave text entry, cancel an edit or close |
| Back or mouse thumb button | Return through recent apps. An open drag or modification must finish first. |
| Hold 4 outside FIELD OS | Point at a quick-use item and release. Return to the center to cancel |
| WASD | Walk slowly while reading. Text entry suppresses walking |
| Inventory | Drag, R to rotate, Shift-drag to split, Ctrl-click to move across, right-click for actions. Drag the preview to turn it |
| Navigation | Wheel to zoom, drag in Pan, choose a symbol and label for Pin, click route vertices and right-click to finish. Draw and Undo apply to the current floor |

Settings controls the case, wallpaper, theme, brightness, sounds, orientation, launcher order, up to five pins and physical key bindings. The world keeps running. Passengers can read in motion. Drivers must stop and the tablet closes if they start rolling.

Search a container or interact with storage to see both inventories. Leaving reach cancels a drag and releases the target. In the bunker, Inventory shows the stash beside the carried gear from anywhere. Selling still needs a vendor. Furniture storage needs reach, and replaces the stash while it is open. Use the existing stations for construction, vendors and HELIX progression. A completed personal computer provides the bunker LAN. Interact with that PC and choose **Synchronize recovered files** in Intelligence. Extraction alone leaves the files vulnerable to a later death.

In [Inventory](../UI/usability/after/inventory.jpg), type a name or category in Inspection. The match count covers open grids and equipment. Nonmatching cells retain their contents. Full specifications expands technical information for the selected item. In [Medical](../UI/usability/after/injury.jpg), read the systemic signs and injury list together. Select a region on the body to examine it. Using a carried treatment during a raid stows the tablet and starts the existing interruptible action.

[Navigation](../UI/usability/after/chart.jpg) separates roads, building footprints and annotations. Fit map resets zoom and pan. Known surveyed places can be centered from the list. A charted site may still be unavailable. Operations presents the current region's published assignment text, conditions and tracking state. A record can open a known location on request.

### Field Guide records

[Reference](../UI/usability/after/guide.jpg) searches titles and text. The [field manuals](../UI/usability/after/manual.jpg) cover controls, services, cargo, arms, injury and exposure, HELIX, navigation, vehicles and communications. They use the survivor's current inputs. They open only on request and never enter saved discoveries.

**Field Guide → Reference** includes the [JCC command list](../Lore/captures/jcc_guide.jpg) and [Redline warning](../Lore/captures/redline_guide.jpg). These public notes identify the commands and the foreign PMC. They do not assign allegiance or reveal private orders.

Press **F** at a field station to keep its notes and recordings. **Field Guide → Records** groups the copies by location and links them to other records you have found. The guide saves them immediately, even during a raid with a full pack. They survive a lost raid and take no Intelligence storage. Use the mouse or **← / →** to switch between Reference and Records, **↑ / ↓** to select a record, **Page Up / Page Down** to scroll, and **− / +** to adjust the saved text size. **Enter** replays or stops the selected recording. Stowing the tablet ends replay. See [a family notice](../Lore/captures/reader_note.jpg) and [an archived transmission](../Lore/captures/reader.jpg) on the bunker tablet.

## Runtime and authority

- [InventoryScreen](../../scripts/ui/inventory_screen.gd) owns input, camera restoration, reach, the radial menu and the 0.64 s raise and 0.40 s stow. The old HUD map entry forwards to it. Physical item use starts after stowing. The bunker retains its existing immediate use behavior.
- [Device](../../scripts/field_os/device.gd) places a 1360 × 800 embedded GUI on a 175 × 103 mm quad in a transparent first-person 3D viewport. Input is projected through the camera into quad coordinates. The separate render world keeps near walls clear of the display. Light spill is confined to the rig. Both render targets sleep when closed.
- [Housing](../../scripts/field_os/housing.gd) builds a clipped 241 × 142 mm olive casting around the original eight-inch screen. The corner boots wrap over the two halves. A thumb stick, directional pad, two indexed dials, function keys, three covered ports and a removable-looking data cartridge frame the glass. A short whip keeps the antenna visible at reading distance. The tablet raises and stows without hands. Use the standard cursor and keyboard shortcuts. The physical controls are visual details.
- [Shell](../../scripts/field_os/shell.gd) owns shared styling, notifications, taskbar and per-session selections. Register an app in [Store](../../scripts/field_os/store.gd) and add its activation and refresh logic to [Pages](../../scripts/field_os/pages.gd). Deactivation stops media and feed rendering. Inventory and the chart are reused. The item preview redraws on demand.
- Inventory uses the original InventoryPanel, grids, equipment rules, context actions and existing modification panel. Medical uses the game's injury floors, supported treatments and condition checks. Pulse is an estimate. Treatment still affects the regions defined by the original item. HELIX reads infection state with up to 48 samples taken 15 seconds apart. The Field Guide collects locations, item descriptions, records and authored knowledge.
- [Service](../../scripts/field_os/service.gd) runs while the screen sleeps. Station discovery and fixes run every 0.4 s. The open shell refreshes status every 0.3 s. Histories are capped at 48 alerts, 96 messages and 256 recent event IDs. Transfers reserve space and require the same accessible source through completion. Jobs pause on lost access. Jobs and queued commands are session-only and are discarded on scene exit.

## Saves, content and integration

Profile version 9 restores a missing tablet from defaults. Tablet schema 1 stores preferences, installed items, licenses, software, files, sale receipts, annotations, acquired chart data, discoveries, mail and HELIX history. Raid checkpoints include tablet data. Extraction changes local files to recovered. Death and MIA discard unsynchronized files and temporary credentials. Archive files, persistent credentials, acquired maps, installed upgrades and settings survive. Loose modules follow normal item loss.

- The chosen balance defaults are 2,048 MB onboard, 12 jobs, 4 or 16 GB expansion and a three-second Plan reader installation. Edit `field_module` in [items.json](../../data/items.json) for slot, tier, capacity, gain and major upgrades. Five modules use the existing electronics board art, trader stock and loot tables. Major changes require the bunker. There are no new crafting recipes or quest rewards. Change `INSTALL_SECONDS` for additional installers.
- To deliver content, use `inventory_ui.svc.accept(id, file)` locally or put the same dictionary in a station catalog and use `request(id)`. Use stable IDs, `title`, `type`, positive `mb` and optional `seconds`, `requires`, `body`, resource `path`, `knowledge`, `quest` and `trade`. Types include document, image, audio, dataset, map, floorplan, credential and software. Media loads on selection. Record interactions retain their reader fallback if storage is full.
- [MapScreen](../../scripts/ui/map_screen.gd) projects world X/Z in metres from zone bounds. Run `godot --headless --path . res://tools/field_os/bake_charts.tscn` after terrain changes. [The baker](../../tools/field_os/bake_charts.gd) writes shaded Woodlands DEM imagery at 640 × 1037 and Everglades river terrain and relief at 625 × 625 under `data/field_maps`. These are terrain-derived images. Other areas use available authored backdrops and vectors. Roads, footprints, discovered sites, extractions and personal notes are overlays. No actor scan or live overhead camera is needed.
- Maps use `zone`. Floorplans also use `sector`, a texture `path` and `bounds` as [x, z, width, depth]. Plan reader unlocks the selector. Local positioning needs a compatible module and matching infrastructure. Only the deployed garage vehicle is followed. Stale fixes keep their timestamps. Extraction status requires observation. Chart markings are capped at 256 per zone and 512 vertices each. Only Navigation and Operations show raid time. They show elapsed time unless the raid supplies `time_limit`.
- Add [Station](../../scripts/field_os/station.gd) to a game node with a unique `station_id`, `sector`, live power source and either `wired` or `coverage_m`. Opt into `positioning` and `uplink` separately. [Signal volumes](../../scripts/field_os/signal_volume.gd) use an Area3D collision shape. Credentials carry station, sector and level. Optional `field_access` items use the same identifiers and can require an interface tier.
- `register(id, read, rules, command, camera)` connects to game state. Rules accept `level`, `interface` and an `available` callable. The optional command takes the player and returns an empty string on success or an error. The service rechecks access before dispatch. Existing door and machine adapters require explicit registration. Only one selected feed renders. Camera movement and denial responses use authored callbacks. No automatic facility-wide access is granted.

## Integrations that need upstream content

| Area | Working now | Remaining dependency |
| --- | --- | --- |
| Operations and Messages | Deployment statistics, known locations, Whiteout archive, Woodlands school and Badlands dispatch records when available, trader stock inquiries, offline inbox and unread state | A quest provider with `visible_assignments()` returning id, title, state, description, objectives, actions and optional location. Objective rows carry progress and optional flags. The provider validates `perform(id, action)`. Online dialogue uses `providers.dialogue.populate(right, svc)` |
| Intelligence and deCay | File browser, PC synchronization, sale receipt guard and bunker PC gate | `providers.trader.exchange(id, file)` must own eligibility, price and settlement. [DeCay](../DeCay/README.md) uses the local economy by default and preserves the optional market provider |
| Woodlands and Everglades | Terrain, records including Project Eden, terminal surveys and available powered machine and switchgear telemetry | Additional network sites, map purchases, per-floor artwork and authored access grants |
| Terminal and Eidolon | Reduced radio range, underground restriction for Terminal, sector and archive support | Local beacon placement, individual plans, restricted catalogs and narrative triggers |
| Whiteout | [Borealis archive](../../scripts/world/whiteout/archive.gd) exposes the current dispatch and recovered cases. Extraction advances the record chain. | Keep subsequent campaign assignments separate from archive progression. |
| Story and research | `svc.message(id, sender, body)` and `svc.narrative(event_id, body, file_id, alternate_title)` change presentation only | Authoritative EIDOS events, faction knowledge, conversations and [campaign assignment state](../Lore/JCC_INTEGRATION.md#implementation-sequence). Use ordinary messages for human senders. |

Providers are injected into `inventory_ui.svc.providers` by the owning gameplay system. Missing services show unavailable or empty states. An app opening does not establish that its provider exists.

## Validation and performance

Godot 4.7.2 stable on Windows. These are separate, overlapping runs with disposable profiles.

| Check | Observed result |
| --- | --- |
| `godot --headless --path . --script res://tests/check_compile.gd` | 389 scripts compiled, zero failures |
| `LH_SUITES=field_os,vehicle_use` | 201 checks passed, clean exit. Covers cursor visibility, click projection and dragging, range loss during a drag, app changes, power loss during viewing, authorization revocation, offscreen download, camera restore, repeat opens, vehicle ownership and seats, interrupted use, death, migration, MIA, storage and PC synchronization |
| `LH_SUITES=profile,inventory,bunker_hub,trading,field_os` | 2,788 checks passed. Shutdown reported 304 ObjectDB instances, 99 resources and renderer and physics allocations. Cause unresolved |
| `LH_SUITES=loop,ui_kit,field_os` | 1,449 checks passed including extraction, death and MIA. Two earlier attempts timed out loading raids. The passing run used `LH_RAID_LOAD_TIMEOUT_MS=480000`. The default remains 60 seconds. Navigation bake warnings and one ObjectDB instance at shutdown |
| `LH_SUITES=profile_migration,field_os,ui,helix,thermal_infection` | 472 checks passed including legacy save backups and HELIX regression coverage. Navigation warnings, no script or exit errors |
| Rendered Everglades | All app views cycled. Open, first-person entry, perspective restoration and display suspension passed. No script errors. The map border and blank preview were corrected before the saved review |
| Chart bake and asset catalog | Three textures saved successfully from DEM and one river source. `python tools/assets/check_catalog.py` returned zero errors and ten warnings |

For headless suites, set `LH_SUITES` then run `godot --headless --path . res://tests/test_runner.tscn`. For a rendered rerun, create `.tmp`, set `FIELD_ZONE=everglades` and run `godot --path . --resolution 1600x900 --disable-vsync res://tests/field_review.tscn`. Unset FIELD_ZONE for the bunker. `FIELD_DOCS=1` replaces the seven report images. The probe uses a fresh character with damage disabled during the raid and measures 100 frame intervals per state. The world remains live.

### Everglades sample

Intel Iris Xe, Vulkan Forward+, 1600 × 900, VSync off. Frame intervals are milliseconds. Draws, primitives and graphics memory are Godot monitor readings at the end of each sample.

| State | Mean | p95 | p99 | Worst | Draws | Primitives | MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Capture · Before open | 36.87 | 62.92 | 189.43 | 237.39 | 479 | 1,618,323 | 1,509.8 |
| Capture · Inventory | 65.86 | 133.85 | 199.15 | 285.61 | 522 | 1,625,709 | 1,563.7 |
| Capture · Navigation | 33.21 | 60.66 | 77.99 | 85.69 | 690 | 1,628,631 | 1,569.1 |
| Capture · After close | 53.48 | 116.50 | 156.44 | 166.00 | 453 | 1,617,687 | 1,569.5 |
| Repeat · Before open | 28.26 | 39.77 | 50.35 | 68.34 | 480 | 1,618,333 | 1,509.3 |
| Repeat · Inventory | 28.97 | 36.28 | 39.61 | 40.58 | 523 | 1,625,721 | 1,563.9 |
| Repeat · Navigation | 29.17 | 36.35 | 41.12 | 41.27 | 690 | 1,628,631 | 1,569.3 |
| Repeat · After close | 26.93 | 34.66 | 36.08 | 37.08 | 453 | 1,617,687 | 1,569.7 |

The new housing has 14,635 triangles on eight material surfaces, plus the display and separate printed labels. In the capture run, Inventory used 522 draws and Navigation used 690. The previous slimmer case measured 496 and 663 respectively in the same review scene. Draws returned to 453 after closing in both versions. About 60 MiB remained allocated after first use in the new capture, up from about 54 MiB previously. The render targets are reused. Frame times varied across the two runs. The long Inventory frame coincided with other activity on the host, and the exact cause is unverified.

The initial sample includes warm-up. Scene activity and concurrent machine load varied. These measurements cannot isolate CPU and GPU time, establish a frame budget pass or exclude long-session leaks. The 201-check suite and rendered captures cover the wider housing and cursor-only interaction. The other suites predate it. The native cursor is visible in play and omitted by viewport screenshots.

### Art and release checks

- **Source and construction**. Original procedural geometry and existing project materials, texture and sounds. No third-party acquisition. Reviewed against the [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md), [Woodlands](../Woodlands/README.md), [Station 07 desk](../Woodlands/station07/after-desk.jpg) and [quality checklist](../AssetProduction/QUALITY_CHECKLIST.md).
- **Playable views**. The approach shows the recessed glass and side module. At reading distance the dial markings, key legends and port seals are visible. The [case shader](../../scripts/field_os/housing.gdshader) samples the existing worn metal and grime maps in local space. Edge abrasion is strongest near the side rails and boots. Small chips break up the finish near high-contact areas. The wider hardware reduces screen coverage to about 900 × 530 pixels at 1600 × 900. A separate distance LOD, world collision and distant prop test do not apply to the personal view model.
- **Open checks**. Full night and fog review, low-resolution readability, ultrawide and 4K picking, extended sessions, complete modal and controller coverage, live authored facility endpoints and the full project regression suite remain unverified. Do not treat the current measurements or the provider fixtures as final production sign-off.

# Implementation and acceptance record

Date 2026-12-25. Godot 4.7.2 stable Flatpak on Intel Core i7-14700K (28 logical processors), RTX 4090 24 GiB, 31 GiB system RAM, NVIDIA 620.85.02. Actual scene test used Vulkan Forward+, UI review used OpenGL Compatibility and 1280×720. Editor screenshot is from the native Godot main screen on the development desktop.

## Repository discovery and scope

The live progression source was scripts/campaign/orders.gd (23 dispatch templates and 13 existing campaign station IDs), scripts/campaign/inquiries.gd (four evidence inquiries, seven ending operations and four letters), scripts/campaign/career.gd (offer acceptance, region relations, settlement, transactions, save restore), plus the four Ellis recovery assignments in the Badlands custody handler. There was no general-purpose independent quest manager or 104-definition fugitive quest database. The Field OS and profile integration were already functioning.

The four original data dictionaries were moved losslessly to data/campaign. A Python comparison to HEAD verified all values and key insertion order across WORK (23), CASES (4), FINALS (7) and LETTERS (4). Existing IDs, text, choice data, fees and rotation order match. No example contract entered the published catalog. No map, terrain, spawn placement, loot table, item art or story definition was changed.

| Content family | Actual present | Editor visibility/editability |
|---|---:|---|
| Repeatable dispatch templates | 23 | Visual fields, legacy offer policy preserved |
| Evidence inquiries | 4 | Text edit, existing proof/choice handler inspection |
| Ending routes | 7 | Text edit, existing leg and outcome handler inspection |
| Correspondence | 4 | Text edit, existing record handler inspection |
| Ellis physical recovery | 4 | Source-linked inspection |
| New production quest definitions | 0 | Created by the owner in Quest Studio |

The attached goal describes 37 planned main/prologue, 60 planned side and seven departure missions, a total of 104, plus repeatables. The matching 104 design inventory was not found as implemented quest definitions. Seven existing campaign routes are present and tested as the existing campaign's outcomes. This does not establish that all seven planned fugitive departure missions or twelve side arcs exist. The full design coverage remains open.

## Measured checks

| Test | Result |
|---|---|
| Baseline campaign suite before changes | 361 checks, zero failures |
| Final focused campaign + FIELD OS + Quest Studio suites | 570 checks, zero failures after return-path optimization |
| Native UI review | 16 checks, zero failures; templates, actual objective and searchable picker controls, graph edit/undo/redo, invalid link, isolated publish, byte-no-op, external edit detection and local draft |
| Headless catalog validator | 38 canonical definitions, zero structural/reference errors |
| Actual Everglades raid review after credit dedup | 22 checks, zero failures; real offer/accept, record read, player-attributed Drifter damage/death, generated container transfer, successful beacon, scrip, item and XP delivery, follow-up offer and save/reload |
| Selected-contract isolated launch | Fixture accepted through actual Career transaction, separate profile, headless check-only execution |
| Expanded campaign, FIELD OS, AI, profile and migration suites | 808 checks, one brute behavior assertion failure (test_brute_charges_and_holds_territory). It reproduced in the isolated retry and in a pre-change source overlay using the same existing test and development assets (2 checks, 1 failure in each). |

The raid harness repositions the survivor, protects the test operator and applies a controlled lethal hit through the real damage API. It uses the actual authored station, focus reader, search/container transfer UI, game-side FIELD OS acceptance and extraction beacon. It does not establish human usability or ordinary fight difficulty.

### Timing and runtime cost

| Workload | Measured result |
|---|---|
| Baseline 1,000 campaign settlements, no applicable active dispatch | p50 / p95 / max 8 / 8 / 20 µs, career JSON 5,456 bytes |
| Final legacy settlement check (concurrent process variability) | p50 / p95 / max 8 / 9 / 81 µs, career JSON 5,530 bytes |
| 1,000 definitions, 20 active, 100 failed-return settlements | Before optimization p95 692 µs; after p50 / p95 / p99 / max 123 / 126 / 130 / 148 µs |
| 1,000 definitions, 100 synthetic active, 100 failed-return settlements | Before optimization p95 3,556 µs; after 627 / 645 / 654 / 657 µs |
| 20 shared predicate evaluations, 1,000 repetitions | p50 / p95 / p99 / max 31 / 33 / 36 / 39 µs |
| Native workbench initialization, compatibility review | 55.104 ms including one frame and catalog preparation |
| Additional 1,000 catalog definitions, full structural validation | 6.244 ms |
| Catalog search, 40 queries | p50 / p95 / p99 / max 2.543 / 2.931 / 2.981 / 2.981 ms |
| Agent-operated basic workflow | 290 ms programmatic control activation, actual searchable picker selection and checks; manual click-time unmeasured |
| 524-node graph construction | 151.796 ms including one frame |
| 524-node graph pan, 90 frames | p50 / p95 / p99 / max 11.139 / 11.472 / 13.545 / 13.545 ms |
| Preview cache with 80 entries | Conservative RGBA texture footprint 2,763,980 bytes (2.64 MiB), excluding engine bookkeeping |
| Actual Everglades raid startup | 19.276 s on final rendered review, no comparable whole-raid baseline |

The initial active-settlement stress check revealed repeated inventory traversals and verbose generated strings on missed returns. The corrected path rejects irrelevant verified event facts with the shared predicate before inspecting custody and emits a concise open-order note. Actual settlement is synchronous at the existing return boundary. The 100-active fixture is an isolated stress condition. Normal acceptance is capped at 20 active. The metrics do not include a full rendered 60-second 100-event/s profile or before/after whole-raid CPU/GPU frame-time distribution. Editor preview cache entries are capped at 80 and resized to 128 pixels (regional charts 384). Graph pan and conservative texture footprint were measured. Driver allocation bookkeeping and repeated plugin open/close memory remain uninstrumented.

## QA ledger and pending gate

| Scenario | Evidence / status |
|---|---|
| Original catalog, unchanged publish, external edit, drafts | Passed semantic migration comparison and isolated UI checks; existing IDs preserved. |
| Reach / inspect / wrong map / repeat visit | Passed real station; map and duplicate visited-list semantics verified in fixtures. Only actual record stations are supported as reach targets. |
| Eliminate / wrong type / other source / environment / duplicate | Passed live Drifter callback and deterministic attribution/duplicate checks. Other registered types use the same callback; individually rendered live fights remain to be exercised. |
| Recover / entry provenance / surrender / extraction loss | Passed actual loot and extraction and existing/new return fixtures. Tagged wildlife uses original ticket handler. |
| Multiple active / duplicate payment / repeatables / save and reload | Passed. Existing campaign tests exercise interruption and all seven ending outcomes. |
| Item reward, stash full, skill XP | Passed actual grant and full-stash/eligible-supply cases. |
| AND/ANY, existing inquiry outcome, cycle, saved snapshot | Passed structural and profile fixture checks. Graph filtered narrative route and editable dispatch views captured. |
| Unavailable issuer / source, alternate authored evidence source | Original specialist handlers remain. Generic alternate source and contact replacement cards are open. |
| Debug playtest isolation | Passed acceptance in disposable profile and live fixture. A separate interactive editor-button launch has not been manually timed. |
| Release export | Plugin and tools excluded in preset. Windows export templates are absent from the development machine, so an actual Windows release package was not built. |
| UI sizing and screenshots | Native editor screen captured and 1280×720 workbench views reviewed, then graph label sizing, card compactness and picker controls corrected. Human timings and additional desktop scale checks remain open. |
| Performance | Measured active settlement, pure predicate, workbench and search above. 524-node graph pan meets the initial 33 ms target on this machine. Full raid/profile stress and per-event burst profiling remain open. |

The following goal features remain open: a fully general ordered/optional objective graph, arbitrary reach volumes and map-anchor creation, duration/detection/defense/repair/upload triggers, generic delivery or dialogue effects, new authored specialist outcomes and departure semantics, arbitrary conditional reward bundles, all generated/edition-specific item previews, localization editing, full live cooperative testing, exhaustive map availability checks for every target, full release export and the complete 104-design campaign inventory. The tool exposes unavailable specialist types with the reason that their authoritative provider is required. Existing specialist definitions are inspectable and their text can be maintained where the canonical text was migrated.

Woodlands is explicitly exploration-only in scripts/world/zone_woodlands.gd and has no extraction exits in Raid.zone_exit_lines. It is shown with its actual limitation. Invalid return-only dispatches cannot publish for that map. No new map exit or anchor was invented. The deployed baseline also reports the missing Linux latency extension, existing map UID/navmesh warnings and seven texture RIDs at process teardown. These remain open outside this tool change.

No changes were staged or pushed. The existing dirty workspace and separately staged development remain intact.


## Standalone application follow-up

The launcher prepares the independent desktop project from the shared Quest Studio source, game catalog validator, and pure Ellis definition catalog. The game profile and other game autoloads are absent. The native editor plugin remains optional and disabled by default.

The Linux application-menu entry was installed. A rendered standalone capture at 1440×900 is available in [desktop.jpg](desktop.jpg). The headless desktop smoke test loaded the actual 23 dispatches and four Ellis recovery entries from the connected checkout, showed the existing map and item preview, published a new contract to an isolated external catalogue, verified the live dispatches remained byte-identical, and launched the real game in a disposable selected-contract check-only profile with exit code zero. The expanded game regression (Quest Studio, campaign, FIELD OS and Badlands encounters) passed 738 checks. The original shared workbench review also passed all 16 checks after the desktop changes. This is an application launcher using the installed Godot engine. No self-contained export binary was produced.

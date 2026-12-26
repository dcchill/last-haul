# Quest Studio

Quest Studio is a standalone desktop application for Last Haul. It creates and edits the actual campaign definitions used by FIELD OS and the existing return transaction. The Godot editor does not need to be open.

![Quest Studio standalone desktop application](desktop.jpg)

## Quick start

1. Open **Last Haul Quest Studio** from the Linux application menu. From a terminal, run python3 tools/quest_studio/launch.py from the repository root. The optional native Godot plugin can still be enabled under Project Settings → Plugins.
2. Choose **New quest** or start from **Templates**. Give the dispatch a title, choose an office and an extraction-capable region, and optionally edit its brief and return message.
3. Select **Add objective**. Choose field station inspection, another station, personal enemy elimination, recovered item, supply surrender, quiet return or vehicle return. Target pickers search actual definitions and show available existing images. Every dispatch includes a safe extraction.
4. Set quantities and rewards. Scrip uses the existing 1–400 dispatch fee range. Skill experience and a single stack of ordinary stash delivery are optional. Leave room for a stash delivery before deploying.
5. Expand **Availability & progression** for repeatability, required dispatches, alternative dispatches, a specific inquiry outcome, a completed ending or discovered field records. In **Quest Tree**, choose Require all or Require any and connect an existing dispatch's output to an authored dispatch's input. Drag nodes to arrange them. Fit and the view filter help navigate the catalog.
6. Open **Test & Validate** to inspect errors and evaluate a controlled return. **Launch selected dispatch in isolated game** starts a separate debug game with an accepted copy, controlled availability prerequisites and a disposable profile. Play the actual raid and return through normal extraction.
7. **Validate & publish** writes the selected changed catalogue after structural/reference validation and an explicit confirmation. New definitions appear on the next game launch in FIELD OS → Operations → Dispatch. Multiple authored contracts can be active on the same trip.

| Authoring | Images |
|---|---|
| Blank/template draft and ordinary contract | [Draft](draft.jpg) · [Contract](contract.jpg) |
| Objective selection | [Objective cards](objective_picker.jpg) |
| Verified targets | [Items](item_picker.jpg) · [Enemies](enemy_picker.jpg) · [Field stations](location_picker.jpg) |
| Progression | [Editable dispatch graph](tree.jpg) · [Seven existing narrative routes](narrative_tree.jpg) |
| Tests | [Blocking validation](validation.jpg) · [Return simulation](simulator.jpg) |
| Actual raid | [Offer](game_offer.jpg) · [Accepted](game_accepted.jpg) · [Station](game_visitor.jpg) · [Record copy](game_copy.jpg) · [Progress](game_progress.jpg) · [Return journal](game_return.jpg) |

### Editing and recovery

The desktop application works on a local copy. Its draft is stored separately by checkout in the Quest Studio user data directory after a short debounce. When available, the previous editor draft is imported once. The optional editor plugin retains its existing local draft. Ctrl+Z and Ctrl+Y or toolbar Undo/Redo restore document and graph edits. Ctrl+S opens publication. Invalid drafts remain local. Duplicate creates a fresh ID and deliberately removes prerequisite links and the original repeatable offer policy. It does not copy survivor state.

Publication checks the source hashes, then writes a temporary file beside the canonical file and renames it after flushing. Saving an unchanged catalogue is a byte-for-byte no-op. A change made outside the tool blocks publication. Reload preserves the unpublished draft in a local recovery file, and **Recover selected as copy** creates a separate dispatch when the old source conflicts. Archive stops future authored offers, preserves completed history and accepted agreements, and refuses dependencies pointing to the archived dispatch. Discard deletes only an unreferenced unpublished draft.

An accepted dispatch's definition is saved alongside the profile's existing career state. Changing published counts, labels or rewards does not alter the terms of an accepted dispatch. The two existing ending legs are also snapshotted when an operation starts. Existing career schema 1 saves load with additive empty fields. Historical saves lack an exact per-dispatch completion ledger. Prerequisite dispatch credit begins with recorded completions after this change.

### Rules the objective cards implement

All dispatch requirements are evaluated on a successful return from their configured map. Field inspections use the existing record station interaction. Elimination counts are personal, player-attributed deaths during that raid. Recover means an eligible item is still carried and found in that raid at settlement, and is retained. Surrender uses carried loose supplies, with optional fresh-raid provenance, and consumes the agreed count. Tagged wildlife uses the existing ticket validation. Existing Ellis evidence remains with its established custody handler. Ordinary hand-in excludes assembled weapons and containers that may hold other property.

A failed or wrong-map raid leaves the contract open without payment. Authored contracts have one-time completion by default. Repeatable contracts use the existing three-trip cooldown. Up to 20 open dispatches can be accepted. The legacy rotating dispatch slot and specialist ending-operation policy also remain available. Accepted contracts settle in sequence, so a transfer consumes supplies before another contract can use them. The same verified event can count for other eligible accepted contracts.

Published conditions are evaluated by the existing campaign handler. The editor test panel is a controlled return evaluation without live profile rewards. The isolated game launch uses a separate debug process, a disposable user://quest_studio_profile_<nonce>.json, and an explicit accepted-contract preset. The preset seeds selected prerequisite/evidence states for playtesting. The normal campaign profile is untouched.

## Developer integration

| Authoring feature | Canonical field and provider | Verification |
|---|---|---|
| Definition and stable ID | [Dispatches](../../data/campaign/dispatches.json), existing [Orders](../../scripts/campaign/orders.gd). Canonical JSON loads once. | Semantic and insertion-order comparison against original constants, unchanged-file hash check |
| Map and office | zone, command, or legacy site; [Raid map registry](../../scripts/raid/raid.gd) and [catalog](../../scripts/campaign/quest_catalog.gd) | Invalid region/reference blocks publish. Woodlands is exploration-only. |
| Field inspection | site, second; [field station](../../scripts/lore/field_station.gd), [placements](../../scripts/lore/sites.gd), visited_desks on raid return | Actual Everglades interaction and extraction, negative map and missing visits |
| Eliminate | kill, kill_count; Raid's death callbacks extended with personal quest_kills, per-body credit guard and reset on Drifter body reuse | Actual Drifter damage/death callback, wrong player, environmental credit, duplicates |
| Recover | proof, proof_count; real Loadout, found-in-raid flags and [wildlife ticket](../../scripts/wildlife/field_tag.gd) | Actual looted bandage in live raid, existing campaign proof tests |
| Surrender | item, count, item_fir; [Loadout](../../scripts/inventory/loadout.gd) carried grids | Live surrender, preowned rejection, correct fresh stack, full-stash preservation |
| Extract / quiet / vehicle | Raid result outcome and map, quiet, vehicle; actual extraction points, shots and garage settlement | Actual beacon and return, existing campaign special-order tests |
| Rewards | fee, xp_skill / xp_amount, reward_item / reward_count; [Career](../../scripts/campaign/career.gd), [character progression](../../scripts/progression/character_progression.gd), [InvGrid](../../scripts/inventory/inv_grid.gd) | Live scrip, XP, item grant, save/reload, duplicate admission and full stash |
| Prerequisites | requires_all / requires_any, case_gate / case_choice, ending_gate, record_gates; shared catalog availability, career completion ledger, existing decisions and evidence | Graph edit/undo/redo, self/cycle/missing reference validation, actual follow-up availability |
| Narrative | [Inquiries](../../data/campaign/cases.json), [endings](../../data/campaign/finals.json), [correspondence](../../data/campaign/letters.json), [existing handlers](../../scripts/campaign/inquiries.gd) | All seven original endings covered by campaign regression, text editable and specialist gates inspected |
| Ellis recovery | [Ellis custody handler](../../scripts/world/badlands/dispatch.gd). Four source-linked inspection entries. | Original custody tests, ordinary rewards and hand-in cannot manufacture or consume these records |
| Save and authority | [Profile](../../scripts/core/profile.gd), [Career](../../scripts/campaign/career.gd), existing admission/return journal and [verified cooperative result](../../scripts/coop/world.gd) | Admission replay rejected, active snapshot retained, campaign interrupted-return fixtures passed |
| Tool isolation | [Editor plugin](../../addons/quest_studio/plugin.gd), [native workbench](../../addons/quest_studio/studio.gd), [test scenes](../../tools/quest_studio), [export exclusions](../../export_presets.cfg) | Actual editor opened, disposable UI and actual raid tests |

The shared [quest catalog](../../scripts/campaign/quest_catalog.gd) supplies the card descriptors, reference validation, structural reachability, availability predicate, summary and return blockers. To add a supported type, extend this contract and connect the registered field to the verified facts assembled by Orders from the owning game subsystem. Add the matching card and picker, include its player-readable return terms, and exercise the real subsystem, failure paths and saved settlement.

Game runtime has no new autoload or per-frame quest scan. Combat events update a bounded raid-local tally keyed by actual enemy kind. Quest settlement occurs within the original profile return transaction, before found-in-raid flags are cleared. Authored offers use the existing FIELD OS path. All editor preview assets, graph layouts and test process code remain outside the exported gameplay path. Cooperative verified death tallies are carried by the existing authoritative host return payload. The solo path was tested and end-to-end cooperative verification remains open.

## Desktop launch

The standalone project runs using the installed Godot 4.7 engine, without game autoloads, a running editor or an asset import. The launcher assembles a small versioned app in the local cache from the shared workbench and catalog validation scripts. The campaign catalogues and preview assets resolve against the actual connected Last Haul checkout. The app writes approved changes directly to that checkout.

On Linux, register or refresh the application-menu entry with:

    python3 tools/quest_studio/launch.py --install-launcher

Launch another checkout using the --project argument. Set GODOT_BIN to the engine executable if it is not on PATH or installed as the supported Godot Flatpak. The launcher can run from any working directory. The Linux launcher uses a per-checkout instance lock while supervising the application. The game playtest opens a separate normal game process using an isolated profile.

The repository contains the optional editor plugin for users who want it. The default project configuration leaves it disabled now that the desktop application is available.

## Reproduce the checks

From the repository root using Godot 4.7.2 (use flatpak run org.godotengine.Godot in place of godot on the development machine):

    python3 tools/quest_studio/launch.py --smoke --headless
    godot --headless --path . res://tools/quest_studio/validate.tscn
    LH_SUITES=quest_studio,campaign,field_os godot --headless --path . res://tests/test_runner.tscn
    godot --headless --path . res://tools/quest_studio/review.tscn
    godot --path . --rendering-method gl_compatibility --resolution 1280x720 res://tools/quest_studio/review.tscn
    godot --path . --resolution 1280x720 res://tools/quest_studio/raid_review.tscn

The visual review fixture writes its own disposable catalogue files and captures. The raid review injects two test definitions into memory, uses a separate profile, and removes the fixture on exit. Neither publishes a sample quest. See [the validation and coverage record](VALIDATION.md) for measured checks, limitations and pending acceptance conditions.

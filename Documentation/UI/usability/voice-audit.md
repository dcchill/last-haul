# Last Haul UI and description audit

21 December 2026 · Working tree · Editorial review only

**Start with the save warning, the Intelligence screen and equipment controls.** All three can lead players to make a decision using the wrong information. The biggest writing issue by volume is salvage copy. Of the 470 descriptions in `data/items.json`, 271 repeat the item name and end in “recovered for trade.”

The examples below are proposals. Live strings, input actions, save data, item IDs, gameplay and the author profile are unchanged. Paths are relative to the project root. Line numbers refer to the reviewed snapshot.

## Decisions and controls

| Priority and source | What the player sees | Proposed change and reason |
|---|---|---|
| High · `scripts/ui/main_menu.gd:81–86`, `scripts/ui/character_creator.gd:281–298,447` | “Confirm: erase the existing save” opens the creator. The final button says “Begin”. | Use “Continue to character creation” with a visible warning alongside it, “Choosing Begin replaces your current save.” On the last step repeat “Begin will replace your current save.” Show both warnings only with an existing save. Keep the confirmation step, validation and recovery errors. Backing out before Begin is safe. Check the 280 px menu button at large text sizes. |
| High · `scripts/field_os/pages.gd:579–589`, `scripts/ui/results.gd:97–105` | “Unsynchronized files are lost on death.” This appears only when no files match the filter. | Keep the acquisition instructions. Put “If you die or go missing, you lose unsynchronized files. Synchronize recovered files at your bunker PC.” beside the file list, including when populated. Keep the existing button and post-extraction warning. Distinguish credentials separately. |
| High · `data/items.json:1026,2822` | “Press [Y] in first person” and “views [N], power [O]” | Render the current bindings for `helmet_thermal`, `optic_mode` and `optic_power`. Suggested wording with illustrative fields is “In first person, press [visor key] to toggle full-screen white-hot vision.” and “Aim through the scope to change modes [mode key]. Power [power key].” Retain the breakage warning, modes, fixed parts, battery information and 2× backup glass. |
| Medium · `scripts/ui/character_creator.gd:409–411,482–483`, `scripts/progression/trait_manager.gd:35–37,63` | “Requires a stress system” reads like an unlock requirement. Fourteen traits have pending dependencies. | Keep the disabled option and “Unavailable”. Use “You can’t select this trait yet.” for the detail and tooltip. Keep the trait name in named validation errors and preserve the pending metadata. Check all 14, including addiction, sleep and medication. |
| Medium · `scripts/coop/session.gd:595,625–639` | “Host connection lost. Unresolved deployment restored.” | Use “Lost connection to the host.” Append “Deployment save restored.” only after successful recovery of a pending deployment. The disconnect branch can also run outside an active raid. Keep the separate recovery failure and reconnect states. |
| Medium · `scripts/decay/market.gd:339–344`, `scripts/decay/app.gd:70–72,95–96` | “Requires bunker access and $%d” covers three failures. | Split the reasons into “Return to the bunker to install the relay.”, “Relay already at maximum level.” and “You need $%d for this relay.” Keep the cost argument on the funds branch. The normal screen already hides expansion at the cap. Test stale requests before prioritizing that branch. |

**Evidence for file loss.** `scripts/core/profile.gd:226` passes extraction success to `scripts/field_os/store.gd:45–53`. Both death and MIA fail that test. Archived records and Field Guide copies survive. Persistent credentials have an exception and ordinary credentials cannot be synchronized (`scripts/field_os/service.gd:128`). Keep the warning scoped to files eligible for synchronization. Avoid implying that extraction alone protects a recovered file.

**Evidence for controls.** `scripts/core/game.gd:110–112,159–163,366–380` defines remappable actions and binding helpers. `scripts/player/player_weapons.gd:773–778` checks the raised scope. Resolve labels at display time in item details, shop tooltips and FIELD OS. The guide copies descriptions into stored entries at `scripts/field_os/pages.gd:666–670`. Check previously saved entries after a rebind, including equipment no longer carried. Do not bake a player's current key into a saved description.

## Health, progression and character voice

| Source | Before | Suggested copy | Reason |
|---|---|---|---|
| `scripts/ui/hub.gd:37–38` | “Strong suppression for your next deployment, and infection activity goes down.” | “Lowers infection activity and instability. Ends a crisis. Raises suppression, which can disable adaptations.” | Puts the tradeoff beside the price. Keep the live threshold on the adjacent explanation. |
| `scripts/ui/hub.gd:39–40` | “The HELIX level is reversed substantially, but it also burns off adaptation potential.” | “Several days in the ward lower your HELIX level and infection activity. You also lose adaptation potential.” | Names all three effects. Avoid a fixed benefit because critical infection reduces treatment effectiveness. |
| `data/helix.json:90` | “telegraphed muscle spasms” and “You keep control, but not for free.” | “Your heart races and stamina returns slowly. You get a warning before a spasm jerks your aim. Healing works at half strength. Infection spikes hit 30% harder. Treatment works at 60%.” | Describes the aim penalty and keeps the warning and numbers. Check wrapping in the stage label. |
| `data/progression/backgrounds.json:6` | “You spent years keeping people alive, now you have to keep yourself alive.” | “You spent years keeping people alive in the back of an ambulance.” | Fixes a comma splice and uses the existing ambulance biography. |
| Same file, line 13 | “Lifting and packing heavy boxes gives you a craving for loot.” | “You picked orders and packed boxes. You know what’ll fit.” | The warehouse worker has practical experience. Leave the player's motives open. |
| Same file, line 15 | “Living off the land is something you understand, this is essential to survival now.” | “You know how to live off the land.” | Removes the second comma splice and the explanation of why survival matters. |
| Same file, line 16 | “Driving all day and rough sleeps.  You know how to pack and ration.” | “Long drives, little sleep. You know how to pack and ration.” | Fixes the awkward phrase and doubled space. |
| `scripts/ui/progression_ui.gd:24` | “%d to choose. A choice is permanent.” | “Choices left: %d. You can’t undo them.” | Works for one or many. Keep the warning before selection. |

The clinic applies effects immediately in `scripts/ui/hub.gd:604–612`. Scaling and the suppression threshold live in `scripts/core/infection.gd:106–121`. The spasm changes aim in `scripts/player/player_condition.gd:647–671`. **Keep “COUGH IMMINENT”** at `scripts/ui/hud.gd:504–505`. The warning precedes a sound that nearby actors can detect (`scripts/player/player_condition.gd:595–600`). Removing it would also undermine the warning-time modifier. Keep the Office Worker’s email joke and the Scientist’s distance from the outbreak. Their voices already differ.

## Equipment and repeated descriptions

| Batch | Decision |
|---|---|
| General salvage · `data/items.json:3367–3666` | Revise the 271 matching entries by family. “Workshop stock. Hex bolt pack recovered for trade.” → “Pack of hex bolts from a workshop. For trade.” “Computer salvage. CMOS battery recovered for trade.” → “CMOS battery salvaged from a computer. For trade.” Prefer one shared trade label where the item name and category are already visible. Retain that information in standalone guide entries. Check uses per ID before calling anything trade-only. Avoid adding wear, provenance or crafting uses without evidence. |
| Intelligence · `data/items.json:3622–3626` and related entries | Seventeen entries end with “Confers no clearance.” Keep the restriction visible. “Quarantine War command records. Intelligence brokers pay for the provenance. Confers no clearance.” → “Brokers buy these records for where they came from. They grant no clearance.” A shared label could read “Broker item · No clearance”. Preserve the cut-out invoice detail on line 3623. |
| Weapons · `data/items.json:159,269,2822` | Cut “It’s a last resort, not a plan.” The preceding sentence gives the P9’s limits. Replace “It is the most precise rifle in the zone, and every shot is very loud.” with “Accurate and very loud.” The Model 700 and Parallax both have base aimed spread of 0.02. The data does not establish a unique winner across builds. |
| Attachments and armory · `data/attachments.json:32`, `data/armory.json:1658–1780` | Eight descriptions end in “Holds the muzzle down.” Keep consistent language when the same modifier applies. Compare vertical and horizontal effects before using it on another part. Keep the distinction between a folding magnifier and the PARA’s fixed 3× view. |
| Regional finds · `data/whiteout_items.json:5`, `data/badlands_items.json` | Keep the B03 inspection stamp and the dispatch log’s third coach turning south. Each gives the player a detail to connect to a place. Avoid adding the conclusion to the object description. |
| Bunker · `scripts/build/build_caps.gd:11–14,44` | “Crafting itself is not implemented yet.” plus “This machine is installed and recognised…” tells the player twice. Use “Crafting unavailable at this bench.”, “Radio traffic unavailable here.” or “Treatment unavailable here.” once under the existing title and tier. Keep the capability summary in the catalog. Computers open a live service through `scripts/build/build_world.gd:318–322`. Exclude them from this change. |
| Furniture · `data/build/authored/furnishings.json:6` | “Gives you another bay for a vehicle and a place to overhaul, refuel and modify them.” → “Adds one vehicle bay. Overhaul, refuel and modify vehicles here.” Keep the preceding physical description. |

## Raid, objectives and records

* **Extraction** · `scripts/world/extraction_point.gd:59,140–144`. “Extraction inbound — hold the zone (%ds)” → “Extraction inbound. Stay in the zone (%ds)”. “Left the extraction zone — extraction aborted” → “Extraction canceled. Stay in the zone until pickup.” Keep the danger severity, countdown and restart condition. Check the message from a teammate’s perspective before attributing the departure to “you”.
* **Build prompts** · `scripts/build/build_piece.gd:167–178`. “[F] Construction complete: finalize %s” → “[F] Finish building %s”. “[F] Upgrade complete: finish improving %s” → “[F] Finish upgrading %s”. Keep the prefix and the separate inspection path. `scripts/player/player.gd:1218,1266` and `scripts/ui/world_prompt.gd:59` interpret those strings.
* **West JCC** · `scripts/world/badlands/dispatch.gd:14,47–96`. Keep “Extract the papers together or on separate trips.” The filing logic supports both. If the driver's suitcase location is intended as a search challenge, shorten “beside the bed at Mercy” to “at Mercy”. Keep the suitcase, Haven ward crate, document names and separate-trip rule. The current steps already show sites and progress. Leave the clue intact until the intended difficulty is confirmed.
* **Frozen Eidolon** · `scripts/world/zone_eidolon.gd:35–40`. The exit briefing gives away three key locations. Keep the exits, access routes and power requirement. Consider moving the key leads to discovered records on reactivation. `scripts/raid/raid.gd:102–110` marks the map frozen. No change to active play is warranted here.
* **Radio and records** · Keep “Recovery team on the ground. Hold the perimeter.” in `data/radio.json:18`. The team reports status and gives one order. Keep the Overseer’s formal response and the blanket-folding detail in `scripts/world/record.gd:134`. Do not normalize their rhythms or change text tied to recorded audio without comparing the recording.
* **Faction knowledge** · `scripts/field_os/service.gd:49–50` names all three commands and describes multinational Redline teams. The [canon](../../Lore/Last_Haul_Quarantine_War_Canon.md) and [faction reference](../../Lore/JCC_AND_REDLINE.md) distinguish company origins from personnel. No contradiction established. Do not insert private orders or the EIDOS conclusion from `scripts/world/record.gd:54` into opening guide text. The reveal sequence still needs a playthrough.
* **Transport** · Keep the practical vehicle impact description in `data/vehicles.json:789` and explicit unarmed transport capacity in `data/aircraft.json:148`. The two fixed-key Kestrel briefings at `scripts/aircraft/aircraft_hud.gd:11–12` have no other named references in the scripts. Treat them as dormant until shown otherwise. The live engine hint and FIELD OS manual already resolve bindings.

## Coverage and verification

The [source ledger](voice-sources.csv) covers 553 GDScripts, 173 scenes, 38 JSON files and 12 text resources. The [scanner](../../../tools/ui/voice_audit.py) found 15,135 candidate literal occurrences, including 976 JSON descriptions and nine script description literals or fragments. An independent recursive JSON traversal matched every indexed JSON description in order and content. The nine script hits include a dynamically assembled Whiteout entry. Counts describe source occurrences, including duplicates, internal names and inactive content. They cannot establish how many unique strings reach players.

| Description batch | JSON entries |
|---|---:|
| Items, attachments, armory, Whiteout and Badlands | 672 |
| HELIX, traits, perks and backgrounds | 253 |
| Buildables and furnishings | 34 |
| Aircraft and vehicles | 17 |

Run from the repository root with Python 3.10 or newer. Create the local `.tmp` directory first if needed. The second command writes a searchable review sheet with source paths, lines, fields, signals and original literals.

```powershell
py tools/ui/voice_audit.py --summary --output Documentation/UI/usability/voice-sources.csv
py tools/ui/voice_audit.py --output .tmp/voice-review.csv
```

The scanner searches `scripts`, `scenes` and `data`. It skips named debug and editor helpers, architecture catalog data, selected generated plans and prop catalogs, retired items, binary assets and external tools. The signal columns flag trade and clearance templates, development language, consequential decisions, literal key hints and cadence. A match calls for review. A zero gives no editorial approval. Single-line matching can miss multiline prose, constructed labels and text supplied by other assets.

This was a static sweep with contextual review of selected passages. Individual review of every literal, rendered combinations, saved guide entries, controller prompts, audio parity, accessibility scaling and in-game timing remains open. No Godot session or gameplay tests ran. Before applying any batch, compare old and proposed text in the same state, verify placeholders and action labels, and test both outcomes of each decision. Start with canceling and committing a new survivor, extracting then going missing with recovered files, and rebinding visor and scope controls with an existing guide entry.

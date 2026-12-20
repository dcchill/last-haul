# Player experience issue ledger

P0 risks a save, inventory or input loss. P1 obstructs a routine decision. P2 slows recognition or recovery. The review covers the working tree including new content. Each row groups occurrences that share a fix. “Open” means work or evidence is outstanding.

| ID | Severity | Player path and observed problem | Proposed change | Status |
|---|---|---|---|---|
| 01 | P0 | Graphics changes restore hardcoded FIELD OS inputs over the character’s bindings. | Reapply the character map last. | Fixed · shortcut ownership regression test |
| 02 | P1 | Main menu exposes three actions. Context collisions and gamepad buttons are opaque. | Searchable grouped controls and per-action restore with human conflict labels. | Implemented · 78 listed actions. Physical controller check open |
| 03 | P1 | Back leaves windows open or a destructive New Game confirmation armed. | Cancel the innermost action first and disarm on navigation. | Implemented · modal paths reviewed |
| 04 | P1 | Display sliders refuse focus. No scale control for menus or glass. | Focus traversal, scalable desktop and adjustable reading distance. | Implemented · desktop 85–105%, tablet 100–130% |
| 05 | P1 | Pause, build, vehicle, HELIX and interaction displays quote factory keys. | Derive live key legends, distinguish press and hold. | Implemented for action prompts · audit remaining literal gestures |
| 06 | P1 | Incompatible slot drops and weight, footprint or occupancy failures sound alike. | Explain the authoritative rejection and keep rollback. | Implemented · grid, drag and transfer tests |
| 07 | P1 | Searching carried gear or a stash requires inspecting every thumbnail. | Local visual filter with counts, retaining occupied cells. | Implemented · open grids only |
| 08 | P2 | Item examination mixes identity with technical details. | Summary, comparison and optional specifications alongside the model. | Implemented · compare against corresponding worn gear |
| 09 | P1 | Guide index has no practical notes for new players. Long lists lose position. | Searchable field manuals with current inputs, preserving discovered records. | Implemented · nine live manuals, search and record separation |
| 10 | P1 | Tablet app links have no return path. Rebuilds lose scroll. | Bounded app history and list position memory. | Implemented · Back, mouse thumb and memory tests |
| 11 | P2 | Navigation layers rely on color. Exit call requirements are separate. | Text switches and a description of the signal and zone procedure. | Implemented · four regional charts reviewed |
| 12 | P1 | Regional exam hides other injuries and treatment purpose. | Injury rollup, readable exposure and systemic states, effects alongside supplies. | Implemented · live hit, bandage and injured exam |
| 13 | P1 | Repeated warnings stack and routine messages can crowd out critical failures. | Deduplicate within a short window, protect urgent entries. | Implemented · bounded duplicate and priority tests |
| 14 | P1 | Deployment desk scatters gear, destination and exit information. | Consolidate a factual preflight record. | Implemented · desk and loading views |
| 15 | P1 | Disabled shop, clinic and transport actions obscure missing funds or capacity. | Show the deficit where the decision happens. | Implemented for checked actions · full capacity matrix open |
| 16 | P2 | Repeated trades reset long inventories. | Preserve position and query for each counter. | Implemented · filtered purchase checked |
| 17 | P1 | Build management separates upgrade costs from prerequisites and process state. | Include live requirements and applicable service state. | Implemented · real tier three upgrade and management view |
| 18 | P1 | deCay parcel and partial order restrictions unclear. | Expose gate and valid quantity next to the action. | Implemented · local transactions and two-peer raid trade exercised. Remote party review open |
| 19 | P2 | Gunsmith designs and weapon modification choices hide compatibility and outcomes. | Explain compare, load and installation limits, name completed work. | Implemented · tier three comparison and parts review |
| 20 | P1 | Assignment actions do not reflect tracking. Location and completion terms are easy to miss. | Use only visible assignment data, known places and authored field records. | Implemented · assignment fixture and regional providers. Complete quest chains open |
| 21 | P2 | Faction knowledge mixed into the general guide. No universal faction score provider. | Index public records. Keep private content gated. | Implemented for published notes · no new reputation model |
| 22 | P1 | Squad launch unavailable without a reason. | Explain required head count, leadership and readiness. | Implemented · two local raid peers passed. Hardware and larger squads open |
| 23 | P2 | Lost or extracted inventory and file consequences need a clearer distinction. | Clarify settlement from the real outcome. | Implemented · extract, death and MIA |
| 24 | P2 | Creator unavailable traits do not explain conflicts at point of selection. | Surface actual trait constraints. | Implemented · creation and trait tests |
| 25 | P1 | Clinic capture calls a removed refresh method and aborts later review. | Exercise current assay in the review tool. | Fixed · complete capture run |
| 26 | P2 | Regional identity and navigation vary by map. Audit cannot infer legibility from sign count. | Review physical signs, landmarks and discovered chart labels per zone. | Partial · signs in bunker, navigation on four active maps, three frozen maps inspected statically |
| 27 | P1 | Baseline bunker emits shader instance allocation errors. | Isolate rendering impact from interface regressions. | Open · matched baseline and after counts, see validation |
| 28 | P0 | Bulk selling while filtering could include invisible inventory. | Hide bulk sale under a filter, quote the entire eligible set and confirm once. | Fixed · filtered transaction verified |
| 29 | P1 | HR-70 and airframe kit have placeholder geometry and no baked thumbnails. | Make distinct closed packages, generate icons from production models. | Fixed · world, glass and item catalog test |
| 30 | P1 | The clinic name sits behind a pipe, with cream text on pale paint. | Clear the pipe, increase stencil size, restore contrast on the two pale signs. | Implemented · approach and counter captures |
| 31 | P1 | Generic beacon instructions imply a way home in exploration-only Woodlands. | Mirror the existing deployment restriction on both tablet screens. | Fixed · Woodlands capture |
| 32 | P1 | Map lists can offer empty links, reveal gated exits or lose labels in clusters. | Require known coordinates, apply the same site rules to list and map and place labels in spare space. | Implemented · dense chart stress review still open |
| 33 | P2 | A finished workbench still advertises its commissioning fee as due. | Replace it with current services and the parts fee. | Fixed · tier three capture |
| 34 | P1 | Some map, physics, AI and content assertions fail in the broad runner. | Reproduce by suite, distinguish UI failures from other test debt. | Open · see validation for names and limits |
| 35 | P2 | Tablet radio/record and service access vary by site and connection. | Document which records persist, which files require sync and where missing providers leave empty states. | Documented · live multiplayer and long sessions open |

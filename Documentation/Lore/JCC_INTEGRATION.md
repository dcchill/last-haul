# JCC and One Nation · Change log

**December 21, 2026 · Gameplay update**   The [survivor campaign](../Replayability/README.md) now stores first posting, personal investigations, regional standing and a signed outcome in profile v12. Its proposed assignment writing and thresholds remain subject to playtesting. The December 17 audit below records the earlier state. Its combat affiliation migration remains open.

**December 17, 2026 · Canon edition 1.1 · Author spoilers**

The [master canon](Last_Haul_Quarantine_War_Canon.md) remains the historical authority. This revision applies the creator's JCC and Main Campaign Lore Update to the existing project. The earlier Quarantine War integration brief supplies historical context. The [197-entry register](JCC_DECISIONS.md) tracks 16 + 28 + 29 + 34 + 46 + 44 selections separately from the 42 war decisions. Later explicit rulings prevail. Round 7's questionnaire has no blanket approval. The school outpost is outside this revision.

## Audit and changes

Line numbers identify the starting revision `2aa98276`. Local work in shared files was present before this pass.

| Source at audit | Previous treatment → effective rule |
|---|---|
| [Canon](Last_Haul_Quarantine_War_Canon.md) 83–87, 110–126, 179–190 · [timeline](Last_Haul_Master_Timeline.md) 39, 66–75 · [dictionary](Last_Haul_Lore_Dictionary.md) 48–49, 99, 125 | Unspecified regional survivors and an unverified relief coordinator → three active commands and surnames only. Rowan leads East, Reyes leads Central, Harlow leads West. Preserve Voss's orders, Mercer's disappearance, Rourke's uncertainty and the scientists' separate records. |
| [World bible](../last_haul_lore_bible/LAST_HAUL_LORE_BIBLE.md) 13–29, 230, 254, 419 · [setting supplement](../last_haul_lore_bible/LAST_HAUL_SETTING_BIBLE.md) 22–40 | Global collapse, provisional later dates and a scav-only premise → U.S. quarantine, 2033–35 war, autumn 2036 opening. Retain MedTac's Agent and clinical role within Eidolon-led HELIX. EIDOS's later reach remains open. |
| [EDEN](../development/Everglades/Project%20Eden/PROJECT_EDEN_LORE.md) 13, 45–53, 140–148 · [Eidolon](../development/eidolon/lore_dossier.md) 39, 61, 141 · [Whiteout](../Whiteout/README.md) | The complex is ground zero. Ecological restoration was genuine. Distinguish federal seizure, Redline's foreign recovery claim and Western expeditions. [Evidence matrix](EVIDENCE_MATRIX.md#reading-the-records-in-2036) links testimony to regional interests. |
| [Project overview](../../README.md) 8 · [master design](../design/00_MASTER_GAME_DESIGN_BIBLE.md) 8–10, 68 · [play](../design/02_GAMEPLAY_DESIGN.md) 7 · [infection](../design/03_INFECTION_AND_ADAPTATION.md) 7 · [AI](../design/04_INFECTED_ECOLOGY_AND_AI.md) 42 · [zones](../design/05_WORLD_AND_ZONE_DESIGN.md) 7 | Open chronology and infected scav premise → enrolled former scav in New Recruit. Narrative survival and discovery occur during progression. Existing starting medical state stays intact. |
| [HELIX R3.38](../HELIX/TRACE.md) 172 · [co-op R3-16/17](../Coop/decisions.md) 87–88 · [events](../WorldEvents/README.md) 35 | Low-severity neutrality and team provocation reflect older behavior. The [opening relations](JCC_AND_REDLINE.md#opening-relations) make Redline hostile to outsiders regardless of HELIX level. Current builds still use the old logic. |

### Subsequent rulings

- The creator supplied a [flat logo](JCC_Federal_Shield_Flat.png) and an [embroidered patch](JCC_Federal_Shield.png) for the same Federal Shield. The winged star supersedes the earlier flag-on-shield description. Camouflage distinguishes the three commands. The [wartime print guide](../../assets/lore/props/CREDITS.md) distinguishes old relief stationery from faction insignia. JCC personnel receive no experimental Eidolon issue.
- Former friends Rowan and Harlow are hostile. Reyes cooperates with both. She secretly recruits the player because they survive HELIX, develop abilities and retain their judgment. The public elimination policy remains in force.
- Redline is one PMC from Russia and China. Its covert prewar investigation preceded armed entry in December 2034. Operation Severance orders Redline to eradicate the HELIX virus and destroy the JCC across all three regions. Technology recovery is secondary. Its sponsor remains unidentified.
- [Five chains](ONE_NATION.md#five-interlocking-chains) converge on [seven alternate outcomes](ONE_NATION.md#seven-outcomes). Continue play after one earned primary outcome. Neither a favored outcome nor the proposed challenges enter fixed history.

**Still open** are ages, motto, the break's cause and date, how Reyes learns, exact tier and timing, companions, refusal and assignment logistics, later act labels, starting kit, separate bunkers, standing values, gates, final tasks, thresholds and optional rewards. Bastion is only a possible connection. The pacing estimate creates no timer. Washington, national leadership, EIDOS's future actions, Redline's client and the player's unusual stability remain unresolved.

## What changed in play

| Existing surface | Changes and limits |
|---|---|
| [Creator](../../scripts/ui/character_creator.gd) 336, 379 · [FIELD OS](../../scripts/field_os/service.gd) 47–50 | New Recruit heading and former-scav occupation prompt. Field Guide → Reference now has JCC and Redline field notes. No individual allegiance is assigned, inferred or saved. |
| [Records](../../data/lore/evidence.json) 184, 808–809 · [relay print](../../assets/lore/props/relay.png) | Corrected the signature in `qw_exception` on the tablet and rack. Voss remains the issuer of `qw_limit`. Clarified the current Redline intercept `qw_ledger`. No new IDs or discovery rules. [Validation](../../tools/lore/validate_evidence.py) checks ranked references for stray given names. |
| [Radio](../../data/radio.json) 10 · [salvage](../../data/items.json) 3101–3102, 3134–3135, 3140 | The receiver identifies REDLINE PMC. Existing warnings and abort calls describe immediate events. Spoken words, captions, audio files and trigger IDs stay paired. Five descriptions add regional orders, equipment repairs, external support, recovery priorities and an anonymous invoice. No new voice or item stats. |
| [Everglades](../../scripts/world/zone_everglades.gd) 29 · [Woodlands](../../scripts/world/zone_woodlands.gd) 8 · [Whiteout](../../scripts/world/whiteout/manifest.gd) 5 · [Terminal](../../scripts/world/zone_terminal.gd) 21 · [Eidolon](../../scripts/world/zone_eidolon.gd) 19 | Briefs connect current interests to map history. Terminal and Eidolon remain frozen. Woodlands remains exploration only. No destination, geometry, spawn or boss changes. |
| [Borealis dispatch](../../scripts/world/whiteout/archive.gd) 8, 58 · [records](../../scripts/world/record.gd) 49–54 | Only the objective wording for `wo_evidence` changed. The ten dispatch IDs, order, extraction, state labels and actions remain. `wo_observer` and `wo_cost` retain the late evidence. E. Rourke in Facilities is a different signature from Colonel Samuel Rourke. |

## Implementation sequence

These are follow-on tasks. The current text does not add a faction simulation, branch engine, live commanders or playable headquarters.

1. **Character and ownership.** Add the [two-way choice](ONE_NATION.md#act-i--new-recruit) at [creation](../../scripts/ui/character_creator.gd) 6, 275. Define a versioned per-character campaign record with immutable starting affiliation distinct from current allegiance. Review [character serialization](../../scripts/progression/character_progression.gd) 286–301, [profile v10](../../scripts/core/profile.gd) 8, 326–391, [migration](../../scripts/core/save_migration.gd), [co-op manifest](../../scripts/coop/manifest.gd) 9–37 and [journal](../../scripts/coop/journal.gd). Proposed migration leaves older careers unassigned until an explicit choice. Never infer a side from occupation, outfit or host. Test cancel, legacy load, save, death, recovery and mixed-command rejoin. Decide shared-world authority before storing outcomes.
2. **Disposition and recognition.** Separate [baseline relations](JCC_AND_REDLINE.md#opening-relations) from perception, warnings and engagement. Coordinate [raid](../../scripts/raid/raid.gd) 53, 660–709, [native simulation](../../native/src/core/sim.cpp) 20, [bridge](../../native/src/godot/scav_sim.cpp) 199, [legacy scav](../../scripts/ai/scavenger.gd), [events](../../scripts/events/director.gd) 168–213 and [airspace](../../scripts/aircraft/airspace.gd) 183. Preserve the `redline` ID. Map JCC-E, JCC-C and JCC-W explicitly before introducing runtime IDs. Update [native](../../native/tests/core_tests.cpp), [patrol](../../tests/test_redline.gd), [event](../../tests/test_world_events.gd), [HELIX](../../tests/test_helix.gd) and co-op fixtures together. Test hostile low-HELIX contacts without automatic location knowledge, shared alerts, unseen adaptation, delayed reports and nonthreatening civilians.
3. **Knowledge and assignments.** Implement [standing and access](JCC_AND_REDLINE.md#standing-and-access) plus persistent witness evidence. Keep discovery, confirmation and Reyes's private knowledge distinct from [medical progression](../../scripts/helix/helix_progression.gd). Compose campaign work with existing [assignment providers](../../scripts/field_os/service.gd) 55, 384 and [pages](../../scripts/field_os/pages.gd) 727. Preserve [per-player dispatch privacy](../../scripts/coop/intel.gd). Avoid the EIDOS-specific narrative sender for human messages. Test possible discovery out of order, refusals, deaths, redirects and exposure without leaking a reveal to a teammate.
4. **Living regions and outcomes.** Connect [local operations](JCC_AND_REDLINE.md#local-operations) to the event director, supply services, roster and civilian state. Persist one [primary outcome and variations](ONE_NATION.md#after-the-decision) separately from the historical evidence catalogue. Test all seven routes, recoverable setbacks, no double rewards on reload and continued play with altered services, assignments and territory.

## Verification

[New Recruit](captures/jcc_recruit.jpg) · [Occupation](captures/jcc_occupation.jpg) · [JCC contacts](captures/jcc_guide.jpg) · [Redline warning](captures/redline_guide.jpg)

[Approach](captures/jcc_relay_approach.jpg) · [Reading distance](captures/jcc_relay_close.jpg) · [Dusk](captures/jcc_dusk_relay_close.jpg) · [Reyes in FIELD OS](captures/jcc_relay_amendment.jpg)

The first two screens use the production character creator. The reference pages use the FIELD OS test fixture. Both entries fit at 1280 × 720.

The [review scene](../../tools/lore/review.gd) was restricted to the relay with a disposable save and the amendment opened after inspection. Godot 4.7.2, Forward+, Intel Iris Xe, 1280 × 720, VSync off, 30 samples per view. The two orders stay clipped to the same rack above the loose lead. The existing folds, worn paper edges and sign remain visible in the print. The signature needs the tablet at third-person distance. Approach, focus, copy, audio replay/stop and reload of all four local IDs passed by day and at dusk. A first repeat hit a transient missing property in unrelated work. A clean repeat passed without changing that code.

| View | Mean frame ms before → after | Draws | Texture MiB |
|---|---|---|---|
| Approach | 150.11 → 122.42 | 1,757 → 1,757 | 444.3 → 444.3 |
| Nearby | 128.59 → 153.31 | 2,066 → 2,054 | 446.7 → 446.7 |

Setup took 49.65 → 49.32 s. The existing generator reproduced the original atlas byte for byte before the text refresh. The replacement retains its 1024² dimensions, mesh, material and placement. Timing varied with scene activity and concurrent work. No frame-rate improvement or regression can be inferred. Full raid traversal, other weather, packaged builds, hardware audio, performance percentiles and multiplayer playthroughs remain unverified.

### Test results

| Check | Result |
|---|---|
| Editorial cross-check | All 197 IDs in order, all 24 relations, ranks, regional aliases, dates, exact Last Transmission, five chains and seven outcomes checked. Local links and anchors resolved across 27 documents. Markdown tables and `git diff --check` passed. |
| `python tools/lore/validate_evidence.py --self-test` | Final shared catalogue passed (63 entries, 14 negative cases rejected). Initial errors on separate outpost records cleared during concurrent work. Within the original 57 records only the two entries listed above changed. |
| Data and compatibility | Compared IDs, item fields, voice captions, dispatch order, save, migration, co-op manifest and hostility code with the starting revision. Only five item descriptions and one radio sender display name changed in their respective catalogues. |
| Godot import and compile | Relay reimported. All 572 scripts compiled. Sandbox access to editor preferences and the certificate store produced warnings or errors. The first sandboxed profile and co-op runs could not write user data. Reruns used disposable profiles with write access. |
| `tests/test_runner.tscn` via `LH_SUITES` | **7,227 passed** for fieldwork, evidence_reader, field_os, character_creation, profile, profile_migration and inventory. The broader run including redline, world_events and character_progression passed **9,799 of 9,800**. The runs overlap. Navigation precision and edge warnings occurred. |
| Radio and co-op | All 24 checks in `tests/field_radio.tscn` and 110 in `tests/coop/checks.tscn` passed, including dispatch privacy. |
| Asset checks | `tools/lore/props/review.gd` passed 21 assemblies. `tools/assets/check_catalog.py` reported 16 warnings, zero errors. `tests/check_finishes.tscn` reported 22 failures in 26,108 checks, all on unchanged items. |

**Unresolved checks.** The existing extreme-build test caps all multipliers at 2.0 (`tests/test_character_progression.gd` 81). The existing `rare_loot_mult` definition permits 5.0 (`scripts/progression/skill_effects.gd` 121), which the test reached. No balance or test changes were made. The finish failures comprise nine missing sewing maps and thirteen missing wear materials on Redline cap, wrap, gloves, two armor sets, three rigs, pack, helmet, Rook ammunition, HR70 rocket and airframe kit. Optics also logged material UID fallbacks. None of these models or material assignments changed.

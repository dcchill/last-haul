# LAST HAUL — Complete UI visual overhaul
## Codex implementation goal and UI design bible
**Version:** 1.0 | **Decision baseline:** 182 confirmed decisions | **Target:** existing Godot 4 project

## 1. Mission (execute this as a goal)

Transform every player-facing interface in Last Haul into an original, cohesive, production-ready visual experience. The result should feel like a world of real, competing hardware manufacturers and software systems, not a generic tactical game UI with a retro filter. Build an identifiable visual language of industrial diegetic retro-futurism, blending vintage military computing, analog cyberpunk and believable near-future tactical equipment. Aim for dark sophistication, tactile wear, technical density with clarity, excellent interaction feel, and cinematic moments that never slow routine play.

Take broad creative ownership. Do not merely recolor existing panels or place scanlines over the old UI. Explore original compositions, graphic design, hierarchy, icon systems, custom logos, physical device design, lighting, shaders, sound and motion. Use the existing implementation as a behavioral reference, not as a visual template. Work autonomously through the phases, iterating on evidence from actual game screenshots. Do not stop at concept art, a static preview, a component gallery or the first acceptable implementation. Finish functioning screens and validate them in-game.

### Scope and precedence
- The numbered decision register in Section 10 is the authoritative visual design baseline. Preserve all 182 entries; use stable IDs in a traceability report.
- The current repository and already approved FIELD OS/gameplay specifications remain authoritative for mechanics, data, state, saves, controls, balance, networking where present and interactions. Inspect the project and applicable instructions before changing anything. If actual behavior contradicts an approved decision, document it; do not silently discard either.
- This goal authorizes visual and presentation changes plus strictly necessary UI integration/refactoring. It does not authorize new inventory rules, survival simulation, sensor capabilities, combat mechanics, equipment tiers, quests, economies, lore outcomes or interactive power management. Preserve the removal of interactive power management where applicable.
- Round 4 equipment-dependent decisions are visual specifications for existing capabilities or future extension points. Do not pretend a device, data feed or equipment effect exists. Leave unimplemented ones gated and document them for a separate future equipment phase.
- Where selection combinations overlap, use a sensible hierarchy: health bar is minimal with anatomical detail on demand; ammunition display is momentary after checks/reloads rather than permanent; exertion bar and physical cues coexist. Instant wake means the brief refresh is non-blocking. Heavy CRT treatment is device-specific and can be reduced/disabled. EIDOS appearances are rare cosmetic narrative artifacts, not a new active intervention mechanic. Repeated identical selections from Round 6 are consolidated without deleting their meaning.
- Do not create or copy exact UI from another commercial game. Use original assets and licensed fonts/other resources with provenance; never pull unlicensed assets or reference imagery into production. General genre research or reference boards are fine.

## 2. Creative direction and design system

### Design pillars
1. **Useful fictional software:** every primary control has a function; technical markings clarify purpose, identity, state or context. Avoid filler text, fake inaccessible controls, meaningless readouts and gratuitous decoration.
2. **Manufacturer history:** old survivor-maintained FIELD OS, comparatively advanced Eidolon systems, hybrid industrial bunker controllers and obsolete deCay internet technology should not look interchangeable.
3. **Physical credibility:** on-device interface graphics belong to the actual hardware; physical screen boundaries, material wear, emissive response, angle and interaction are coherent. Desktop overlays must also read clearly.
4. **Visual hierarchy first:** reserve highest contrast and largest type for critical actions/current state. Dense supporting detail is secondary. Align comparable fields, use consistent gutters, safe areas, typography scale and selection states.
5. **Responsive by default:** animations, audio and degradation are meaningful; never hinder reading, looting, closing the tablet or urgent actions.
6. **Original graphic identity:** author the Last Haul wordmark and symbol, FIELD OS mark, Eidolon mark and department variations, and distinct subsystem icon families; evaluate recognizability even in grayscale.

### Proposed starting tokens (not additional locked decisions)
Use these as exploration seeds, not rigid final hex values. Adjust based on in-engine contrast and color grading.
| System | Background | Panel | Primary text | Accent | Secondary |
|---|---|---|---|---|---|
| FIELD OS | #141A17 | #29362D | #D7DBD0 | #DEAD55 | #85977E |
| Eidolon | #111820 | #243543 | #E5EDF2 | #8AD5E5 | #497A91 |
| HELIX | #191619 | #41252F | #E8E4E0 | #9E455C | #D88D9E |
| deCay | #161510 | #302B20 | #E3D8B3 | #DEB965 | #837144 |
| Bunker | #1E211F | #424741 | #DBD5C3 | #D87F42 | #83887D |

Use a retro computer display face for major headings, technical monospace for general UI, and device-specific numeral faces. Establish font fallbacks, symbols, localization readiness, optical sizes, line-height, letter spacing, disabled/hover/active/focus/pressed/error states. Open-licensed candidates may be evaluated (e.g., IBM Plex Mono); verify licenses and ship attribution. Start with a 4/8 px spacing system and scale relative to chosen design resolution; validate against actual supported window sizes rather than hardcoding. Create original icons with clear silhouettes and consistent stroke/fill per family. Use category/status icons plus colors (including rarity borders), accessible labels and patterns when appropriate. Make item thumbnails from real game meshes with controlled lighting, alpha or appropriate background, crop and scale; never use generated art instead of accurate item depiction.

### Subsystem art direction
| System | Composition | Surface/motion | Signature |
|---|---|---|---|
| FIELD OS | Central dashboard, dock, persistent app state; field logistics | Olive/amber phosphor, aging digital hardware, mechanical transitions | Reliable old military system extensively modified by survivors |
| Eidolon | Distinct engineering, security and research layouts | Cyan monochrome, restrained scans, precise motion; localized wear | High-budget corporate research and military engineering |
| HELIX | Anatomical branching network and clinical inspection | Clinical white data surfaces within dark UI, reds/purples progress with infection | Eidolon software biologically altered; subtle EIDOS anomalies |
| deCay | Dated e-commerce listings, inbox and search | Late-1990s retro internet graphics, amber accents, believable imperfections | Survivor humor, questionable infrastructure, recognizable seller identities |
| Bunker | CAD, component diagnostics, workshop catalogs and actual controllers | Physical gauges, industrial geometry, mechanical sounds | Different equipment types share coherent facility design |
| Traders | Individual storefronts and dialogue presentations | Brand depends on history and personality | Standard transactions despite distinct storefronts |
| Regional/boss dossiers | Shared briefing framework with authored visual identities | Context-appropriate map imagery, intelligence layers and telemetry | Regional history and recovered gear, not invented facts |

### Motion/audio and rendering standards
Define reusable motion presets (e.g., instant feedback, 100–200 ms quick transition, 200–400 ms panel transition, and longer reserved cinematic transitions as provisional ranges). Use interruptible/reversible animation with input priority and explicit cancellation. Device-specific boot sequences only on cold boot; wake ends promptly. No mandatory loading delay for decoration. Animate with Godot-native animation/tween mechanisms as appropriate to the architecture. Keep overlay distortions scoped to relevant device surfaces; no blanket screen filter. Provide reduced-motion, scanline/distortion effect toggles and quality settings, respecting the existing options and input mappings. Do not expose critical information only through color, motion or audio.

Produce original or appropriately licensed mechanical, electronic, medical, environmental and notification audio with a clear urgency hierarchy, control-specific variations, no excessive looping or repetitive loud cues, and sensible mix levels. Spatial device audio should be intelligible; critical alerts remain clear even if the device is not visible. Integrate with existing audio buses and volume settings. Music is understated, dynamic where existing audio systems permit, and original/licensed.

## 3. Preserve FIELD OS and gameplay

Treat these already-approved FIELD OS interactions as invariants; audit actual project source and preserve any additional confirmed behavior not repeated here.
- Physical medium 8-inch tablet, left hand holding/right hand interacting; mouse cursor on physical screen; focused view with limited peripheral visibility.
- Open approximately 0.5–0.8 s, close approximately 0.3–0.5 s; dedicated close key for emergency dismissal; no sprinting with tablet open. Preserve established DPM, animation, vehicle interaction, input capture and state transitions.
- Spatial grid plus dedicated equipment slots; open player and target inventory side by side when looting containers/bodies. Simple transfers instant; complex actions timed. Slow movement permitted within looting interaction range as approved. Keep all item rules, validation and container capacity unchanged.
- Rotatable 3D item inspection with detailed statistics, dedicated weapon modification screen, consumables selected on tablet then close it and play existing use animation. Quick access remains radial-only; bunker inventory uses same physical tablet.
- Maintain current save/load, inventory identities, item/attachment compatibility, durability values, costs, trader supply/demand, build/craft queues, infection/ability behavior and progression. Do not simulate or fabricate data not provided by real systems.
- Respect bunker weapon holstering, paused infection, room upgrade and storage/building rules, and all extraction/death consequences. Preserve input actions and key remapping or migration compatibility.
- Treat vehicle UI as presentation of existing component, fuel, wear, damage, garage and drive state. No new vehicle controls or vehicle systems.
- Preserve EIDOS as active observer, not a newly interactive quest/god system. Any new narrative text must be consistent with canon and flagged for review.

## 4. Screen-by-screen production brief

For every screen in the source inventory, define intended task, inputs, source of live data, layout hierarchy, loading/empty/error/disabled states, screen resolution and keyboard/controller behavior *where supported*. The screen families below are minimum coverage; audit adds any omitted screens.

| Screen / surface | Required final outcome |
|---|---|
| Main menu | Actual personal quarters at fixed cinematic baseline; camera targets relevant bunker objects on navigation. Asymmetric floating menu, live progression where available, responsive navigation. Conventional loading when entering gameplay. |
| Pause / settings | FIELD OS-style system menu; retro tabbed control panel. Preserve all options, remapping, apply/revert, confirmation dialogs and pause semantics. |
| Tablet shell / launcher | Physical device redesign if beneficial, clear screen readability, home dashboard/terminal overview, dock, simple app names, persistent application state, shortcuts, contextual split view, notifications. |
| Inventory / loot | Equipment silhouette + anatomical equipment labels left, backpack/storage right, industrial container-specific grids, dynamic loot panels, accurate drag/placement previews, rarity borders, rendered thumbs. |
| Inspection / modification | Large interactive model using current meshes; part slots and compatibility from existing data, clear stat changes and errors, manufacturer-specific interfaces on advanced equipment. Do not alter stats or parts. |
| Map | Offline GIS-inspired tactical reconnaissance UI. Pan/zoom, coordinates, current approved layer/marker behavior, accessible legends. Use actual map geometry/data with authored intelligence assets. |
| Map select / raid preparation | Region-specific intelligence dossier, terrain/map visual, objectives, environment/equipment info from game state, actionable deployment controls. |
| Loading | Satellite/map visuals derived from authorized sources or original game-world render, lore dossiers and terminal sequence; never imply fake loading telemetry. |
| In-raid HUD | Minimal permanent health/compass and contextual status clusters; no permanent crosshair or ammo counter; preserve visibility and access to vital information. |
| Quick radial | Industrial segmented design adapting to current eligible inventory; responsive selection and dismissal; preserve radial-only quick access. |
| Physical terminals / device displays | Focused camera interaction as supported, manufacturer > department > device variations, real data and original hardware where needed. Preserve access rules. |
| Extraction / death | Physical extraction signals and contextual acquisition/progress message, correct success transition; contextual death treatment based on actual cause. Correct state activation, skip/continue behavior. |
| Raid results | Interactive expedition dossier, real stats and recovered items, clear progress and next actions; no fabricated statistics. |
| Traders / dialogue | Individual branded storefronts, correct prices and availability; standard buy/sell/barter interactions; in-person vs remote treatments as supported. |
| deCay | Original dated marketplace, listings, seller reputations/history, search and inbox where backed by actual systems. Never invent functional seller mechanics absent from repository; present existing data and gate future features. |
| Quests | Communications inbox and source-specific dossier formats; actual objectives, progress and reward data, update notifications. |
| HELIX | Anatomical/3D hybrid skill tree, clinical cards, progression/stage-dependent appearance and animation; real costs, prerequisites, cooldowns, infection state, descriptions; no balance changes. |
| Bunker build / customization | Tablet catalog plus CAD placement guides, ghost outlines, measurements, valid/invalid states, real resource costs, build/cancel/progress controls and room variants. |
| Crafting | Schematic assembly catalog, ingredient and production controls, real queue/progress and recipes. |
| Garage / vehicle displays | Interactive vehicle preview, component diagrams and status from existing vehicle system; suit age/model. FP dashboard and minimal TP indicators as previously specified. |
| Global UI | Interaction prompts, notifications, warnings, confirmations, error handling, onboarding/tooltips, save/load, overlays, any other discovered screens. |

## 5. Technical implementation strategy (Godot 4)

Adapt to the actual repository instead of inventing node paths or dependencies. Prefer native Godot Controls, containers, Theme resources, reusable scenes, StyleBox/Font resources and signals where compatible with current architecture. For physical screens, use existing viewport/material/input mapping where feasible; retain pointer hit-testing under screen curvature or render distortion. Keep gameplay data authoritative outside UI. Use presentation adapters or view models where necessary; do not duplicate inventory/economy/health state. Keep UI scene lifecycle, signal disconnection, ownership, focus, modality and input capture explicit. Avoid new global singletons unless justified by the architecture.

Suggested reusable primitives: panel frame, technical header, button variants, icon label, dock, tab, modal, context menu, tooltip, status chip, warning, progress indicator, inventory cell/container, equipment slot, detail inspector, stat comparison, data table, application shell, radial segment, waveform/diagram, diegetic viewport wrapper. Themes can specialize these without forcing all subsystems into the same layouts. Prefer data-driven icon/status/theme mappings and a shared notification priority policy. Build component demos for development only; deliver real screen integration.

Performance: cache thumbnails keyed by item/model variant where practical, avoid per-item live 3D viewports in grids, render expensive previews only when visible, avoid constantly animating hidden screens, avoid per-frame rebuilds and unnecessary allocations. Profile actual Godot CPU/GPU frame times, UI open/close and inventory operations before/after under representative raids, bunker and UI stress cases. Test effect quality tiers. Record measured results with methodology and hardware. Do not claim a fixed performance target has been met without data.

Asset pipeline: prefer original vector/raster graphics, bespoke physical hardware meshes/materials and game-generated accurate renders. Keep editable sources and exported production files; choose appropriate texture resolution/mips/filtering for screen type; use consistent import settings and IDs. Make device shaders modular (refresh, phosphor, scanlines, damage, glare, noise) and configurable with clean fallback. Ensure visual effects do not impair legibility or clickable alignment. No external asset services or paid generation required unless authorized; use available tools and original authored assets. Document all licenses and origins.

## 6. Phased execution — continue through completion

### Phase A — Audit and baseline
- Read repository instructions, scenes/scripts, assets, config, current UI and confirmed game documents. Inventory every player-facing screen including modal/error states, debug-vs-production distinction, entry/exit routes, current mechanics, data bindings, input actions, physical screens, fonts, shaders and sound.
- Capture baseline screenshots and functional recordings/notes using representative save states without altering user saves. Run available project checks/tests. Record existing failures separately.
- Create traceability matrix mapping R1.01–R6.49 to screen, component, test and status. Define migration approach per screen with risk and rollback. Identify future mechanics and absent data explicitly.

### Phase B — Concept exploration and art direction lock
- Develop multiple genuinely different original layout concepts for representative FIELD OS inventory, HUD, main menu and HELIX; vary silhouette, hierarchy, navigation and graphical language, not simply palette.
- Evaluate at real game resolution and on physical tablet. Score coherence, originality, clarity, interaction speed, diegetic credibility, accessibility, implementation feasibility and performance. Select strongest concepts; document rationale and retain alternatives. Create an original logo/icon/font/color/motion board including all subsystems.
- Establish art direction through the selected prototypes, not by freezing every pixel in advance. Continue without waiting for routine approvals; request user input only for a real unresolved scope/mechanic/canon conflict or unavailable required asset.

### Phase C — Foundation and vertical slice
- Build shared themes, primitives, original assets, motion/audio libraries, screen shader effects, viewport wrappers, settings and presentation adapters. Preserve behavior in a small working slice: physical FIELD OS launch, dashboard, inventory/looting, inspection and close plus contextual HUD.
- Test slice with real items, invalid operations and rapid input; capture high-fidelity screenshots. Iterate before spreading weak patterns to other screens. Feature flags/staged replacement where appropriate.

### Phase D — Core screen migration
- Complete tablet apps, player HUD, quick access, physical prompts, equipment inspector, map, pause/settings, main menu, raid deployment/loading, extraction/death/results.
- Integrate real game state and test state changes, persistence, timers and modal/input behavior. Keep old paths until replacement verified; remove obsolete visuals carefully only after callers migrated. No regressions.

### Phase E — Specialized ecosystem and hardware
- Build Eidolon, HELIX, deCay, traders, quests, bunker build/craft, garage, facility terminals and other audited screen families with their distinct identities. Hardware redesign only where improves presentation without changing dimensions/interaction semantics unexpectedly; verify animations, hand grip, camera, screen UVs, collision and usability.
- Create original illustrations, diagrams, logos, context-specific icons, item renders, audio and environment-consistent detail. Reuse proven primitives but do not apply identical generic layouts.

### Phase F — Polish, optimization, verification
- Review every screen in actual game at supported aspect ratios and representative resolutions (suggest 720p, 1080p, 1440p, 4K and ultrawide if supported; physical tablet at its rendered size). Inspect states: low resources, empty/full inventory, long labels, disabled actions, warnings, rare items, low health/infection, damaged devices if existing.
- Correct clipped/wrapped/overlapping elements, awkward cursor positions, contrast, inconsistent iconography, unreadable small text and misleading cues. Test with reduced motion, CRT off, high/low effects, keyboard shortcuts and gamepad only if established.
- Run existing test suite, project import/parse checks, automated tests where feasible and interactive smoke tests. Compare gameplay outcomes to baseline. Profile performance and tune as needed. Revisit concept scores and improve weak screens; do not accept placeholder quality.
- Deliver final in-engine screenshots and targeted before/after comparisons, change log, migration notes, asset provenance, tests/results, performance measurements and 182-decision traceability report. Explicitly disclose any untested screens and blockers. Do not mark blocked requirements done.

### Phase G — Future expansion backlog only (not authorized implementation)
Prepare capability interfaces and graceful hidden/disabled defaults for potential wearable tiers, different watch capabilities, advanced helmet/eyewear overlays, advanced-weapon electronic displays, equipment-gated navigation/highlights/enemy/impact info, new malfunction state or sensor data, and any other not-yet-existing systems. If a feature already exists, present it accurately. If absent, document dependencies, likely data and integration points; do not add mechanics, simulate behavior or expose broken controls. Separate later implementation phase requires explicit authorization.

## 7. Acceptance and regression checklist

Completion requires every applicable decision mapped to evidence or transparently marked future, blocked or untested. Do not count planned work as implemented.
- [ ] Every production screen inventoried and redesigned, or explicitly justified as unchanged.
- [ ] Original recognizable brand and subsystem layouts; no exact commercial UI reproduction or unlicensed assets.
- [ ] Complete real data flows; no placeholder text, debug numbers, fictitious telemetry, fake controls or static mockups shipped.
- [ ] Fully usable physical FIELD OS; correct camera, hands, cursor mapping, opening/closing, movement constraints, menu shortcuts and persistent app behavior.
- [ ] Regression tests for inventory transfer/capacity/rotation (if supported), equipment compatibility, consumables, quick radial, looting distance, storage, quests, trader transactions, crafting/build queues, garage, extraction/death, save/load, HELIX, settings, keybinding and modal dismissal as applicable.
- [ ] Consistent focus, hover, disabled, pressed, loading, errors, empty and overflow states. Input remains responsive during animations; safe emergency close works.
- [ ] Critical data visible without relying exclusively on color/audio; readable at gameplay scale. Effects can be reduced or disabled as specified.
- [ ] No unintentional clipping, stretching, unreadable tiny type or world-space pointer offset; screenshots inspected and issues fixed.
- [ ] Actual frame-time/memory baseline comparison, scalable shader tiers and no observed noticeable gameplay regression on tested hardware; report limits.
- [ ] Existing gameplay behavior and save compatibility preserved; no new mechanics introduced without approval.
- [ ] All 182 entries reviewed and traceable; evidence-linked issue list and future expansion backlog delivered.

## 8. Working rules and definition of done

Maintain a living implementation log and checkpoint work in reviewable commits if the repo workflow permits; preserve existing user changes and do not delete unrelated files, overwrite saves or perform destructive Git operations. Prefer straightforward changes that integrate with established architecture. Do not spend the entire task on plans, exhaustive theoretical design, or asset generation unrelated to actual screens. Use screenshot comparisons as a quality loop: implement → run → inspect → correct → repeat. If the runtime or project cannot be accessed, report the limitation honestly instead of claiming completion.

Suggested repo deliverables (adapt paths to existing conventions): design bible, screen audit/traceability, reusable UI scene/theme resources, original source/export assets, motion/audio preset documentation, automated regression tests, screenshot/evidence folder, asset license register, migration notes and future equipment backlog. Finish with a concise report of what changed, what was actually tested, measurable performance, remaining limitations and any decisions requiring user review.

## 9. Decision reconciliation notes

The register is a faithful normalized representation of the user's six confirmation messages. The repeated selections in Round 6 entries 2 and 4 were deduplicated; the 49 decision rows remain intact. Section 2 hex values, timing ranges, test sizes and suggested component architecture are implementation proposals, not additional locked user decisions. Keep existing gameplay behavior authoritative where ambiguous; specifically treat Round 4 equipment-gated features as future-facing if not already supported. Do not interpret "only through physical weapon checks" as forbidding the separately approved temporary reload indicator. Treat "breathing and movement feedback only" as non-persistent physiological feedback with the separately approved exertion bar. These reconciliations prevent contradictory UI visibility rules without changing the intended behaviors.

# 10. Confirmed decision register — all 182 decisions

## Round 1 — Core identity (12 decisions)

- **R1.01 / 001:** Primary aesthetic: Military retro-futurism (utilitarian vintage technology), near-future tactical realism (sophisticated military equipment), and analog cyberpunk (CRTs, cyberdecks, outdated technology).
- **R1.02 / 002:** Atmosphere: Dark but sophisticated; worn and lived-in.
- **R1.03 / 003:** Technology era: Varies by manufacturer.
- **R1.04 / 004:** Geometry: Asymmetrical technical layouts and angled industrial panels.
- **R1.05 / 005:** Complexity: Balanced readability and detail with an extremely detailed fictional operating system.
- **R1.06 / 006:** Color: Muted colors with strong functional accents; distinct subsystem palettes.
- **R1.07 / 007:** Textures: Device-specific textures, heavy CRT and scanline effects where appropriate.
- **R1.08 / 008:** Realism: Believable software combined with cinematic presentation.
- **R1.09 / 009:** Branding: Shared design foundation with distinct subsystem branding.
- **R1.10 / 010:** Diegesis: Hybrid depending on function.
- **R1.11 / 011:** Intensity: Atmospheric with occasional dramatic effects; highly cinematic and animated.
- **R1.12 / 012:** Creative direction: Broad creative freedom within the overall aesthetic.

## Round 2 — Typography, color and iconography (18 decisions)

- **R2.01 / 013:** Heading typography: Retro computer typography.
- **R2.02 / 014:** General typography: Technical monospace.
- **R2.03 / 015:** Numerals: Device-specific numerical typography.
- **R2.04 / 016:** Capitalization: Uppercase headings; sentence-case descriptions.
- **R2.05 / 017:** Backgrounds: Subsystem-specific dark backgrounds.
- **R2.06 / 018:** FIELD OS: Olive green with amber highlights.
- **R2.07 / 019:** Eidolon: Mostly monochromatic with cyan highlights.
- **R2.08 / 020:** HELIX: Clinical white corrupted by reds and purples; dynamically changes with infection.
- **R2.09 / 021:** Status: Muted conventional status colors combined with symbols and patterns.
- **R2.10 / 022:** Rarity: Traditional colored rarity borders.
- **R2.11 / 023:** Icons: Mixed styles based on device and subsystem.
- **R2.12 / 024:** Item imagery: 3D renders supplemented with technical overlays.
- **R2.13 / 025:** Controls: Context-specific button and interaction designs.
- **R2.14 / 026:** Separators: Layered combinations depending on importance.
- **R2.15 / 027:** Technical details: Serial numbers, equipment identification, grid lines, coordinates, calibration marks, and dense technical detail where purposeful.
- **R2.16 / 028:** Opacity: Device-specific.
- **R2.17 / 029:** Shading: Subtle material shading and context-dependent lighting and glow.
- **R2.18 / 030:** Last Haul logo: Custom industrial condensed wordmark with custom symbol.

## Round 3 — Screen layout and navigation (30 decisions)

- **R3.01 / 031:** Main menu camera: Fixed cinematic view of personal quarters; moves toward relevant bunker objects on menu selection.
- **R3.02 / 032:** Main menu navigation: Asymmetrical floating interface.
- **R3.03 / 033:** Gameplay transition: Conventional loading transition.
- **R3.04 / 034:** Pause menu: Dedicated FIELD OS-style system menu.
- **R3.05 / 035:** Settings: Retro OS control panel with tabbed technical configuration.
- **R3.06 / 036:** OS architecture: Central dashboard with application launcher.
- **R3.07 / 037:** Navigation: Bottom application dock, dedicated home launcher, keyboard shortcuts alongside graphical navigation.
- **R3.08 / 038:** Home: Operational dashboard with shortcuts and terminal-style overview.
- **R3.09 / 039:** Multitasking: Switch between persistent applications; context-specific split-screen.
- **R3.10 / 040:** Notifications: Combination based on urgency.
- **R3.11 / 041:** Boot: Full boot only on powering on; instant wake thereafter.
- **R3.12 / 042:** Inventory: Character equipment left, backpack/storage right; reconfigurable context-sensitive layouts.
- **R3.13 / 043:** Equipment visualization: Traditional equipment slot silhouette plus technical anatomical equipment diagram.
- **R3.14 / 044:** Item information: Quick tooltips plus detailed inspection.
- **R3.15 / 045:** Inventory grid: Subtle grid, industrial container borders; markings/layout vary by container type.
- **R3.16 / 046:** Looting: Equal side-by-side panels, adapting panel size to container capacity.
- **R3.17 / 047:** Weapon modification: Hybrid engineering dashboard and interactive 3D preview.
- **R3.18 / 048:** Item movement: Context-sensitive animation with clear placement previews.
- **R3.19 / 049:** Map selection: Intelligence workstation combining maps and dossiers.
- **R3.20 / 050:** Preparation: Combined equipment, mission and environmental briefing.
- **R3.21 / 051:** Loading: Satellite imagery and regional intelligence, retro terminal deployment sequence, rotating lore and intelligence dossiers.
- **R3.22 / 052:** Extraction success: Confirmation plus arrival transition.
- **R3.23 / 053:** Death: Different presentations depending on cause of death.
- **R3.24 / 054:** Raid results: Interactive expedition dossier with statistics and recovered items.
- **R3.25 / 055:** Traders: Individual storefronts with standardized trading controls.
- **R3.26 / 056:** deCay: Hybrid marketplace with listings, messages, search, and outdated e-commerce software.
- **R3.27 / 057:** Quests: Communications inbox plus mission dossiers.
- **R3.28 / 058:** Construction: Tablet catalog plus CAD-inspired placement interface.
- **R3.29 / 059:** Crafting: Schematic catalog plus production controls.
- **R3.30 / 060:** Garage: 3D inspection plus component diagnostics.

## Round 4 — HUD and diegetic interfaces (32 decisions)

- **R4.01 / 061:** Default HUD: Extremely minimal persistent HUD.
- **R4.02 / 062:** Placement: Compact clusters near edges, context-sensitive placement, and world-space indicators where possible.
- **R4.03 / 063:** Crosshair: No permanent crosshair.
- **R4.04 / 064:** Ammunition: Physical weapon checks and temporary display after reloads/checks.
- **R4.05 / 065:** Stamina: Bar appears only during exertion; breathing and movement feedback provide additional cues.
- **R4.06 / 066:** Health: Anatomical injury diagram, traditional health bar, physical symptoms/contextual warnings, detailed medical data in FIELD OS.
- **R4.07 / 067:** Hunger/thirst: Warnings when important, physical sound/animation cues, details in FIELD OS.
- **R4.08 / 068:** Temperature: Physical watch or sensor, environmental symptoms/peripheral effects, FIELD OS thermal details.
- **R4.09 / 069:** Compass: Persistent minimal compass.
- **R4.10 / 070:** Waypoints: Map markers only by default; world-space markers on compatible equipment.
- **R4.11 / 071:** Interaction prompts: Icons with action labels.
- **R4.12 / 072:** Loot highlights: Small contextual marker; highlighting only with compatible equipment or HELIX abilities.
- **R4.13 / 073:** Extraction: Physical signals and contextual indicators plus FIELD OS signal-acquisition message.
- **R4.14 / 074:** Quests: FIELD OS details and temporary notification when objective changes.
- **R4.15 / 075:** Wearables [future equipment]: Several tiers of wearable devices with differing capabilities.
- **R4.16 / 076:** Watches [future equipment]: Functionality depends on model.
- **R4.17 / 077:** Helmet/eyewear [future equipment]: Equipment-specific optics, limited advanced tactical info, specialized experimental Eidolon overlays.
- **R4.18 / 078:** Terminals: Physical screens with focused camera interaction; device-specific interaction models.
- **R4.19 / 079:** Weapon displays [future equipment]: Functional electronic displays on advanced weapons; manufacturer-specific UI.
- **R4.20 / 080:** Vehicle dashboards: Different by vehicle age/model.
- **R4.21 / 081:** Equipment damage: Physical scratches and damage, electronic visual faults, contextual malfunction warnings (use existing condition data).
- **R4.22 / 082:** Damage direction: Subtle directional screen effects; equipment/HELIX-dependent information.
- **R4.23 / 083:** Low health: Combined effects scaling with severity.
- **R4.24 / 084:** Bleeding: Combined effects with injury-dependent intensity.
- **R4.25 / 085:** Infection: Progressive effects by severity, visual distortion and abnormal color shifts.
- **R4.26 / 086:** Ability activation: Biological feedback plus contextual indicators, traditional ability icons and cooldowns.
- **R4.27 / 087:** Ability recovery: Temporary cooldown indicators, physical recovery symptoms, FIELD OS details.
- **R4.28 / 088:** Enemy info: No default health bars/nameplates; advanced equipment and relevant HELIX abilities may reveal information.
- **R4.29 / 089:** Hit feedback: Audio and enemy reactions only by default; equipment-dependent impact confirmation.
- **R4.30 / 090:** Quick-access: Industrial segmented radial layout adapting to available equipment.
- **R4.31 / 091:** HUD motion: Varies by urgency.
- **R4.32 / 092:** Effects: Scale intensity with severity while preserving visibility.

## Round 5 — Animation and audio (41 decisions)

- **R5.01 / 093:** Motion personality: Different for each subsystem.
- **R5.02 / 094:** Normal transition speed: Application/context-dependent.
- **R5.03 / 095:** Transition style: Subsystem-specific combinations.
- **R5.04 / 096:** Major menus: Quick technical initialization plus cinematic transitions linked to environment.
- **R5.05 / 097:** Easing: Device-specific curves.
- **R5.06 / 098:** Frequent interactions: Minimal motion and contextual animation priority.
- **R5.07 / 099:** Buttons: Context-specific feedback.
- **R5.08 / 100:** Panel motion: Mix based on subsystem and screen importance.
- **R5.09 / 101:** Cold boot: Authentic command-line hardware initialization, animated manufacturer logo, multi-stage hardware/system diagnostics.
- **R5.10 / 102:** Wake: Quick screen refresh animation.
- **R5.11 / 103:** CRT scanlines: Device-dependent intensity and animation during transitions.
- **R5.12 / 104:** Refresh: Device-specific behavior.
- **R5.13 / 105:** Curvature: Subtle barrel distortion on analog screens only on physical older monitors.
- **R5.14 / 106:** Ghosting: Subtle phosphor persistence, increases with device damage.
- **R5.15 / 107:** Errors: Progressive temporary distortion by malfunction severity.
- **R5.16 / 108:** Background activity: Depends on current application.
- **R5.17 / 109:** HUD appearance: Effects depend on urgency and information type.
- **R5.18 / 110:** Critical alerts: Escalating visual/audio stages.
- **R5.19 / 111:** Warning persistence: Depends on urgency and acknowledgment.
- **R5.20 / 112:** Interference: Environmental conditions and equipment condition.
- **R5.21 / 113:** HELIX corruption: Progressive combination based on infection.
- **R5.22 / 114:** HELIX ability animation: Unique visual and physiological feedback.
- **R5.23 / 115:** Death/extraction: Context-specific sequences.
- **R5.24 / 116:** Sound palette: Mixed electronic and mechanical.
- **R5.25 / 117:** Button sound: Varies by control type.
- **R5.26 / 118:** Launch sound: Unique short sound per application family.
- **R5.27 / 119:** Item movement sounds: Physical inventory sounds and electronic confirmation.
- **R5.28 / 120:** Errors: Sounds vary by severity and subsystem.
- **R5.29 / 121:** Notifications: Combined severity and subsystem-specific audio identities.
- **R5.30 / 122:** FIELD OS ambience: Context-dependent device activity.
- **R5.31 / 123:** Spatial audio: Hybrid spatial device audio and clear critical alerts.
- **R5.32 / 124:** Sound variation: Multiple versions of common sounds; context-dependent device/condition variations.
- **R5.33 / 125:** Eidolon motion: Precision with restrained scanning.
- **R5.34 / 126:** HELIX sound: Clinical sounds gradually corrupted by organic textures.
- **R5.35 / 127:** deCay motion/audio: Retro internet aesthetic with subtle imperfections.
- **R5.36 / 128:** Bunker sound: Different physical sounds for different facility equipment.
- **R5.37 / 129:** Menu soundscape: Dynamic environment and understated music.
- **R5.38 / 130:** Responsiveness: Most interactions immediately responsive; animations interruptible and reversible.
- **R5.39 / 131:** Accessibility: Effect toggles and reduced-motion mode.
- **R5.40 / 132:** Performance: Strict lightweight effects without noticeable gameplay impact; scalable expensive effects.
- **R5.41 / 133:** Workflow: Shared framework with specialized animation presets and creative freedom.

## Round 6 — Subsystem identities and scope (49 decisions)

- **R6.01 / 134:** FIELD OS origin: Discontinued military software maintained by survivors, extensively third-party modified.
- **R6.02 / 135:** Personality: Rugged utility and aging technology; obsolete but surprisingly capable.
- **R6.03 / 136:** Brand: Custom military-inspired symbol and wordmark; startup branding with subtle persistent identification.
- **R6.04 / 137:** Application names: Plain functional names such as Inventory and Map.
- **R6.05 / 138:** Icons: Mix industrial pictograms and retro computer icons.
- **R6.06 / 139:** Atmosphere: Reliable foundation with visible historical inconsistencies.
- **R6.07 / 140:** Inventory identity: Field logistics hybrid with engineering inspection tools.
- **R6.08 / 141:** Navigation identity: Offline GIS and tactical reconnaissance hybrid.
- **R6.09 / 142:** Eidolon identity: Hybrid research and military technology corporation.
- **R6.10 / 143:** Eidolon logo: Corporate symbol and wordmark with department variations.
- **R6.11 / 144:** Eidolon layouts: Distinct compositions for research, security and equipment.
- **R6.12 / 145:** Departments: Distinct layouts, identifiers and technical terminology.
- **R6.13 / 146:** Security: Combined monitoring and operational control.
- **R6.14 / 147:** Experimental weapons: Weapon-specific proprietary interfaces.
- **R6.15 / 148:** Deterioration: Matches condition of each facility/device.
- **R6.16 / 149:** HELIX origin: Eidolon diagnostic software altered by HELIX itself.
- **R6.17 / 150:** Anatomy: Hybrid diagrams, scans and 3D visualization.
- **R6.18 / 151:** Skill tree: Anatomical network plus detailed clinical inspection panels.
- **R6.19 / 152:** Progression: Infection stages and visible anatomical changes.
- **R6.20 / 153:** Corruption: Progressive combination of distorted typography/diagnostics, organic edge growth and abnormal biological structures replacing clean graphics.
- **R6.21 / 154:** Terminology: Clinical descriptions grow unsettling; readable descriptions with optional deeper research.
- **R6.22 / 155:** Ability presentation: Biological visualization plus functional ability information.
- **R6.23 / 156:** EIDOS: Rare unexplained diagnostic artifacts, subtle observer messages and anomalous telemetry.
- **R6.24 / 157:** deCay technology: Hybrid outdated internet technology, especially late-1990s internet.
- **R6.25 / 158:** Personality: Suspicious infrastructure and survivor humor.
- **R6.26 / 159:** Listings: Outdated e-commerce cards with detailed information.
- **R6.27 / 160:** Seller identities: Usernames, reputation, listing history.
- **R6.28 / 161:** Imperfections: Believable without impaired usability.
- **R6.29 / 162:** Communication: Hybrid inbox and transaction message threads.
- **R6.30 / 163:** Bunker OS: Shared management framework with device-specific applications.
- **R6.31 / 164:** Construction: Hybrid CAD and facility construction software.
- **R6.32 / 165:** Placement: Ghost models with CAD-style guides and measurements.
- **R6.33 / 166:** Crafting: Hybrid production management and technical assembly software.
- **R6.34 / 167:** Garage: Hybrid 3D diagnostic workstation and component management.
- **R6.35 / 168:** Facility management: Mixed analog hardware and industrial software.
- **R6.36 / 169:** Personal room: Shared construction foundation with more personal catalog presentation.
- **R6.37 / 170:** Traders: Individualized storefronts with standardized transactions.
- **R6.38 / 171:** Trader brand: Mix based on trader background.
- **R6.39 / 172:** Conversation: Presentation depends on in-person or remote.
- **R6.40 / 173:** Quest dossiers: Format depends on source.
- **R6.41 / 174:** Map identity: Unique intelligence dossiers within shared briefing framework.
- **R6.42 / 175:** Bosses: Encounter dossiers and recovered equipment identities.
- **R6.43 / 176:** Terminals: Nested manufacturer, department and device-specific design.
- **R6.44 / 177:** Concept exploration: Broad creative exploration evaluated against design bible.
- **R6.45 / 178:** Replacement: Rebuild visual components and compositions from scratch when beneficial; choose strategy per screen and preserve gameplay logic.
- **R6.46 / 179:** Assets: Full original asset creation wherever it improves identity.
- **R6.47 / 180:** Hardware: Redesign physical devices when necessary, preserving interaction mechanics.
- **R6.48 / 181:** Quality: Production-ready originality, usability and technical polish.
- **R6.49 / 182:** Future mechanics: Prepare extensible UI support without implementing new equipment systems; separate later phase.


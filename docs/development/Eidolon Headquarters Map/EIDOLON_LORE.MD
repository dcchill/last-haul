# MASTER PRODUCTION GOAL: EIDOLON
## Last Haul — Autonomous Multi-Agent Map Development

**Engine:** Godot  
**Project:** Last Haul  
**Map:** Eidolon  
**Project directory:** `C:\Users\dsmar\Documents\last-haul`  
**Development references:** `C:\Users\dsmar\Documents\last-haul\docs\development`

---

# 1. MISSION

You are responsible for designing, building, integrating, testing, and polishing the complete Eidolon map for Last Haul.

Operate as an autonomous multi-agent development team through OpenCode, with Claude Code used exclusively for custom 3D asset creation.

Your objective is to deliver a complete, playable, atmospheric extraction-survival map.

You are responsible for the final result, not simply delegating tasks.

The map must:
- Follow the supplied map layouts.
- Preserve the established lore.
- Have distinctive geography and architecture.
- Support tactical combat and exploration.
- Include meaningful loot progression.
- Integrate with existing Last Haul gameplay systems.
- Be fully traversable.
- Be visually polished and technically optimized.

**The supplied Eidolon HQ diagrams are authoritative design references. Do not replace their layouts with an independently invented interpretation.**

# 2. AUTHORITATIVE MAP REFERENCES

Two specific images define the headquarters layout.

1. `headquarters_plan.png` — Eidolon HQ surface.
2. `headquarters_underground_plan.png` — Eidolon HQ underground substructure.

These are separate but connected parts of the same headquarters location.

**The underground facility has exactly ONE underground level. It is not a multi-level basement or bunker.**

Do not add a second basement, additional underground floors, or invented subterranean complexes.

The surface and underground diagrams must both be inspected and understood before implementing the headquarters.

## 2.1 Visual Reference Agent

ERNIE 5.5 Flash is text-oriented and must not be expected to visually interpret image files.

Use:

`nvidia/nemotron-3.5-super-vl:free`

This is the dedicated vision agent.

It must receive the actual image inputs, not just filenames or descriptions.

Required process:

1. ERNIE identifies the relevant images.
2. ERNIE delegates visual inspection to Nemotron Super VL.
3. The vision agent receives the actual image data through a multimodal request.
4. It analyzes each image individually.
5. It writes a detailed report of the layouts.
6. ERNIE uses those reports to direct implementation.

Verify that OpenCode can actually transmit local images to the vision model.

Test image transmission before relying on it.

If the vision model cannot receive images through the configured OpenCode workflow, troubleshoot or establish another verified free vision-capable workflow.

Do not ask the user to describe images that the configured agents should be able to inspect.

## 2.2 Surface Plan Interpretation

The surface headquarters layout contains the following major areas:

- Corporate HQ.
- Parking garage.
- R&D / Prototype buildings.
- Security Operations / Ramp Bay.
- Skybridge.
- Courtyards.
- Dense tree barriers.
- Open fields.
- Road and vehicle patrol route.
- Water.
- Multiple extraction locations.
- Underground access points.

Preserve the relative arrangement and relationships shown in the reference.

## 2.3 Underground Plan Interpretation

The underground substructure contains:

- Large central AI core / server room / data library.
- Cooling room.
- Garage / Depot.
- Security room.
- Security cache.
- East service run.
- Bottom lane.
- Stair entry from the garage.
- Road ramp entrance.
- Crawlway flank route.
- Solid unused block intended for a possible testing room.

Preserve the intended relationships and access routes.

The solid unused block is not automatically a completed room. It is a designated area to evaluate for a possible locked prototype testing room.

Do not invent additional underground floors.

---

# 3. MODEL ARCHITECTURE AND COST RESTRICTIONS

## 3.1 Core Cost Rule

**All development work must use free OpenRouter models, except actual custom 3D asset creation through Claude Code running Sonnet.**

No paid OpenRouter models.

No silent paid fallbacks.

Verify model availability and pricing before beginning.

## 3.2 Primary Orchestrator — ERNIE

Model:

`baidu/ernie-5.5-flash-preview:free`

ERNIE is the primary project director.

Responsibilities:
- Project planning.
- Task delegation.
- Dependency management.
- Agent coordination.
- Progress tracking.
- Design decisions.
- Reviewing implementation reports.
- Managing production milestones.
- Enforcing cost restrictions.
- Approving milestone completion.

ERNIE is not responsible for directly interpreting images.

It receives written visual analysis from the dedicated vision agent.

ERNIE retains overall project authority.

## 3.3 Primary Coding Worker — Flint

Model:

`recursive/flint-v1.1:free`

Responsibilities:
- Godot development.
- GDScript.
- Scene construction.
- Procedural terrain.
- Building systems.
- Navigation.
- Integration.
- Bug fixing.
- Automated tests.

## 3.4 Planning and Reasoning — Nemotron Ultra

Model:

`nvidia/nemotron-3-ultra-550b-a55b:free`

Responsibilities:
- Complex architecture.
- Map design reviews.
- Technical reasoning.
- Independent design evaluation.
- Difficult problem solving.
- Reviewing major decisions.

ERNIE retains final authority.

## 3.5 Visual QA — Nemotron Super VL

Model:

`nvidia/nemotron-3.5-super-vl:free`

Responsibilities:
- Inspect reference images.
- Interpret floor plans.
- Analyze screenshots.
- Review building layouts.
- Compare implementation with references.
- Identify visual defects.
- Review environmental composition.
- Provide actionable corrections.

This agent must receive actual images.

## 3.6 Secondary Development — Gemma

Model:

`google/gemma-4-31b-it:free`

Responsibilities:
- Code review.
- Documentation.
- Small development tasks.
- Test generation.
- Secondary implementation support.

## 3.7 Dedicated 3D Asset Creation — Claude Code / Sonnet

Claude Code running Sonnet is the only authorized paid exception.

It is exclusively responsible for actual custom 3D asset creation.

Permitted:
- Architectural models.
- Environmental props.
- Equipment.
- Machinery.
- Loot containers.
- Weapons.
- Furniture.
- Retopology.
- UVs.
- Textures.
- Game-ready model optimization.

Not permitted:
- Map design.
- Level design.
- Godot programming.
- Terrain scripting.
- General documentation.
- Research.
- Screenshot analysis.
- Testing.
- Scene integration.
- Collision configuration.
- LOD configuration.
- General project management.

Free agents prepare asset specifications and integrate the completed models.

## 3.8 Model Verification

Verify:
- Exact model IDs.
- Free pricing.
- Endpoint availability.
- Tool-calling support.
- Image-input support where required.

If a model becomes paid or unavailable, find a verified free alternative.

Never silently use a paid model.

Maintain `model_usage.md`.

---

# 4. EIDOLON HEADQUARTERS — DESIGN REQUIREMENTS

The headquarters is a major high-value location within Eidolon.

It consists of a surface corporate campus and exactly one underground substructure level.

The surface is comparatively lower-risk and focused on key hunting and preparation.

The real high-value reward is underground.

The headquarters must communicate the contrast between a seemingly accessible corporate campus and a dangerous underground facility containing the live AI core.

Preserve this gameplay identity.

## 4.1 Surface Headquarters

The surface layout is defined by `headquarters_plan.png`.

### Corporate HQ — Tier 2

Position: Central-west portion of the headquarters campus.

Purpose:
- Corporate headquarters.
- Boardroom.
- Offices.
- Evacuation notes.
- Security cache key.

Important features:
- Boardroom on the top floor.
- Security cache key must be discoverable here.
- Offices contain evacuation notes.
- The building should feel like a corporate headquarters rather than a generic office block.

The boardroom key is important to the underground security cache.

### Parking Garage — Tier 1

Position: Northeast portion of the campus.

Purpose:
- Lower-risk loot.
- Vehicles.
- Scrap.
- Fast loot opportunities.
- Access to the underground stair entry.

Important features:
- Vehicle remains.
- Garage infrastructure.
- Loot opportunities.
- Stair entry leading to the underground facility.

This is an important early-access area.

### R&D / Prototype — Tier 3

Position: Eastern portion of the campus.

Purpose:
- High-risk research location.
- Experimental technology.
- Valuable loot.
- Dangerous security presence.

Important features:
- Destroyed platforms.
- Observation glass.
- Patrol bots.
- Armed survivors.
- Experimental research environment.

The R&D area should feel damaged and dangerous.

### Skybridge

The skybridge connects Corporate HQ and R&D.

Important features:
- Elevated traversal.
- Exposure to enemy observation.
- Sniper nest opportunity.
- Tactical sightlines over the road.
- Strong visual landmark.

It must be an actual traversable connection, not merely decorative geometry.

### Security Operations / Ramp Bay — Tier 3

Position: Southeast portion of the campus.

Purpose:
- Security operations.
- Underground access infrastructure.
- High-risk loot.
- Security recordings.

Important features:
- Recordings of the lockdown.
- Turrets guarding the ramp.
- Ramp infrastructure.
- A dangerous approach and extraction environment.

### Outdoor Environment

Preserve the surface geography shown in the reference:

- Dense trees acting as barriers.
- Sprinkled trees.
- Grass.
- Open fields.
- Water.
- Roads and concrete.
- Vehicle and drone patrol route.
- Multiple extraction locations.

The open field has limited cover and is exposed to drone patrols.

Courtyards contain infected hordes and tree cover.

Do not turn the surface into an empty flat terrain field with buildings placed randomly on it.

### Surface Loot Progression

Preserve the intended risk and reward structure:

| Location | Tier | Intended reward |
|---|---|---|
| Parking garage | 1 | Vehicles, scrap, fast loot |
| Corporate HQ | 2 | Boardroom key, evacuation notes |
| R&D / Prototype | 3 | High-value research loot |
| Security Ops / Ramp Bay | 3 | Lockdown recordings, security-related loot |

The underground facility is the primary high-value destination.

Do not flatten all locations into equivalent loot zones.

### Surface Extraction

Preserve the extraction locations shown in the reference.

They include:
- A quieter extraction pocket with a longer walk and lower risk.
- An extraction near R&D with higher risk and higher contest potential.
- An extraction at the road end near the turret bay.

These locations should have different tactical implications.

Do not relocate them without documenting a compelling reason.

---

# 5. UNDERGROUND SUBSTRUCTURE — EXACTLY ONE LEVEL

The underground layout is defined by `headquarters_underground_plan.png`.

**This is one continuous underground floor.**

Do not create:
- A second basement.
- Multiple subterranean floors.
- Additional bunker levels.
- Invented underground wings.
- Unspecified underground complexes.

Build the layout as shown, preserving its distinctive routes and room relationships.

## 5.1 Central AI Core / Server Room / Data Library

This is the main underground landmark.

It is a huge central room containing the live AI core and server infrastructure.

Important features:
- High-voltage electronic infrastructure.
- Server racks.
- Data storage.
- Catwalks.
- Electrified floor sections.
- Multiple entrances.

The diagram specifies three entrances:
- West entrance.
- East entrance.
- Wide south entrance.

Preserve these three entrances.

The core is the most important underground destination and should contain some of the best electronics loot.

It must be visually imposing and dangerous.

The live AI core is hostile.

Security systems should make the room a major tactical challenge.

## 5.2 Cooling Room

Position: Northwest portion of the underground layout.

Purpose:
- Cooling infrastructure for the servers.
- Ventilation.
- Power distribution.
- Environmental hazards.

Important features:
- Extensive pipes.
- Fans.
- Cooling machinery.
- Flickering steam vents.
- Fan hazards.
- Hacking terminal.
- Power cell.

The cooling room should feel like a functional industrial support space.

## 5.3 Garage / Depot

Position: Southwest portion of the underground layout.

Purpose:
- Depot and logistics area.
- Infected nest.
- Flooded, dark traversal space.

Important features:
- Dark environment.
- Flooded floor.
- Infected presence.
- Garage infrastructure.
- Loot opportunities.
- Connection to the road ramp entrance.

This area should contrast strongly with the powered eastern sections.

## 5.4 Security Room

Position: South-central portion of the underground layout.

Purpose:
- Security personnel.
- Weapon storage.
- Ammunition.
- Access control.

Important features:
- Weapons.
- Ammunition.
- Security equipment.
- Restricted access.

The security room should be valuable but not automatically easy to access.

## 5.5 Security Cache

The security cache is a locked high-value room.

Important requirements:
- It is accessed from the bottom lane.
- It requires the boardroom key found in Corporate HQ.
- It has a single exit.
- It must be implemented as a meaningful reward for exploring the surface headquarters.

Preserve this key dependency.

Do not place the key inside the underground facility.

Do not add multiple exits that undermine the intended single-exit layout.

## 5.6 East Service Run

The eastern underground route is a partially powered service corridor.

Important features:
- Flickering power.
- Drone activity.
- Partial power.
- Cooling infrastructure connection.
- Connection toward the eastern AI core entrance.

The eastern route should be more active and technologically dangerous than the flooded western side.

## 5.7 Bottom Lane

The bottom lane is an important tactical corridor.

The diagram specifies:
- Approximately 650 px of straight corridor.
- Turret and drone sightline.
- Additional cover required.

Preserve the long straight-line threat.

Do not shorten it into an ordinary hallway.

Use meaningful cover and tactical choices while retaining the intended exposed corridor.

The security cache door is located off this lane.

## 5.8 Stair Entry

The stair entry connects the garage to the underground facility.

The diagram specifies an approximately 490 px stair run, with an estimated distance of approximately 150 px from the AI core east door.

Preserve the intended relationship and proximity.

Do not arbitrarily relocate the stair entry.

## 5.9 Road Ramp Entrance

The road ramp entrance leads into the underground depot.

The diagram specifies an approximately 480 px lane into the depot.

Important features:
- Turret gallery.
- Dead drones.
- Vehicle access.
- Dark and flooded depot environment.

Preserve this route as a distinct entrance and gameplay approach.

## 5.10 Crawlway

The western section includes a narrow crawlway flank route.

The diagram specifies approximately 30 px of crawlway width.

This is intended to provide a risky alternate traversal route.

Preserve the narrow flank-route concept and make it usable by the player.

## 5.11 Solid Unused Block

The underground plan identifies a solid unused block.

It is currently designated as unused space.

A possible future use is a locked Prototype Testing Room, accessible from the stair run or bottom lane.

Do not automatically turn it into a completed room.

Evaluate whether it improves the level layout and gameplay.

If included, it must remain within the existing single underground level.

---

# 6. POWER, THREAT, AND ENVIRONMENTAL STATES

The underground power system is a major part of its identity.

Power radiates outward from the live AI core.

The western areas are dark and flooded.

The eastern ring has flickering power.

The AI core is live.

Preserve this spatial progression.

## 6.1 Western Section — Dark / Flooded

The western side is:
- Dark.
- Flooded.
- Without power.
- Infected territory.

This includes the Garage / Depot and western traversal areas.

Use darkness, water, and infected threats to create tension.

## 6.2 Eastern Section — Flickering Power

The eastern ring has:
- Partial power.
- Flickering lights.
- Drone activity.
- Service infrastructure.
- Cooling connections.

The environment should communicate unreliable power and active security systems.

## 6.3 Central AI Core — Live

The central AI core is powered and hostile.

It contains:
- Active high-voltage infrastructure.
- Electrified floor sections.
- Catwalks.
- Hostile security.
- Valuable electronics.

Use the power state to influence gameplay, visual design, lighting, and environmental hazards.

Do not treat the power legend as merely decorative colors.

---

# 7. WORLD DESIGN AND LEVEL QUALITY

The rest of Eidolon must be designed as a believable location.

Create distinctive geography and strong environmental storytelling.

Avoid:
- Generic procedural environments.
- Repetitive buildings.
- Empty flat terrain.
- Checkerboard interiors.
- Floating geometry.
- Z-fighting.
- Arbitrary building placement.
- Unnecessary dead ends.
- Unreadable combat spaces.

Buildings must have believable entrances, exits, windows, stairs, halls, rooms, cover, and navigation.

The headquarters must preserve the reference layouts while allowing detailed architectural implementation.

The diagrams establish relative layout and intended connections. They do not require every building to be a flat rectangular box.

Use believable architecture around the specified gameplay spaces.

---

# 8. MANDATORY GREYBOX APPROVAL GATE

**The entire playable greybox must be completed and approved before detailed custom 3D asset production begins.**

This requirement applies to the entire map, including the surface headquarters and its single underground level.

## 8.1 Greybox Scope

Complete:
- Map boundaries.
- Terrain.
- Roads.
- Surface POIs.
- Corporate HQ.
- Parking garage.
- R&D.
- Security Operations / Ramp Bay.
- Skybridge.
- Extraction locations.
- Underground entrance routes.
- Complete single-level underground layout.
- AI core.
- Cooling room.
- Garage / Depot.
- Security room.
- Security cache.
- Bottom lane.
- East service run.
- Crawlway.
- Road ramp entrance.
- Stair entry.

Use temporary geometry and placeholder materials.

Do not create detailed custom 3D assets through Sonnet at this stage.

## 8.2 Greybox Testing

Open the map in Godot and test:
- Map loading.
- Surface traversal.
- Building access.
- Skybridge traversal.
- Underground access.
- All underground rooms.
- All three AI core entrances.
- Crawlway traversal.
- Road ramp access.
- Stair entry.
- Security cache key dependency.
- Extraction routes.
- Combat spaces.
- Navigation and collision.

Capture actual screenshots.

## 8.3 Independent Review

Nemotron Super VL must inspect the actual screenshots.

Review:
- Surface layout fidelity.
- Underground layout fidelity.
- Single-level underground implementation.
- Room relationships.
- Traversal.
- Combat readability.
- Cover.
- Sightlines.
- POI placement.
- Building proportions.
- Extraction access.

Correct major issues.

Repeat testing and screenshot review.

## 8.4 Formal Approval

ERNIE must document formal approval in `progress.md`.

Approval must confirm:
- Complete greybox.
- Correct headquarters layout.
- Exactly one underground level.
- Successful traversal.
- Correct entrances and connections.
- Functional key dependency.
- Extraction review.
- Screenshot-based visual review.
- Independent QA.
- Major issues corrected.

Only then may Sonnet begin detailed custom asset creation.

---

# 9. ENVIRONMENT ART AND CUSTOM ASSETS

After greybox approval, develop the detailed environment.

Use the established Last Haul visual direction:
- Aesthetic hybrid.
- Mixed textures.
- Hybrid lighting.
- PSX/low-poly-inspired shooter aesthetic.

Do not revert to voxel assets.

Prioritize:
- Headquarters architecture.
- Server infrastructure.
- Cooling machinery.
- Industrial equipment.
- Garage infrastructure.
- Corporate interiors.
- R&D equipment.
- Security equipment.
- Turrets.
- Environmental props.
- Vegetation.
- Vehicles.
- Debris.
- Signs.
- Background scenery.

Use Sonnet for custom 3D models only when needed.

Free agents handle integration, collisions, LODs, placement, materials configuration, and testing.

The underground power states must be visually distinct.

The western flooded area, eastern flickering service ring, and central live AI core must each have their own visual identity.

---

# 10. GAMEPLAY INTEGRATION

Integrate with existing Last Haul systems.

Inspect and reuse:
- Enemy AI.
- Navigation.
- Loot.
- Extraction.
- Doors.
- Interactions.
- Player movement.
- Multiplayer.
- Damage.
- Environmental hazards.

Do not create duplicate systems without a clear technical reason.

The headquarters must support:
- Lower-risk surface exploration.
- Key hunting.
- Higher-risk R&D exploration.
- Underground progression.
- Infected encounters.
- Security threats.
- Valuable electronics loot.
- Tactical choices.
- Meaningful extraction decisions.

The boardroom key must unlock the security cache.

The AI core should be a major threat and reward destination.

Implement the intended power and security behavior using existing systems where possible.

---

# 11. AGENT ORCHESTRATION AND GIT WORKTREES

All general development agents operate through OpenCode.

Claude Code / Sonnet is used only for custom 3D assets.

Each task must specify:
- Objective.
- Relevant files.
- Deliverable.
- Dependencies.
- Acceptance criteria.
- Assigned model.

Use isolated Git worktrees or branches for parallel agents.

Avoid multiple agents editing the same files simultaneously.

Review changes before merging.

Test integrated work.

Do not blindly merge agent output.

ERNIE remains responsible for the complete project.

---

# 12. SCREENSHOT-BASED QA

Visual verification is mandatory.

Capture actual Godot screenshots at major milestones.

Required views include:
- Full surface map.
- Corporate HQ.
- Parking garage.
- R&D.
- Skybridge.
- Security Operations / Ramp Bay.
- Underground overview.
- AI core.
- Cooling room.
- Garage / Depot.
- Security room.
- Bottom lane.
- Road ramp.
- Stair entry.

Use Nemotron Super VL for independent review.

Compare screenshots against the original reference diagrams.

Identify:
- Incorrect layout.
- Missing rooms.
- Incorrect connections.
- Wrong floor count.
- Poor proportions.
- Repetitive architecture.
- Floating geometry.
- Z-fighting.
- Poor lighting.
- Weak composition.
- Unclear traversal.
- Poor gameplay readability.

Never claim visual verification without actual screenshots.

---

# 13. MILESTONES

## M1 — Project Audit and Reference Research

- Inspect repository.
- Inspect existing documentation.
- Inspect both headquarters diagrams with the vision agent.
- Inspect other relevant visual references.
- Understand lore.
- Identify existing systems and reusable assets.

Deliver:
- `research.md`
- `reference_catalog.md`
- `project_audit.md`

## M2 — Master Map Design

- Develop full map layout.
- Establish geography.
- Define POIs.
- Establish traversal.
- Define extraction locations.
- Incorporate the exact headquarters surface layout.
- Incorporate the exact single-level underground layout.
- Document power and threat zones.

Deliver:
- `map_design.md`
- Top-down layout.
- POI descriptions.
- Traversal plan.
- Headquarters layout specification.

## M3 — Complete Greybox

- Build the complete surface.
- Build all major POIs.
- Build the skybridge.
- Build the underground facility as exactly one level.
- Implement all intended routes.
- Test traversal.
- Capture screenshots.
- Perform independent visual QA.

Deliver:
- Complete playable greybox.
- Test results.
- Screenshots.
- QA report.
- Formal ERNIE approval.

No detailed Sonnet asset production before approval.

## M4 — Architecture and Major Assets

- Detailed buildings.
- Headquarters architecture.
- Server room.
- Cooling infrastructure.
- R&D.
- Security infrastructure.
- Garage and depot.
- Custom models through Sonnet as required.

## M5 — Environment Development

- Vegetation.
- Props.
- Vehicles.
- Debris.
- Infrastructure.
- Environmental storytelling.
- Lighting.
- Atmosphere.
- Background scenery.

## M6 — Gameplay Integration

- Loot.
- Enemy placement.
- Security systems.
- Navigation.
- Interactions.
- Extraction.
- Power states.
- Key and cache dependency.
- Multiplayer testing.

## M7 — Optimization and QA

- Performance.
- Draw calls.
- Geometry.
- Collision.
- Navigation.
- Lighting.
- Visual composition.
- Screenshot review.
- Bug fixes.

## M8 — Final Polish

- Correct outstanding issues.
- Improve POIs.
- Improve atmosphere.
- Verify layout fidelity.
- Verify the underground remains one level.
- Complete final technical and visual QA.

---

# 14. DOCUMENTATION

Maintain:

`docs/development/eidolon/`

Required files:
- `research.md`
- `reference_catalog.md`
- `map_design.md`
- `production_plan.md`
- `progress.md`
- `qa_report.md`
- `model_usage.md`
- `asset_manifest.md`
- `headquarters_layout.md`

Update existing documentation rather than creating duplicates.

`headquarters_layout.md` must document:
- Surface building arrangement.
- Surface loot tiers.
- Extraction positions.
- Skybridge.
- Underground room arrangement.
- Three AI core entrances.
- Underground access routes.
- Power states.
- Security cache key dependency.
- Confirmation that there is exactly one underground level.

Track model usage and ensure all OpenRouter development remains free.

---

# 15. ACCEPTANCE RULES

A milestone is not complete simply because an agent reports success.

Require:
1. Actual implementation.
2. Reviewed file changes.
3. Relevant tests.
4. Visual verification where applicable.
5. Documented outstanding issues.
6. ERNIE approval.

Never fabricate test results, screenshots, or approvals.

Do not skip milestones.

Do not compromise the headquarters layout for implementation convenience without documenting the issue and obtaining a design decision from ERNIE.

If a reference is ambiguous, preserve what is explicitly shown and document the ambiguity instead of inventing a major design feature.

---

# 16. AUTONOMOUS EXECUTION

Proceed through the entire production plan without asking for approval after every small task.

Inspect the repository and documentation before making architectural decisions.

Use the reference images as authoritative design constraints.

Do not repeatedly ask the user to explain information already present in the project files.

If blocked:
1. Identify the blocker.
2. Investigate alternatives.
3. Delegate research.
4. Document the decision.
5. Continue where possible.

Do not stop after planning.

Do not stop after the greybox.

Continue through final implementation, integration, testing, and polish.

---

# 17. FINAL DELIVERABLE

Deliver a complete playable Eidolon map integrated into the existing Godot project.

The final result must contain:
- Complete surface world.
- Corporate HQ.
- Parking garage.
- R&D / Prototype.
- Skybridge.
- Security Operations / Ramp Bay.
- Surface extraction locations.
- Exactly one underground substructure level.
- Central live AI core.
- Cooling room.
- Garage / Depot.
- Security room.
- Security cache.
- East service run.
- Bottom lane.
- Crawlway.
- Road ramp entrance.
- Stair entry.
- Intended power and threat states.
- Working loot progression.
- Functional security cache key dependency.
- Navigation and collision.
- Tactical combat spaces.
- Environmental storytelling.
- Optimized assets and scenes.

Provide a final report containing:
- Map overview.
- POI descriptions.
- Headquarters implementation.
- Underground layout confirmation.
- Gameplay integration.
- Custom 3D assets.
- Agent and model usage.
- Screenshots.
- Test results.
- Performance observations.
- Outstanding issues.

---

# FINAL OPERATING PRINCIPLES

1. ERNIE is the primary orchestrator.
2. All general development uses free OpenRouter models.
3. Flint is the primary coding worker.
4. Nemotron Ultra handles complex reasoning.
5. Nemotron Super VL handles all visual reference inspection and screenshot QA.
6. Claude Code / Sonnet creates custom 3D assets only.
7. The supplied headquarters diagrams are authoritative.
8. The surface and underground layouts must both be preserved.
9. The underground facility has exactly ONE level.
10. Complete the entire greybox before detailed custom asset production.
11. Obtain formal greybox approval before Sonnet creates detailed assets.
12. Use isolated worktrees for parallel development.
13. Require real screenshots and independent visual review.
14. Never use paid OpenRouter endpoints.
15. Never claim completion without verification.

**ULTIMATE OBJECTIVE:**

Build Eidolon as a memorable, believable, atmospheric extraction-survival environment.

Preserve the headquarters layout exactly in its important spatial and gameplay relationships. Make the surface a lower-risk key-hunting location and the single underground level the dangerous, high-value heart of the facility.

ERNIE directs the project. Free agents design, code, integrate, test, and review. Nemotron Super VL interprets images. Claude Code / Sonnet creates custom 3D assets.

Begin with the project audit and actual visual inspection of both headquarters diagrams. Then proceed through the milestones until the complete playable map is delivered.
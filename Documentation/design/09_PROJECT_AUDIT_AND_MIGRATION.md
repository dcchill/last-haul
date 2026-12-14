> Historical reference only. Use the [current art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md) for new work. The original decisions and measurements below describe their own milestone.

# Project Audit and Migration

**Audit basis:** Repository structure, `project.godot`, README and existing architecture, art-direction, world-generation and networking documentation were inspected. This is a source and documentation audit; no runtime playtest or automated test suite was run for this documentation milestone.

## Existing project snapshot

- **Engine/config:** Godot project config version 5, feature string `4.7`, Forward+ renderer, Jolt 3D physics, 1280×720 default viewport, `scenes/main.tscn` entry. Local editor metadata and README identify the installed/editor target as Godot 4.7.2 stable. Confirm engine version in the editor; the feature string alone does not pin the patch version.
- **Scale:** Approximately 174 gameplay scripts, 863 scenes, and 5,164 files across the inspected scripts/resources/scenes/assets/docs scope. Resources include roughly 240 `.tres` definitions and 201 JSON reports/data files. Assets contain substantial PNG/import metadata, signs, campus decals, shaders and one `.bbmodel` source. Counts are repository inventory estimates, not unique approved production assets.
- **Current product:** README describes a solo extraction prototype centered on MedTac Quarantine District. Normal deployment uses fixed authored campus layout 19381, with rooms, searchable furniture, loose loot and NPCs. Old Labs/depot/yard fixtures remain as support or regression content.
- **Runtime foundation:** Persistent main scene and UI; disposable raid authority; participant state; movement, interaction, weapons, ballistics, armor, guard NPCs, loot/search, extraction, inventory and profile/settings persistence. Architecture docs describe authority boundaries and result journaling.
- **World pipeline:** Custom Godot authoring and validation tools build campus, props, navigation and reviews. Campus geometry is fixed and authored; loot and other raid content are seeded. Existing documentation describes large validation and capture workflows.
- **Visual direction today:** Existing art-direction note is explicitly titled “Decaying Voxel Realism.” Code includes voxel destructibles/debris and block/robot character code. README documents optional pixelation/dithering/banding/gray-green screen treatment. Existing assets are a mixture of code-authored meshes, PNG textures/signs, shaders, and source art.
- **Existing records:** `docs/architecture.md`, `docs/art-direction.md`, `docs/world-generation.md`, `docs/networking.md`, `docs/district-verification.md`, README, `MEDTAC_MAP.md` and `PLAYER_MODEL_PLAN.md` contain useful technical history, but legacy creative claims must not override this design bible.

## Existing work disposition

**Updated by the user's direction during this audit:** original gameplay code and gameplay assets are discarded as foundations for the reboot. No legacy mechanic or art asset is presumed compatible or entitled to carry forward. The categories below document what existed for traceability and migration planning; they are not a preservation commitment. The 5,314 tracked files under `scripts/`, `scenes/`, `resources/`, `assets/`, `ui/`, `tools/` and `tests/` have been removed from the working tree and staged as Git deletions.

| Area | Audit decision | Reason / action |
|---|---|---|
| Inventory, combat, persistence, weapons, NPCs, extraction and UI code | **Discard as production foundation** | Re-specify and implement from the new creative requirements. Existing source may be consulted only as historical reference if useful. |
| Gameplay scenes, authored map geometry, 3D props, characters and gameplay art assets | **Discard as production content** | Build replacement content to the unified detailed low-poly direction and new zone standards. |
| Voxel destruction/debris and voxel-focused tooling or assumptions | **Retire** | Conflicts with the all-low-poly reboot and is not a requirement to carry forward. |
| Pixelation, dithering and banding presentation | **Retire as project art identity** | New asset geometry, material and lighting standards define visual identity. |
| Infection countdown, suppressant timer and two-exit-only raid behavior | **Discard and redesign** | Replace with persistent infection choices and known plus conditional extraction. |
| Campus recipes, mesh generators, validators, tests and review tooling | **Not presumed reusable** | Rebuild only if a concrete new pipeline need justifies it; no legacy tool compatibility requirement. |
| Godot project metadata and audit documentation | **Retain as project records where useful** | Engine setup and migration history are not gameplay systems; update config only when the new application foundation is defined. |

## Missing foundations for the new design

- Infection state separated from countdown/treatment timing, with suppression/adaptation decisions and persistence.
- Distinct infected species and ecology-driven perception, territory and cross-actor behavior.
- Human survivor factions and motivations beyond basic guards.
- Physical hauling rules and carrying tradeoffs.
- Conditional extraction interactions and route discovery.
- Persistent discovery/research outcomes and their connection to settlement services.
- Detailed low-poly production standards applied to every 3D category and a target hardware budget.
- Combat handling, sound propagation, cover and armor decisions validated against the new encounter loop.
- Four-player session/network design, while retaining solo as a first-class mode.

## Dependencies and constraints

- Existing project targets Godot 4.7-era features, Forward+ and Jolt. Validate target machine support and performance before relying on renderer-specific effects or physics behavior.
- Existing authored content/build tooling is Godot-based and may generate committed scenes and resources. Identify source recipe versus generated output before changing either.
- Profile data has stable item identifiers and versioned migrations. Content ID changes require explicit migration planning; deleting definitions may make saved inventory unreadable.
- Existing navigation is baked against geometry. Structural replacements require navigation, collision and room-connectivity validation.
- Existing voxel edits have networking implications in legacy docs; retire or replace that design before implementing co-op world replication.
- Imported artwork must have traceable source, provenance and license. Confirm the `.bbmodel` and any external asset sources before reuse.
- Existing verification suite is broad, but results can validate legacy rules that the new vision intentionally changes. Reclassify checks as retained, rewritten or retired when implementation begins.

## Migration sequence

1. Treat this design directory as the new creative authority; mark old implementation notes as historical.
2. Decide target hardware, rendering constraints, asset source/license policy and first prototype scope.
3. Establish a clean application/gameplay foundation for the reboot; do not carry original gameplay code or assets forward as defaults.
4. Prototype one infection choice, one encounter, one scavenging/hauling decision and one extraction tradeoff with new style-consistent assets.
5. Establish the low-poly art pipeline and build a playable, connected zone slice.
6. Implement infection/research, settlement progression and wider systems after raid decisions have been validated.
7. Design co-op session authority against the new system boundaries while keeping solo first-class.

The original gameplay assets and code have been removed from the working tree. Git history retains the staged deletions for recovery until committed. The root Godot project shell and historical documents remain; the old entry scene was removed, so there is no playable build.

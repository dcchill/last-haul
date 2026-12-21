# Environmental loot and integration

## Searchable locations reflect usage

| Place | Appropriate search opportunities | Plausible content categories |
|---|---|---|
| Kitchen | cabinets, drawers, fridge, pantry, counter | food, household supplies |
| Bedroom | dresser, wardrobe, nightstand, closet, desk | clothing, personal possessions, electronics |
| Bathroom | vanity, medicine cabinet, shelves | medical, hygiene and cleaning supplies |
| Living room | cabinet, shelf, coffee table, console | books, household objects, personal items |
| Garage and shed | workbench, toolbox, shelves, storage bins | maintenance components, tools, supplies |
| Store | shelves, display, checkout, stockroom | context-specific goods |
| Clinic | medical cabinet, exam storage, supplies | medical items |
| Office | desk, filing cabinet, lockers | documents and office items |
| Warehouse/facility | racks, containers, receiving and specialized equipment | contextual industrial/facility supplies |

Duffle bags are valid contextual containers, never a generic whole-building loot sink. Empty, previously scavenged, locked or inaccessible furniture and buildings can be legitimate. More locations must not imply a larger total loot allocation.

## Implementation sequence

1. Inspect existing loot and inventory schemas, tables, rarity, seeds, persistence, interaction registration, quest-item restrictions and map-specific rules. Diagnose failures through actual runtime calls and data, not naming alone; a generic pool identifier does not necessarily mean a physical generic bag.
2. Separate allocation (building/room budgets, eligible items, scarcity) from placement (registered search compartments and loose surfaces). Use existing mechanisms where possible; honor stable item/container identity.
3. Assign eligible furniture/fixture metadata, capacity and item dimensions. Use distinct or logically grouped compartments depending on actual interaction system; never expose duplicate access paths to the same loot.
4. Place loose loot on valid bounded surfaces with plausible orientations, physical fit, access and collision; prevent clipping or unreachable quest items.
5. Use existing contextual interactions, visual/open states or animations where appropriate. Do not merely rename an invisible bag; a searchable object must have credible physical presence. Avoid omniscient loot markers, excessive prompts and pointless drawer spam.
6. Persist state on actual transfers, search, open/close, re-entry, scene reload and raid/save behavior; integrate host authority and synchronization when implemented.
7. Compare map/building-level availability and quest progression; correct allocation defects without uncontrolled inflation.
8. Test each relevant archetype and map in game. Capture room search delivery evidence, container and loose placement, pickup/transfer, repeat searches and save/raid behavior. Report limitations of exported diagnostics; counts are not evidence of actual interaction.

For Phase 2, investigate why Woodlands reported zero search points in the supplied diagnostics and why other eligible maps showed unchanged counts. Validate actual current behavior rather than treating a past snapshot as current truth. Protected-map exclusions apply to shared loot dependencies too.

## Gameplay and resource migration

Record stable building/room/loot IDs, objectives, extraction, faction gates, doors, key access, AI paths, spawns, navigation grid and floor plan links. If a footprint changes, preserve required entry or update all dependencies coherently. Verify player clearance, prop collisions, door movement, AI navigation, map metadata, occlusion and environmental effects. Isolate shared resource updates from protected maps with versioned resources or opt-in paths. Check dependencies as well as map-local diffs.

# Procedural Level Designer for Godot 4.x

Apply the mandatory [architecture and environmental loot standard](../../Documentation/ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

A comprehensive, modular procedural level-design tool and editor plugin for Godot 4.x.

## Features

- **2D Floor Plan Canvas**: Interactive top-down visual editing for rooms, corridors, doors, windows, and stairwells with grid snapping, pan/zoom, resize handles, and undo/redo history.
- **Intelligent Procedural Layout Generator**: Deterministic seed-based layout generation supporting multiple architectural styles (Office, Research Facility, Medical Clinic, Military Bunker) and wing topologies (Central Spine, Central Hub/Atrium, L-Shape).
- **Multi-Floor Support**: Generate and edit multi-story buildings with vertically aligned stairwells and level navigation.
- **3D Architectural Construction**: Real-time conversion of 2D floor plans into solid 3D geometry with floors, ceilings, lintels, sills, doorframes, windows, and stairs.
- **Gameplay-Aware Spatial Placement**: Structural pillar distribution for large spaces, low/high tactical cover placement, flanking routes, and loot/ambush markers.
- **Environmental Dressing & Asset Library**: Registry for props and furniture with room-specific probability and clearance-aware placement rules.
- **Connectivity Validation**: BFS graph reachability analysis verifying entrance accessibility and reporting any isolated rooms.
- **Scene Export**: Direct export of generated environments into standard Godot `.tscn` scenes with collisions and navigation regions preserved.

## Usage in Godot Editor

1. Enable the plugin under `Project -> Project Settings -> Plugins -> Procedural Level Designer`.
2. Access the **Level Designer** tab in the main editor workspace.
3. Configure generation parameters or draw floor plans manually using the toolbar tools.
4. Click **Rebuild 3D** to inspect in the integrated 3D viewport, and **Export Scene** to save ready-to-use levels.

# Standalone Web 3D Scene Designer & Object Placer

Apply the mandatory [architecture and environmental loot standard](../../Documentation/ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

A separate, standalone HTML5 / JavaScript 3D scene editor built with Three.js. It allows developers to visually design levels by placing props, nature, buildings, vehicles, characters (NPCs, enemies, animals), and interactive triggers (locked doors, script triggers, extractions, containers), and export them directly as native Godot 4.x `.tscn` scenes.

## Features

- **Standalone Web Application**: Runs directly in any modern browser without any build steps or external bundlers required.
- **Full 3D Viewport**: Built on Three.js with OrbitControls, interactive TransformControls (Move / Rotate / Scale gizmos), and grid snapping.
- **Undo & Redo System**: Full history stack (`Ctrl+Z` to undo, `Ctrl+Y` or `Ctrl+Shift+Z` to redo) for object placement, transforms, material changes, and deletions.
- **Open Existing Maps**: Load existing Godot `.tscn` map scenes or `.json` layouts directly via the **Open Map** button. Automatically parses node hierarchies, transforms, scripts, kinds, materials, and properties.
- **Streamlined Wall & Room Creation**:
  - Dedicated **🧱 Walls & Rooms** tab with modular wall segments (3m, 6m, 12m), walls with doorways, walls with window cutouts, pillars, and floor/ceiling slabs.
  - Architectural material selector supporting concrete, red brick, pale brick, plaster, weathered wood, dark wood, steel, tile, and asphalt.
- **Access to All 200+ Props**:
  - Automatically loads and searches all 200 items from `data/props.json`.
  - Categorized across Streets, Exteriors, Interiors, Industrial, Utilities, Medical, Military, Camps, Nature, Vehicles, and Containers.
- **Characters & Gameplay Triggers**:
  - Scavengers, Runners, Stalkers, Brutes, Bosses, Animals.
  - Locked doors with key requirements, script triggers, extractions, player spawns, switchgear, and loot crates.
- **Interactive Property Inspector**:
  - Name, Position (X, Y, Z), Rotation (Yaw degrees), Scale adjustments, and wall material selector.
  - Contextual parameters: Key IDs and materials for doors, squad IDs and spawn probability for characters, countdowns for extraction beacons, and event signals for triggers.
- **Scene Outliner**: Inspect, select, duplicate, or delete scene objects.
- **Export & Import Capabilities**:
  - **Direct Godot `.tscn` Export**: Exports standard Godot 4 scene files configured with `MapProp`, `MapSpawn`, `MapDoor`, `MapContainer`, `MapExtraction`, and `MapInsertion` nodes.
  - **Scene JSON Save / Load**: Saves full scene layout to `.json` for easy sharing, backup, or batch processing.
  - **In-Engine Godot Importer (`LDWebImporter`)**: Godot script (`tools/scene_editor/ld_web_importer.gd`) to programmatically load and convert web scene JSON files into native node hierarchies.

## Quick Start

1. Open `tools/scene_editor/index.html` in your web browser (or serve it with any local static web server, e.g. `python -m http.server 8000` from the root).
2. Click **Open Map** to open an existing `.tscn` scene (e.g. from `scenes/maps/`), or start building a new one from scratch.
3. Use the **🧱 Walls & Rooms** tab to rapidly build room layouts, and assign materials (Concrete, Brick, Plaster, Wood, etc.) in the Inspector.
4. Search across all 200+ props, characters, and triggers in the asset library to dress your map.
5. Use `Ctrl+Z` to Undo and `Ctrl+Y` to Redo any change.
6. Click **Export Godot .tscn** to download a `.tscn` file ready to drop into `scenes/maps/` or instantiate in Godot.

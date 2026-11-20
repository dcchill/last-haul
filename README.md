# Last Haul

Tactical survival-action extraction game about an infected scavenger working abandoned quarantine zones. Built in Godot 4.7.2.

## Current state

The **first playable prototype** (Goal 002) is in place. You can launch, prepare in the settlement hub, deploy into the handcrafted Halden Annex zone, scavenge, fight or avoid three distinct infected archetypes, manage a persistent infection, establish a sensory adaptation, extract (or die), and come back to sell, buy, treat and redeploy. Progress persists across sessions.

- Status, test evidence and known limitations: [docs/development/PROTOTYPE_STATUS.md](docs/development/PROTOTYPE_STATUS.md)
- Implementation plan and architecture: [docs/development/PROTOTYPE_IMPLEMENTATION_PLAN.md](docs/development/PROTOTYPE_IMPLEMENTATION_PLAN.md)
- Creative authority: [docs/design/00_MASTER_GAME_DESIGN_BIBLE.md](docs/design/00_MASTER_GAME_DESIGN_BIBLE.md) and its supporting documents. They supersede the legacy notes elsewhere in `docs/` and at the repository root.

All 3D models, animation and audio in this prototype are generated in code as stand-ins that follow the detailed low-poly direction; they are not final production assets.

## Running

- Play: open the project in Godot 4.7.2 and press Play.
- Tests: `godot --headless --path . res://tests/test_runner.tscn` (exits 0 on success).
- Visual review: `godot --path . res://tests/screenshot.tscn -- <view> <out.png>`.

## Controls

WASD move · Shift sprint · C/Ctrl crouch · Space jump · LMB fire · RMB aim · R reload · T cycle ammo type · 1/2/3 primary/sidearm/holster · F interact (hold to search, lift, signal) · Tab inventory · M map · L flashlight · 4 bandage · 5 trauma kit · 6 infection treatment · G set down carried salvage · Esc pause · F3 AI debug.

Inventory: drag to move, R rotates while dragging, Shift+drag splits, Ctrl+click moves to the other side, right-click for options.

## Layout

`data/` item and loot definitions · `scripts/core` flow, profile, infection · `scripts/inventory` · `scripts/player` · `scripts/combat` · `scripts/ai` · `scripts/world` zone, buildings, interactables · `scripts/raid` · `scripts/ui` · `scripts/art` code-built meshes and materials · `scripts/audio` synthesized sound · `tests/`.

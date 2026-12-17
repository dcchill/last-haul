# Last Haul

> **Art direction** · [Grounded survival realism](Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) applies to all future visual implementations. See the [approved Woodlands captures](Documentation/Woodlands/README.md) and [before and after viewer](Documentation/Woodlands/compare.html).

Blackwater Everglades is the primary extraction map. Woodlands is deployable for exploration and has no extraction zones. Perimeter, Terminal and Eidolon remain frozen for internal testing. See [production policy](Documentation/EVERGLADES_FIRST.md).


Last Haul is a tactical survival extraction game built in Godot 4.7.2. In autumn 2036, a former scav starts at the bottom of the Joint Containment Command. The [campaign design](Documentation/Lore/ONE_NATION.md) opens with East or West. The current build introduces the recruit and regional commands in text. [Command selection and branching progression](Documentation/Lore/JCC_INTEGRATION.md#implementation-sequence) remain future work.

## Historical prototype

The **first playable prototype** (Goal 002) is in place. You can launch, prepare in the settlement hub, deploy into Map 01, the MedTac Outbreak Perimeter (about 700 × 420 m), scavenge, fight or avoid three distinct infected archetypes, manage a persistent HELIX infection, research and drive four HELIX adaptation families (see [Documentation/helix.md](Documentation/helix.md)), extract (or die), and come back to sell, buy, treat and redeploy. Every survivor has an occupation, traits, use-based skills and perks (see [Documentation/progression.md](Documentation/progression.md)). Progress persists across sessions.

- Status, test evidence and known limitations: [Documentation/development/PROTOTYPE_STATUS.md](Documentation/development/PROTOTYPE_STATUS.md)
- Implementation plan and architecture: [Documentation/development/PROTOTYPE_IMPLEMENTATION_PLAN.md](Documentation/development/PROTOTYPE_IMPLEMENTATION_PLAN.md)
- Gameplay and world design: [Documentation/design/00_MASTER_GAME_DESIGN_BIBLE.md](Documentation/design/00_MASTER_GAME_DESIGN_BIBLE.md) and its supporting documents. They supersede the legacy notes elsewhere in `Documentation/` and at the repository root.

For visual changes follow the [production standards](Documentation/README.md) and [in-engine checklist](Documentation/AssetProduction/QUALITY_CHECKLIST.md). Preserve the setting of each map and the purpose of every asset.

## Audio and interface

Audio is recorded material from free CC0 and CC-BY packs (Kenney, OpenGameArt, The Free Firearm Sound Library), listed with authors and licenses in [assets/audio/CREDITS.md](assets/audio/CREDITS.md). To add or change a sound, download a CC0/CC-BY recording, add it to `RECIPES` in `tools/audio/build_sfx.py` and rerun the tool; don't synthesise audio.

The UI is built on PSX Horror UI Free by heyheythere (CC BY 4.0), credited in [assets/ui/CREDITS.md](assets/ui/CREDITS.md). Item previews are baked from the game's own models.

## Running

- Play: open the project in Godot 4.7.2 and press Play.
- Dev console (debug builds only): press `` ` ``, then type `help`. Includes `godmode`, `noclip`, `walkspeed`, `give`, `items` and `heal`.
- Tests: `godot --headless --path . res://tests/test_runner.tscn` (exits 0 on success).
- Visual review: `godot --path . res://tests/screenshot.tscn -- <view> <out.png>`. Add `--position -4000,-4000` to keep the window off-screen. In `raid:` views, the `D` flag gives dusk, `O` fog, and `X` turns the screen treatment off.

## Controls

Continue to Bunker loads your saved survivor into the walkable hub; New Game enters after character creation. Press F while looking at a shopkeeper to buy items or sell from your stash. Purchases and console grants fill carried inventory first, with overflow sent to the stash. Tab/I opens carried inventory and the stash anywhere in the bunker. Upstairs quarters opens stash/loadout and Survivor progression, Medical offers treatment and biolab services, and the entrance expedition points open Operations. Escape closes services or opens the bunker menu. Combat and condition deterioration are disabled inside the bunker.

WASD move · Shift sprint · C/Ctrl crouch · Space jump · LMB fire · RMB aim · R reload · T cycle ammo type · 1/2/3 primary/sidearm/holster · F interact (hold to search, lift, signal) · Tab inventory · M map · L flashlight · 4 bandage · 5 trauma kit · 6 infection treatment · G set down carried salvage · Q/E HELIX adaptation slots · V melee strike · Esc pause · F3 AI debug · F8 screen treatment on/off.

Inventory: drag to move, R rotates while dragging, Shift+drag splits, Ctrl+click moves to the other side, right-click for options.

## Layout

`data/` item and loot definitions, `data/progression/` skills, traits, backgrounds and perks · `scripts/progression` · `scripts/core` flow, profile, infection · `scripts/inventory` · `scripts/player` · `scripts/combat` · `scripts/ai` · `scripts/world` zone, buildings, interactables · `scripts/raid` · `scripts/ui` · `scripts/art` code-built meshes and materials · `shaders/` surface, grime and screen shaders · `assets/textures` CC0 surface textures (`tools/textures/prep_textures.gd`) · `scripts/audio` sound cue playback (`data/sfx.json`, `assets/audio/`) · `tools/audio` sound library build · `tests/`.

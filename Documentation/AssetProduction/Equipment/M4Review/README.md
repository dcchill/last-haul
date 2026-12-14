# M4 · Woodlands depot study

**Visual review pending.** This is an isolated default appearance for the M4. No production assets, game settings files, item definitions, shared art or gameplay scripts were replaced. Closing the inspection resets the appearance. The M16 and other items retain their existing art.

[Packed Blender source](depot.blend) · [Standalone Godot GLB](depot.glb) · [Coating atlas](coating.png) · [Grain normal](grain.png) · [Stores transfer](depot.png)

## Visual review

| View | Current game | Depot candidate |
| --- | --- | --- |
| Woodlands player view | ![Current](before_game.png) | ![Depot](depot_game.png) |
| Woodlands chase camera | ![Current](before_third.png) | ![Depot](depot_third.png) |
| Neutral | ![Current](before_quarter.png) | ![Depot](depot_quarter.png) |
| Left | ![Current](before_left.png) | ![Depot](depot_left.png) |
| Right | ![Current](before_right.png) | ![Depot](depot_right.png) |
| Close inspection | ![Current](before_near.png) | ![Depot](depot_near.png) |
| Shade | ![Current](before_shade.png) | ![Depot](depot_shade.png) |
| Player camera in test room | ![Current](before_player.png) | ![Depot](depot_player.png) |
| Chase camera | ![Current](before_chase.png) | ![Depot](depot_chase.png) |
| Character from the side | ![Current](before_side.png) | ![Depot](depot_side.png) |
| Modify preview | ![Current](before_inventory.png) | ![Depot](depot_inventory.png) |

| Reference clay render | Internal Parallax benchmark |
| --- | --- |
| ![8sianDude](reference_quarter.png) | ![Parallax](parallax_quarter.png) |
| ![8sianDude close](reference_near.png) | ![Parallax close](parallax_near.png) |

The external study informed outline, spacing and the scale of surface relief. The clay pass omits original textures, so it cannot establish finish fidelity. Loose objects belong to the downloaded presentation. The Parallax has clearer light and dark separation and finer markings. The candidate reads well in profile, but its broad faces still look cleaner and more uniform than the benchmark. Fine details disappear in shade. The third-person silhouette is easier to judge from the side than behind the pack. Check hand contact and clearance during motion before acceptance.

The [Station 07 desk](../../../Woodlands/station07/after-desk.jpg) informed the graphite, dull olive and warm printed transfer. The shell uses stepped panels and rounded edges, with lighter trim on exposed edges and darker contact surfaces. The grain is subtle. Local handling wear remains limited. Early renders exposed a white finish and then incorrect gold stripes. A tinted atlas with per-piece UV bounds fixed both. Triangulation restored tangent export. The transfer edges now have UV area.

## Rights and separation

[Colt M4A1 Carbine](https://sketchfab.com/3d-models/colt-m4a1-carbine-fa4a73faf4234e5db4066335074a7655) by [8sianDude](https://sketchfab.com/haoliu95), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Credit the author, preserve the source and licence links and mark changes. These review images use a neutral material, adjusted scale, orientation, framing and lighting. The author separately credits DGkamikaze for sticker artwork. That artwork is excluded. No downloaded mesh, map, logo or sticker is embedded in the candidate.

On 2026-12-14 the GLB metadata matched the [Sketchfab API record](https://api.sketchfab.com/v3/models/fa4a73faf4234e5db4066335074a7655). The public tags contained no NoAI designation. [Sketchfab terms](https://sketchfab.com/terms) restrict generative use of designated content. The author allows commercial use with attribution but makes no separate affirmative AI grant. Use here was limited to local inspection and visual comparison of the clay renders in this AI-assisted review. No model upload to generation services or training. Check current terms and any separate rights again before widening use.

The single supplied file remains outside the repository in Downloads. Its SHA-256 before and after review was 1668dc0a6633e606ef966d4acdbaeaa0dbd45c0550dab0354ab34075016ef4c0. The Parallax is an existing project benchmark. No content was extracted from it for the candidate.

## Integration and validation

[Item definitions](../../../../data/items.json) select the shared ar15 platform. [WeaponModels](../../../../scripts/art/weapon_models.gd) builds the item from module scenes and JSON metadata, including factory choices, visibility, material variants and markers. The inventory data lists shared service textures and materials. The separate legacy m4 GLB and standalone ar15_viewmodel scene path do not drive the equipped item. [PlayerWeapons](../../../../scripts/player/player_weapons.gd), [DPMBody](../../../../scripts/dpm/dpm_body.gd) and [the Modify panel](../../../../scripts/ui/weapon_mod_panel.gd) each request their own instance. [Item drawing](../../../../scripts/ui/item_draw.gd) and static inventory icons remain unchanged.

The [test scene](../../../../tests/m4_review.tscn) inserts candidate artwork under the existing four animation groups on disposable instances. It preserves their transforms and the live markers. The stored [rig](rig.json) contains the interface from the staged game export. The candidate is 1.16% narrower, 0.13% taller and within 0.01% of the staged length. The assembled candidate does not implement per-module substitutions or variant finishes. The inventory panel still lists the original configuration. A complete production replacement requires M4-only modular art, alternate appearance tests and approval. Do not substitute this file for a shared resource.

| Check | Result |
| --- | --- |
| Blender 5.3 and Scenario shading audit | Main body and action passed. One face each on two smaller groups exceeded the 3° normal deviation check at 3.06° and 4.07°. |
| [GLB audit](check.py) | 19,508 triangles, eight surfaces, finite attributes, unit normals and tangents, no collapsed UV triangles or zero-area geometry, embedded images and matching group translations. Overlapping grain UVs are deliberate. No lightmap UV set. |
| Godot 4.7.2 | Forward+ on Iris Xe. All eight surfaces have tangents. A separate fresh editor import generated LODs on seven surfaces. The transfer stays at 24 triangles. The first reduction totals 8,810 triangles if selected together. Actual selection varies per surface. |
| Performance | The [current assembly](../assemblies.json) has 27,078 triangles and 32 surfaces. The inspection loader uses full detail in both views. The runtime GLB loader does not generate editor LODs. No measured frame-time or residency claim. |
| Regression | Default player, third-person and Modify views captured. Full animation sequences, alternate modules, icons, camera transitions, motion clipping and all graphics tiers remain unverified. Room logs included animation blend-space naming warnings. Woodlands captured successfully at the map spawn on Low with HUD and post effects disabled. The default Perimeter attempts stopped before capture and the compatibility renderer reported a shader instance limit. |

## Reproduce the review

1. Recheck the source, restrictions and credit. Keep the original outside the import tree. Read the [art bible](../../../ArtDirection/LAST_HAUL_ART_BIBLE.md) and [checklist](../../QUALITY_CHECKLIST.md).
2. Run [finish.py](finish.py) with Python, NumPy, Pillow and Arial Bold. Run Blender in background with factory startup, Python exit code 1 and [build.py](build.py). The script expects the installed Scenario expert and hard-surface script folders. Save edits under a different name before regenerating. Run check.py with NumPy.
3. From the project root run Godot with the commands below. Set LH_REFERENCE to the verified external GLB path for the reference pass. The [harness](../../../../tests/m4_review.gd) writes PNGs into this directory. Use a separate user profile for review. The game screenshot helper uses its shot profile.
4. Inspect the matched pairs at native size. Recheck shader response, surface joins, hand contact, motion, UI and imported LODs. Record changes and retain the prior production version until approval.

```
godot --path . --windowed --resolution 1280x720 res://tests/m4_review.tscn -- before depot parallax reference
godot --path . --windowed --resolution 1280x720 res://tests/m4_review.tscn -- room
godot --path . --windowed --resolution 1280x720 res://tests/m4_review.tscn -- inventory
$env:LH_ZONE="woodlands"
godot --path . --windowed --resolution 1280x720 res://tests/m4_review.tscn -- game
```

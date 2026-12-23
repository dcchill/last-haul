# PC-9 Meridian in the bunker

The tier-one [gunsmith](../../../scripts/gunsmith/panel.gd) offered all 14 optics in the [compatibility fixture](../../../tests/attachment_options.json). Selecting each row put the expected part on the trial gun. With the placement markers hidden, each mount appeared seated at its default stop. No second sight or obvious clipping was visible. The owned weapon serialized identically before and after each preview, reset and inventory inspection.

| Native Godot capture | What to check |
| --- | --- |
| [Studio with factory reflex](studio.webp) | The complete carbine fits the preview. The narrow picker shortens the name. The order shows the full model. |
| [Physical bench with AR-1 Sentinel](sentinel.webp) | The owned sight replaces the reflex. Green tint and rail markers belong to the selected slot. The AR-2 Spectre could be previewed but had no counter stock. |
| [First-person FIELD OS inventory](tablet.webp) | The primary slot shows the rebaked silhouette and 30/30 rounds of 9 mm. Fine markings need the larger inspection view. |
| [Rotated inventory inspection](inspection.webp) | Inspect shows the factory assembly, parts, condition and history. The loaded carbine displayed 3.12 kg and a value of 5,770 scrip. |

## Repeat the check

1. Start an isolated bunker profile using the [build-world fixture](../../../tests/test_build_world.gd). Equip a factory `rifle_meridian` with 30 rounds in Primary. Put an AR-1 Sentinel and 3× prism in the stash. Build and finalize `gunsmith_1` in the quarters, then interact with it.
2. In Parts, preview each optic, switch to Presets for a clear view of the mount, then return to Parts and reset. Filter by `AR-`, preview the Sentinel and toggle **Bench / studio**. Reset before closing the panel.
3. In third person, open [inventory](../../../scripts/field_os/spatial_inventory.gd), inspect Primary and drag slightly left and up. Switch to first person and open the inventory tablet.

The temporary harness used Godot 4.7.2 on Linux X11, Forward+ on an RTX 4090, High at 1920 × 1080 with grain, upscaling and VSync off. It used an isolated save directory and omitted the Windows-only extension. It saved the viewport after 14 settling frames per capture. Whole-frame draw calls sampled in capture order were 2,541, 2,515, 2,698 and 283. These counts include the scene and UI.

This pass covers previews at the default stops and the views above. Purchases, permanent assembly, other rail positions and other resolutions were outside this check. Both Meridian runs and a repeat with the M45 passed the harness checks. Godot reported seven leaked texture RIDs at shutdown in all three runs. Their source remains unresolved.

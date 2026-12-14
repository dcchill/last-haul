# Last Haul equipment review

**14 December 2026 · Woodlands and Station 07 · Codex**

The owner approved the [AK-47 study](../README.md). The working project now has its four GLBs, three maps and two sizes of the three related inventory images. Godot measured the same assembly as the approved pilot. The nine other defaults match the original game. All twelve protected Parallax files retained their original hashes.

**Eight designs remain in the private playable copy for review.** They cover all remaining catalog defaults. The optional HD set, gameplay data, balance, character rig, unrelated variants and map sources are unchanged by this work.

![Eight review models after export from the Godot assembly](studio.jpg)

## Open the review

From the repository root, open `../last-haul-staging/atelier-02/`. The launchers use this machine's Godot 4.7.2 executable.

| File | Use |
| --- | --- |
| `Review collection.cmd` | Start at the Station 07 doorway with the review overlay and High settings. |
| `Review collection Low.cmd` | Use the lighter preset on integrated graphics. |
| `Play staging.cmd` | Start the standard title screen in the isolated project. |
| `review.html` | Open the offline comparison. Up and down change items. Left and right change views. B switches original and review. Drag to compare the two captures. |

Page Up and Page Down cycle through the eight studies, the approved pilot and the reference. Home returns to the doorway. F6 toggles day and evening. The review scene uses a fresh preview profile. The copy has its own Godot user directory named `Last Haul Atelier`. Keep the entire directory together.

## A and B · Reference and visual decisions

The [art bible](../../../../ArtDirection/LAST_HAUL_ART_BIBLE.md), [Woodlands captures](../../../../Woodlands/README.md) and [revised Station 07 office](../../../../Woodlands/station07/after-desk.jpg) set the lighting, scale and level of close detail. The [Field 07 profile](../../../../../tools/weapons/atelier/field07.json) describes the benchmark's edge highlights, sparse broad planes, wear and material separation. Its 5,528 triangles and nine visible surfaces are a useful comparison. Its pale palette and lettering remain specific to Parallax.

The [photo register](../../Reconstruction/README.md) and owner-supplied images informed four designs. Each overlap below compares one aligned silhouette at fixed length. Photo shadows, bright areas, cropped details and perspective affect those figures. Depth, the far face, ends and exact markings are incomplete. The measurements describe projections and cannot certify a three-dimensional likeness.

| Study | Source and visual findings |
| --- | --- |
| M4 Carbine | Rotated owner photograph, 88.4% mask overlap. The short rear silhouette and upper arch stay separate. The polished edge transitions are smoother after increasing sampling on the curved forms. |
| M16 Rifle | Lower photographic view, 83.7%. A continuous rear slope and longer ribbed surface distinguish the second edition. The ridges intermittently cover the thin side trim in the close study. |
| Galil | Lower view of the paired photograph, 82.2%. The warm panel offsets the dark central mass. Separating coincident end faces removed a visible diagonal streak. The alternate design in the photo folder was excluded. |
| Model 700 Hunting Rifle | Cropped right profile, 83.3%. Excluded the optional top accessory to match the game's default. The direction of the grain follows the sweep of the timber. The doorway produces the strongest reflection. |
| P9 Service Pistol | Original fictional study. The selected contour avoids the broken rear slope of the second concept. Adjusting the studio camera kept the upper edge in frame. The inset and small inscription remain on opposite sides. |
| Mason 12 Farmhand | Original fictional study. Two timber areas contrast with a long, cool edge. The small marking stays on one face and the dark inset remains offset on the other. |
| K-45 Hornet | Original fictional study. The open rear contour and narrow lower plane read clearly in profile. An extra clay pass corrected the fit. Small gold marks disappear in deep shade. |
| Vektor M45 | Original fictional study. The broad muted green surface contrasts with a dark edge. A revised clay pass tightened the camera framing while retaining different relief on the left and right. |

## C and D · Geometry, materials and game integration

The [local studio](../../../../../tools/weapons/atelier/README.md) draws the exteriors from empty scenes. The old game files supply boundaries, routing, marker transforms and material names. Each surface region records its symmetry class and allowed side. Only explicitly approved regions receive symmetric treatment. The exporter checks both sides and compares transformed corners, normals, tangents and UVs with the packed study. All seven new family atlases have zero overlapping texture pixels in the raster check.

Every family has a 2048² color, normal and packed occlusion, roughness and metal atlas. Grain comes from project material sources. Rubs follow exposed edges and handled surfaces. Large protected planes remain quiet. The two service variants share one atlas. The Galil default uses an independent atlas to preserve older optional variants. The selected package contains 48 source files including the pilot. The icon baker produced 46 images in the review copy.

The first game test flagged low mesh detail on both service editions and a camera alignment issue on Vektor. The revised service studies add contour samples to the curved surfaces. A failed UV layout was retained and the replacement atlas was checked again. The revised Vektor went through a fresh clay review. The tests and camera markers remain unchanged.

The staged assemblies preserve gameplay, node transform and mount hashes. Visual bounds fit the original envelopes within a 0.01 mm numerical tolerance. All visible surfaces have normal maps and tangents. The part scan covers 90 catalog entries in five appearances. Only 14 entries change geometry. This checks loading and material routing. It does not cover every combination in motion.

## E · Gameplay views

![Station 07 approach and nearest player crops](station.jpg)

The gallery pairs the original and revised High preset views at 1920 × 1080 and 100° field of view. An initial isolated run at 80° was set aside. Weather, animation timing and the small final walking offset can differ between takes. The review includes daylight, the approach, the interior, evening, added light, walking, close focus, animation, chase, side view, inventory and pickup. Ten additional studio views per item use the actual assemblies exported from Godot. The material studies show the authoring scene separately.

The dark finishes lose fine separation against foliage and under the unlit edge of the office. The warmer interior light separates the wood and dark trim. White Field 07 panels stay easier to read in shade. The gallery links each item to its corresponding Parallax comparison. A new dusk or fog pass, light alone without room illumination, post-processing disabled, extended motion and other hardware remain unverified.

## F · Performance and checks

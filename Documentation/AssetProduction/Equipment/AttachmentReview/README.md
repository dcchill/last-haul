# Last Haul attachment review

## Rail placement

The [rail placement audit](Rails/README.md) covers 22 weapons and 143 parts, with a placement table, Gunsmith controls and matched Woodlands views of the M4 holo.

## Angled foregrips

The [Godot comparison](angled-grips.jpg) shows the seven corrected rail grips in inventory, on the MCX, in the support hand and in Woodlands. The muzzle points left in both side views. The separate SLR grip already faced the correct direction. The catalog meshes were turned 180 degrees around their vertical axes, retaining the rail seats, texture coordinates and triangle counts. The exporter now uses the angled sheet's forward axis. Support markers and finger poses were refitted to the rotated geometry.

Godot 4.7.2 passed 7,368 attachment and weapon part checks including 14 direction and contact checks. All seven grips recovered after an interrupted reload in the preview. The optional geometry audit still reports possible firing-thumb clipping on the M200 and L115A3 with these grips. It also flags other accessories and the known M4 and MCX body wrist errors during movement. The MCX Woodlands samples averaged 2.12–2.71 ms per frame at 1080p on an RTX 4090 with 1,460 draw calls for each build. Other hosts were checked programmatically.

## Earlier attachment review

[Per-item manifest](manifest.csv) · [Zenit reference sheet](references.jpg) · [Matched gameplay views](paired.jpg) · [Renderer comparison](renderer.jpg)

Godot 4.7.2 • 15 December 2026 • 97 live attachment IDs across 14 slots

## Art decisions

The [live catalog](../../../../data/attachments.json) includes older modular parts and additional items outside the original 62-entry production manifest. The seven Zenit models use 1024-pixel color, normal and packed response textures. Four have dedicated atlases and three share one. Their model files, textures, metadata and import settings remained byte-identical. The host substitution for the assembled set also remains intact.

In the neutral views, the graphite finish varies between bright narrow edges and broad, quieter surfaces. The skeletal outlines read across the whole frame. Small ribs and recesses catch light even on the shortest pieces. The Woodlands view makes the contrast between the worn top edges and the darker side walls particularly clear.

I retained the existing silhouettes and node structure. I treated 81 items as targeted refinements. Of these, 36 received additional modeled profiles and a material pass, and 45 received a material pass alone. No item received a complete rebuild. Nine other items retain their existing Checkpoint, Galil or hardwood art because their contours, material separation and wear already match their current host collections. These judgments are open to art review. Some broad panels and end faces still look simpler than the Zenit examples.

The new geometry follows existing exterior surfaces. Raised rims and pressed borders catch light at grazing angles. The texture pass uses local mesh coordinates to place molded checkering, breaks between materials, recessed patterns and polished edges. Grip panels have denser texture than flat housings. The painted service stripes, amber wood, muted olive furniture and cooler Eidolon finish keep their own colors. The first calibration pass put too much small detail over inset panels. The final pass reduced overlapping grooves and simplified the AK and Vektor surfaces. The apparent openings in the texture pass are relief details. They do not change the silhouette.

## Evidence

The following studio pairs show earlier art on the left and revised art on the right. Cameras use a common direction and orthographic fit per object with two neutral directional lights. Different items have different magnification. The comparison sheets include unchanged items.

[01](sheet-1.jpg) · [02](sheet-2.jpg) · [03](sheet-3.jpg) · [04](sheet-4.jpg) · [05](sheet-5.jpg) · [06](sheet-6.jpg) · [07](sheet-7.jpg) · [08](sheet-8.jpg) · [09](sheet-9.jpg)

Each mounted capture uses the first successful configuration from the project attachment tests. Each stack survived a JSON round trip before rendering. The manifest lists platform candidates separately from the actual host used. Related paths are relative to assets/weapons. The shared barrel entries retain their different visibility rules. The front companion, local Galil optic, paired Galil appearance, integrated Parallax sensor and assembled Zenit host remain under the existing loader.

[Mounted 01](mounted-1.jpg) · [Mounted 02](mounted-2.jpg) · [Mounted 03](mounted-3.jpg) · [Mounted 04](mounted-4.jpg)

The FIELD OS inspection widget rendered 97 defaults and 236 additional finishes into fresh viewports. Each image had nonempty bounds. The sheets below cover the 59 items with custom colors. The color overrides replace the painted markings while preserving the normal and packed response maps. No static icon assignments or UI dimensions changed.

[Finishes 01](field-1.jpg) · [Finishes 02](field-2.jpg) · [Finishes 03](field-3.jpg) · [Finishes 04](field-4.jpg) · [Finishes 05](field-5.jpg)

[First person, aiming, third person and reload](raid.jpg) · [Night, torch and dropped views](lighting.jpg) · [Woodlands comparison](paired.jpg)

The Woodlands capture used the raid review scene with the assembled Zenit preset added locally. The later pickup runs omitted the traversal step after a player death obscured the camera. The displayed pickup images are from surviving players. The studio and inspection captures use the normal runtime model builders.

## Technical checks

- The final Godot import logged no errors. A previous parallel import regenerated four texture sidecars. The original UIDs and compression settings were restored and reimported. The source audit checked image links, index ranges, node and material definitions. All 13 edited atlas sets retain their original 2048-pixel size. The 36 GLBs and 39 PNGs added approximately 11.7 MiB to source assets.
- The default collection measured 388,421 triangles before and 409,381 after, counting each loose item once. The sum includes shared geometry. It represents the catalog, not one frame. All 270 default surfaces retain tangents, 267 have LODs and 253 have mapped normals. The four override sweeps each retained 213 surfaces, 211 with LODs and 196 with mapped normals. No missing materials appeared. All 36 geometry changes were confined to the intended entries. No gameplay data, shaders, lighting settings or runtime scripts changed.
- The six suites for weapons, weapon parts, attachments, Parallax, inventory and thermal behavior completed 9,048 checks with zero assertion failures. An initial sandboxed run could not write a migration save and was discarded. The rerun had access to test storage. Engine diagnostics included navigation mesh warnings and, at shutdown, 25 leaked objects, five resources still in use and an allocator warning. OpenGL raid reviews reported four leaked textures at shutdown both before and after the art pass. These diagnostics remain unresolved.

### Performance sample

Intel Iris Xe, OpenGL Compatibility, Woodlands, 1920 × 1080, Low preset, render scale 0.67. The first two rows use the same fitted Parallax. This pairing samples texture changes. It does not isolate the performance of the new geometry. The additional rows give context for more complex configurations.

| Run | Mean ms | p95 ms | Draw calls | Primitives | Texture MiB | Video MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Fitted Parallax before | 14.87 | 28.57 | 667 | 331203 | 253 | 377 |
| Fitted Parallax after | 13.15 | 19.50 | 667 | 331203 | 253 | 385 |
| M4 alternate after | 14.83 | 20.59 | 706 | 344348 | 293 | 411 |
| Parallax olive after | 13.88 | 17.80 | 674 | 335459 | 253 | 380 |

Video memory increased by 8 MiB in the paired sample. The texture counter, primitive count and calls stayed constant. Individual timings vary with concurrent work. These single runs cannot establish a speedup or explain the video counter difference.

### Open checks

[The rainy thermal view](renderer.jpg) displayed scene detail on Forward+ and a black field with the overlay on Compatibility in two trials. The same nine-part stack restored successfully. No earlier capture of this specific configuration establishes when the discrepancy started. The thermal display code remains unchanged. Exhaustive in-raid combinations, every animation and toggle, the full modification-screen flow, icon cache invalidation across upgrades, distant LOD transitions and other hardware remain unverified. The collection has not received final visual sign-off.

## Sources and repeatability

All outputs derive from project-owned artwork already in the workspace. No third-party assets were added. The editable pass uses [Blender geometry](../../../../tools/weapons/attachments/sculpt_trim.py) and [atlas painting](../../../../tools/weapons/attachments/relief_pass.py). The input to both tools is a separate copy of the original assets/weapons tree under SOURCE_ROOT, before this pass. The affected inputs matched commit da14e190. Keep that copy outside the import tree. Both tools write into the working project. Rebuilding from the historical batch generators alone would lose intervening art changes.

Run from the project root with Blender 5.3, Python 3.12 with NumPy, SciPy and Pillow, and Godot 4.7.2. Use absolute paths for the three capture directories. The [review scene](../../../../tools/weapons/attachments/catalog_review.tscn) uses the existing attachment test helpers for host selection.

    blender -b --python-exit-code 1 -P tools/weapons/attachments/sculpt_trim.py -- SOURCE_ROOT
    python tools/weapons/attachments/relief_pass.py SOURCE_ROOT
    godot --headless --path . --import
    python tools/weapons/audit_art.py
    godot --path . --rendering-method gl_compatibility res://tools/weapons/attachments/catalog_review.tscn -- LOOSE
    godot --path . --rendering-method gl_compatibility res://tools/weapons/attachments/catalog_review.tscn -- MOUNTED --mounted
    godot --path . --rendering-method gl_compatibility res://tools/weapons/attachments/catalog_review.tscn -- FIELD --field


## BCM and Freeman orientation

21 December 2026. The supplied BCM and FREEMAN foregrips faced backward in the baseline M249 Field assembly. Both meshes now turn 180° around the existing vertical pivot. The source export orientations, support-hand anchor positions and asymmetric rail footprints follow the turn. The inventory icons were rebaked from FIELD OS.

Godot 4.7.2 matched mounted and loose views for both grips are in the `before-mounted`, `after-mounted`, `before-loose` and `after-loose` folders under `%TEMP%/last-haul-foregrip-orientation`. The mounted views confirm that both clamps remain seated and the grip bodies face the corrected direction. The [approved Woodlands deployment view](../../../Woodlands/after/deployment.jpg) guided the gameplay distance check. The revised Woodlands daytime captures are in `after-bcm` and `after-freeman`. The M249 body obscures the grips in that first-person view, so the mounted profiles provide the orientation evidence.

The GLB buffers match the baseline byte for byte. Godot measured 2,400 triangles and one normal-mapped surface with tangents and LODs per grip. The weapon, attachment, Parallax, inventory and thermal suites passed 30,159 assertions, including 9,093 rail stops. The compile check passed 674 scripts. Navigation and shutdown diagnostics also appeared in the baseline. Frame timing, animation poses, and alternate lighting remain unverified.

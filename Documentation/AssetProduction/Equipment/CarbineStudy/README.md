# Field 07 M4 exterior study

**Pending owner review.** Local Blender 5.3.0 and Godot 4.7.2 Forward+ on Intel Iris Xe. No live replacements, gameplay edits or third-party generation. The [Atelier study](../Atelier/Collection/README.md) supplied the assembly, original finishes and animation hierarchy. The new geometry replaces the continuous ribbed surface with an olive faceted shell, diagonal relief and matching asymmetric side trim. New artwork includes the station stripe, local serial, roughness variation and grain normal. Retain existing project provenance and review restrictions.

[Packed editable source](field07.blend) and [standalone export](field07.glb). This assembled preview does not replace modular files. The packed source keeps the new pieces separate. Export joins them on an evaluated copy.

| View | Atelier | Field 07 |
| --- | --- | --- |
| Profile | ![Base](base_left.png) | ![Candidate](field07_left.png) |
| Reverse | ![Base](base_right.png) | ![Candidate](field07_right.png) |
| Quarter | ![Base](base_quarter.png) | ![Candidate](field07_quarter.png) |
| Close | ![Base](base_near.png) | ![Candidate](field07_near.png) |
| Shade | ![Base](base_shade.png) | ![Candidate](field07_shade.png) |

## Acceptance notes

The [Blender sheet](checks/review_sheet.png) shows profile, underside visibility in the oblique view, top width and wire density. The [glossy detail](detail.png) checks the highlight across the new relief. Corrections addressed warped quads, edge shading, reversed graphics, offset trim, missing tangents and the changed mesh origin. Scenario's shading audit returned no flags on the new pieces. The repeated bevels are expensive and the fine print reads best in profile. Shade loses some dark detail. The close view uses a fixed camera without arms or gameplay shaders.

| Measurement | Atelier | Field 07 |
| --- | ---: | ---: |
| Triangles | 25,464 | 35,908 |
| Surfaces with tangents and both UV sets | 25 | 28 |
| Normal mapped | 25 | 25 |
| Imported surfaces with LOD | 23 | 26 |

All 32 node names, local transforms and child relationships match. Three new trim finishes use constant material factors. Blender warned about shared texture sampler selection. No tangent warning remained. The extra 10,444 triangles and three surfaces warrant optimization before deployment. Frame time, full raid lighting, animation, material overrides, inventory, collision and release builds remain unverified.

## Reproduce

Run finish.py with Pillow, NumPy and Consolas Bold. Run Blender in background with factory startup, Python exit code 1 and study.py. This rebuild uses the private Atelier export at the path in study.py and overwrites the local candidate. Run python verify.py. The packed source opens independently. For the matched renders copy the Atelier export as base.glb, field07.glb and review.gd into an isolated Godot project. Import headlessly, then run with a display at 1600x900 using --script res://review.gd -- OUTPUT_DIRECTORY. The project Documentation directory remains ignored by the game.

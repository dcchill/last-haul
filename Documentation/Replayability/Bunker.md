# Field case placement check

Protected hub control, 22 December 2026 on bdd54b43 plus the regional work. The architecture verifier expects this placement record and six views. The archive was absent, so these are fresh test captures of the existing upgrade. No hub asset, interface, item or gameplay definition changed. “Before” shows the wooden table and “after” shows the fitted case during the same session.

| Camera | Wooden table | Upgraded case |
| --- | --- | --- |
| Aisle | [Approach](case/before_approach.jpg) | [Approach](case/after_approach.jpg) |
| At the table | [Near](case/before_near.jpg) | [Near](case/after_near.jpg) |

In quarters 1 the existing table at (2.5, 4, 25.2) supports the bottom of the open case. From [the side](case/side.jpg) the hinge and open lid leave the aisle accessible. At 1.61 m eye height the long tray and three forward sockets can be seen with [the case light disabled](case/unlit_near.jpg). [Collection panel](case/collection.jpg) and [workbench](case/maintenance.jpg) are separate checks. Only this placement was inspected.

The unedited [test](../../tests/test_field_case.gd) requests an unavailable item ID, `rifle_m4_carbine`. Both [original](../Environment/Photoreal/checks/before-case.txt) and [current](../Environment/Photoreal/checks/field-case.txt) runs failed to display that object. This issue stays open. For the placement check a temporary copy used the catalogued `rifle_ak47` in that slot. It exercised the original gameplay, rendering, inventory, reload and guest checks. [179 checks passed](../Environment/Photoreal/checks/case-fit.txt) with that fixture, including the captures. Godot reported seven leaked texture handles at shutdown.

To reproduce on a disposable checkout, copy the test runner scene, its script and the field case suite into a scratch directory inside the project. Point the scene and the runner's field case preload at the two copies and replace the single unavailable ID in the copied suite. Create the image directory and run with `LH_SUITES=field_case`, `LH_CASE_CAPTURE` set to the absolute output directory and a fresh profile. Use Godot 4.7.2 Forward+ at 1920 × 1080 with VSync disabled. The existing test sets FOV 65° and uses 65 settling frames and 90 timing intervals.

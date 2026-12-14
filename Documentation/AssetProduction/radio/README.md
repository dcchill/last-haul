# Station 07 receiver proof

[Packed Blender source](receiver.blend) and [GLB](receiver.glb). Original decorative study based on the [desk view](../../Woodlands/station07/after-desk.jpg). Pending owner review. No registry or map changes.

[Godot approach](approach.png), [close](near.png), [shade](shade.png), [rear](rear.png), [Blender sheet](checks/review_sheet.png), [tuner](tuner.png) and [audit](audit.json).

The offset display and speaker remain distinct at desk distance. Shorter controls reveal the lower legends. Grain and contact marks are primarily in color. The back remains simpler and dark under side lighting. Editable capped solids have n-gon warnings. The game copy is triangulated. The source assembly passed the delivery gate and four representative shading checks returned no flags.

Blender 5.3.0, 23,208 triangles. Godot 4.7.2 Forward+ measured 8 surfaces and 9 visible draws including the desk. No live raid, frame timing, collision or interaction testing. Rebuild with fascia.py using Pillow, NumPy and Consolas Bold, then run build.py in background Blender with factory startup. Import the GLB in a separate Godot project and run inspect.gd at 1600x900 with an absolute output directory after --.

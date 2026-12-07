# Rematerial atlases

Maps and UVs for the four validation samples (filing cabinet, AK-47, Collector, Runner).
Painted for Last Haul by `tools/realism/blender/remat.py` from each model's own geometry,
colours and painted textures, so they carry the credits of the source models
(see the CREDITS files beside those assets). Nothing new is third-party.

    godot --headless --path . --script res://tools/realism/export_remat.gd -- <work_dir>
    blender -b --factory-startup -P tools/realism/blender/remat.py -- <work_dir>
    godot --headless --path . --import

extends SceneTree
## Writes data/scav_ai/default.tres from the native defaults, so every tunable is visible and
## editable as a Godot resource. Run after changing a default in native/src/core/config.cpp:
##   godot --headless --path . --script res://tools/scav_ai/export_config.gd
## Map overrides (data/scav_ai/maps/*.tres) are hand-edited and never overwritten here.

func _init() -> void:
	if not ClassDB.class_exists("ScavSim"):
		push_error("ScavSim is not loaded: build native/ first (see native/README.md)")
		quit(1)
		return
	var sim: RefCounted = ClassDB.instantiate("ScavSim")
	var cfg := ScavAIConfig.new()
	cfg.settings = sim.default_config()
	cfg.region_cell_m = 70.0
	cfg.link_range_m = 120.0
	cfg.link_neighbours = 6
	cfg.squad_split_m = 60.0
	cfg.notes = "Native defaults (%s). Regenerate with tools/scav_ai/export_config.gd; put map changes in data/scav_ai/maps/<zone>.tres." % sim.version()
	DirAccess.make_dir_recursive_absolute("res://data/scav_ai/maps")
	var err := ResourceSaver.save(cfg, ScavAIConfig.DEFAULT_PATH)
	if err != OK:
		push_error("Could not save %s: %s" % [ScavAIConfig.DEFAULT_PATH, error_string(err)])
		quit(1)
		return
	# Check the round trip: the saved data configures cleanly.
	var issues: PackedStringArray = sim.configure((load(ScavAIConfig.DEFAULT_PATH) as ScavAIConfig).settings)
	for i in issues:
		push_error(i)
	print("wrote %s (%d sections, %d issues)" % [ScavAIConfig.DEFAULT_PATH, cfg.settings.size(), issues.size()])
	quit(0 if issues.is_empty() else 1)

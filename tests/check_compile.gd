extends SceneTree
## Fast compile check: loads every script under res://scripts and res://tests.
##   godot --headless --path . --script res://tests/check_compile.gd

func _initialize() -> void:
	# Autoload singletons are only registered once the main loop runs.
	await process_frame
	var bad := 0
	var n := 0
	for root in ["res://scripts", "res://tests"]:
		for p in _scripts(root):
			n += 1
			var s = load(p)
			if s == null or not (s as Script).can_instantiate():
				bad += 1
				printerr("COMPILE FAIL ", p)
	print("compiled %d scripts, %d failures" % [n, bad])
	quit(1 if bad > 0 else 0)

func _scripts(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if d.current_is_dir():
			if not f.begins_with("."):
				out.append_array(_scripts(dir + "/" + f))
		elif f.ends_with(".gd"):
			out.append(dir + "/" + f)
		f = d.get_next()
	return out

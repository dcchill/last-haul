extends Node
## One-off generator for the Everglades map:
##   godot --headless --path . res://tools/maps/everglades/build.tscn [-- --buildings-only] [--only=a,b]
## It overwrites scenes/maps/everglades. The scenes are ordinary map scenes afterwards;
## once they have been edited by hand, don't run this again.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const Shells := preload("res://tools/maps/everglades/shells.gd")
const Camp := preload("res://tools/maps/everglades/camp.gd")

func _ready() -> void:
	for d in ["buildings", "districts", "meshes"]:
		DirAccess.make_dir_recursive_absolute(Gen.ROOT + d)
	var only := PackedStringArray()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",")
	# --camp reuses authored rooms and only redraws the occupied camp
	# envelopes. Never send these revised plans to the legacy shell bake.
	var camp_only := "--camp" in OS.get_cmdline_user_args()
	var check := "--check" in OS.get_cmdline_user_args()
	var legacy := PackedStringArray()
	var ok := true
	for key: String in Shells.Specs.BUILDINGS:
		if not only.is_empty() and not only.has(key):
			continue
		if key in Camp.PROGRAMS:
			ok = Camp.new().retrofit(key,check) and ok
		else:
			legacy.append(key)
	if camp_only or check or not ok:
		get_tree().quit(0 if ok else 1)
		return
	var warnings: Array = [] if legacy.is_empty() else Shells.build_all(legacy)
	for w in warnings:
		print("BUILD warning: ", w)
	print("BUILD buildings done, %d warnings" % warnings.size())
	if not "--buildings-only" in OS.get_cmdline_user_args():
		var world: RefCounted = (load("res://tools/maps/everglades/world.gd") as GDScript).new()
		world.build()
		for w in world.warnings:
			print("BUILD warning: ", w)
	print("BUILD done")
	get_tree().quit()

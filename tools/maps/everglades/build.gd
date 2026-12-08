extends Node
## One-off generator for the Everglades map:
##   godot --headless --path . res://tools/maps/everglades/build.tscn [-- --buildings-only] [--only=a,b]
## It overwrites scenes/maps/everglades. The scenes are ordinary map scenes afterwards;
## once they have been edited by hand, don't run this again.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const Shells := preload("res://tools/maps/everglades/shells.gd")

func _ready() -> void:
	for d in ["buildings", "districts", "meshes"]:
		DirAccess.make_dir_recursive_absolute(Gen.ROOT + d)
	var only := PackedStringArray()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",")
	var warnings: Array = Shells.build_all(only)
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

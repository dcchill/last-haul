extends Node
## Reports map relief that lies under or against things that need flat ground.
##   godot --headless --path . res://tools/maps/relief_check.tscn -- [--zone everglades] [--png <file>]
## --png also writes a top-down picture of the flat areas and the relief (2 px per metre).
## Exit code 1 when something is wrong.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var opt := {"zone": "perimeter", "png": ""}
	for i in range(0, args.size() - 1, 2):
		opt[args[i].trim_prefix("--")] = args[i + 1]
	var glades: bool = opt.zone == "everglades"
	var path := "res://scenes/maps/everglades/everglades.tscn" if glades else "res://scenes/maps/outbreak_perimeter/outbreak_perimeter.tscn"
	var bounds := Rect2(-412.1, -187.5, 625.0, 625.0) if glades else Rect2(-350, -210, 700, 420)
	var Relief: GDScript = load("res://tools/maps/relief.gd")
	var map: Node = (load(path) as PackedScene).instantiate()
	var relief: RefCounted = Relief.new()
	relief.collect(map)
	var bad: Array = relief.violations(map)
	for v: Dictionary in bad:
		print("RELIEF %s covers flat ground at %s (%d points): %s %s" % [v.feature, (v.at as Vector2).round(), v.count, v.kind, v.area])
	for terrain: Node in Relief.terrains(map):
		for w: String in terrain._get_configuration_warnings():
			print("RELIEF warning: ", w)
			bad.append(w)
	if opt.png != "":
		relief.picture(map, bounds).save_png(opt.png)
	print("RELIEF %d problems, %d flat areas" % [bad.size(), relief.areas.size()])
	map.free()
	get_tree().quit(1 if not bad.is_empty() else 0)

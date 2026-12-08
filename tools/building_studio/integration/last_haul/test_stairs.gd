extends SceneTree
## Deferred loading lets the target game's autoloads initialize before Player/Raid compile.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var runner := Node3D.new()
	runner.set_script(load("res://tools/building_studio/integration/last_haul/stairs_review.gd"))
	root.add_child(runner)

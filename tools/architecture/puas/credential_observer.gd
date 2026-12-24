extends "res://scripts/world/puas/city_runtime.gd"
## Headless gallery preparation. Run the same release operations with the
## observer disabled, and stop before attempting to capture any frames.
func _photograph() -> void:
	var observer := player.global_transform
	var released := 0
	var staging := load("res://scripts/world/puas/plates.gd")
	if not staging:
		_reject("Missing gallery script")
		return
	for id: String in buildings:
		var parcel: Dictionary = buildings[id].plan
		if parcel.access != "conditional":
			continue
		if not await preload("res://scripts/world/puas/plate_access.gd").release(self,id) \
				or not player.global_transform.is_equal_approx(observer):
			_reject("Reader or observer at " + id)
			return
		released += 1
	print("CITY observer released=",released)
	var tree := get_tree()
	tree.create_timer(.25).timeout.connect(tree.quit)
	queue_free()

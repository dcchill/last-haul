extends "res://tests/screenshot.gd"
## Review renders for the modular props.
##   godot --path . --position -4000,-4000 res://tools/modular/review.tscn -- <view> <out.png>
## Views: msheet:<columns>:<kind>|<kind>...   close grid at true scale
##        mroom:<raid spec>;<kind>@x,y,z,yaw;...   the kinds placed in a loaded zone (LH_ZONE)

func _build_view() -> void:
	if view.begins_with("msheet:"):
		var a := view.split(":", true, 2)
		_sheet(int(a[1]), a[2].split("|"))
	elif view.begins_with("mroom:"):
		var parts := view.substr(6).split(";")
		await _view_raid(parts[0])
		var zone: Zone = null
		for z: Zone in get_tree().root.find_children("*", "Node3D", true, false).filter(func(n): return n is Zone):
			zone = z
		for i in range(1, parts.size()):
			var kind := parts[i].get_slice("@", 0)
			var at := parts[i].get_slice("@", 1).split_floats(",")
			zone.place(zone, kind, Vector3(at[0], at[1], at[2]), at[3])
		for i in 20:
			await get_tree().process_frame
	else:
		await super()

func _sheet(columns: int, kinds: PackedStringArray) -> void:
	var cell := Vector2(0.0, 0.0)
	for k in kinds:
		var b: AABB = Props.entry(k).mesh.get_aabb()
		cell = cell.max(Vector2(b.size.x + 0.45, b.size.y + 0.4))
	var rows := ceili(float(kinds.size()) / columns)
	var size := Vector2(cell.x * columns, cell.y * rows)
	var mid := Vector3(0, size.y * 0.5, 0)
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var fov := 24.0
	var dist := maxf(size.y, size.x / aspect) * 0.56 / tan(deg_to_rad(fov * 0.5))
	var r := _studio(mid + Vector3(dist * 0.28, dist * 0.2, dist), mid, fov)
	(r.get_child(1) as DirectionalLight3D).rotation_degrees = Vector3(-34, 24, 0)
	(r.get_child(1) as DirectionalLight3D).light_energy = 2.2
	for i in kinds.size():
		var b: AABB = Props.entry(kinds[i]).mesh.get_aabb()
		var pos := Vector3((i % columns + 0.5) * cell.x - size.x * 0.5, (rows - 1 - i / columns) * cell.y + 0.1, 0)
		var shelf := MeshKit.new()
		shelf.box("concrete", pos + Vector3(0, -0.04, 0), Vector3(cell.x - 0.06, 0.06, 1.2))
		r.add_child(shelf.build_instance())
		Props.place(r, kinds[i], pos - Vector3(b.get_center().x, b.position.y, 0), 0.0, false)

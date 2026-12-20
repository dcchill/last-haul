extends Node3D
## Print the exact source path and floor envelope of authored fixtures.
const Audit := preload("res://tests/test_layouts.gd")
func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_cmdline_user_args().has("stage"):
		for key in ["bait_marina","boat_shed","ranger_station","gulf_lodge","cook_shack"]:
			var b := (load("res://scenes/maps/everglades/buildings/"+key+".tscn") as PackedScene).instantiate()
			preload("res://tools/maps/everglades/fixtures.gd").fit(b,key)
			preload("res://tools/maps/everglades/gen.gd").save_scene(b,"res://.tmp/"+key+".tscn")
			b.free()
		get_tree().quit()
		return
	var audit := Audit.new()
	var failures := 0
	for id: String in OS.get_cmdline_user_args():
		var z := Raid.make_zone(id)
		add_child(z)
		var surveyed := 0
		for b in z.find_children("*","Node3D",true,false):
			if not b is MapBuilding:
				continue
			# Some authored fixtures are siblings of the MapRoom. Resolve
			# by their transform in the right sector, including below grade.
			var pieces := []
			var rooms := []
			for child in b.find_children("*","Node3D",true,false):
				if child is MapRoom and child.building()==b:
					rooms.append(child)
				if (child is MapContainer or child is MapFurniture) and child.building()==b:
					pieces.append([child.kind,b.global_transform.affine_inverse()*child.global_transform,child])
			for room: MapRoom in rooms:
				var issues := {}
				audit._audit(b,room,pieces,issues)
				surveyed += 1
				for what: String in issues:
					print(id," ",z.get_path_to(room)," ",what," x",issues[what])
					failures += issues[what]
		if surveyed==0:
			push_error("No authored rooms in "+id)
			failures += 1
		print("ROOMS ",id," ",surveyed)
		z.free()
	print("PLACEMENTS ",failures)
	get_tree().quit(1 if failures else 0)

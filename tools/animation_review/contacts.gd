extends Node3D
## Capture the actual view rig and assembled mesh in weapon space. No gameplay.
const Fingers := preload("res://tools/animation_review/fingers.gd")

static func xyz(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var hands := PlayerWeapons.ViewHands.new()
	add_child(hands)
	var defs: Dictionary = ItemDB.items if args.has("armory") else JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json")).items
	for id in defs:
		if not defs[id].has("weapon") or id == "rifle_m4_carbine":
			continue
		if args.has("armory") and not defs[id].weapon.has("pose"):
			continue
		var item := ItemStack.create(id)
		if args.has("bare") and item.parts.has("under"):
			var error := WeaponParts.remove(item,"under",[InvGrid.new(12,12)])
			assert(error.is_empty())
		var gun := WeaponModels.build_stack(item, false)
		add_child(gun)
		var right: Vector3 = gun.get_node("GripR").position
		var left: Vector3 = gun.get_node("GripL").position
		gun.position = PlayerWeapons.HIP_POS
		if id == "launcher_rook":
			var sleeve := ItemModels.build("ammo_rook")
			sleeve.rotation.y = PI * 0.5
			sleeve.position.y = -0.067
			gun.get_node("Mag").add_child(sleeve)
		hands.hold(gun.transform, left, right, true)
		var data := {"rig":Fingers.calibration(hands), "left":xyz(left), "right":xyz(right),
			"mag":xyz(gun.get_node("Mag").position), "action":xyz(gun.get_node("Action").position), "points":{}}
		# The pad meets the back of the stroke. Capture that mesh in the
		# pulled position, separately from the stationary grip envelope.
		if gun.has_node("Trigger"):
			gun.get_node("Trigger").rotation.x = deg_to_rad(-18.0)
		for side in 2:
			var palm := hands._frame(hands.RIGHT_PALM, hands.RIGHT_ACROSS)
			var pivot := right
			if side == 0:
				palm = hands._frame(Vector3(0.6,0.18,-0.8), Vector3(-0.8,0.1,-0.6))
				pivot = left
			var mesh: MeshInstance3D = gun.find_children("*","MeshInstance3D",true,false)[0]
			var snap := Fingers.snapshot(hands, gun, mesh, side)
			snap.erase("vertices")
			snap.palm = Fingers.quat(palm)
			snap.pivot_offset = xyz(Vector3(snap.pivot[0],snap.pivot[1],snap.pivot[2])-pivot)
			data["L" if side == 0 else "R"] = snap
		for mesh: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
			var part := String(gun.get_path_to(mesh)).get_slice("/", 0)
			# The 700's fitted stock includes the entire wooden fore-end.
			if part == "Part_stock" and id == "rifle_rem700":
				part = "Body"
			if part not in ["Mag", "Action", "Trigger", "Body", "Part_handguard", "Part_grip"]:
				continue
			var tr := gun.global_transform.affine_inverse() * mesh.global_transform
			if not data.points.has(part):
				data.points[part] = []
			for s in mesh.mesh.get_surface_count():
				for v in mesh.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var p: Vector3 = tr*v
					if p.z > -0.48 and p.z < 0.32:
						data.points[part].append(xyz(p))
		var file := FileAccess.open(out.path_join(id+".json"), FileAccess.WRITE)
		file.store_string(JSON.stringify(data))
		file.close()
		gun.free()
	get_tree().quit()

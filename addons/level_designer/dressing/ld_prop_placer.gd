class_name LDPropPlacer
extends RefCounted
## Populates rooms and corridors with assets from an LDAssetLibrary based on spatial rules.

static func dress_level(root_3d: Node3D, layout: LDLayout, library: LDAssetLibrary = null) -> Node3D:
	if library == null:
		library = LDAssetLibrary.create_default_library()

	var dressing_root := Node3D.new()
	dressing_root.name = "DressingAndProps"
	root_3d.add_child(dressing_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = (layout.generation_seed + 5555) if layout != null else 54321

	for fl in layout.floors:
		var floor_dressing := Node3D.new()
		floor_dressing.name = "Floor_%d_Props" % (fl.floor_index + 1)
		dressing_root.add_child(floor_dressing)

		for r: LDRoom in fl.rooms.values():
			_dress_room(r, fl, floor_dressing, library, rng)

	return dressing_root

static func _dress_room(r: LDRoom, fl: LDFloor, parent: Node3D, library: LDAssetLibrary, rng: RandomNumberGenerator) -> void:
	var room_props := Node3D.new()
	room_props.name = "Props_%s" % r.name.replace(" ", "_")
	parent.add_child(room_props)

	var elev := fl.elevation
	var r_rect := r.rect
	var r_center := r.get_center()

	# 1. Ceiling Lights
	var light_entries := library.get_entries_for_room(r.room_type, "lighting")
	if not light_entries.is_empty():
		var light_ent: LDAssetEntry = light_entries[0]
		var light_pos := Vector3(r_center.x, elev + fl.ceiling_height - 0.1, r_center.y)
		var light_node := _create_prop_instance(light_ent, light_pos, 0.0)
		# Add practical OmniLight3D
		var omni := OmniLight3D.new()
		omni.light_energy = 0.8
		omni.omni_range = maxf(r_rect.size.x, r_rect.size.y) * 0.75
		omni.omni_attenuation = 1.0
		omni.light_color = Color(0.95, 0.96, 1.0)
		light_node.add_child(omni)
		room_props.add_child(light_node)

	# 2. Wall-aligned furniture (Desks, Cabinets, Racks)
	var furniture_entries := library.get_entries_for_room(r.room_type, "furniture")
	furniture_entries.append_array(library.get_entries_for_room(r.room_type, "storage"))
	furniture_entries.append_array(library.get_entries_for_room(r.room_type, "equipment"))

	var occupied_zones: Array[Rect2] = []

	# Avoid door clearance zones
	for op: LDOpening in fl.openings:
		if op.room_a_id == r.id or op.room_b_id == r.id:
			var door_pos := op.get_world_position_2d()
			occupied_zones.append(Rect2(door_pos.x - 1.2, door_pos.y - 1.2, 2.4, 2.4))

	var wall_edges := r.get_edges() # 0: North, 1: East, 2: South, 3: West
	var wall_inward_norms := [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)]
	var wall_angles := [0.0, PI * 0.5, PI, PI * 1.5]

	for entry in furniture_entries:
		if rng.randf() > entry.placement_probability:
			continue

		if entry.wall_alignment:
			# Pick a wall
			var w_idx := rng.randi() % wall_edges.size()
			var e: Array = wall_edges[w_idx]
			var inward: Vector2 = wall_inward_norms[w_idx]
			var angle: float = wall_angles[w_idx]

			var seg_len: float = e[0].distance_to(e[1])
			if seg_len < entry.dimensions.x + 1.0:
				continue

			var t := rng.randf_range(0.25, 0.75)
			var wall_pt: Vector2 = e[0].lerp(e[1], t)
			var prop_center_2d := wall_pt + inward * (entry.dimensions.z * 0.5 + 0.1)

			var prop_box := Rect2(prop_center_2d.x - entry.dimensions.x * 0.5, prop_center_2d.y - entry.dimensions.z * 0.5, entry.dimensions.x, entry.dimensions.z)

			# Check overlap
			var overlaps := false
			for occ in occupied_zones:
				if occ.intersects(prop_box):
					overlaps = true
					break

			if not overlaps:
				occupied_zones.append(prop_box)
				var prop_pos := Vector3(prop_center_2d.x, elev + entry.dimensions.y * 0.5, prop_center_2d.y)
				var inst := _create_prop_instance(entry, prop_pos, angle)
				room_props.add_child(inst)

				# If this was a desk, try placing a chair
				if entry.id == "prop_desk":
					var chair_pos_2d := prop_center_2d + inward * 0.8
					var chair_pos := Vector3(chair_pos_2d.x, elev + 0.45, chair_pos_2d.y)
					var chair_entries := library.get_entries_for_room(r.room_type, "furniture").filter(func(e): return e.id == "prop_chair")
					if not chair_entries.is_empty():
						var chair_inst := _create_prop_instance(chair_entries[0], chair_pos, angle + PI)
						room_props.add_child(chair_inst)

static func _create_prop_instance(entry: LDAssetEntry, pos: Vector3, yaw: float) -> Node3D:
	if not entry.scene_path.is_empty() and ResourceLoader.exists(entry.scene_path):
		var sc := load(entry.scene_path) as PackedScene
		if sc != null:
			var node := sc.instantiate() as Node3D
			node.position = pos
			node.rotation.y = yaw
			return node

	# Placeholder mesh
	var sb := StaticBody3D.new()
	sb.name = entry.display_name.replace(" ", "_")
	sb.position = pos
	sb.rotation.y = yaw

	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = entry.dimensions
	cs.shape = shape
	sb.add_child(cs)

	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = entry.dimensions

	var mat := StandardMaterial3D.new()
	match entry.category:
		"furniture": mat.albedo_color = Color(0.45, 0.35, 0.25)
		"storage": mat.albedo_color = Color(0.35, 0.40, 0.45)
		"equipment": mat.albedo_color = Color(0.25, 0.30, 0.35)
		"lighting":
			mat.albedo_color = Color(0.9, 0.9, 0.9)
			mat.emission_enabled = true
			mat.emission = Color(0.9, 0.9, 1.0)
			mat.emission_energy_multiplier = 2.0
		_: mat.albedo_color = Color(0.5, 0.5, 0.5)

	box.material = mat
	mi.mesh = box
	sb.add_child(mi)

	return sb

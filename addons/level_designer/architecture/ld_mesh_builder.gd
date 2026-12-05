class_name LDMeshBuilder
extends RefCounted
## Procedural 3D mesh builder that converts LDLayout into solid geometry
## with floors, ceilings, walls, doorframes, window openings, and staircases.

static func build_layout_3d(layout: LDLayout, params: LDBuilderParams = null) -> Node3D:
	if params == null:
		params = LDBuilderParams.new()

	var root := Node3D.new()
	root.name = layout.building_name if not layout.building_name.is_empty() else "GeneratedBuilding"

	var default_mats := _create_default_materials(params)

	for fl in layout.floors:
		var floor_node := Node3D.new()
		floor_node.name = "Floor_%d" % (fl.floor_index + 1)
		root.add_child(floor_node)

		_build_floor_geometry(fl, floor_node, params, default_mats)

	# Build inter-floor stairwells
	if layout.stairwells.size() > 0:
		var stairs_node := Node3D.new()
		stairs_node.name = "Stairwells"
		root.add_child(stairs_node)
		for st in layout.stairwells:
			_build_stairwell_geometry(st, layout, stairs_node, params, default_mats)

	return root

static func _create_default_materials(params: LDBuilderParams) -> Dictionary:
	var mats := {}

	# Floor material
	if params.floor_material != null:
		mats["floor"] = params.floor_material
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.35, 0.38, 0.42)
		m.roughness = 0.8
		mats["floor"] = m

	# Ceiling material
	if params.ceiling_material != null:
		mats["ceiling"] = params.ceiling_material
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.78, 0.80, 0.82)
		m.roughness = 0.9
		mats["ceiling"] = m

	# Wall material
	if params.wall_material != null:
		mats["wall"] = params.wall_material
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.82, 0.84, 0.85)
		m.roughness = 0.85
		mats["wall"] = m

	# Door frame & Trim material
	if params.door_frame_material != null:
		mats["frame"] = params.door_frame_material
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.25, 0.22, 0.20)
		m.roughness = 0.5
		mats["frame"] = m

	# Glass material
	if params.glass_material != null:
		mats["glass"] = params.glass_material
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.4, 0.7, 0.9, 0.4)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
		m.metallic = 0.2
		mats["glass"] = m

	# Corridor floor
	var cf := StandardMaterial3D.new()
	cf.albedo_color = Color(0.28, 0.30, 0.34)
	cf.roughness = 0.7
	mats["corridor_floor"] = cf

	return mats

static func _build_floor_geometry(fl: LDFloor, parent: Node3D, params: LDBuilderParams, mats: Dictionary) -> void:
	var elev := fl.elevation
	var h := fl.ceiling_height

	# 1. Build Room Floors & Ceilings
	for r: LDRoom in fl.rooms.values():
		var room_node := Node3D.new()
		room_node.name = "Room_%s" % r.name.replace(" ", "_")
		parent.add_child(room_node)

		# Floor slab
		var floor_mesh := _create_box_mesh(
			Vector3(r.rect.size.x, params.floor_thickness, r.rect.size.y),
			Vector3(r.rect.position.x + r.rect.size.x * 0.5, elev - params.floor_thickness * 0.5, r.rect.position.y + r.rect.size.y * 0.5),
			mats["floor"],
			params.generate_collisions
		)
		floor_mesh.name = "FloorSlab"
		room_node.add_child(floor_mesh)

		# Ceiling slab
		if params.generate_ceilings:
			var ceil_mesh := _create_box_mesh(
				Vector3(r.rect.size.x, params.floor_thickness, r.rect.size.y),
				Vector3(r.rect.position.x + r.rect.size.x * 0.5, elev + h + params.floor_thickness * 0.5, r.rect.position.y + r.rect.size.y * 0.5),
				mats["ceiling"],
				params.generate_collisions
			)
			ceil_mesh.name = "CeilingSlab"
			room_node.add_child(ceil_mesh)

		# 2. Build Room Walls
		_build_room_walls(r, fl, room_node, elev, h, params, mats)

	# 3. Build Corridors
	for cor: LDCorridor in fl.corridors:
		_build_corridor_geometry(cor, parent, elev, h, params, mats)

static func _build_room_walls(
	r: LDRoom,
	fl: LDFloor,
	room_node: Node3D,
	elev: float,
	h: float,
	params: LDBuilderParams,
	mats: Dictionary
) -> void:
	var edges := r.get_edges()
	for edge_idx in range(edges.size()):
		var p0: Vector2 = edges[edge_idx][0]
		var p1: Vector2 = edges[edge_idx][1]

		# Find all openings on this edge
		var edge_openings: Array[LDOpening] = []
		for op: LDOpening in fl.openings:
			if (op.room_a_id == r.id or op.room_b_id == r.id):
				if _is_opening_on_edge(op, p0, p1):
					edge_openings.append(op)

		if edge_openings.is_empty():
			# Solid wall segment
			var wall := _create_wall_segment(p0, p1, elev, 0.0, h, params.wall_thickness, mats["wall"], params.generate_collisions)
			room_node.add_child(wall)
		else:
			# Wall segment with openings
			_build_wall_with_openings(p0, p1, edge_openings, room_node, elev, h, params, mats)

static func _is_opening_on_edge(op: LDOpening, e0: Vector2, e1: Vector2) -> bool:
	var pos := op.get_world_position_2d()
	var d := e1 - e0
	var l := d.length()
	if l < 0.001:
		return false
	var t := (pos - e0).dot(d / l)
	if t < -0.1 or t > l + 0.1:
		return false
	var proj := e0 + (d / l) * t
	return pos.distance_to(proj) < 0.2

static func _build_wall_with_openings(
	p0: Vector2,
	p1: Vector2,
	openings: Array[LDOpening],
	parent: Node3D,
	elev: float,
	h: float,
	params: LDBuilderParams,
	mats: Dictionary
) -> void:
	var edge_dir := (p1 - p0).normalized()
	var edge_len := p0.distance_to(p1)

	# Sort openings along edge
	var sorted_ops: Array = openings.duplicate()
	sorted_ops.sort_custom(func(a: LDOpening, b: LDOpening):
		return (a.get_world_position_2d() - p0).dot(edge_dir) < (b.get_world_position_2d() - p0).dot(edge_dir)
	)

	var cur_dist := 0.0
	for op: LDOpening in sorted_ops:
		var op_center_dist := (op.get_world_position_2d() - p0).dot(edge_dir)
		var op_start_dist := clampf(op_center_dist - op.width * 0.5, 0.0, edge_len)
		var op_end_dist := clampf(op_center_dist + op.width * 0.5, 0.0, edge_len)

		# Wall segment before opening
		if op_start_dist > cur_dist + 0.05:
			var seg_p0 := p0 + edge_dir * cur_dist
			var seg_p1 := p0 + edge_dir * op_start_dist
			var wall_seg := _create_wall_segment(seg_p0, seg_p1, elev, 0.0, h, params.wall_thickness, mats["wall"], params.generate_collisions)
			parent.add_child(wall_seg)

		# Sub-wall below opening (e.g. window sill)
		if op.sill_height > 0.05:
			var sill_p0 := p0 + edge_dir * op_start_dist
			var sill_p1 := p0 + edge_dir * op_end_dist
			var sill_seg := _create_wall_segment(sill_p0, sill_p1, elev, 0.0, op.sill_height, params.wall_thickness, mats["wall"], params.generate_collisions)
			parent.add_child(sill_seg)

		# Header wall above opening (lintel)
		var op_top := op.sill_height + op.height
		if op_top < h - 0.05:
			var lintel_p0 := p0 + edge_dir * op_start_dist
			var lintel_p1 := p0 + edge_dir * op_end_dist
			var lintel_seg := _create_wall_segment(lintel_p0, lintel_p1, elev, op_top, h, params.wall_thickness, mats["wall"], params.generate_collisions)
			parent.add_child(lintel_seg)

		# Door / Window frame
		if params.generate_door_frames:
			var frame := _create_opening_frame(op, p0, edge_dir, op_start_dist, op_end_dist, elev, params, mats)
			parent.add_child(frame)

		cur_dist = op_end_dist

	# Final wall segment after last opening
	if cur_dist < edge_len - 0.05:
		var seg_p0 := p0 + edge_dir * cur_dist
		var seg_p1 := p1
		var wall_seg := _create_wall_segment(seg_p0, seg_p1, elev, 0.0, h, params.wall_thickness, mats["wall"], params.generate_collisions)
		parent.add_child(wall_seg)

static func _create_wall_segment(
	p0: Vector2,
	p1: Vector2,
	elev: float,
	bottom_y: float,
	top_y: float,
	thickness: float,
	mat: Material,
	collisions: bool
) -> Node3D:
	var length := p0.distance_to(p1)
	if length < 0.01:
		return Node3D.new()
	var wall_h := top_y - bottom_y
	var mid := (p0 + p1) * 0.5
	var angle := -(p1 - p0).angle() # Godot 3D rotation around Y

	var mesh_inst := _create_box_mesh(
		Vector3(length, wall_h, thickness),
		Vector3.ZERO,
		mat,
		collisions
	)

	var node := Node3D.new()
	node.name = "WallSeg"
	node.position = Vector3(mid.x, elev + bottom_y + wall_h * 0.5, mid.y)
	node.rotation.y = angle
	node.add_child(mesh_inst)

	return node

static func _create_opening_frame(
	op: LDOpening,
	wall_origin: Vector2,
	edge_dir: Vector2,
	start_d: float,
	end_d: float,
	elev: float,
	params: LDBuilderParams,
	mats: Dictionary
) -> Node3D:
	var frame_node := Node3D.new()
	frame_node.name = "Frame_%s" % op.id
	var frame_mat: Material = mats["frame"]
	var f_thick := params.wall_thickness + 0.04
	var f_width := 0.08

	var p_start := wall_origin + edge_dir * start_d
	var p_end := wall_origin + edge_dir * end_d
	var angle := -(p_end - p_start).angle()

	frame_node.position = Vector3(p_start.x, elev + op.sill_height, p_start.y)
	frame_node.rotation.y = angle

	# Left jamb
	var left_jamb := _create_box_mesh(
		Vector3(f_width, op.height, f_thick),
		Vector3(f_width * 0.5, op.height * 0.5, 0),
		frame_mat,
		false
	)
	frame_node.add_child(left_jamb)

	# Right jamb
	var right_jamb := _create_box_mesh(
		Vector3(f_width, op.height, f_thick),
		Vector3(op.width - f_width * 0.5, op.height * 0.5, 0),
		frame_mat,
		false
	)
	frame_node.add_child(right_jamb)

	# Top header jamb
	var head_jamb := _create_box_mesh(
		Vector3(op.width, f_width, f_thick),
		Vector3(op.width * 0.5, op.height - f_width * 0.5, 0),
		frame_mat,
		false
	)
	frame_node.add_child(head_jamb)

	# Window glass
	if op.type == LDTypes.OpeningType.WINDOW:
		var glass := _create_box_mesh(
			Vector3(op.width - f_width * 2.0, op.height - f_width * 2.0, 0.02),
			Vector3(op.width * 0.5, op.height * 0.5, 0),
			mats["glass"],
			false
		)
		frame_node.add_child(glass)

	return frame_node

static func _build_corridor_geometry(cor: LDCorridor, parent: Node3D, elev: float, h: float, params: LDBuilderParams, mats: Dictionary) -> void:
	if cor.points.size() < 2:
		return
	var cor_node := Node3D.new()
	cor_node.name = "Corridor_%s" % cor.id
	parent.add_child(cor_node)

	for i in range(cor.points.size() - 1):
		var p0 := cor.points[i]
		var p1 := cor.points[i + 1]
		var l := p0.distance_to(p1)
		var mid := (p0 + p1) * 0.5
		var angle := -(p1 - p0).angle()

		# Corridor Floor
		var fl_seg := _create_box_mesh(
			Vector3(l, params.floor_thickness, cor.width),
			Vector3.ZERO,
			mats["corridor_floor"],
			params.generate_collisions
		)
		var fl_anchor := Node3D.new()
		fl_anchor.position = Vector3(mid.x, elev - params.floor_thickness * 0.5, mid.y)
		fl_anchor.rotation.y = angle
		fl_anchor.add_child(fl_seg)
		cor_node.add_child(fl_anchor)

		# Corridor Ceiling
		if params.generate_ceilings:
			var cl_seg := _create_box_mesh(
				Vector3(l, params.floor_thickness, cor.width),
				Vector3.ZERO,
				mats["ceiling"],
				params.generate_collisions
			)
			var cl_anchor := Node3D.new()
			cl_anchor.position = Vector3(mid.x, elev + h + params.floor_thickness * 0.5, mid.y)
			cl_anchor.rotation.y = angle
			cl_anchor.add_child(cl_seg)
			cor_node.add_child(cl_anchor)

static func _build_stairwell_geometry(st: LDStairwell, layout: LDLayout, parent: Node3D, params: LDBuilderParams, mats: Dictionary) -> void:
	var from_fl := layout.floors[st.from_floor]
	var to_fl := layout.floors[st.to_floor]
	var elev_bottom := from_fl.elevation
	var elev_top := to_fl.elevation
	var height_diff := elev_top - elev_bottom

	var stair_node := Node3D.new()
	stair_node.name = "Stair_%s" % st.id
	stair_node.position = Vector3(st.rect.position.x, elev_bottom, st.rect.position.y)
	parent.add_child(stair_node)

	var num_steps := 18
	var step_w := st.rect.size.x
	var step_d := st.rect.size.y / float(num_steps)
	var step_h := height_diff / float(num_steps)

	for i in range(num_steps):
		var step_pos := Vector3(step_w * 0.5, float(i) * step_h + step_h * 0.5, float(i) * step_d + step_d * 0.5)
		var step_mesh := _create_box_mesh(
			Vector3(step_w, step_h, step_d),
			step_pos,
			mats["floor"],
			params.generate_collisions
		)
		stair_node.add_child(step_mesh)

static func _create_box_mesh(size: Vector3, pos: Vector3, mat: Material, generate_collision: bool) -> Node3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = mat
	mi.mesh = box
	mi.position = pos

	if generate_collision:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		sb.add_child(cs)
		sb.position = pos
		mi.position = Vector3.ZERO
		sb.add_child(mi)
		return sb

	return mi

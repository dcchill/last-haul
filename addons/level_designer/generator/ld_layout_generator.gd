class_name LDLayoutGenerator
extends RefCounted
## Deterministic procedural generator for multi-room, multi-floor building layouts.

static func generate(params: LDGeneratorParams) -> LDLayout:
	var rng := RandomNumberGenerator.new()
	rng.seed = params.seed_value

	var layout := LDLayout.new()
	layout.building_name = params.building_name
	layout.generation_seed = params.seed_value
	layout.grid_size = 1.0
	layout.floors.clear()

	var stair_footprints: Array[Rect2] = []
	if params.num_floors > 1:
		for s in range(params.multi_floor_stairwells):
			var sx := roundf(rng.randf_range(-params.building_width * 0.25, params.building_width * 0.25))
			var sy := roundf(rng.randf_range(-params.building_depth * 0.25, params.building_depth * 0.25))
			stair_footprints.append(Rect2(sx, sy, 4.0, 6.0))

	for f_idx in range(params.num_floors):
		var floor_obj := LDFloor.new(f_idx, float(f_idx) * params.floor_height, params.floor_height - 0.3)
		floor_obj.name = "Floor %d" % (f_idx + 1)
		layout.floors.append(floor_obj)

		_generate_floor_layout(layout, floor_obj, params, rng, stair_footprints, f_idx)

	# Generate inter-floor stairwells
	for f_idx in range(params.num_floors - 1):
		for st_rect in stair_footprints:
			var st := LDStairwell.new("", st_rect, f_idx, f_idx + 1)
			st.direction = Vector2(0, 1)
			layout.stairwells.append(st)

	layout.active_floor_index = 0
	return layout

static func _generate_floor_layout(
	layout: LDLayout,
	floor_obj: LDFloor,
	params: LDGeneratorParams,
	rng: RandomNumberGenerator,
	stair_footprints: Array[Rect2],
	floor_idx: int
) -> void:
	match params.wing_layout:
		LDGeneratorParams.WingLayout.CENTRAL_SPINE:
			_generate_spine_layout(layout, floor_obj, params, rng, stair_footprints, floor_idx)
		LDGeneratorParams.WingLayout.CENTRAL_HUB:
			_generate_hub_layout(layout, floor_obj, params, rng, stair_footprints, floor_idx)
		LDGeneratorParams.WingLayout.L_SHAPE:
			_generate_l_layout(layout, floor_obj, params, rng, stair_footprints, floor_idx)
		_:
			_generate_spine_layout(layout, floor_obj, params, rng, stair_footprints, floor_idx)

static func _generate_spine_layout(
	layout: LDLayout,
	floor_obj: LDFloor,
	params: LDGeneratorParams,
	rng: RandomNumberGenerator,
	stair_footprints: Array[Rect2],
	floor_idx: int
) -> void:
	var spine_half_len := params.building_width * 0.45
	var corridor_y := 0.0
	var cor_width := params.corridor_width

	# Central spine corridor
	var spine_cor := LDCorridor.new(
		"",
		PackedVector2Array([Vector2(-spine_half_len, corridor_y), Vector2(spine_half_len, corridor_y)]),
		cor_width
	)
	floor_obj.add_corridor(spine_cor)

	var weights := params.get_room_type_weights()
	var type_pool: Array[String] = []
	for r_type in weights:
		for w in range(weights[r_type]):
			type_pool.append(r_type)

	var north_x := -spine_half_len + 1.0
	var south_x := -spine_half_len + 1.0

	var is_ground := (floor_idx == 0)
	var entrance_placed := false

	# Place North Rooms (above corridor, y < 0)
	while north_x < spine_half_len - 3.0:
		var rw := roundf(rng.randf_range(params.min_room_size.x, params.max_room_size.x))
		var rh := roundf(rng.randf_range(params.min_room_size.y, params.max_room_size.y))
		if north_x + rw > spine_half_len:
			rw = spine_half_len - north_x
		if rw < 3.0:
			break

		var ry := -rh - cor_width * 0.5
		var r_type := "office"
		if is_ground and not entrance_placed and north_x > -8.0 and north_x < 8.0:
			r_type = "entrance"
			entrance_placed = true
		else:
			r_type = type_pool[rng.randi() % type_pool.size()]
			if r_type == "entrance": r_type = "office"

		var room := LDRoom.new("", Rect2(north_x, ry, rw, rh), r_type)
		floor_obj.add_room(room)
		spine_cor.connected_room_ids.append(room.id)

		# Add door between room and spine corridor
		var door_x := north_x + rw * 0.5
		var door := LDOpening.new("", LDTypes.OpeningType.DOOR)
		door.room_a_id = room.id
		door.wall_start = Vector2(north_x, -cor_width * 0.5)
		door.wall_end = Vector2(north_x + rw, -cor_width * 0.5)
		door.offset_along_wall = 0.5
		door.width = 1.2
		floor_obj.add_opening(door)

		# Windows on exterior north wall
		if rng.randf() < 0.7:
			var win := LDOpening.new("", LDTypes.OpeningType.WINDOW)
			win.room_a_id = room.id
			win.wall_start = Vector2(north_x, ry)
			win.wall_end = Vector2(north_x + rw, ry)
			win.offset_along_wall = 0.5
			win.is_exterior = true
			floor_obj.add_opening(win)

		north_x += rw

	# Place South Rooms (below corridor, y > 0)
	while south_x < spine_half_len - 3.0:
		var rw := roundf(rng.randf_range(params.min_room_size.x, params.max_room_size.x))
		var rh := roundf(rng.randf_range(params.min_room_size.y, params.max_room_size.y))
		if south_x + rw > spine_half_len:
			rw = spine_half_len - south_x
		if rw < 3.0:
			break

		var ry := cor_width * 0.5
		var r_type := type_pool[rng.randi() % type_pool.size()]
		if r_type == "entrance": r_type = "lab"

		var room := LDRoom.new("", Rect2(south_x, ry, rw, rh), r_type)
		floor_obj.add_room(room)
		spine_cor.connected_room_ids.append(room.id)

		# Add door to corridor
		var door := LDOpening.new("", LDTypes.OpeningType.DOOR)
		door.room_a_id = room.id
		door.wall_start = Vector2(south_x, ry)
		door.wall_end = Vector2(south_x + rw, ry)
		door.offset_along_wall = 0.5
		door.width = 1.2
		floor_obj.add_opening(door)

		# Windows on exterior south wall
		if rng.randf() < 0.7:
			var win := LDOpening.new("", LDTypes.OpeningType.WINDOW)
			win.room_a_id = room.id
			win.wall_start = Vector2(south_x, ry + rh)
			win.wall_end = Vector2(south_x + rw, ry + rh)
			win.offset_along_wall = 0.5
			win.is_exterior = true
			floor_obj.add_opening(win)

		south_x += rw

	# If ground floor and entrance placed, add main exterior entrance doors
	if is_ground:
		for r: LDRoom in floor_obj.rooms.values():
			if r.room_type == "entrance":
				var ext_door := LDOpening.new("", LDTypes.OpeningType.DOUBLE_DOOR)
				ext_door.room_a_id = r.id
				ext_door.wall_start = Vector2(r.rect.position.x, r.rect.position.y)
				ext_door.wall_end = Vector2(r.rect.position.x + r.rect.size.x, r.rect.position.y)
				ext_door.offset_along_wall = 0.5
				ext_door.is_exterior = true
				floor_obj.add_opening(ext_door)
				break

	# Place stairwell rooms if multi-floor
	for st_rect in stair_footprints:
		var st_room := LDRoom.new("", st_rect, "stairwell")
		st_room.name = "Stairwell"
		floor_obj.add_room(st_room)
		spine_cor.connected_room_ids.append(st_room.id)
		# Door from stairwell to corridor
		var st_door := LDOpening.new("", LDTypes.OpeningType.DOOR)
		st_door.room_a_id = st_room.id
		var center_x := st_rect.position.x + st_rect.size.x * 0.5
		if st_rect.position.y < 0:
			st_door.wall_start = Vector2(st_rect.position.x, st_rect.position.y + st_rect.size.y)
			st_door.wall_end = Vector2(st_rect.position.x + st_rect.size.x, st_rect.position.y + st_rect.size.y)
		else:
			st_door.wall_start = Vector2(st_rect.position.x, st_rect.position.y)
			st_door.wall_end = Vector2(st_rect.position.x + st_rect.size.x, st_rect.position.y)
		st_door.offset_along_wall = 0.5
		floor_obj.add_opening(st_door)

	# Inter-room doors (tactical flanking routes)
	_add_adjacent_room_doors(floor_obj, rng, params.connect_loops_ratio)

static func _generate_hub_layout(
	layout: LDLayout,
	floor_obj: LDFloor,
	params: LDGeneratorParams,
	rng: RandomNumberGenerator,
	stair_footprints: Array[Rect2],
	floor_idx: int
) -> void:
	# Central hub room
	var hub_w := 14.0
	var hub_h := 14.0
	var hub_rect := Rect2(-hub_w * 0.5, -hub_h * 0.5, hub_w, hub_h)
	var hub_type := "entrance" if floor_idx == 0 else "meeting"
	var hub := LDRoom.new("", hub_rect, hub_type)
	hub.name = "Central Lobby" if floor_idx == 0 else "Central Atrium"
	floor_obj.add_room(hub)

	# 4 wings radiating from hub
	var wings: Array[Vector2] = [
		Vector2(1, 0),  # East
		Vector2(-1, 0), # West
		Vector2(0, 1),  # South
		Vector2(0, -1), # North
	]

	var weights := params.get_room_type_weights()
	var type_pool: Array[String] = []
	for r_type in weights:
		for w in range(weights[r_type]):
			type_pool.append(r_type)

	for dir: Vector2 in wings:
		var cor_start: Vector2 = dir * (hub_w * 0.5)
		var cor_len: float = params.building_width * 0.35
		var cor_end: Vector2 = dir * (hub_w * 0.5 + cor_len)
		var wing_cor := LDCorridor.new("", PackedVector2Array([cor_start, cor_end]), params.corridor_width)
		floor_obj.add_corridor(wing_cor)
		wing_cor.connected_room_ids.append(hub.id)

		# Door between hub and corridor
		var hub_door := LDOpening.new("", LDTypes.OpeningType.DOUBLE_DOOR)
		hub_door.room_a_id = hub.id
		if dir.x != 0:
			hub_door.wall_start = Vector2(cor_start.x, -params.corridor_width * 0.5)
			hub_door.wall_end = Vector2(cor_start.x, params.corridor_width * 0.5)
		else:
			hub_door.wall_start = Vector2(-params.corridor_width * 0.5, cor_start.y)
			hub_door.wall_end = Vector2(params.corridor_width * 0.5, cor_start.y)
		hub_door.offset_along_wall = 0.5
		floor_obj.add_opening(hub_door)

		# Place rooms along wing
		var d_step := 0.0
		while d_step < cor_len - 6.0:
			var rw := roundf(rng.randf_range(5.0, 8.0))
			var rh := roundf(rng.randf_range(5.0, 8.0))
			var r_pos := Vector2.ZERO
			if dir.x > 0:
				r_pos = Vector2(hub_w * 0.5 + d_step, params.corridor_width * 0.5)
			elif dir.x < 0:
				r_pos = Vector2(-hub_w * 0.5 - d_step - rw, params.corridor_width * 0.5)
			elif dir.y > 0:
				r_pos = Vector2(params.corridor_width * 0.5, hub_h * 0.5 + d_step)
			else:
				r_pos = Vector2(params.corridor_width * 0.5, -hub_h * 0.5 - d_step - rh)

			var r_type := type_pool[rng.randi() % type_pool.size()]
			if r_type == "entrance": r_type = "office"
			var r := LDRoom.new("", Rect2(r_pos.x, r_pos.y, rw, rh), r_type)
			floor_obj.add_room(r)
			wing_cor.connected_room_ids.append(r.id)

			# Door to wing corridor
			var d := LDOpening.new("", LDTypes.OpeningType.DOOR)
			d.room_a_id = r.id
			var proj := r.get_closest_boundary_point(cor_start.lerp(cor_end, 0.5))
			var edges := r.get_edges()
			var e: Array = edges[proj["edge_index"]]
			d.wall_start = e[0]
			d.wall_end = e[1]
			d.offset_along_wall = 0.5
			floor_obj.add_opening(d)

			d_step += (rw if dir.x != 0 else rh)

	if floor_idx == 0:
		var ext_door := LDOpening.new("", LDTypes.OpeningType.DOUBLE_DOOR)
		ext_door.room_a_id = hub.id
		ext_door.wall_start = Vector2(-3.0, -hub_h * 0.5)
		ext_door.wall_end = Vector2(3.0, -hub_h * 0.5)
		ext_door.offset_along_wall = 0.5
		ext_door.is_exterior = true
		floor_obj.add_opening(ext_door)

	_add_adjacent_room_doors(floor_obj, rng, params.connect_loops_ratio)

static func _generate_l_layout(
	layout: LDLayout,
	floor_obj: LDFloor,
	params: LDGeneratorParams,
	rng: RandomNumberGenerator,
	stair_footprints: Array[Rect2],
	floor_idx: int
) -> void:
	# L-shape corridor
	var len_x := params.building_width * 0.6
	var len_y := params.building_depth * 0.6
	var l_pts := PackedVector2Array([
		Vector2(0, -len_y * 0.5),
		Vector2(0, len_y * 0.5),
		Vector2(len_x, len_y * 0.5)
	])
	var l_cor := LDCorridor.new("", l_pts, params.corridor_width)
	floor_obj.add_corridor(l_cor)

	var weights := params.get_room_type_weights()
	var type_pool: Array[String] = []
	for r_type in weights:
		for w in range(weights[r_type]):
			type_pool.append(r_type)

	# Populate along both segments
	var y_cur := -len_y * 0.5
	while y_cur < len_y * 0.5 - 4.0:
		var rh := roundf(rng.randf_range(4.0, 7.0))
		var rw := roundf(rng.randf_range(5.0, 8.0))
		var r_type := type_pool[rng.randi() % type_pool.size()]
		var r := LDRoom.new("", Rect2(params.corridor_width * 0.5, y_cur, rw, rh), r_type)
		floor_obj.add_room(r)
		l_cor.connected_room_ids.append(r.id)

		var door := LDOpening.new("", LDTypes.OpeningType.DOOR)
		door.room_a_id = r.id
		door.wall_start = Vector2(params.corridor_width * 0.5, y_cur)
		door.wall_end = Vector2(params.corridor_width * 0.5, y_cur + rh)
		door.offset_along_wall = 0.5
		floor_obj.add_opening(door)

		y_cur += rh

	var x_cur := params.corridor_width * 0.5 + 4.0
	while x_cur < len_x - 4.0:
		var rw := roundf(rng.randf_range(4.0, 7.0))
		var rh := roundf(rng.randf_range(5.0, 8.0))
		var r_type := type_pool[rng.randi() % type_pool.size()]
		var r := LDRoom.new("", Rect2(x_cur, -rh - params.corridor_width * 0.5 + len_y * 0.5, rw, rh), r_type)
		floor_obj.add_room(r)
		l_cor.connected_room_ids.append(r.id)

		var door := LDOpening.new("", LDTypes.OpeningType.DOOR)
		door.room_a_id = r.id
		door.wall_start = Vector2(x_cur, len_y * 0.5 - params.corridor_width * 0.5)
		door.wall_end = Vector2(x_cur + rw, len_y * 0.5 - params.corridor_width * 0.5)
		door.offset_along_wall = 0.5
		floor_obj.add_opening(door)

		x_cur += rw

	_add_adjacent_room_doors(floor_obj, rng, params.connect_loops_ratio)

static func _add_adjacent_room_doors(floor_obj: LDFloor, rng: RandomNumberGenerator, loop_prob: float) -> void:
	var rooms: Array = floor_obj.rooms.values()
	for i in range(rooms.size()):
		for j in range(i + 1, rooms.size()):
			var ra: LDRoom = rooms[i]
			var rb: LDRoom = rooms[j]
			var r1: Rect2 = ra.rect
			var r2: Rect2 = rb.rect

			# Check if sharing an edge
			var shared_seg: Array = _find_shared_wall_segment(r1, r2)
			if not shared_seg.is_empty():
				var seg_len: float = shared_seg[0].distance_to(shared_seg[1])
				if seg_len >= 1.6 and rng.randf() < loop_prob:
					var door := LDOpening.new("", LDTypes.OpeningType.DOOR)
					door.room_a_id = ra.id
					door.room_b_id = rb.id
					door.wall_start = shared_seg[0]
					door.wall_end = shared_seg[1]
					door.offset_along_wall = 0.5
					door.width = 1.0
					floor_obj.add_opening(door)

static func _find_shared_wall_segment(r1: Rect2, r2: Rect2) -> Array:
	var eps := 0.05
	# Horizontal shared wall (r1 top to r2 bottom or r1 bottom to r2 top)
	if absf(r1.position.y - (r2.position.y + r2.size.y)) < eps or absf((r1.position.y + r1.size.y) - r2.position.y) < eps:
		var y := r1.position.y if absf(r1.position.y - (r2.position.y + r2.size.y)) < eps else (r1.position.y + r1.size.y)
		var min_x := maxf(r1.position.x, r2.position.x)
		var max_x := minf(r1.position.x + r1.size.x, r2.position.x + r2.size.x)
		if max_x - min_x > 0.5:
			return [Vector2(min_x, y), Vector2(max_x, y)]

	# Vertical shared wall (r1 right to r2 left or r1 left to r2 right)
	if absf((r1.position.x + r1.size.x) - r2.position.x) < eps or absf(r1.position.x - (r2.position.x + r2.size.x)) < eps:
		var x := (r1.position.x + r1.size.x) if absf((r1.position.x + r1.size.x) - r2.position.x) < eps else r1.position.x
		var min_y := maxf(r1.position.y, r2.position.y)
		var max_y := minf(r1.position.y + r1.size.y, r2.position.y + r2.size.y)
		if max_y - min_y > 0.5:
			return [Vector2(x, min_y), Vector2(x, max_y)]

	return []

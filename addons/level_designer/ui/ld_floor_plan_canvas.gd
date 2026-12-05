@tool
class_name LDFloorPlanCanvas
extends Control
## 2D interactive top-down floor plan editor for rooms, corridors, doors, windows.

signal selection_changed(type: String, id: String)
signal status_message(msg: String)

var layout: LDLayout = null
var history: LDHistory = null

var tool_mode: int = LDTypes.ToolMode.SELECT:
	set(val):
		tool_mode = val
		_drag_mode = DragMode.NONE
		queue_redraw()

enum DragMode {
	NONE,
	PAN,
	MOVE_ROOM,
	RESIZE_ROOM,
	CREATE_ROOM,
	DRAW_CORRIDOR,
	PLACE_OPENING,
}

var _drag_mode: int = DragMode.NONE
var _pan_offset: Vector2 = Vector2(400, 300) # Screen center offset
var _zoom: float = 24.0 # Pixels per meter
const MIN_ZOOM := 4.0
const MAX_ZOOM := 120.0

var selected_room_id: String = ""
var selected_opening_id: String = ""
var selected_corridor_id: String = ""

# Handle dragging
var _drag_start_world: Vector2 = Vector2.ZERO
var _drag_current_world: Vector2 = Vector2.ZERO
var _pan_start_screen: Vector2 = Vector2.ZERO
var _initial_room_rect: Rect2 = Rect2()
var _resize_handle: int = -1 # 0: TL, 1: TR, 2: BR, 3: BL, 4: N, 5: E, 6: S, 7: W
var _current_corridor_points: PackedVector2Array = PackedVector2Array()

# Creation settings
var new_room_type: String = "office"
var new_opening_type: int = LDTypes.OpeningType.DOOR

# Snap settings
var snap_enabled: bool = true

func _ready() -> void:
	clip_contents = true
	focus_mode = FOCUS_ALL

func set_layout(p_layout: LDLayout, p_history: LDHistory) -> void:
	if layout != null and layout.layout_changed.is_connected(_on_layout_changed):
		layout.layout_changed.disconnect(_on_layout_changed)
	layout = p_layout
	history = p_history
	if layout != null:
		layout.layout_changed.connect(_on_layout_changed)
	queue_redraw()

func _on_layout_changed() -> void:
	queue_redraw()

func world_to_screen(world_pos: Vector2) -> Vector2:
	return _pan_offset + world_pos * _zoom

func screen_to_world(screen_pos: Vector2) -> Vector2:
	return (screen_pos - _pan_offset) / _zoom

func snap_coord(v: Vector2) -> Vector2:
	if not snap_enabled or layout == null:
		return v
	var gs := layout.grid_size
	if gs <= 0.05:
		return v
	return Vector2(snappedf(v.x, gs), snappedf(v.y, gs))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)
	elif event is InputEventKey:
		_handle_key(event as InputEventKey)

func _handle_mouse_button(mb: InputEventMouseButton) -> void:
	var screen_pos := mb.position
	var world_pos := screen_to_world(screen_pos)
	var snapped_pos := snap_coord(world_pos)

	# Pan with middle click or Alt+Left
	if mb.button_index == MOUSE_BUTTON_MIDDLE:
		if mb.pressed:
			_drag_mode = DragMode.PAN
			_pan_start_screen = screen_pos
		else:
			_drag_mode = DragMode.NONE
		return

	# Zoom with wheel
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
		_zoom_at(screen_pos, 1.15)
		return
	elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_zoom_at(screen_pos, 1.0 / 1.15)
		return

	# Right click cancels active operation
	if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		if _drag_mode == DragMode.DRAW_CORRIDOR and _current_corridor_points.size() >= 2:
			_finish_corridor()
		else:
			_drag_mode = DragMode.NONE
			_current_corridor_points.clear()
		queue_redraw()
		return

	if mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_on_left_click_down(screen_pos, world_pos, snapped_pos)
		else:
			_on_left_click_up(screen_pos, world_pos, snapped_pos)

func _zoom_at(center: Vector2, factor: float) -> void:
	var world_before := screen_to_world(center)
	_zoom = clampf(_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	_pan_offset = center - world_before * _zoom
	queue_redraw()

func _on_left_click_down(screen_pos: Vector2, world_pos: Vector2, snapped_pos: Vector2) -> void:
	if layout == null:
		return
	var floor_obj := layout.get_active_floor()

	match tool_mode:
		LDTypes.ToolMode.SELECT:
			# Check resize handles on currently selected room
			if not selected_room_id.is_empty():
				var sel_room := floor_obj.get_room(selected_room_id)
				if sel_room != null:
					var handle := _hit_test_resize_handles(screen_pos, sel_room.rect)
					if handle >= 0:
						if history: history.record_state()
						_drag_mode = DragMode.RESIZE_ROOM
						_resize_handle = handle
						_drag_start_world = snapped_pos
						_initial_room_rect = sel_room.rect
						return

			# Hit test rooms
			var clicked_room := _find_room_at(world_pos, floor_obj)
			if clicked_room != null:
				selected_room_id = clicked_room.id
				selected_opening_id = ""
				selected_corridor_id = ""
				selection_changed.emit("room", selected_room_id)
				if history: history.record_state()
				_drag_mode = DragMode.MOVE_ROOM
				_drag_start_world = snapped_pos
				_initial_room_rect = clicked_room.rect
				queue_redraw()
				return

			# Hit test openings
			var clicked_op := _find_opening_near(world_pos, floor_obj)
			if clicked_op != null:
				selected_opening_id = clicked_op.id
				selected_room_id = ""
				selected_corridor_id = ""
				selection_changed.emit("opening", selected_opening_id)
				queue_redraw()
				return

			# Hit test corridors
			var clicked_cor := _find_corridor_near(world_pos, floor_obj)
			if clicked_cor != null:
				selected_corridor_id = clicked_cor.id
				selected_room_id = ""
				selected_opening_id = ""
				selection_changed.emit("corridor", selected_corridor_id)
				queue_redraw()
				return

			# Clicked empty space -> deselect
			selected_room_id = ""
			selected_opening_id = ""
			selected_corridor_id = ""
			selection_changed.emit("none", "")
			queue_redraw()

		LDTypes.ToolMode.ROOM:
			if history: history.record_state()
			_drag_mode = DragMode.CREATE_ROOM
			_drag_start_world = snapped_pos
			_drag_current_world = snapped_pos

		LDTypes.ToolMode.CORRIDOR:
			if _current_corridor_points.is_empty():
				if history: history.record_state()
			_current_corridor_points.append(snapped_pos)
			_drag_mode = DragMode.DRAW_CORRIDOR
			queue_redraw()

		LDTypes.ToolMode.DOOR, LDTypes.ToolMode.WINDOW:
			_place_opening_at(world_pos, floor_obj)

		LDTypes.ToolMode.ERASE:
			_erase_at(world_pos, floor_obj)

func _on_left_click_up(screen_pos: Vector2, world_pos: Vector2, snapped_pos: Vector2) -> void:
	if layout == null:
		return
	var floor_obj := layout.get_active_floor()

	match _drag_mode:
		DragMode.MOVE_ROOM:
			_drag_mode = DragMode.NONE
			layout.notify_changed()

		DragMode.RESIZE_ROOM:
			_drag_mode = DragMode.NONE
			layout.notify_changed()

		DragMode.CREATE_ROOM:
			_drag_mode = DragMode.NONE
			var min_x := minf(_drag_start_world.x, snapped_pos.x)
			var min_y := minf(_drag_start_world.y, snapped_pos.y)
			var w := absf(snapped_pos.x - _drag_start_world.x)
			var h := absf(snapped_pos.y - _drag_start_world.y)
			if w >= 1.0 and h >= 1.0:
				var new_r := LDRoom.new("", Rect2(min_x, min_y, w, h), new_room_type)
				floor_obj.add_room(new_r)
				selected_room_id = new_r.id
				selection_changed.emit("room", selected_room_id)
				layout.notify_changed()
				status_message.emit("Created %s (%dx%d m)" % [new_room_type.capitalize(), int(w), int(h)])
			queue_redraw()

		DragMode.DRAW_CORRIDOR:
			pass # Click to add next point or right click to finish

		_:
			_drag_mode = DragMode.NONE

func _handle_mouse_motion(mm: InputEventMouseMotion) -> void:
	var screen_pos := mm.position
	var world_pos := screen_to_world(screen_pos)
	var snapped_pos := snap_coord(world_pos)

	match _drag_mode:
		DragMode.PAN:
			_pan_offset += mm.relative
			queue_redraw()

		DragMode.MOVE_ROOM:
			if not selected_room_id.is_empty():
				var room := layout.get_active_floor().get_room(selected_room_id)
				if room != null:
					var delta := snapped_pos - _drag_start_world
					room.rect.position = snap_coord(_initial_room_rect.position + delta)
					queue_redraw()

		DragMode.RESIZE_ROOM:
			if not selected_room_id.is_empty():
				var room := layout.get_active_floor().get_room(selected_room_id)
				if room != null:
					_apply_resize_handle(room, snapped_pos)
					queue_redraw()

		DragMode.CREATE_ROOM:
			_drag_current_world = snapped_pos
			queue_redraw()

		DragMode.DRAW_CORRIDOR:
			_drag_current_world = snapped_pos
			queue_redraw()

		_:
			pass

func _handle_key(k: InputEventKey) -> void:
	if not k.pressed:
		return
	if k.keycode == KEY_DELETE or k.keycode == KEY_BACKSPACE:
		_delete_selection()
	elif k.keycode == KEY_ESCAPE:
		if _drag_mode == DragMode.DRAW_CORRIDOR:
			_current_corridor_points.clear()
			_drag_mode = DragMode.NONE
			queue_redraw()
	elif k.keycode == KEY_ENTER:
		if _drag_mode == DragMode.DRAW_CORRIDOR:
			_finish_corridor()

func _delete_selection() -> void:
	if layout == null:
		return
	var floor_obj := layout.get_active_floor()
	if not selected_room_id.is_empty():
		if history: history.record_state()
		floor_obj.remove_room(selected_room_id)
		selected_room_id = ""
		selection_changed.emit("none", "")
		layout.notify_changed()
		status_message.emit("Room deleted")
	elif not selected_opening_id.is_empty():
		if history: history.record_state()
		floor_obj.remove_opening(selected_opening_id)
		selected_opening_id = ""
		selection_changed.emit("none", "")
		layout.notify_changed()
		status_message.emit("Opening deleted")
	elif not selected_corridor_id.is_empty():
		if history: history.record_state()
		floor_obj.remove_corridor(selected_corridor_id)
		selected_corridor_id = ""
		selection_changed.emit("none", "")
		layout.notify_changed()
		status_message.emit("Corridor deleted")

func _finish_corridor() -> void:
	if layout == null or _current_corridor_points.size() < 2:
		_current_corridor_points.clear()
		_drag_mode = DragMode.NONE
		return
	var cor := LDCorridor.new("", _current_corridor_points.duplicate(), 2.0)
	layout.get_active_floor().add_corridor(cor)
	selected_corridor_id = cor.id
	selection_changed.emit("corridor", cor.id)
	_current_corridor_points.clear()
	_drag_mode = DragMode.NONE
	layout.notify_changed()
	status_message.emit("Corridor created")

func _find_room_at(world_pos: Vector2, floor_obj: LDFloor) -> LDRoom:
	for r: LDRoom in floor_obj.rooms.values():
		if r.contains_point(world_pos):
			return r
	return null

func _find_opening_near(world_pos: Vector2, floor_obj: LDFloor) -> LDOpening:
	var threshold := 1.2
	for op: LDOpening in floor_obj.openings:
		var pos := op.get_world_position_2d()
		if pos.distance_to(world_pos) < threshold:
			return op
	return null

func _find_corridor_near(world_pos: Vector2, floor_obj: LDFloor) -> LDCorridor:
	for c: LDCorridor in floor_obj.corridors:
		for i in range(c.points.size() - 1):
			var a := c.points[i]
			var b := c.points[i + 1]
			var ab := b - a
			var l := ab.length()
			if l > 0.0001:
				var t := clampf((world_pos - a).dot(ab / l), 0.0, l)
				var proj := a + (ab / l) * t
				if world_pos.distance_to(proj) <= (c.width * 0.5 + 0.3):
					return c
	return null

func _place_opening_at(world_pos: Vector2, floor_obj: LDFloor) -> void:
	# Find closest edge of any room
	var best_dist := INF
	var best_room: LDRoom = null
	var best_edge := 0
	var best_pt := Vector2.ZERO
	for r: LDRoom in floor_obj.rooms.values():
		var proj := r.get_closest_boundary_point(world_pos)
		if proj["distance"] < best_dist:
			best_dist = proj["distance"]
			best_room = r
			best_edge = proj["edge_index"]
			best_pt = proj["point"]

	if best_room != null and best_dist < 2.0:
		if history: history.record_state()
		var edges := best_room.get_edges()
		var a: Vector2 = edges[best_edge][0]
		var b: Vector2 = edges[best_edge][1]
		var edge_len := a.distance_to(b)
		var offset := 0.5
		if edge_len > 0.001:
			offset = clampf(a.distance_to(best_pt) / edge_len, 0.1, 0.9)

		var op_type := LDTypes.OpeningType.DOOR if tool_mode == LDTypes.ToolMode.DOOR else LDTypes.OpeningType.WINDOW
		var op := LDOpening.new("", op_type)
		op.room_a_id = best_room.id
		op.wall_start = a
		op.wall_end = b
		op.offset_along_wall = offset

		# Detect if opposite side has another room
		for other_r: LDRoom in floor_obj.rooms.values():
			if other_r.id == best_room.id:
				continue
			if other_r.contains_point(best_pt + (best_pt - best_room.get_center()).normalized() * 0.2):
				op.room_b_id = other_r.id
				break
		op.is_exterior = op.room_b_id.is_empty()

		floor_obj.add_opening(op)
		selected_opening_id = op.id
		selection_changed.emit("opening", selected_opening_id)
		layout.notify_changed()
		status_message.emit("Placed %s on %s" % [LDTypes.opening_type_name(op_type), best_room.name])

func _erase_at(world_pos: Vector2, floor_obj: LDFloor) -> void:
	var op := _find_opening_near(world_pos, floor_obj)
	if op != null:
		if history: history.record_state()
		floor_obj.remove_opening(op.id)
		layout.notify_changed()
		status_message.emit("Erased opening")
		return
	var r := _find_room_at(world_pos, floor_obj)
	if r != null:
		if history: history.record_state()
		floor_obj.remove_room(r.id)
		layout.notify_changed()
		status_message.emit("Erased room")
		return
	var c := _find_corridor_near(world_pos, floor_obj)
	if c != null:
		if history: history.record_state()
		floor_obj.remove_corridor(c.id)
		layout.notify_changed()
		status_message.emit("Erased corridor")

func _hit_test_resize_handles(screen_pos: Vector2, rect: Rect2) -> int:
	var p0 := world_to_screen(rect.position)
	var p1 := world_to_screen(rect.position + rect.size)
	var tl := p0
	var tr := Vector2(p1.x, p0.y)
	var br := p1
	var bl := Vector2(p0.x, p1.y)
	var handles := [tl, tr, br, bl]
	var r := 8.0
	for i in range(handles.size()):
		if screen_pos.distance_to(handles[i]) <= r:
			return i
	return -1

func _apply_resize_handle(room: LDRoom, snapped_pos: Vector2) -> void:
	var orig := _initial_room_rect
	var gs := layout.grid_size
	match _resize_handle:
		0: # TL
			var new_x := minf(snapped_pos.x, orig.position.x + orig.size.x - gs)
			var new_y := minf(snapped_pos.y, orig.position.y + orig.size.y - gs)
			room.rect = Rect2(new_x, new_y, (orig.position.x + orig.size.x) - new_x, (orig.position.y + orig.size.y) - new_y)
		1: # TR
			var new_r := maxf(snapped_pos.x, orig.position.x + gs)
			var new_y := minf(snapped_pos.y, orig.position.y + orig.size.y - gs)
			room.rect = Rect2(orig.position.x, new_y, new_r - orig.position.x, (orig.position.y + orig.size.y) - new_y)
		2: # BR
			var new_r := maxf(snapped_pos.x, orig.position.x + gs)
			var new_b := maxf(snapped_pos.y, orig.position.y + gs)
			room.rect = Rect2(orig.position.x, orig.position.y, new_r - orig.position.x, new_b - orig.position.y)
		3: # BL
			var new_x := minf(snapped_pos.x, orig.position.x + orig.size.x - gs)
			var new_b := maxf(snapped_pos.y, orig.position.y + gs)
			room.rect = Rect2(new_x, orig.position.y, (orig.position.x + orig.size.x) - new_x, new_b - orig.position.y)

# Drawing
func _draw() -> void:
	var bg_color := Color(0.12, 0.14, 0.18, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), bg_color)

	_draw_grid()

	if layout == null:
		return

	var floor_obj := layout.get_active_floor()
	if floor_obj == null:
		return

	# Draw stairwells
	for st: LDStairwell in layout.stairwells:
		if st.from_floor == floor_obj.floor_index or st.to_floor == floor_obj.floor_index:
			_draw_stairwell(st)

	# Draw corridors
	for cor: LDCorridor in floor_obj.corridors:
		_draw_corridor(cor, cor.id == selected_corridor_id)

	# Draw in-progress corridor
	if _drag_mode == DragMode.DRAW_CORRIDOR and not _current_corridor_points.is_empty():
		var temp_pts := _current_corridor_points.duplicate()
		temp_pts.append(_drag_current_world)
		_draw_corridor_path(temp_pts, 2.0, Color(0.4, 0.8, 1.0, 0.7))

	# Draw rooms
	for r: LDRoom in floor_obj.rooms.values():
		_draw_room(r, r.id == selected_room_id)

	# Draw in-progress room creation
	if _drag_mode == DragMode.CREATE_ROOM:
		var min_x := minf(_drag_start_world.x, _drag_current_world.x)
		var min_y := minf(_drag_start_world.y, _drag_current_world.y)
		var w := absf(_drag_current_world.x - _drag_start_world.x)
		var h := absf(_drag_current_world.y - _drag_start_world.y)
		var temp_rect := Rect2(min_x, min_y, w, h)
		var sp := world_to_screen(temp_rect.position)
		var ss := temp_rect.size * _zoom
		draw_rect(Rect2(sp, ss), Color(0.2, 0.8, 0.5, 0.3), true)
		draw_rect(Rect2(sp, ss), Color(0.3, 0.9, 0.6, 0.8), false, 2.0)

	# Draw openings (doors and windows)
	for op: LDOpening in floor_obj.openings:
		_draw_opening(op, op.id == selected_opening_id)

func _draw_grid() -> void:
	if _zoom < 4.0:
		return
	var gs := layout.grid_size if layout != null else 1.0
	var grid_px := gs * _zoom

	var start_world := screen_to_world(Vector2.ZERO)
	var end_world := screen_to_world(size)

	var min_gx := floorf(start_world.x / gs) * gs
	var max_gx := ceilf(end_world.x / gs) * gs
	var min_gy := floorf(start_world.y / gs) * gs
	var max_gy := ceilf(end_world.y / gs) * gs

	var minor_color := Color(0.2, 0.23, 0.28, 0.4)
	var major_color := Color(0.3, 0.35, 0.45, 0.7)
	var axis_color := Color(0.5, 0.25, 0.25, 0.8)

	var x := min_gx
	while x <= max_gx:
		var sx := world_to_screen(Vector2(x, 0)).x
		var is_major := is_zero_approx(fmod(roundf(x / gs), 5.0))
		var col := axis_color if absf(x) < 0.001 else (major_color if is_major else minor_color)
		draw_line(Vector2(sx, 0), Vector2(sx, size.y), col, 1.0 if not is_major else 1.5)
		x += gs

	var y := min_gy
	while y <= max_gy:
		var sy := world_to_screen(Vector2(0, y)).y
		var is_major := is_zero_approx(fmod(roundf(y / gs), 5.0))
		var col := axis_color if absf(y) < 0.001 else (major_color if is_major else minor_color)
		draw_line(Vector2(0, sy), Vector2(size.x, sy), col, 1.0 if not is_major else 1.5)
		y += gs

func _draw_room(room: LDRoom, is_selected: bool) -> void:
	var sp := world_to_screen(room.rect.position)
	var ss := room.rect.size * _zoom
	var rect_px := Rect2(sp, ss)

	# Fill
	var col := room.get_color()
	draw_rect(rect_px, col, true)

	# Border
	var border_col := Color(1.0, 0.85, 0.2, 1.0) if is_selected else Color(0.75, 0.8, 0.9, 0.9)
	var border_w := 2.5 if is_selected else 1.5
	draw_rect(rect_px, border_col, false, border_w)

	# Label
	var label := "%s\n%dx%dm" % [room.name, int(room.rect.size.x), int(room.rect.size.y)]
	var font := ThemeDB.fallback_font
	var font_size := clampi(int(12.0 * (_zoom / 20.0)), 10, 16)
	var txt_size := font.get_string_size(room.name, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var center_px := sp + ss * 0.5
	draw_string(font, center_px - Vector2(txt_size.x * 0.5, -font_size * 0.3), room.name, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color.WHITE)

	# Selection handles
	if is_selected:
		var handle_col := Color(1.0, 0.9, 0.2, 1.0)
		var h_rad := 5.0
		var corners := [rect_px.position, Vector2(rect_px.end.x, rect_px.position.y), rect_px.end, Vector2(rect_px.position.x, rect_px.end.y)]
		for c in corners:
			draw_circle(c, h_rad, handle_col)
			draw_arc(c, h_rad, 0, TAU, 16, Color.BLACK, 1.5)

func _draw_corridor(cor: LDCorridor, is_selected: bool) -> void:
	var col := Color(1.0, 0.85, 0.2, 0.8) if is_selected else Color(0.4, 0.5, 0.6, 0.6)
	_draw_corridor_path(cor.points, cor.width, col)

func _draw_corridor_path(pts: PackedVector2Array, width_m: float, col: Color) -> void:
	if pts.size() < 2:
		return
	var width_px := width_m * _zoom
	for i in range(pts.size() - 1):
		var p0 := world_to_screen(pts[i])
		var p1 := world_to_screen(pts[i + 1])
		draw_line(p0, p1, col, width_px)
		draw_circle(p0, width_px * 0.5, col)
	draw_circle(world_to_screen(pts[pts.size() - 1]), width_px * 0.5, col)

func _draw_opening(op: LDOpening, is_selected: bool) -> void:
	var center := op.get_world_position_2d()
	var center_px := world_to_screen(center)
	var dir := op.get_wall_direction_2d()
	var norm := Vector2(-dir.y, dir.x)

	var w_px := op.width * _zoom * 0.5
	var p0 := center_px - dir * w_px
	var p1 := center_px + dir * w_px

	var col: Color
	if op.type == LDTypes.OpeningType.WINDOW:
		col = Color(0.3, 0.7, 1.0, 1.0) # Light blue for windows
	else:
		col = Color(0.9, 0.6, 0.2, 1.0) # Amber for doors

	if is_selected:
		col = Color(1.0, 1.0, 0.2, 1.0)

	# Draw door/window threshold
	draw_line(p0, p1, col, 4.0)

	# Door swing arc / window mark
	if op.type != LDTypes.OpeningType.WINDOW:
		var swing_pt := p0 + norm * (op.width * _zoom)
		draw_line(p0, swing_pt, col * 0.8, 1.5)
		draw_arc(p0, op.width * _zoom, dir.angle(), dir.angle() + PI * 0.5, 12, col * 0.6, 1.0)

func _draw_stairwell(st: LDStairwell) -> void:
	var sp := world_to_screen(st.rect.position)
	var ss := st.rect.size * _zoom
	var rect_px := Rect2(sp, ss)
	draw_rect(rect_px, Color(0.7, 0.3, 0.8, 0.4), true)
	draw_rect(rect_px, Color(0.85, 0.4, 0.95, 0.9), false, 2.0)

	# Draw stair treads
	var steps := 8
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var y := sp.y + ss.y * t
		draw_line(Vector2(sp.x, y), Vector2(sp.x + ss.x, y), Color(0.9, 0.7, 1.0, 0.7), 1.0)

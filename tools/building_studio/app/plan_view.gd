extends Control
## Top-down source graph canvas. Coordinates are [x,z] in metres.
var model: RefCounted
var mode := "Select"
var zoom := 32.0
var pan := Vector2(70, 70)
var start := Vector2.ZERO
var cursor := Vector2.ZERO
var dragging := false
var moving := false
var circulation_shapes: Array = []
signal message(text: String)

func _ready() -> void:
	clip_contents = true
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_CROSS
	tooltip_text = "Left: select/draw/drag • Shift: multiselect • Middle: pan • Wheel: zoom • Right/Esc: cancel"

func screen(p: Vector2) -> Vector2:
	return pan + p * zoom

func world(p: Vector2) -> Vector2:
	return (p - pan) / zoom

func fit() -> void:
	var bounds := Rect2(Vector2.ZERO, Vector2.ONE * 8)
	for v: Dictionary in model.document.vertices:
		if v.level_id == model.level_id:
			bounds = bounds.expand(model.point(v.id))
	zoom = clampf(minf((size.x - 60) / bounds.size.x, (size.y - 60) / bounds.size.y), 5, 100)
	pan = (size - bounds.size * zoom) / 2 - bounds.position * zoom
	queue_redraw()

func refresh_circulation() -> void:
	var circulation := preload("res://core/circulation.gd").new().build(model.document)
	circulation_shapes = circulation.get("cells",[]) if circulation.ok else []
	if not circulation.ok: return
	var elevation: float = model.item(model.level_id).elevation
	for cut: Dictionary in circulation.cuts:
		if cut.has("shaft_span") and elevation >= cut.shaft_span[0] and elevation <= cut.shaft_span[1]:
			circulation_shapes.append({"element":{"id":cut.element.id,"level_id":model.level_id},"p":cut.p,"shaft":true})

func pick(p: Vector2) -> String:
	for prop: Dictionary in model.document.furniture:
		var at: Array = prop.transform.position
		if prop.level_id==model.level_id and Vector2(at[0],at[2]).distance_to(p)*zoom<10: return prop.id
	for v: Dictionary in model.document.vertices:
		if v.level_id == model.level_id and model.point(v.id).distance_to(p) * zoom < 8:
			return v.id
	for opening: Dictionary in model.document.openings:
		var wall: Dictionary = model.item(opening.wall_id)
		if wall.level_id!=model.level_id: continue
		var a: Vector2 = model.point(wall.a)
		var direction: Vector2 = (model.point(wall.b)-a).normalized()
		if Geometry2D.get_closest_point_to_segment(p,a+direction*opening.offset,a+direction*(opening.offset+opening.width)).distance_to(p)*zoom<7:
			return opening.id
	for wall: Dictionary in model.document.walls:
		if wall.level_id == model.level_id and Geometry2D.get_closest_point_to_segment(p, model.point(wall.a), model.point(wall.b)).distance_to(p) * zoom < 7:
			return wall.id
	for cell: Dictionary in circulation_shapes:
		if cell.element.level_id==model.level_id and Geometry2D.is_point_in_polygon(p,cell.p): return cell.element.id
	for room: Dictionary in model.document.rooms:
		if room.level_id == model.level_id and Geometry2D.is_point_in_polygon(p, model.polygon(room)):
			return room.id
	return ""

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		grab_focus()
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			var before := world(event.position)
			zoom = clampf(zoom * (1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.15), 5, 150)
			pan = event.position - before * zoom
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			dragging = false
		elif event.button_index == MOUSE_BUTTON_LEFT:
			cursor = model.snap(world(event.position))
			if event.pressed:
				start = cursor
				dragging = true
				moving = mode == "Select"
				if moving:
					var id := pick(world(event.position))
					var ids: Array = model.selection.duplicate() if event.shift_pressed or id in model.selection else []
					if id != "":
						if event.shift_pressed and id in ids:
							ids.erase(id)
						elif id not in ids:
							ids.append(id)
					model.select(ids)
			elif dragging:
				dragging = false
				var ok := true
				if moving and cursor != start and not model.selection.is_empty():
					ok = model.transform_selection(cursor - start)
				elif mode == "Room":
					ok = model.add_room(start, cursor)
				elif mode == "Wall":
					ok = model.add_wall(start, cursor)
				elif mode == "Plate opening":
					ok = model.add_plate_hole(model.selection[0] if model.selection.size()==1 else "",start,cursor)
				elif mode in ["Door","Window","Opening"]:
					var found := false
					for wall: Dictionary in model.document.walls:
						if wall.level_id!=model.level_id: continue
						var a: Vector2 = model.point(wall.a)
						var b: Vector2 = model.point(wall.b)
						if Geometry2D.get_closest_point_to_segment(cursor,a,b).distance_to(cursor)*zoom<14:
							var width: float = model.DOOR_WIDTH if mode=="Door" else 1.5
							var offset: float = (cursor-a).dot((b-a).normalized())-width/2
							ok = model.add_opening(wall.id,maxf(0,offset),mode.to_lower() if mode!="Opening" else "custom")
							found = true
							break
					if not found:
						ok = model.fail("Click near a wall to place the opening.")
				message.emit("Layout updated." if ok else model.error)
	elif event is InputEventMouseMotion:
		cursor = model.snap(world(event.position))
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			pan += event.relative
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		dragging = false
	queue_redraw()
	if event is InputEventMouse:
		accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("18222c"))
	if model == null or model.document.is_empty():
		return
	var spacing: float = model.grid
	while spacing * zoom < 16:
		spacing *= 2
	var lo := world(Vector2.ZERO)
	var hi := world(size)
	for x in range(int(floor(lo.x / spacing)), int(ceil(hi.x / spacing)) + 1):
		draw_line(screen(Vector2(x * spacing, lo.y)), screen(Vector2(x * spacing, hi.y)), Color("27333e"))
	for z in range(int(floor(lo.y / spacing)), int(ceil(hi.y / spacing)) + 1):
		draw_line(screen(Vector2(lo.x, z * spacing)), screen(Vector2(hi.x, z * spacing)), Color("27333e"))
	var font := ThemeDB.fallback_font
	for room: Dictionary in model.document.rooms:
		if room.level_id != model.level_id:
			continue
		var poly: PackedVector2Array = model.polygon(room)
		var center := Vector2.ZERO
		for i in poly.size():
			poly[i] = screen(poly[i])
			center += poly[i]
		if not Geometry2D.triangulate_polygon(poly).is_empty():
			draw_colored_polygon(poly, Color("37586b") if room.id in model.selection else Color("243a47"))
			draw_string(font, center / poly.size() - font.get_string_size(room.purpose, HORIZONTAL_ALIGNMENT_LEFT, -1, 14) / 2, room.purpose, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("a3b5bd"))
	for group in ["slabs","ceilings"]:
		for plate: Dictionary in model.document[group]:
			if plate.level_id != model.level_id or plate.id not in model.selection: continue
			for hole: Array in plate.holes:
				var line := PackedVector2Array()
				for p: Array in hole: line.append(screen(Vector2(p[0],p[1])))
				line.append(line[0])
				draw_polyline(line,Color("efad66"),2.0)
	for cell: Dictionary in circulation_shapes:
		if cell.element.level_id!=model.level_id or cell.get("rail",false): continue
		var outline: PackedVector2Array = cell.p.duplicate()
		for i in outline.size(): outline[i]=screen(outline[i])
		var selected: bool = cell.element.id in model.selection
		var shaft: bool = cell.get("shaft",false)
		draw_colored_polygon(outline,Color("224756") if shaft else (Color("876b35") if selected else Color("524c37")))
		outline.append(outline[0])
		var edge := Color("bba16a")
		if shaft: edge = Color("f5bc63") if selected else Color("78d4bd")
		draw_polyline(outline,edge,2.0 if shaft else 1.0)
		if shaft:
			draw_dashed_line(outline[0],outline[2],Color("78d4bd"))
			draw_dashed_line(outline[1],outline[3],Color("78d4bd"))
	for wall: Dictionary in model.document.walls:
		if wall.level_id != model.level_id:
			continue
		var a: Vector2 = model.point(wall.a)
		var b: Vector2 = model.point(wall.b)
		var color := Color("f5bc63") if wall.id in model.selection else Color("93aebf")
		draw_line(screen(a), screen(b), color, maxf(3, wall.thickness * zoom), true)
		draw_string(font, screen((a+b)/2) + Vector2(4,-8), "%.2f m" % a.distance_to(b), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
	for opening: Dictionary in model.document.openings:
		var wall: Dictionary = model.item(opening.wall_id)
		if wall.level_id != model.level_id:
			continue
		var a: Vector2 = model.point(wall.a)
		var direction: Vector2 = (model.point(wall.b) - a).normalized()
		draw_line(screen(a + direction * opening.offset), screen(a + direction * (opening.offset + opening.width)), Color("78d4bd"), 4)
	for v: Dictionary in model.document.vertices:
		if v.level_id == model.level_id:
			draw_circle(screen(model.point(v.id)), 5, Color("f5bc63") if v.id in model.selection else Color("cbd7df"))
	for prop: Dictionary in model.document.furniture:
		if prop.level_id!=model.level_id: continue
		var at: Array = prop.transform.position
		var mid := screen(Vector2(at[0],at[2]))
		var color := Color("f5bc63") if prop.id in model.selection else Color("78d4bd")
		draw_circle(mid,6,color)
		draw_line(mid,mid+Vector2.DOWN.rotated(-deg_to_rad(prop.transform.rotation_degrees[1]))*16,color,2)
		draw_string(font,mid+Vector2(9,14),prop.asset_id+(" [L]" if prop.locked else ""),HORIZONTAL_ALIGNMENT_LEFT,-1,12,color)
	if dragging:
		if mode in ["Room","Plate opening"]:
			draw_rect(Rect2(screen(start), (cursor-start)*zoom).abs(), Color("f5bc63"), false, 2)
		else:
			draw_line(screen(start), screen(cursor), Color("f5bc63"), 2)
		draw_string(font, screen(cursor) + Vector2(10,20), "%.2f, %.2f m" % [cursor.x-start.x, cursor.y-start.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	draw_string(font, Vector2(12,size.y-12), "+X east  |  -Z north  |  " + mode + "  |  metres", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("a3b5bd"))

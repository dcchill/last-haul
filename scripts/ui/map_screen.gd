class_name MapScreen
extends Control
## World X,Z in metres. Drawing and picking share the same transform.
const WALL_M := 2.0
const INK := Color("ecdfb9")
const AMBER := Color("ffbf63")
var raid: Raid
var svc
var zoom := 1.0
var pan := Vector2.ZERO
var tool := "Pan"
var icon := "+"
var caption := ""
var floor_id := ""
var roads := true
var buildings := true
var _labels: Array[Rect2] = []
var notes := true
var satellite := false
var _stroke := {}
var _aerial: Texture2D
var _terrain: Texture2D
var _plan: Texture2D
var _shapes := []
var _sites := []
var _bounds := Rect2()
var _timer := 0.0
var hover := ""

static func exit_known(id: String, conditions: Dictionary) -> bool:
	return not ((id == "breach" and not conditions.get("breach_known", false)) or (id == "drain" and not conditions.get("drain_known", false)))

static func is_wall(rect: Rect2) -> bool:
	return minf(rect.size.x, rect.size.y) < WALL_M

func _ready() -> void:
	hide()
	clip_contents = true
	visibility_changed.connect(func(): set_process(is_visible_in_tree()))
	set_process(false)

func open() -> void:
	if raid == null:
		return
	if _bounds.size == Vector2.ZERO:
		_bounds = raid.zone.bounds
		_terrain = raid.zone.map_data.get("backdrop")
		var prefix := "res://data/field_maps/" + str(svc.zone_id)
		if ResourceLoader.exists(prefix+"_aerial.res"):
			_aerial = load(prefix+"_aerial.res")
		# A zone can supply a survey specific to its current playable extent.
		if _terrain == null and ResourceLoader.exists(prefix+"_relief.res"):
			_terrain = load(prefix+"_relief.res")
		_sites = raid.zone.map_data.extracts + raid.zone.map_data.get("conditional_sites",[])
		for shape in raid.zone.map_data.shapes:
			var pts := PackedVector2Array(shape.points)
			if pts.size() < 2:
				continue
			var fill: bool = shape.filled and not Geometry2D.triangulate_polygon(pts).is_empty()
			_shapes.append({"pts":pts, "fill":fill, "road":shape.get("road", false), "color":shape.color, "width":shape.width})
	show()
	queue_redraw()

func floor_select(id: String) -> void:
	if id != "" and not svc.chart.plans.has(id):
		return
	_stroke = {}
	floor_id = id
	_plan = null
	_bounds = raid.zone.bounds
	if id != "":
		var plan: Dictionary = svc.chart.plans[id]
		if plan.has("path") and ResourceLoader.exists(plan.path):
			_plan = load(plan.path)
		if plan.has("bounds"):
			var b: Array = plan.bounds
			_bounds = Rect2(b[0], b[1], b[2], b[3])
	pan = Vector2.ZERO
	zoom = 1
	queue_redraw()

func transform_map() -> Transform2D:
	var scale_m := minf((size.x - 48) / _bounds.size.x, (size.y - 48) / _bounds.size.y) * zoom
	var yaw := 0.0
	if svc.data.prefs.heading and svc.fixes.has("you") and svc.positioning(floor_id):
		yaw = -svc.fixes.you.heading
	var xf := Transform2D(yaw, Vector2.ZERO).scaled(Vector2.ONE * scale_m)
	xf.origin = size * 0.5 + pan - xf.basis_xform(_bounds.get_center())
	return xf

func _process(dt: float) -> void:
	_timer -= dt
	if _timer <= 0:
		_timer = 0.16
		queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouse:
		return
	var at: Vector2 = transform_map().affine_inverse() * e.position
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var amount := 1.17 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.17
			zoom = clampf(zoom * pow(amount, e.factor if e.factor > 0 else 1.0), 0.65, 48.0)
			pan += e.position - transform_map() * at
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			_stroke = {}
		elif e.button_index == MOUSE_BUTTON_LEFT and tool != "Pan" and _bounds.has_point(at):
			if _stroke.is_empty() or tool != "Route" or _stroke.kind != tool:
				if svc.chart.notes.size() >= 256:
					svc.notify("Annotation limit reached")
					return
				_stroke = {"kind":tool, "label":caption.left(32), "icon":icon, "points":[], "floor":floor_id}
				svc.chart.notes.append(_stroke)
			_append(at)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if tool == "Pan":
			pan += e.relative
		elif tool == "Draw" and not _stroke.is_empty() and _bounds.has_point(at):
			_append(at)
	queue_redraw()

func _append(at: Vector2) -> void:
	if _stroke.points.size() < 512:
		_stroke.points.append([at.x, at.y])

func undo() -> void:
	_stroke = {}
	for i in range(svc.chart.notes.size()-1, -1, -1):
		if svc.chart.notes[i].floor == floor_id:
			svc.chart.notes.remove_at(i)
			break
	queue_redraw()

func _text(pos: Vector2, value: String, color := INK) -> void:
	draw_string_outline(UITheme.font(), pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 4, Color("111b19"))
	draw_string(UITheme.font(), pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, color)

# Prefer a neighbouring clear baseline. Crowded names remain available on
# hover and in the survey list. Never add a symbol for undiscovered content.
func _site_name(at: Vector2, title: String, ink: Color) -> void:
	if not Rect2(Vector2.ZERO,size).has_point(at):
		return
	var width := UITheme.font().get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	for x in [11.0,-width-11.0]:
		for y in [-11.0,-29.0,6.0]:
			var rect := Rect2(at+Vector2(x,y),Vector2(width,22))
			if not Rect2(Vector2(8,8),size-Vector2(16,16)).encloses(rect):
				continue
			if _labels.any(func(other): return other.intersects(rect)):
				continue
			_labels.append(rect.grow(3))
			_text(rect.position+Vector2(0,17),title,ink)
			return

func charted(id: String) -> bool:
	if svc.observed.has(id):
		return true
	if svc.zone_id == "whiteout" and id in ["cable_car","service_tunnel"]:
		return false
	return exit_known(id,raid.conditions)

func exit_status(id: String) -> String:
	var info: Dictionary = svc.observed.get(id, {})
	if info.is_empty():
		return "Unconfirmed"
	return info.status.capitalize() + ("  /  Stale " + info.time if raid.elapsed - info.at > 2 else "")

func _draw() -> void:
	if not raid or not svc or not _bounds.has_area():
		return
	var xf := transform_map()
	var k := xf.x.length()
	draw_rect(Rect2(Vector2.ZERO, size), Color("101919"))
	draw_set_transform_matrix(xf)
	draw_rect(_bounds, Color("38463a") if satellite else Color("344541"))
	if floor_id == "":
		if satellite and _aerial:
			draw_texture_rect(_aerial, _bounds, false)
		elif _terrain:
			draw_texture_rect(_terrain, _bounds, false,Color("c7d1bd"))
		for area in raid.zone.map_data.areas:
			draw_rect(area.rect, Color(area.color, 0.14))
		for sh in _shapes:
			if not roads and sh.road:
				continue
			if sh.fill:
				draw_colored_polygon(sh.pts, sh.color)
			else:
				draw_polyline(sh.pts, sh.color, maxf(2/k, sh.width))
		if roads:
			for rect in raid.zone.map_data.roads:
				draw_rect(rect, Color("a09c82"))
		if buildings:
			for b in raid.zone.map_data.buildings:
				if not is_wall(b.rect) or svc.chart.detail:
					draw_rect(b.rect, Color("c3c0a5"))
					draw_rect(b.rect, Color("222e2b"), false, 1.0/k)
		# Some river and highway segments continue beyond the playable extent.
		var border := maxf(size.length()/k + pan.length()/k, _bounds.size.length()) * 2
		for side in [-1,1]:
			var x := _bounds.position.x - border if side < 0 else _bounds.end.x
			var y := _bounds.position.y - border if side < 0 else _bounds.end.y
			draw_rect(Rect2(x,_bounds.position.y,border,_bounds.size.y), Color("101919"))
			draw_rect(Rect2(_bounds.position.x-border,y,_bounds.size.x+2*border,border),Color("101919"))
		draw_rect(_bounds,Color("607469"),false,1/k)
	elif _plan:
		draw_texture_rect(_plan, _bounds, false)
	elif svc.zone_id=="whiteout":
		raid.zone.survey.draw_floor(self,svc.chart.plans[floor_id],k)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	hover = ""
	if floor_id != "" and svc.zone_id=="whiteout":
		raid.zone.survey.draw_names(self,svc.chart.plans[floor_id],xf)
	if floor_id == "":
		_labels.clear()
		if buildings and zoom >= 2.0:
			for building in raid.zone.map_data.buildings:
				if svc.chart.pois.has(building.name) and not is_wall(building.rect):
					var point: Vector2 = xf * building.rect.get_center()
					if point.distance_to(get_local_mouse_position()) < 48:
						hover = building.name
		for exit in _sites:
			if not charted(exit.id):
				continue
			var pos: Vector2 = xf * exit.pos
			draw_rect(Rect2(pos - Vector2(6,6), Vector2(12,12)), AMBER, false, 3.0)
			var status := exit_status(exit.id)
			_site_name(pos,exit.name,AMBER)
			if pos.distance_to(get_local_mouse_position()) < 40:
				hover = exit.name + "    " + status
		for poi in raid.zone.map_data.pois:
			if svc.chart.pois.has(poi.name):
				var pos: Vector2 = xf * poi.pos
				draw_circle(pos,3.0,INK)
				_site_name(pos,poi.name,INK)
				if pos.distance_to(get_local_mouse_position()) < 18:
					hover = poi.name
		if is_instance_valid(DeCay.field.get("drone")) and DeCay.field.raid==raid and DeCay.online(svc):
			var courier: Vector3 = DeCay.field.drone.global_position
			var mark: Vector2 = xf*Vector2(courier.x,courier.z)
			draw_arc(mark,7,0,TAU,24,AMBER,2,true)
			_text(mark+Vector2(10,0),"deCay / "+DeCay.field.drone.phase,AMBER)
		if svc.fixes.has("car"):
			var live: bool = svc.vehicle_live and svc.positioning() and svc.gain() > 0
			_text(xf * svc.fixes.car.pos, "Vehicle" if live else "Vehicle  /  stale  " + svc.fixes.car.time)
	if Coop.phase == "active" and Coop.world and floor_id == "":
		for id in Coop.world.fixes:
			var fix: Dictionary = Coop.world.fixes[id]
			var age: float = raid.elapsed - fix.at
			var at: Vector2 = xf * fix.pos
			var stale := age > 1.5
			var tint := Color.GRAY if stale else Color("76f3cf")
			draw_arc(at,clampf(age*k*3.0,7.0,72.0) if stale else 7.0,0,TAU,32,tint,1.5,true)
			_text(at+Vector2(12,4),"S%s" % id + ("  /  "+fix.time if stale else ""),tint)
		if notes:
			for id in Coop.world.shared:
				var path := PackedVector2Array()
				for pt in Coop.world.shared[id]:
					path.append(xf*Vector2(pt[0],pt[1]))
				if path.size()>1:
					draw_polyline(path,INK,2.0,true)
				if path.size()>0:
					_text(path[0],"+  S%s" % id)
	if notes:
		for note in svc.chart.notes:
			if note.floor != floor_id:
				continue
			var pts := PackedVector2Array()
			for pair in note.points:
				pts.append(xf * Vector2(pair[0],pair[1]))
			if pts.size() > 1:
				draw_polyline(pts, AMBER, 2.5, true)
			if pts.size() > 0:
				_text(pts[0], note.icon + " " + note.label, AMBER)
	if svc.fixes.has("you") and (floor_id == "" or svc.fixes.you.sector == svc.chart.plans[floor_id].sector):
		var fix: Dictionary = svc.fixes.you
		var arrow := Transform2D(fix.heading + xf.get_rotation(), xf * fix.pos)
		draw_colored_polygon(arrow * PackedVector2Array([Vector2(0,-14), Vector2(10,11), Vector2(0,6), Vector2(-10,11)]), Color("76f3cf") if svc.positioning(floor_id) else Color.GRAY)
	UITheme.Design.bracket(self,Rect2(Vector2.ZERO,size).grow(-4),Color(INK,0.75),16)
	UITheme.Design.ruler(self,Rect2(22,2,size.x-50,10),Color(INK,0.6),18)
	var metres := pow(10, floor(log(140/k)/log(10)))
	draw_line(Vector2(20, size.y-17), Vector2(20+metres*k, size.y-17), INK, 3)
	_text(Vector2(20,size.y-26), "%s m" % metres)
	_text(Vector2(18, 30), hover)
	var north := Vector2(size.x-40,45)
	draw_line(north, north - xf.y.normalized()*25, INK, 3)
	_text(north + Vector2(-6,21), "N")

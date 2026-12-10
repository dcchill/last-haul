class_name MapScreen
extends Control
## The raid map (M): buildings appear as dotted outlines until you go inside, exits you
## know of are marked, names show on hover. Never shows infected or loot.

const LEGEND_W := 272.0
## Anything thinner than this is a wall or fence line, not a building.
const WALL_M := 2.0
const MIN_ROOM := 14.0

var raid: Raid
var _notes: VBoxContainer
var _notes_panel: Control
var _canvas: Control

func _init() -> void:
	visible = false

## Known exits only: undiscovered ones stay off the map.
static func exit_known(id: String, conditions: Dictionary) -> bool:
	return not ((id == "breach" and not conditions.get("breach_known", false)) or (id == "drain" and not conditions.get("drain_known", false)))

static func is_wall(rect: Rect2) -> bool:
	return minf(rect.size.x, rect.size.y) < WALL_M

func _ready() -> void:
	theme = UITheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UITheme.backdrop())
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	col.offset_left = -LEGEND_W - 12
	col.offset_right = -12
	col.offset_top = 84
	col.offset_bottom = -48
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var legend := UITheme.window(col, "Legend", Vector2(LEGEND_W, 0))
	for row in [["you", "You"], ["door", "Exit"], ["door_locked", "Exit, no power"], ["MapRoomCurrent", "Here"], ["MapRoom", "Visited"], ["MapRoomUnknown", "Unseen"]]:
		var h := HBoxContainer.new()
		legend.add_child(h)
		var c := Control.new()
		c.custom_minimum_size = Vector2(24, 20)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var kind: String = row[0]
		c.draw.connect(func():
			if kind.begins_with("MapRoom"):
				c.draw_style_box(UITheme.stylebox(kind), Rect2(2, 0, 20, 20))
			else:
				var tex := UITheme.mark(kind)
				c.draw_texture(tex, UITheme.snap((Vector2(24, 20) - tex.get_size()) * 0.5)))
		h.add_child(c)
		h.add_child(UITheme.label(row[1]))
	_notes = UITheme.window(col, "Notes", Vector2(LEGEND_W, 0))
	_notes_panel = _notes.get_parent()

func open() -> void:
	visible = true
	raid.zone.update_visited(raid.player.global_position)
	for c in _notes.get_children().slice(1):
		c.queue_free()
	var any := false
	for id in raid.zone.discovery_notes:
		if Profile.has_discovery(id):
			any = true
			_notes.add_child(UITheme.wrapped(raid.zone.discovery_notes[id], UITheme.DIM, LEGEND_W - 40))
	_notes_panel.visible = any

func _process(_dt: float) -> void:
	if visible:
		_canvas.queue_redraw()

func _draw_canvas() -> void:
	var zone := raid.zone
	var p := raid.player
	if p == null:
		return
	var b: Rect2 = zone.bounds
	var room := Rect2(12, 84, size.x - LEGEND_W - 32, size.y - 84 - 48)
	var k := minf((room.size.x - 24) / b.size.x, (room.size.y - 24) / b.size.y)
	var inner := Rect2(Vector2.ZERO, UITheme.snap(b.size * k))
	var frame := Rect2(UITheme.snap(room.position + (room.size - inner.size - Vector2(24, 24)) * 0.5), inner.size + Vector2(24, 24))
	inner.position = frame.position + Vector2(12, 12)
	var at := func(v: Vector2) -> Vector2: return UITheme.snap(inner.position + (v - b.position) * k)
	var to_rect := func(r: Rect2) -> Rect2:
		var a: Vector2 = at.call(r.position)
		return Rect2(a, (at.call(r.end) as Vector2) - a)
	_canvas.draw_style_box(UITheme.stylebox("MonitorPanel"), frame)
	# Open country has no rooms to draw, so it shows a relief image instead.
	if zone.map_data.has("backdrop"):
		_canvas.draw_texture_rect(zone.map_data.backdrop, inner, false)
	# Districts and roads stay behind the rooms, quieter than the grid.
	var here := Vector2(p.global_position.x, p.global_position.z)
	var area_name := ""
	for ar in zone.map_data.areas:
		var col: Color = ar.color
		_canvas.draw_rect(to_rect.call(ar.rect), Color(col.r, col.g, col.b, 0.07))
		if (ar.rect as Rect2).has_point(here):
			area_name = ar.name
	for sh in zone.map_data.shapes:
		var pts := PackedVector2Array()
		for sp: Vector2 in sh.points:
			pts.append(at.call(sp.clamp(b.position, b.end)))
		if sh.filled:
			if pts.size() > 2 and not Geometry2D.triangulate_polygon(pts).is_empty():
				_canvas.draw_colored_polygon(pts, sh.color)
		elif pts.size() > 1:
			var thick := maxf(2.0, float(sh.width) * k)
			_canvas.draw_polyline(pts, sh.color, thick)
			# Round the joints, so wide curves don't break into slats.
			for joint in pts:
				if inner.grow(-thick * 0.5).has_point(joint):
					_canvas.draw_circle(joint, thick * 0.5, sh.color)
	for r in zone.map_data.roads:
		_canvas.draw_rect(to_rect.call((r as Rect2).intersection(b)), Color(0.25, 0.23, 0.2, 0.75))
	var mouse := _canvas.get_local_mouse_position()
	var hover := ""
	for i in zone.map_data.buildings.size():
		var rect: Rect2 = zone.map_data.buildings[i].rect
		var sr: Rect2 = to_rect.call(rect)
		if is_wall(rect):
			sr.size = Vector2(maxf(sr.size.x, 4), maxf(sr.size.y, 4))
			_canvas.draw_rect(sr, UITheme.LINE)
			continue
		sr.size = Vector2(maxf(sr.size.x, MIN_ROOM), maxf(sr.size.y, MIN_ROOM))
		_canvas.draw_style_box(UITheme.stylebox(zone.map_state(i)), sr)
		if sr.has_point(mouse):
			hover = zone.map_data.buildings[i].name
			_canvas.draw_rect(sr.grow(-1), UITheme.TEXT, false, 2.0)
	if hover == "":
		var best := 18.0
		for poi in zone.map_data.pois:
			var d: float = (at.call(poi.pos) as Vector2).distance_to(mouse)
			if d < best:
				best = d
				hover = poi.name
	for e in zone.extractions:
		if not exit_known(e.extract_id, raid.conditions):
			continue
		var pos: Vector2 = at.call(Vector2(e.zone_pos().x, e.zone_pos().z))
		var locked: bool = e.state == "locked"
		var col := UITheme.DANGER if locked else UITheme.GOOD
		_canvas.draw_texture_rect(UITheme.mark("door_locked" if locked else "door"), Rect2(pos - Vector2(8, 8), Vector2(16, 16)), false)
		# An exit inside a building is named on hover, so its label never hides the room.
		var indoors := false
		for bd in zone.map_data.buildings:
			if not is_wall(bd.rect) and (to_rect.call(bd.rect) as Rect2).has_point(pos):
				indoors = true
		if not indoors:
			var tw := UITheme.text_width(e.display_name)
			var tx := clampf(pos.x - tw * 0.5, inner.position.x, inner.end.x - tw)
			var ty := pos.y + 28.0 if pos.y + 34.0 < inner.end.y else pos.y - 14.0
			_canvas.draw_rect(Rect2(UITheme.snap(Vector2(tx - 4, ty - 16)), Vector2(tw + 8, 22)), Color(0.03, 0.03, 0.03, 0.75))
			UITheme.draw_text(_canvas, Vector2(tx, ty), e.display_name, col)
		if pos.distance_to(mouse) < 14.0:
			hover = e.display_name + (" (no power)" if locked else "")
	# You, turned in eighths so the mark stays readable.
	var tex := UITheme.mark("you")
	_canvas.draw_set_transform(at.call(here), snappedf(-p.rotation.y, PI / 4.0))
	_canvas.draw_texture_rect(tex, Rect2(-tex.get_size() * 0.75, tex.get_size() * 1.5), false)
	_canvas.draw_set_transform(Vector2.ZERO)
	UITheme.draw_text(_canvas, Vector2(16, 42), zone.display_name, UITheme.ACCENT, UITheme.HEADLINE)
	UITheme.draw_text(_canvas, Vector2(16, 70), area_name if area_name != "" else "Outskirts", UITheme.TEXT)
	UITheme.draw_text(_canvas, Vector2(0, 70), "N ↑", UITheme.DIM, UITheme.BODY, HORIZONTAL_ALIGNMENT_RIGHT, frame.end.x)
	UITheme.draw_text(_canvas, Vector2(16, size.y - 18), hover if hover != "" else "Point at a building for its name", UITheme.TEXT if hover != "" else UITheme.DIM)
	UITheme.draw_text(_canvas, Vector2(0, size.y - 18), "[M] Close", UITheme.DIM, UITheme.BODY, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 16)

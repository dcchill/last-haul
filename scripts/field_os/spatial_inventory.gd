extends Node3D
## A stationary world surface for the tablet's existing display and inventory control.
## No inventory data, move rules, target permissions or gameplay camera authority live here.
enum Phase { CLOSED, ENTER, ACTIVE, EXIT }
const GOLD := Color("e5b16b")
const BG := Color("131e19f5")
const Preview := preload("res://scripts/field_os/preview.gd")
var phase := Phase.CLOSED
var player: Player
var screen: SubViewport
var panel: InventoryPanel
var _parent: Control
var _shell: Control
var _surface := MeshInstance3D.new()
var _material := StandardMaterial3D.new()
var _line := MeshInstance3D.new()
var _line_mat := StandardMaterial3D.new()
var _quad := QuadMesh.new()
var _frame := Control.new()
var _title: Label
var _hint: Label
var _hint_default := ""
var _hint_time := 0.0

func show_reason(text: String) -> void:
	_hint.text = text
	_hint.add_theme_color_override("font_color",UITheme.WARN)
	_hint_time = 3.0

var _inspection: ColorRect
var _preview
var _size := Vector2.ONE
var _clock := 0.0
var _audio := 0.0
var _previous := Transform3D.IDENTITY
var _goal := Transform3D.IDENTITY
var _tip := Vector3.ZERO
var _source := Vector3.ZERO
var _view_size := Vector2.ZERO
var _heading := 0.0
var _check_time := 0.0
var _width := 0.0
var _anchor: Node3D
var _is_hub := false
var _transfer := 0.0

func setup(host) -> void:
	player = host.player
	screen = host.device.screen
	panel = host.panel
	_parent = panel.get_parent()
	_shell = host.shell
	_is_hub = host.hub != null
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.albedo_texture = screen.get_texture()
	for mat in [_material, _line_mat]:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.disable_fog = true
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	for surface in [_surface, _line]:
		add_child(surface)
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		surface.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_surface.mesh = _quad
	_surface.material_override = _material
	_line.mesh = ImmediateMesh.new()
	_line.material_override = _line_mat
	screen.add_child(_frame)
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.draw.connect(_paint)
	_title = UITheme.label("",22,GOLD)
	_title.position = Vector2(18,10)
	_frame.add_child(_title)
	_hint = UITheme.label("",16,Color("d5dbc4"))
	_frame.add_child(_hint)
	_frame.hide()
	hide()
	set_process(false)

func _paint() -> void:
	var bounds := Rect2(Vector2.ZERO, _frame.size)
	_frame.draw_rect(bounds,BG)
	_frame.draw_rect(bounds.grow(-2), Color("68745d"),false,2)
	_frame.draw_rect(Rect2(0,0,6,44),GOLD)
	_frame.draw_line(Vector2(16,44),Vector2(bounds.end.x-16,44),Color("84906c"),1.5)
	if _transfer > 0:
		_frame.draw_rect(Rect2(16,43,(bounds.size.x-32)*_transfer,2),GOLD)

func _changed() -> void:
	_transfer = 1.0

func _clear_path(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a,b,DPMEnv.WORLD_AND_DOORS)
	q.hit_from_inside = true
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## The virtual screen is parallel to the camera sensor at the solved pose. Derive its
## world dimensions from the viewport aspect, pixel dimensions and vertical FOV once.
func _solve() -> bool:
	_view_size = get_viewport().get_visible_rect().size
	var aspect := _view_size.x / _view_size.y
	var fov := 51.0
	var tangent := tan(deg_to_rad(fov)*.5)
	var ratio := float(screen.size.x) / screen.size.y
	var frac := minf(_width, .87*ratio/aspect)
	var height := frac * aspect / ratio
	var centre := .966 - frac*.5
	var focus := player.global_position + Vector3.UP * (0.76 if player.search_posture == 2 else 1.07)
	var start := player.view.safe_origin()
	for distance in [2.45, 1.96, 1.46, 1.03]:
		for offset in [.66, .83, .48, 1.18, 0.0, -.55, -1.10, 2.1, -2.1, PI] if _anchor else [0.0,.55,-.55,1.1,-1.1,PI]:
			var basis := Basis(Vector3.UP, _heading + offset) * Basis(Vector3.RIGHT, -.245)
			var lateral := (.62 if _is_hub else .54) * aspect
			var eye := focus + basis * Vector3(distance*tangent*lateral, 0.0, distance)
			if player.view.safe_fraction(start,eye-start) < .998 or not _clear_path(eye,focus):
				continue
			var pose := Transform3D(basis,eye)
			if _anchor and not _clear_path(eye,_source.lerp(eye,.05)):
				var q := PhysicsRayQueryParameters3D.create(eye,_source,DPMEnv.WORLD_AND_DOORS)
				var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
				if hit.is_empty() or player._resolve_interactable(hit.collider) != _anchor:
					continue
			for depth in [distance*.84, distance*.52, distance*.27]:
				var unit: float = depth*tangent*2.0
				var size := Vector2(unit*aspect*frac, unit*height)
				var pos := pose * Vector3((centre-.5)*unit*aspect,0,-depth)
				var clear := true
				for corner in [Vector2.ZERO, Vector2(-1,-1), Vector2(-1,1), Vector2(1,-1), Vector2(1,1)]:
					var dest := pos + basis * Vector3(corner.x*size.x*.5,corner.y*size.y*.5,0)
					if not _clear_path(eye,dest):
						clear = false
						break
				if not clear:
					continue
				_size = size
				_goal = Transform3D(basis,pos)
				_previous = _surface.global_transform if visible else _goal
				_tip = _source
				player.view.compose(pose,fov)
				return true
	return false

func begin(anchor: Node3D, title: String, grid: InvGrid) -> bool:
	_anchor = anchor
	_heading = player._yaw
	_source = player.global_position
	if anchor:
		_source = source_point(anchor)
		var delta := _source - player.global_position
		if Vector2(delta.x,delta.z).length() > .1:
			_heading = atan2(-delta.x,-delta.z)
		player.search_yaw = _heading
		player.search_posture = 2 if delta.y < .72 or player.crouching else 1
	else:
		player.search_posture = 0
		_heading = player.dpm.state.body_yaw + PI - .55
	var compact := anchor is LootContainer and anchor.name != "Corpse" and grid.width*grid.height <= 12
	var gear := _is_hub or not anchor
	screen.size_2d_override_stretch = false
	screen.size_2d_override = Vector2i.ZERO
	screen.size = Vector2i(1080,788) if gear else Vector2i(614,500) if compact else Vector2i(730,684)
	_width = .70 if _is_hub else .64 if gear else .49 if compact else .59
	if not _solve():
		return false
	if panel.get_parent() != _frame:
		_shell.hide()
		panel.reparent(_frame,false)
		panel.loadout.changed.connect(_changed)
	panel.spatial = true
	panel.spatial_gear = gear
	panel.spatial_budget = screen.size.x - (354 if gear else 46)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 12
	panel.offset_right = -12
	panel.offset_top = 54
	panel.offset_bottom = -38
	panel.set_other(grid,title)
	panel.show()
	_title.text = "FIELD OS    /    " + (title.to_upper() if anchor else "LOADOUT")
	_hint.position = Vector2(16,screen.size.y-30)
	var next := Game.binding_label("interact") + "  Next     " if anchor is LootContainer and Coop.authority() else ""
	_hint.text = "%s  Inspect     Ctrl+click  Move     %sEsc  Close" % [Game.binding_label("inspect_weapon"), next]
	_hint_default = _hint.text
	_hint.remove_theme_color_override("font_color")
	_hint_time = 0
	screen.transparent_bg = true
	screen.process_mode = Node.PROCESS_MODE_INHERIT
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_frame.show()
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_frame.queue_redraw()
	show()
	phase = Phase.ENTER
	_clock = 0.0
	_audio = 1.8
	_transfer = 0.0
	set_process(true)
	_process(0.0)
	return true

static func source_point(anchor: Node3D) -> Vector3:
	# Triggers often have their shape above a floor-level prefab origin.
	for child in anchor.get_children():
		if child is CollisionObject3D and child.has_meta("interactable") and child.get_meta("interactable") == anchor:
			for shape in child.get_children():
				if shape is CollisionShape3D and not shape.disabled:
					return shape.global_position
	return anchor.global_position + Vector3.UP * .12

func _process(dt: float) -> void:
	if _hint_time > 0:
		_hint_time -= dt
		if _hint_time <= 0:
			_hint.text = _hint_default
			_hint.remove_theme_color_override("font_color")
	if _transfer > 0:
		_transfer = maxf(0,_transfer-dt*3.2)
		_frame.queue_redraw()
	_tick_sound(dt)
	if phase == Phase.ACTIVE:
		return
	_clock += dt
	var instant: bool = Game.settings.ui_reduce_motion
	var t := 1.0 if instant else smoothstep(.04, .32, _clock)
	if phase == Phase.EXIT:
		t = 0.0 if instant else 1.0 - smoothstep(0.0,.1,_clock)
		if t <= 0:
			hide()
			phase = Phase.CLOSED
			set_process(false)
			return
	elif phase == Phase.ENTER and t >= 1.0:
		phase = Phase.ACTIVE
		# Write actual panel depth so background bokeh never washes over text.
		_material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	_material.albedo_color = Color(1,1,1,t)
	_quad.size = _size * Vector2(1,lerpf(.86,1,t))
	_surface.global_transform = _previous.interpolate_with(_goal,t) if phase == Phase.ENTER else _goal
	_line.visible = is_instance_valid(_anchor)
	if _line.visible:
		_line_mat.albedo_color = Color(GOLD,t*.7)
		var mesh := _line.mesh as ImmediateMesh
		mesh.clear_surfaces()
		mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		mesh.surface_add_vertex(_line.to_local(_tip))
		mesh.surface_add_vertex(_line.to_local(_surface.to_global(Vector3(-_size.x*.54,-_size.y*.24,0))))
		mesh.surface_add_vertex(_line.to_local(_surface.to_global(Vector3(-_size.x*.5,-_size.y*.24,0))))
		mesh.surface_end()

func _tick_sound(dt: float) -> void:
	if phase != Phase.EXIT and is_instance_valid(_anchor):
		_audio -= dt
		if _audio <= 0:
			_audio = 3.2
			Sfx.play_at("rummage",_tip,-21.0,5.0)

func check_frame(dt: float) -> bool:
	_check_time -= dt
	if _check_time > 0.0:
		return true
	_check_time = .2
	var eye := player.view._composition.origin
	var start := player.view.safe_origin()
	if _view_size != get_viewport().get_visible_rect().size or player.view.safe_fraction(start,eye-start) < .998 or not _clear_path(eye,_goal.origin):
		_clock = 0
		phase = Phase.ENTER
		return _solve()
	return true

func finish() -> void:
	inspect(null)
	player.search_posture = 0
	player.view.release_composition()
	if panel.get_parent() == _frame:
		panel.loadout.changed.disconnect(_changed)
		panel.hide()
		panel.reparent(_parent,false)
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_shell.show()
	panel.spatial = false
	panel.spatial_gear = false
	_frame.hide()
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	phase = Phase.EXIT
	_clock = 0
	_process(0.0)

func point(pos: Vector2) -> Vector2:
	var camera := player.view.chase
	var inv := _surface.global_transform.affine_inverse()
	var origin := inv * camera.project_ray_origin(pos)
	var ray := inv.basis * camera.project_ray_normal(pos)
	if absf(ray.z) < .00001:
		return Vector2(-1,-1)
	var hit := origin - ray * origin.z/ray.z
	return (Vector2(hit.x,-hit.y)/_quad.size + Vector2.ONE*.5) * Vector2(screen.size)

func route(event: InputEvent) -> void:
	if phase != Phase.ACTIVE:
		return
	var e := event.duplicate() as InputEvent
	if e is InputEventMouse:
		var at := point(e.position)
		if e is InputEventMouseMotion:
			e.relative = at - point(e.position-e.relative)
		if e is InputEventMouseButton and e.pressed and not Rect2(Vector2.ZERO,Vector2(screen.size)).has_point(at):
			return
		e.position = at
		e.global_position = at
	screen.push_input(e,true)

func inspecting() -> bool:
	return is_instance_valid(_inspection)

func turn_item(e: InputEventMouseMotion) -> void:
	if inspecting():
		_preview._gui_input(e)

func inspect(stack: ItemStack) -> void:
	if inspecting():
		_inspection.queue_free()
		_inspection = null
	player.view._inspecting = stack != null
	if not stack:
		return
	_inspection = ColorRect.new()
	_inspection.color = BG
	_inspection.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The screen owner supplies the CanvasLayer so this stays outside the world viewport.
	var row := HBoxContainer.new()
	_inspection.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 42
	row.offset_right = -42
	row.offset_top = 48
	row.offset_bottom = -48
	var stage := Control.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(stage)
	var preview := Preview.new()
	_preview = preview
	stage.add_child(preview)
	var info := VBoxContainer.new()
	info.custom_minimum_size.x = 362
	row.add_child(info)
	info.add_child(UITheme.label("FIELD OS    /    INSPECTION",18,GOLD))
	info.add_child(UITheme.wrapped(stack.custom_name if stack.custom_name != "" else ItemDB.display_name(stack.id),UITheme.TEXT,350))
	info.add_child(UITheme.wrapped(ItemDraw.describe(stack),UITheme.DIM,350))
	info.add_child(UITheme.label("Drag to turn    /    Esc to return",16,GOLD))
	get_parent().add_child(_inspection)
	preview.inspect(stack)

class_name DPMDebug
extends CanvasLayer
## F4 overlay: live physical state as text, with velocity (green), acceleration (red),
## ground normal (blue) and the current climb route (yellow) drawn in the world.

var player: Player
var _label: Label
var _lines: ImmediateMesh
var _mesh: MeshInstance3D

func _ready() -> void:
	layer = 90
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 13)
	panel.add_child(_label)
	_lines = ImmediateMesh.new()
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _lines
	_mesh.top_level = true
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	_mesh.material_override = m
	add_child(_mesh)

func _process(_dt: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var d := player.dpm
	var s := d.state
	var ledge := d.env.find_ledge(player.global_position, Vector3.FORWARD.rotated(Vector3.UP, s.camera_yaw), d.mods.max_ledge)
	var route := "none"
	if ledge:
		route = "vault" if d.env.ledge_vault else "mantle"
	elif d.env.ledge_fail == DPMEnv.Fail.NO_ROOM:
		route = "blocked (no room)"
	_label.text = "\n".join([
		"DPM  %s" % s.mode_name(),
		"speed %.2f m/s   vertical %.2f" % [s.horizontal_speed(), s.velocity.y],
		"accel %.1f m/s2   body turn %.2f rad/s" % [s.acceleration.length(), s.angular_velocity],
		"move dir (%.2f, %.2f)" % [s.move_dir.x, s.move_dir.z],
		"grounded %s   slope %.1f deg   surface %s" % [s.grounded, s.slope_deg, s.surface.id],
		"capsule %.2f m   last impact %.1f m/s" % [s.height, s.last_impact],
		"balance %.2f   center of mass (%.2f, %.2f, %.2f)" % [s.balance, s.com.x, s.com.y, s.com.z],
		"stamina %.0f/%.0f   mass %.0f kg" % [player.stamina, player.max_stamina, d.mods.mass],
		"view %s   injuries %s" % ["third person" if player.view.third_person else "first person", ", ".join(LimbInjuries.summary(Profile.injuries)) if LimbInjuries.total(Profile.injuries) > 0.0 else "none"],
		"handling %.2f   speed %.2f   jump %.2f" % [d.mods.handling, d.mods.speed, d.mods.jump],
		"ahead: %s" % route,
	])
	_draw_world(s, ledge, d.env)

func _draw_world(s: DPMState, ledge: bool, env: DPMEnv) -> void:
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	var o := player.global_position + Vector3.UP * 0.08
	_line(o, o + s.velocity * 0.4, Color.GREEN)
	_line(o, o + s.acceleration * 0.06, Color.RED)
	_line(o, o + s.ground_normal, Color.DODGER_BLUE)
	var body_b := Basis(Vector3.UP, s.body_yaw)
	var com := player.global_position + body_b * s.com
	_line(com + Vector3(-0.08, 0, 0), com + Vector3(0.08, 0, 0), Color.MAGENTA)
	_line(com + Vector3(0, -0.08, 0), com + Vector3(0, 0.08, 0), Color.MAGENTA)
	_line(com + Vector3(0, 0, -0.08), com + Vector3(0, 0, 0.08), Color.MAGENTA)
	for f in player.body.feet:
		_line(f.plant, f.plant + f.normal * 0.2, Color.CYAN)
	_draw_capsule(s)
	if ledge:
		var up := Vector3(o.x, env.ledge_top, o.z)
		_line(o, up, Color.YELLOW)
		_line(up, env.ledge_land, Color.YELLOW)
	_lines.surface_end()

func _draw_capsule(s: DPMState) -> void:
	var r := player.capsule.radius
	var c := Color(1, 1, 1, 0.7)
	for h in [r, s.height - r]:
		for n in 16:
			var a0 := TAU * n / 16.0
			var a1 := TAU * (n + 1) / 16.0
			var base: Vector3 = player.global_position + Vector3.UP * h
			_line(base + Vector3(cos(a0), 0, sin(a0)) * r, base + Vector3(cos(a1), 0, sin(a1)) * r, c)

func _line(a: Vector3, b: Vector3, c: Color) -> void:
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(a)
	_lines.surface_set_color(c)
	_lines.surface_add_vertex(b)

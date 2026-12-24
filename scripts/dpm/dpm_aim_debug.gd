class_name DPMAimDebug
extends CanvasLayer
## F6 developer overlay for free-aim: camera forward (white), intended weapon aim (yellow), actual weapon
## aim (green), muzzle bore (red), the free-aim ellipse and its soft band, with live numbers.
## Created only in debug builds. [ and ] change free-aim intensity, ; and ' change inertia.

var player: Player
var _draw: Control
var _label: Label

static func enabled() -> bool:
	return OS.is_debug_build()

func _ready() -> void:
	layer = 91
	process_priority = 2
	_draw = Control.new()
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.draw.connect(_on_draw)
	add_child(_draw)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 260)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 13)
	panel.add_child(_label)

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	var k: int = event.keycode
	var st := Game.settings
	if k == KEY_BRACKETLEFT:
		st.aim_free_intensity = clampf(float(st.aim_free_intensity) - 0.1, 0.0, 2.0)
	elif k == KEY_BRACKETRIGHT:
		st.aim_free_intensity = clampf(float(st.aim_free_intensity) + 0.1, 0.0, 2.0)
	elif k == KEY_SEMICOLON:
		st.aim_inertia = clampf(float(st.aim_inertia) - 0.1, 0.3, 2.0)
	elif k == KEY_APOSTROPHE:
		st.aim_inertia = clampf(float(st.aim_inertia) + 0.1, 0.3, 2.0)
	elif k == KEY_COMMA or k == KEY_PERIOD:
		var w := player.weapons
		w._stride_preview = clampf(w.stride_swing() + (0.05 if k == KEY_PERIOD else -0.05), 0.0, 1.0)
	elif k == KEY_BACKSLASH:
		player.weapons._stride_preview = -1.0 if player.weapons._stride_preview >= 0.0 else 1.0
	elif k == KEY_BACKSPACE:
		player.weapons._stride_preview = -1.0

func _process(_dt: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var w := player.weapons
	var a := w.aim
	var ob := "clear" if w._wall_pull < 0.02 else "pulled %.0f%%" % (w._wall_pull * 100.0)
	_label.text = "FREE AIM  state %s\nintended %.1f, %.1f deg\nactual   %.1f, %.1f deg\nspring v %.1f, %.1f deg/s\nlimit    %.1f x %.1f  soft %.0f%%\nradius   %.2f  camera share %.2f\nclass %s  freq %.1f Hz  damp %.2f\nmods %s\nobstruction %s\n[ ] intensity %.1f   ; ' inertia %.1f" % [
		_state_name(w), a.intended.x, a.intended.y, a.actual.x, a.actual.y, a.velocity.x, a.velocity.y,
		a.limit.x, a.limit.y, a.soft * 100.0, a.radius(a.intended), a.camera_share(a.radius(a.intended)),
		w.handling.get("class", "-"), a.freq, a.damping, str(w._handling_mods()).replace("\"", ""), ob,
		float(Game.settings.aim_free_intensity), float(Game.settings.aim_inertia)]
	var contacts := "--"
	if is_instance_valid(w.model) and is_instance_valid(w.arms) and w.arms.is_visible_in_tree() and w.grip_hands:
		var errors := Vector2.ZERO
		for i in 2:
			var wrist: Transform3D = w.grip_hands.left if i == 0 else w.grip_hands.right
			var actual := w.arms.rig.global_transform * w.arms.rig.get_bone_global_pose(w.arms._chains[i][4]).origin
			errors[i] = actual.distance_to(w.model.global_transform * wrist.origin) * 1000.0
		contacts = "%.2f / %.2f mm" % [errors.x, errors.y]
	_label.text += "\n\nPRESENTATION  %s %.2fs  shots %d\nADS %.2f  gait %.2f  sprint %.2f  lower %.2f\nimpulse %.1f mm / %.2f deg  wrists %s\n, . sprint swing %.2f   backslash compare   backspace reset" % [
		w.state, w.state_t, w.shots_fired, w.ads_t, w._gait_w, w._sprint_w, w._lower_w,
		w._spr_pos.length() * 1000.0, rad_to_deg(w._spr_rot.length()), contacts, w.stride_swing()]
	_draw.queue_redraw()

func _exit_tree() -> void:
	if is_instance_valid(player) and is_instance_valid(player.weapons):
		player.weapons._stride_preview = -1.0

func _state_name(w: PlayerWeapons) -> String:
	if w.ads_t > 0.5:
		return "ADS"
	if w._ready_w > 0.5:
		return "LOW READY"
	return "POINT SHOOTING" if w._free_active else "off"

func _on_draw() -> void:
	var w := player.weapons
	var cam := player.camera
	if not w._free_active or cam == null:
		return
	var center := _draw.size * 0.5
	var eye := cam.global_position
	var a := w.aim
	# The ellipse in screen space: sample the boundary as directions rotated from camera forward.
	for scale_f in [1.0, a.soft]:
		var pts := PackedVector2Array()
		for i in 49:
			var ang := TAU * i / 48.0
			var off := Vector2(cos(ang) * a.limit.x * scale_f, sin(ang) * a.limit.y * scale_f)
			pts.append(_project(cam, eye, off))
		_draw.draw_polyline(pts, Color(1, 1, 1, 0.55 if scale_f == 1.0 else 0.25), 1.0)
	_draw.draw_circle(center, 3.0, Color.WHITE)
	_draw.draw_circle(_project(cam, eye, a.intended), 4.0, Color.YELLOW)
	_draw.draw_circle(_project(cam, eye, a.actual), 4.0, Color.LIME)
	if w.flash != null:
		var bore := -w.model.global_basis.z
		var p := eye + bore * 20.0
		if not cam.is_position_behind(p):
			_draw.draw_circle(cam.unproject_position(p), 3.0, Color.RED)

func _project(cam: Camera3D, eye: Vector3, deg: Vector2) -> Vector2:
	var b := cam.global_basis * Basis(Vector3.UP, -deg_to_rad(deg.x)) * Basis(Vector3.RIGHT, deg_to_rad(deg.y))
	return cam.unproject_position(eye + -b.z * 20.0)

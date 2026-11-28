class_name ThermalDebug
extends CanvasLayer
## Debug-build thermal panel (F4). Drives the climate directly and draws volumes
## and sources in the world, colored by temperature.

var world: ThermalWorld
var raid: Node
var _panel: PanelContainer
var _info: Label
var _lines: MeshInstance3D
var _mesh: ImmediateMesh
var _t := 0.0
var _sample := ThermalSample.new()

const DRAW_RANGE := 45.0

func _ready() -> void:
	layer = 90
	_panel = PanelContainer.new()
	_panel.position = Vector2(12, 90)
	_panel.visible = false
	add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 12)
	box.add_child(_info)
	_row(box, "Ambient", [["-5", func(): _shift("base_c", -5.0)], ["+5", func(): _shift("base_c", 5.0)]])
	_row(box, "Wind", [["-3", func(): _shift("wind", -3.0)], ["+3", func(): _shift("wind", 3.0)]])
	_row(box, "Humidity", [["-.1", func(): _shift("humidity", -0.1)], ["+.1", func(): _shift("humidity", 0.1)]])
	_row(box, "Weather", [["Clear", func(): _precip("", 0.0)], ["Rain", func(): _precip("rain", 1.0)], ["Snow", func(): _precip("snow", 1.0)]])
	_row(box, "Time", [["+1 h", func(): _shift("start_hour", 1.0)]])
	_row(box, "Spawn", [["Heat", func(): _spawn(18.0)], ["Cold", func(): _spawn(-18.0)], ["Clear", _clear_spawned]])
	_row(box, "Body", [["-1", func(): _body(-1.0)], ["+1", func(): _body(1.0)], ["37", func(): _body(0.0)]])
	_row(box, "Moisture", [["Dry", func(): _moisture(0.0)], ["Damp", func(): _moisture(0.4)], ["Soak", func(): _moisture(1.0)]])
	_row(box, "Infection", [["-10", func(): _infection(-10.0)], ["+10", func(): _infection(10.0)]])
	_row(box, "Insulate", [["-.5", func(): _insulate(-0.5)], ["+.5", func(): _insulate(0.5)]])
	_row(box, "Weapon", [["-20", func(): _weapon(-20.0)], ["+20", func(): _weapon(20.0)], ["Jam", _jam], ["Clean", _clean]])
	_row(box, "Power", [["Grid", _grid], ["All on", func(): _machines(true)], ["All off", func(): _machines(false)]])
	_mesh = ImmediateMesh.new()
	_lines = MeshInstance3D.new()
	_lines.mesh = _mesh
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	_lines.material_override = m
	_lines.top_level = true
	_lines.visible = false
	add_child(_lines)

func _row(parent: Control, title: String, buttons: Array) -> void:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := Label.new()
	l.text = title
	l.custom_minimum_size.x = 70
	l.add_theme_font_size_override("font_size", 12)
	h.add_child(l)
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(b[1])
		h.add_child(btn)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F4:
		_panel.visible = not _panel.visible
		_lines.visible = _panel.visible
		Game.set_mouse_captured(not _panel.visible)

func _shift(key: String, by: float) -> void:
	var v := float(world.climate.get(key, 0.0)) + by
	if key == "humidity":
		v = clampf(v, 0.0, 1.0)
	elif key == "wind":
		v = maxf(0.0, v)
	world.climate[key] = v

func _precip(kind: String, rate: float) -> void:
	world.climate["precip"] = kind
	world.climate["precip_rate"] = rate
	world.climate["front_start"] = world.sim_time - 200.0
	world.climate["front_len"] = 100000.0 if kind != "" else 0.0

func _spawn(delta: float) -> void:
	var p: Node3D = raid.get("player")
	if p == null:
		return
	var s := ThermalSource.new()
	s.delta_c = delta
	s.radius = 7.0
	s.add_to_group("thermal_debug_source")
	raid.add_child(s)
	s.global_position = p.global_position
	world.add_source(s)

func _clear_spawned() -> void:
	for s in get_tree().get_nodes_in_group("thermal_debug_source"):
		world.remove_source(s)
		s.queue_free()

func _player_thermal() -> PlayerThermal:
	var p = raid.get("player")
	return p.thermal if p != null else null

func _body(by: float) -> void:
	var th := _player_thermal()
	if th != null:
		th.body.core_c = 37.0 if by == 0.0 else th.body.core_c + by

func _moisture(v: float) -> void:
	var th := _player_thermal()
	if th == null:
		return
	th._gather()
	for s: ItemStack in th._layers:
		s.moisture = v

func _infection(by: float) -> void:
	Profile.infection.severity = clampf(float(Profile.infection.severity) + by, 0.0, 100.0)

func _insulate(by: float) -> void:
	var th := _player_thermal()
	if th != null:
		th.clo_bonus += by

func _weapon(by: float) -> void:
	var p = raid.get("player")
	if p != null and p.weapons.stack != null:
		p.weapons.stack.temp_c += by

func _jam() -> void:
	var p = raid.get("player")
	if p != null:
		var kinds: Array = ThermalDB.reliability().stoppages.keys()
		p.weapons.force_malfunction(String(kinds[randi() % kinds.size()]))

func _clean() -> void:
	var p = raid.get("player")
	if p != null and p.weapons.stack != null:
		p.weapons.stack.jam = ""
		p.weapons.stack.fouling = 0.0

func _grid() -> void:
	var m: ThermalMachines = raid.get("machines")
	if m != null:
		m.circuit.set_grid(not m.circuit.grid_on)

func _machines(on: bool) -> void:
	var m: ThermalMachines = raid.get("machines")
	if m == null:
		return
	for x in m.machines:
		x.switched_on = on
		x.refresh()

func _process(dt: float) -> void:
	if not _panel.visible:
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.2
	var p: Node3D = raid.get("player")
	if p == null:
		return
	var at := p.global_position + Vector3.UP
	world.sample(at, _sample)
	var st := world.state
	_info.text = "%s  %02d:%02d\nOutside %.1f C  wind %.1f  hum %.0f%%\nrain %.2f  snow %.2f\nHere %.1f C  source %+.1f  shelter %.2f\nVolume: %s\n%d volumes, %d sources, tick %d us" % [
		world.climate.get("name", "?"), int(st.hour), int(fposmod(st.hour, 1.0) * 60.0),
		st.ambient_c, st.wind, st.humidity * 100.0, st.rain, st.snow,
		_sample.air_c, _sample.source_c, _sample.shelter,
		_sample.volume.label if _sample.volume else "outdoors",
		world.volumes.size(), world.sources.size(), world.last_tick_usec]
	var th := _player_thermal()
	if th != null:
		_info.text += "\nCore %.2f C (base %.2f)  %+.2f/min\nNet %+.0f W  loss %.0f W  made %.0f W\nclo %.2f  vent %.2f  wet %.2f  sweat %.2f  shiver %.2f\nCause: %s" % [
			th.body.core_c, th.body.baseline_c, th.trend, th.body.net_w, th.body.loss_w, th.body.activity_w,
			th.clothing.clo, th.clothing.ventilation, th.wetness, th.body.sweat, th.body.shiver, th.body.cause if th.body.cause != "" else "balanced"]
		var gun: ItemStack = th.player.weapons.stack
		if gun != null:
			_info.text += "\nWeapon %.1f C  foul %.2f  wet %.2f  jam '%s'" % [gun.temp_c, gun.fouling, gun.moisture, gun.jam]
	_draw_world(p.global_position)

func _draw_world(center: Vector3) -> void:
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var drew := false
	for v in world.volumes:
		var c := v.aabb.get_center()
		if Vector2(c.x - center.x, c.z - center.z).length() > DRAW_RANGE + v.aabb.size.length() * 0.5:
			continue
		_box(v.aabb, _temp_color(v.air_c))
		drew = true
	for s in world.sources:
		var o := s.global_position
		var col := Color(1, 0.3, 0.1) if s.delta_c > 0.0 else Color(0.3, 0.6, 1)
		for i in 24:
			var a := TAU * i / 24.0
			var b := TAU * (i + 1) / 24.0
			_mesh.surface_set_color(col)
			_mesh.surface_add_vertex(o + Vector3(cos(a), 0.1, sin(a)) * s.radius)
			_mesh.surface_set_color(col)
			_mesh.surface_add_vertex(o + Vector3(cos(b), 0.1, sin(b)) * s.radius)
		drew = true
	if not drew:
		_mesh.surface_set_color(Color.WHITE)
		_mesh.surface_add_vertex(center)
		_mesh.surface_add_vertex(center)
	_mesh.surface_end()

func _box(b: AABB, col: Color) -> void:
	# Corner indices differ by one axis bit along each of the 12 edges.
	for i in 8:
		for bit in [1, 2, 4]:
			if i & bit:
				continue
			_mesh.surface_set_color(col)
			_mesh.surface_add_vertex(b.get_endpoint(i))
			_mesh.surface_set_color(col)
			_mesh.surface_add_vertex(b.get_endpoint(i | bit))

static func _temp_color(c: float) -> Color:
	var t := clampf((c + 15.0) / 55.0, 0.0, 1.0)
	return Color(0.2, 0.5, 1.0).lerp(Color(1.0, 0.25, 0.1), t)

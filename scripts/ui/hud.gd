extends CanvasLayer
## In-raid HUD. Shows what the player needs to decide: condition, infection,
## weapon state, carry load, interaction and extraction progress. No minimap or
## enemy markers; the map (M, map_screen.gd) shows geography and known exits.

const HelixIcons := preload("res://scripts/ui/helix_icons.gd")

var raid: Raid
var draw: Control
var _ecg_x := 0.0
var font: Font
var notes: Array = []   # {text, kind, t}
var hit_t := 0.0
var hit_kind := "hit"
var dmg_t := 0.0
var dmg_dir := Vector3.ZERO
var record_panel: PanelContainer
var record_title: Label
var record_body: Label
var record_unlock: Label
var pause_panel: PanelContainer
var graphics_panel: GraphicsPanel
var map_screen: MapScreen
var map_open := false:
	set(on):
		if on == map_open or map_screen == null:
			return
		map_open = on
		if on:
			map_screen.open()
		else:
			map_screen.visible = false
		raid.player.ui_open = on
		Game.set_mouse_captured(not on)
var confirm_abandon := false
var _abandon_btn: Button
var _death_t := 0.0
## HELIX feedback
var _pulse_t := 0.0
var _pulse_col := UITheme.BIO
var _spike_t := 0.0
var _spike_amt := 0.0
var _deny_t := 0.0
var _deny_slot := -1
var _glitch_t := 0.0
var _glitch_cd := 6.0

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = UITheme.font()
	draw = Control.new()
	draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.draw.connect(_draw_hud)
	add_child(draw)
	_build_scope()
	_build_underwater()
	map_screen = MapScreen.new()
	map_screen.raid = raid
	add_child(map_screen)
	_build_record_panel()
	_build_pause()
	var p := raid.player
	p.weapons.hit_confirmed.connect(func(k):
		hit_t = 0.18
		hit_kind = k
		Sfx.play("hitmarker_head" if k in ["head", "kill"] else "hitmarker", -10.0 if k != "armor" else -16.0, 0.0))
	p.melee.struck.connect(func(k):
		hit_t = 0.18
		hit_kind = k
		Sfx.play("hitmarker_head" if k == "kill" else "hitmarker", -12.0, 0.0))
	p.weapons.notice.connect(notify)
	p.condition.notice.connect(notify)
	p.helix.notice.connect(notify)
	p.helix.activated.connect(func(_slot, fid, _tier, _cost):
		_pulse_t = 1.0
		_pulse_col = HelixDB.family_color(fid))
	p.helix.infection_raised.connect(func(amount, _lvl):
		_spike_amt = amount
		_spike_t = 1.8)
	p.helix.denied.connect(func(slot, _why):
		_deny_slot = slot
		_deny_t = 0.6)
	p.condition.damaged.connect(func(amount, dir, _info):
		dmg_t = clampf(amount / 25.0, 0.3, 1.0)
		dmg_dir = dir)
	var ins: String = raid.zone.insertion_name(raid.zone.insertion_id)
	notify("Deployed: %s%s. Population: %s%s" % [raid.zone.display_name, (" — " + ins) if ins != "" else "", raid.conditions.get("population", "?"), (", fog" if raid.conditions.get("weather") == "fog" else "") + (", " + String(raid.conditions.climate.name).to_lower() if raid.conditions.has("climate") else "")], "info")
	notify("[Tab] inventory · [M] map · [L] flashlight · [F] interact · [V] strike", "info")
	if not Profile.equipped_adaptations().is_empty():
		var keys := []
		for i in p.helix.slot_count():
			if p.helix.slots[i].family != "":
				keys.append("[%s] %s" % [HelixController.key_label(i), HelixDB.family_name(p.helix.slots[i].family)])
		notify("HELIX adaptations: " + " · ".join(keys), "bio")

func notify(text: String, kind := "info") -> void:
	notes.push_front({"text": text, "kind": kind, "t": 6.0})
	if notes.size() > 6:
		notes.pop_back()
	notes[0]["lines"] = _wrap(text, 620.0)
	if kind == "danger":
		Sfx.ui("ui_error", -12.0)

func show_record(title: String, body: String, unlock: String) -> void:
	record_title.text = title
	record_body.text = body
	record_unlock.text = ("NEW DISCOVERY (kept if you extract): " + unlock) if unlock != "" else ""
	record_unlock.visible = unlock != ""
	record_panel.visible = true

func _build_record_panel() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	record_panel = PanelContainer.new()
	record_panel.theme = UITheme.theme()
	record_panel.theme_type_variation = "DocumentPanel"
	holder.add_child(record_panel)
	var m := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 16)
	record_panel.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	record_title = UITheme.wrapped("", Color(0.45, 0.1, 0.06), 640)
	record_body = UITheme.wrapped("", UITheme.INK, 640)
	record_unlock = UITheme.wrapped("", Color(0.45, 0.24, 0.02), 640)
	for l in [record_title, record_body, record_unlock, UITheme.label("[F] / [Esc] close", 12, Color(0.38, 0.32, 0.28))]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		v.add_child(l)
	record_panel.visible = false

func _build_pause() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.theme = UITheme.theme()
	add_child(holder)
	var v := UITheme.window(holder, "Paused", Vector2(720, 0))
	pause_panel = v.get_parent()
	v.add_child(UITheme.menu_item("Resume", _toggle_pause))
	v.add_child(UITheme.menu_item("Graphics", _show_graphics.bind(true)))
	_abandon_btn = UITheme.menu_item(ABANDON, func():
		if not confirm_abandon:
			confirm_abandon = true
			_abandon_btn.text = "Confirm: abandon and lose everything carried"
		else:
			get_tree().paused = false
			raid.abandon())
	v.add_child(_abandon_btn)
	v.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 0)
	v.add_child(grid)
	for row in [["WASD", "Move"], ["Shift, C/Ctrl, Space", "Sprint, crouch, jump"], ["LMB, RMB", "Fire, aim"], ["R, T", "Reload, cycle ammo"],
			["1 / 2 / 3", "Primary, sidearm, holster"], ["F", "Interact (hold to search)"], ["Tab, M", "Inventory, map"], ["L, V, G", "Flashlight, strike, drop salvage"], ["In water: Space, C", "Rise, sink. Space at a bank climbs out"],
			["4 / 5 / 6", "Bandage, trauma kit, treatment"], ["Q / E", "HELIX slots (again to end)"], ["Inventory", "Drag, R rotate, Ctrl+click send"],
			["", "Shift+drag split, right click"], ["F3", "AI debug"]]:
		grid.add_child(UITheme.label(row[0], 12, UITheme.TEXT))
		grid.add_child(UITheme.label(row[1], 12, UITheme.DIM))
	pause_panel.visible = false
	graphics_panel = GraphicsPanel.new()
	graphics_panel.visible = false
	graphics_panel.closed.connect(_show_graphics.bind(false))
	holder.add_child(graphics_panel)

## Swaps between the pause menu and its graphics page.
func _show_graphics(on: bool) -> void:
	graphics_panel.visible = on
	pause_panel.visible = not on

const ABANDON := "Abandon raid (lose carried gear)"

func _toggle_pause() -> void:
	pause_panel.visible = not pause_panel.visible
	confirm_abandon = false
	_abandon_btn.text = ABANDON
	get_tree().paused = pause_panel.visible
	Game.set_mouse_captured(not pause_panel.visible and not raid.player.ui_open)

func _unhandled_input(event: InputEvent) -> void:
	if raid.finished:
		return
	if event.is_action_pressed("pause"):
		if record_panel.visible:
			record_panel.visible = false
		elif graphics_panel.visible:
			_show_graphics(false)
		elif map_open:
			map_open = false
		elif raid.player.ui_open:
			return
		else:
			_toggle_pause()
		get_viewport().set_input_as_handled()
	elif record_panel.visible and event.is_action_pressed("interact"):
		record_panel.visible = false
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map") and not get_tree().paused and not raid.player.dead and (map_open or not raid.player.ui_open):
		map_open = not map_open

func _process(dt: float) -> void:
	for n in notes:
		n.t -= dt
	notes = notes.filter(func(n): return n.t > 0.0)
	hit_t = maxf(0.0, hit_t - dt)
	dmg_t = maxf(0.0, dmg_t - dt * 0.8)
	_pulse_t = maxf(0.0, _pulse_t - dt * 0.8)
	_spike_t = maxf(0.0, _spike_t - dt)
	_deny_t = maxf(0.0, _deny_t - dt)
	_glitch_t = maxf(0.0, _glitch_t - dt)
	if raid.player and Infection.is_critical(Profile.infection):
		_glitch_cd -= dt
		if _glitch_cd <= 0.0:
			_glitch_cd = randf_range(5.0, 9.0)
			_glitch_t = 0.18
	if raid.player and raid.player.dead:
		_death_t += dt
		map_open = false
	_ecg_x += dt * float(EcgMonitor.SPEED[EcgMonitor.current(raid.player)])
	draw.queue_redraw()

# ------------------------------------------------------------------ water

const UNDERWATER_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float choke = 0.0;

void fragment() {
	vec2 wave = vec2(sin(SCREEN_UV.y * 22.0 + TIME * 1.7), cos(SCREEN_UV.x * 17.0 + TIME * 1.3)) * 0.0035;
	vec3 col = textureLod(screen_tex, SCREEN_UV + wave, 1.6).rgb;
	// Silt swallows red first and the edges of the view most.
	col = mix(col * vec3(0.5, 0.78, 0.7), vec3(0.025, 0.055, 0.045), 0.28);
	float edge = smoothstep(0.2, 0.75, distance(UV, vec2(0.5)));
	col *= 1.0 - edge * (0.55 + 0.4 * choke);
	COLOR = vec4(col * (1.0 - 0.45 * choke), 1.0);
}
"""

var _water_rect: ColorRect

func _build_underwater() -> void:
	_water_rect = ColorRect.new()
	_water_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_water_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = UNDERWATER_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_water_rect.material = mat
	_water_rect.visible = false
	add_child(_water_rect)
	move_child(_water_rect, 0)  # under the scope and the HUD drawing

## Oxygen, shown only while it matters.
func _draw_oxygen(vs: Vector2, cond: PlayerCondition) -> void:
	if not cond.underwater and cond.oxygen >= 99.5:
		return
	var at := Vector2(vs.x * 0.5 - 130.0, vs.y * 0.5 + 138.0)
	var col := Color(0.45, 0.7, 0.85)
	if cond.oxygen < PlayerCondition.OXYGEN_LOW:
		col = UITheme.DANGER if cond.oxygen <= 0.0 or fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.4 else UITheme.WARN
	_bar(at, Vector2(260, 12), cond.oxygen / 100.0, col)
	var label := "DROWNING" if cond.oxygen <= 0.0 else "OXYGEN %d%%" % ceili(cond.oxygen)
	_txt(Vector2(0, at.y + 32), label, 13, col, HORIZONTAL_ALIGNMENT_CENTER, vs.x)

# ------------------------------------------------------------------ scope

const SCOPE_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float open = 0.0;
uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform vec2 lens_center = vec2(640.0, 360.0);
uniform float radius = 0.9;

void fragment() {
	float hh = rect_size.y * 0.5;
	vec2 d = (UV * rect_size - lens_center) / hh;
	float r = length(d);
	float aa = 2.5 / hh;
	float inside = 1.0 - smoothstep(radius - aa, radius + aa, r);
	// Lens: darkening toward the rim, a touch of barrel distortion and
	// chromatic fringing near the edge.
	float edge = smoothstep(radius * 0.55, radius, r);
	vec2 dir = r > 0.0001 ? d / r : vec2(0.0);
	vec2 px = SCREEN_PIXEL_SIZE * hh;
	vec2 warp = -dir * edge * edge * 0.035 * px;
	vec2 ca = dir * edge * edge * 0.006 * px;
	vec2 suv = SCREEN_UV + warp;
	vec3 col;
	col.r = textureLod(screen_tex, suv - ca, 0.0).r;
	col.g = textureLod(screen_tex, suv, 0.0).g;
	col.b = textureLod(screen_tex, suv + ca, 0.0).b;
	col *= (1.0 - edge * 0.65) * vec3(0.97, 1.0, 0.98);
	// Soft dark ring where the tube meets the lens.
	col *= 1.0 - smoothstep(radius - 0.05, radius, r) * 0.6;
	COLOR = vec4(col * inside, open);
}
"""

var _scope_rect: ColorRect
var _scope_mat: ShaderMaterial

func _build_scope() -> void:
	_scope_rect = ColorRect.new()
	_scope_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scope_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SCOPE_SHADER
	_scope_mat = ShaderMaterial.new()
	_scope_mat.shader = sh
	_scope_rect.material = _scope_mat
	_scope_rect.visible = false
	add_child(_scope_rect)
	move_child(_scope_rect, 0)  # under the HUD drawing (reticle, text)

## Scope geometry in screen space: [open, lens centre, reticle centre, radius px].
func _scope_state() -> Array:
	var p := raid.player
	var vs := draw.size
	var h := vs.y * 0.5
	if p == null or p.dead or p.ui_open:
		return [0.0, vs * 0.5, vs * 0.5, h]
	var open: float = p.weapons.scope_overlay()
	var e: float = open * open * (3.0 - 2.0 * open)
	# The eyepiece fills the view as the eye closes in on it.
	var radius: float = lerpf(0.3, 0.93, e) * h
	var reticle: Vector2 = vs * 0.5 + _aim_px(p)
	var lens: Vector2 = reticle + p.weapons.scope_shadow() * h
	return [open, lens, reticle, radius]

## Screen-space offset of where the shot will land (sway/drift).
func _aim_px(p: Player) -> Vector2:
	if p == null:
		return Vector2.ZERO
	var off := p.weapons.aim_offset_deg()
	var tf := tan(deg_to_rad(p.camera.fov) * 0.5)
	var h := draw.size.y * 0.5
	return Vector2(-tan(deg_to_rad(off.x)), -tan(deg_to_rad(off.y))) / tf * h

func _update_scope() -> void:
	if _scope_rect == null:
		return
	var st := _scope_state()
	var open: float = st[0]
	_scope_rect.visible = open > 0.0
	if open <= 0.0:
		return
	_scope_mat.set_shader_parameter("open", clampf(open * 5.0, 0.0, 1.0))
	_scope_mat.set_shader_parameter("rect_size", draw.size)
	_scope_mat.set_shader_parameter("lens_center", st[1])
	_scope_mat.set_shader_parameter("radius", float(st[3]) / (draw.size.y * 0.5))

func _draw_reticle() -> void:
	var st := _scope_state()
	var open: float = st[0]
	if open <= 0.0:
		return
	var c: Vector2 = st[2]
	var lens: Vector2 = st[1]
	var r: float = st[3]
	var a := clampf(open * 3.0 - 0.6, 0.0, 1.0)
	if a <= 0.0:
		return
	var ink := Color(0.02, 0.02, 0.02, a * 0.92)
	# Clip each reticle line to the visible lens circle.
	var seg := func(p0: Vector2, p1: Vector2, w: float) -> void:
		var q0 := _clip_to_circle(p0, p1, lens, r - 2.0)
		if q0.size() == 2:
			draw.draw_line(q0[0], q0[1], ink, w, true)
	var big := r * 2.2
	# Duplex: heavy outer posts, fine centre crosshair.
	seg.call(c - Vector2(big, 0), c - Vector2(r * 0.42, 0), 3.0)
	seg.call(c + Vector2(r * 0.42, 0), c + Vector2(big, 0), 3.0)
	seg.call(c + Vector2(0, r * 0.42), c + Vector2(0, big), 3.5)
	seg.call(c - Vector2(0, big), c - Vector2(0, r * 0.42), 3.0)
	seg.call(c - Vector2(r * 0.42, 0), c - Vector2(7, 0), 1.0)
	seg.call(c + Vector2(7, 0), c + Vector2(r * 0.42, 0), 1.0)
	seg.call(c - Vector2(0, r * 0.42), c - Vector2(0, 7), 1.0)
	seg.call(c + Vector2(0, 7), c + Vector2(0, r * 0.42), 1.0)
	# Holdover stadia below centre.
	for k in 4:
		var y := 20.0 + k * 20.0
		var hw := 6.0 - k
		seg.call(c + Vector2(-hw, y), c + Vector2(hw, y), 1.0)
	draw.draw_circle(c, 1.6, Color(0.95, 0.18, 0.1, a))

## Portion of segment p0-p1 inside circle (centre, rad); empty if none.
func _clip_to_circle(p0: Vector2, p1: Vector2, centre: Vector2, rad: float) -> PackedVector2Array:
	var d := p1 - p0
	var f := p0 - centre
	var A := d.dot(d)
	if A < 0.0001:
		return PackedVector2Array()
	var B := 2.0 * f.dot(d)
	var C := f.dot(f) - rad * rad
	var disc := B * B - 4.0 * A * C
	if disc <= 0.0:
		return PackedVector2Array()
	var sq := sqrt(disc)
	var t0 := clampf((-B - sq) / (2.0 * A), 0.0, 1.0)
	var t1 := clampf((-B + sq) / (2.0 * A), 0.0, 1.0)
	if t1 - t0 <= 0.0:
		return PackedVector2Array()
	return PackedVector2Array([p0 + d * t0, p0 + d * t1])

# ------------------------------------------------------------------ drawing

func _txt(pos: Vector2, s: String, size := 15, col := UITheme.TEXT, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	UITheme.draw_text(draw, pos, s, col, size, align, width)

func _bar(pos: Vector2, size: Vector2, frac: float, col: Color) -> void:
	UITheme.draw_bar(draw, Rect2(pos, size), frac, col)

## Window panel behind a HUD block, see-through enough to keep the world readable.
func _panel(r: Rect2) -> void:
	draw.draw_rect(r, Color(0.05, 0.05, 0.04, 0.72))
	draw.draw_rect(r.grow(-1), UITheme.LINE, false, 2.0)

func _wrap(text: String, width: float) -> Array:
	var out := [""]
	for w in text.split(" "):
		var next: String = w if out[-1] == "" else out[-1] + " " + w
		if out[-1] != "" and UITheme.text_width(next) > width:
			out.append(w)
		else:
			out[-1] = next
	return out

func _draw_hud() -> void:
	var p := raid.player
	if p == null:
		return
	var vs := draw.size
	var c := vs * 0.5
	var cond := p.condition
	var w := p.weapons
	var inf: Dictionary = Profile.infection
	var t := Time.get_ticks_msec() / 1000.0
	# --- Full-screen states
	# Scope lens is a shader (see _build_scope); only the reticle is drawn here.
	# Updated at draw time so lens and reticle use the same frame's state.
	_water_rect.visible = cond.underwater
	(_water_rect.material as ShaderMaterial).set_shader_parameter("choke", clampf(1.0 - cond.oxygen / PlayerCondition.OXYGEN_LOW, 0.0, 1.0))
	_update_scope()
	var scope := w.scope_overlay() if not p.ui_open else 0.0
	if scope > 0.0 and not p.dead:
		_draw_reticle()
	# Infection: advanced-stage peripheral pulse; critical adds a heartbeat-synced throb
	var stage := Infection.stage_index(inf)
	var critical := Infection.is_critical(inf)
	if stage >= 2 and not critical:
		var pulse := (0.5 + 0.5 * sin(t * 2.4)) * (0.12 if stage == 2 else 0.2)
		_vignette(vs, Color(0.35, 0.42, 0.12, pulse))
	if critical and not p.dead:
		var beat := pow(maxf(0.0, sin(t * TAU / 0.85)), 6.0)
		_vignette(vs, Color(0.42, 0.06, 0.12, 0.16 + beat * 0.22))
		if _glitch_t > 0.0:
			for i in 3:
				var gy := fposmod(t * 937.0 + i * 211.0, vs.y)
				draw.draw_rect(Rect2(0, gy, vs.x, 6.0 + i * 4.0), Color(0.6, 0.85, 0.4, 0.08))
	if _pulse_t > 0.0:
		_vignette(vs, Color(_pulse_col.r, _pulse_col.g, _pulse_col.b, _pulse_t * _pulse_t * 0.4))
	if p.character.flag("glare"):
		draw.draw_rect(Rect2(Vector2.ZERO, vs), Color(1.0, 0.97, 0.88, 0.1))
		_vignette(vs, Color(1.0, 0.95, 0.8, 0.28))
	if p.character.flag("tunnel"):
		for i in 3:
			_vignette(vs, Color(0, 0, 0, 0.85))
	if cond.overload > 0.0:
		draw.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.95, 0.95, 0.9, clampf(cond.overload / 3.5, 0, 1) * 0.35))
	if Profile.health < 35.0:
		_vignette(vs, Color(0.5, 0.0, 0.0, (0.5 + 0.5 * sin(t * 4.0)) * 0.35 * (1.0 - Profile.health / 35.0)))
	if dmg_t > 0.0:
		_vignette(vs, Color(0.55, 0.02, 0.02, dmg_t * 0.5))
		if dmg_dir.length() > 0.1:
			var fwd := -p.global_transform.basis.z
			var right := p.global_transform.basis.x
			var ang := atan2(dmg_dir.dot(right), dmg_dir.dot(fwd))
			var dpos := c + Vector2(sin(ang), -cos(ang)) * 120.0
			draw.draw_circle(dpos, 9.0, Color(0.85, 0.1, 0.05, dmg_t))
	# --- Crosshair / sights
	if not p.ui_open and not p.dead and w.stack != null and not p.carrying_bulky() and not p.swimming() and scope <= 0.0:
		if w.dot_sight():
			draw.draw_circle(c + _aim_px(p), 2.2, Color(1.0, 0.15, 0.1, 0.95))
		elif w.ads_t < 0.6:
			var spread := float(w.wdef.spread_hip) + float(w.wdef.spread_move) * clampf(Vector2(p.velocity.x, p.velocity.z).length() / Player.SPRINT, 0, 1) + w._bloom
			var gap := 4.0 + spread * 6.0
			var col := Color(0.92, 0.92, 0.88, 0.8 * (1.0 - w.ads_t))
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw.draw_line(c + d * gap, c + d * (gap + 7.0), col, 1.5)
			draw.draw_circle(c, 1.0, col)
	elif not p.ui_open and not p.dead:
		draw.draw_circle(c, 1.5, Color(1, 1, 1, 0.5))
	if hit_t > 0.0:
		var hc: Color = {"hit": Color(1, 1, 1), "head": Color(1.0, 0.85, 0.3), "kill": Color(1.0, 0.25, 0.15), "armor": Color(0.55, 0.55, 0.55)}[hit_kind]
		hc.a = hit_t / 0.18
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw.draw_line(c + d * 6.0, c + d * 13.0, hc, 2.0)
	if p.spotted_text != "" and p.focus_prompt == "" and not p.ui_open:
		_txt(Vector2(0, c.y + 52), p.spotted_text, 14, UITheme.DIM, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# --- Interaction prompt and hold progress
	if p.focus_prompt != "" and not p.ui_open:
		var hold := p.hold_fraction()
		var key := "[F] " if not p.focus_prompt.contains("unavailable") and not p.focus_prompt.contains("Requires") else ""
		_txt(Vector2(0, c.y + 52), key + p.focus_prompt, 16, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		if hold > 0.0:
			draw.draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * hold, 40, UITheme.ACCENT, 3.0)
	if cond.using_item():
		var frac := cond.use_fraction()
		_bar(Vector2(c.x - 110, c.y + 72), Vector2(220, 12), frac, UITheme.MED)
		_txt(Vector2(0, c.y + 104), "Using %s" % ItemDB.display_name(cond.using_stack.id), 14, UITheme.MED, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	if not p.dead and not p.ui_open:
		_draw_oxygen(vs, cond)
	# --- Compass
	_draw_compass(Vector2(c.x, 26), p)
	# --- Extraction state
	for e in raid.zone.extractions:
		if e.state == "calling":
			var frac2: float = e.progress()
			_bar(Vector2(c.x - 160, 44), Vector2(320, 14), frac2, UITheme.GOOD)
			_txt(Vector2(0, 80), "EXTRACTING: %s (%ds). Stay in the zone" % [e.display_name, ceili(e.countdown * (1.0 - frac2))], 16, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		elif e.state != "locked" and e.player_in_zone(p) and e.state == "available":
			_txt(Vector2(0, 62), "In extraction zone: %s. Signal at the beacon" % e.display_name, 14, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# --- Notifications
	var ny := 128.0
	for n in notes:
		var col2 := UITheme.kind_color(n.kind)
		col2.a = clampf(n.t, 0, 1)
		for ln in n.lines:
			_txt(Vector2(18, ny), ln, 14, col2)
			ny += 22.0
	# --- Bottom-left: condition
	var lp := Rect2(12, vs.y - 196, 360, 184)
	_panel(lp)
	var bx := lp.position.x + 12.0
	var by := lp.position.y
	var hp_frac := Profile.health / 100.0
	var mh := Profile.max_health()
	var vital := EcgMonitor.current(p)
	EcgMonitor.draw_on(draw, Rect2(bx, by + 8, 116, 44), vital, _ecg_x)
	_txt(Vector2(bx + 126, by + 24), "%d/%d" % [int(Profile.health), int(mh)])
	_txt(Vector2(bx + 126, by + 46), EcgMonitor.WORD[vital], 13, EcgMonitor.COLORS[vital])
	_bar(Vector2(bx, by + 56), Vector2(336, 14), hp_frac, EcgMonitor.COLORS[vital])
	if mh < 100.0:
		draw.draw_rect(Rect2(bx + 336 * mh / 100.0, by + 58, 336 * (1.0 - mh / 100.0) - 2, 10), Color(0.35, 0.42, 0.14, 0.7))
	_bar(Vector2(bx, by + 72), Vector2(336, 6), p.stamina / 100.0, UITheme.WARN if p.exhausted else Color(0.55, 0.65, 0.55))
	if p.max_stamina < 100.0:
		draw.draw_rect(Rect2(bx + 336 * p.max_stamina / 100.0, by + 72, 336 * (1.0 - p.max_stamina / 100.0), 6), Color(0.35, 0.42, 0.14, 0.8))
	var status := []
	if cond.bleeding:
		status.append(["BLEEDING [4]", UITheme.DANGER])
	var limbs := injury_words(p)
	if not limbs.is_empty():
		status.append([" ".join(limbs.slice(0, 2)) + (" +%d" % (limbs.size() - 2) if limbs.size() > 2 else ""), UITheme.DANGER])
	if p.exhausted:
		status.append(["WINDED", UITheme.WARN])
	if cond.drowsy > 0.0:
		status.append(["DROWSY", UITheme.WARN])
	if cond.cough_warning > 0.0:
		status.append(["COUGH IMMINENT", UITheme.WARN])
	if p.swimming():
		status.append(["SWIMMING", Color(0.45, 0.7, 1.0)])
	if cond.overload > 0.0:
		status.append(["SENSORY OVERLOAD", UITheme.DANGER])
	if cond.spasm_warning > 0.0:
		status.append(["SPASM IMMINENT", UITheme.DANGER])
	_draw_thermal(Vector2(bx, by), p, status)
	# Status words stack above the panel, wrapping upward.
	var sx := bx
	var sy := by - 10.0
	for s in status:
		var sw := UITheme.text_width(s[0])
		if sx > bx and sx + sw > bx + 420.0:
			sx = bx
			sy -= 22.0
		_txt(Vector2(sx, sy), s[0], 12, s[1])
		sx += sw + 14.0
	_draw_helix_meter(Vector2(bx, by + 82), p, t)
	_draw_helix_slots(vs, p)
	_draw_disturbances(c, p)
	_draw_senses(c, vs, p)
	_draw_feed(vs, p)
	# --- Bottom-right: weapon and load
	var wp := Rect2(vs.x - 352, vs.y - 148, 340, 136)
	_panel(wp)
	var rx := wp.end.x - 12.0
	var ry := wp.position.y
	var ww := wp.size.x - 24.0
	var line := func(y: float, text: String, col: Color) -> void:
		_txt(Vector2(rx - ww, ry + y), UITheme.fit(text, ww), 14, col, HORIZONTAL_ALIGNMENT_RIGHT, ww)
	if p.carrying_bulky():
		line.call(24.0, "Carrying " + ItemDB.display_name(p.loadout.hands.id), UITheme.ACCENT)
		line.call(54.0, "[G] set down", UITheme.DIM)
	elif w.stack != null:
		line.call(24.0, ItemDB.display_name(w.stack.id), UITheme.TEXT)
		var mag := int(w.wdef.mag)
		var rcol := UITheme.DANGER if w.stack.rounds == 0 else (UITheme.WARN if w.stack.rounds <= mag / 4 else UITheme.TEXT)
		var icon := ItemIcons.small(w.stack.id)
		if icon:
			var isz := Vector2(icon.get_size()) * UITheme.PX
			var ik := minf(1.0, minf(176.0 / isz.x, 48.0 / isz.y))
			draw.draw_texture_rect(icon, Rect2(UITheme.snap(Vector2(wp.position.x + 10, ry + 56 - isz.y * ik * 0.5)), UITheme.snap(isz * ik)), false)
		var res := "/%d" % w.reserve_count()
		var rw := UITheme.text_width(res)
		line.call(68.0, res, UITheme.DIM)
		_txt(Vector2(rx - rw - 8 - 120, ry + 68), "%d" % w.stack.rounds, 30, rcol, HORIZONTAL_ALIGNMENT_RIGHT, 120)
		var ammo_s: String = ItemDB.get_def(w.stack.ammo_type).get("short", "")
		if w.pending_ammo != "":
			ammo_s += " → " + String(ItemDB.get_def(w.pending_ammo).get("short", ""))
		var st2: String = {"reloading": "Reloading", "pumping": "Pumping", "drawing": "Readying", "holstering": "Switching", "clearing": "Clearing"}.get(w.state, String(w.wdef.mode).capitalize())
		var rel := Reliability.status(w.stack) if w.state != "clearing" else ""
		if w.has_electronic_optic() and not w.optic_powered:
			rel = "Optic off" if rel == "" else rel
		if rel != "":
			st2 = rel
		var st_col := UITheme.DIM
		if w.stack.jam != "":
			st_col = UITheme.DANGER
		elif rel != "":
			st_col = UITheme.WARN
		line.call(98.0, "%s · %s" % [ammo_s, st2], st_col)
	else:
		line.call(24.0, "Unarmed", UITheme.DIM)
	var wt := p.carried_weight()
	var wcol := UITheme.DANGER if p.overloaded() else (UITheme.WARN if wt > p.carry_comfort() else UITheme.DIM)
	var boost := " +%d" % int(p.helix.mod("carry_bonus")) if p.helix.mod("carry_bonus") > 0.0 else ""
	line.call(122.0, "Load %.1f/%d kg (max %d)%s" % [wt, int(p.carry_comfort()), int(p.carry_limit()), boost], wcol)
	# Someone who can read a weapon sees its whole condition, above the panel.
	if w.stack != null and p.character.flag("diagnose"):
		line.call(-32.0, Reliability.readout(w.stack, ItemThermal.ammo_mult(w.stack.ammo_type, w.stack.temp_c)), UITheme.DIM)
	if p.flashlight_on():
		line.call(-10.0, "Flashlight: easier to see", UITheme.WARN)
	if p.dead:
		var a := clampf(_death_t / 2.0, 0, 0.85)
		draw.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.08, 0.0, 0.0, a))
		_txt(Vector2(0, c.y - 10), "YOU DIDN'T MAKE IT", 34, Color(0.85, 0.2, 0.15, a / 0.85), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		_txt(Vector2(0, c.y + 24), "Everything you carried stays in the zone.", 16, Color(0.8, 0.78, 0.7, a / 0.85), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	if raid.debug_ai:
		_txt(Vector2(18, 106), "AI DEBUG: state and reason shown above each infected", 12, UITheme.ACCENT)

## Body temperature, direction and cause, right-aligned on the health row.
func _draw_thermal(pos: Vector2, p: Player, status: Array) -> void:
	var th := p.thermal
	if th == null:
		return
	var c := th.body.condition()
	var kind := String(c.kind)
	var level := int(c.level)
	var col := UITheme.DIM
	if kind == "cold":
		col = Color(0.55, 0.78, 1.0) if level < 3 else Color(0.35, 0.6, 1.0)
	elif kind == "heat":
		col = UITheme.WARN if level < 3 else UITheme.DANGER
	var arrow := ""
	if th.trend > 0.04:
		arrow = " ↑"
	elif th.trend < -0.04:
		arrow = " ↓"
	var label := "%.1f°C%s" % [th.body.core_c, arrow]
	if level > 0:
		_txt(pos + Vector2(206, 46), UITheme.fit(String(c.name), 130), 13, col, HORIZONTAL_ALIGNMENT_RIGHT, 130)
	_txt(pos + Vector2(206, 24), label, 13, col, HORIZONTAL_ALIGNMENT_RIGHT, 130)
	# Frost or heat at the screen edge, only once the body is really affected.
	var vs := get_viewport().get_visible_rect().size
	if th.body.cold_level() > 0.2:
		_vignette(vs, Color(0.55, 0.75, 0.95, 0.2 * th.body.cold_level()))
	elif th.body.heat_level() > 0.2:
		_vignette(vs, Color(0.75, 0.3, 0.08, 0.16 * th.body.heat_level()))
	if th.body.cause != "" and (level > 0 or absf(th.trend) > 0.1):
		status.append([th.body.cause.to_upper(), col])
	if th.wetness > 0.2:
		status.append(["SOAKED" if th.wetness > 0.6 else "WET", Color(0.45, 0.7, 1.0)])
	if Profile.energy < 35.0:
		status.append(["HUNGRY", UITheme.WARN])
	if Profile.hydration < 35.0:
		status.append(["THIRSTY", UITheme.WARN])

func _vignette(vs: Vector2, col: Color) -> void:
	var edge := minf(vs.x, vs.y) * 0.22
	var clear := Color(col.r, col.g, col.b, 0.0)
	draw.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(vs.x, 0), Vector2(vs.x - edge, edge), Vector2(edge, edge)]), PackedColorArray([col, col, clear, clear]))
	draw.draw_polygon(PackedVector2Array([Vector2(0, vs.y), Vector2(edge, vs.y - edge), Vector2(vs.x - edge, vs.y - edge), Vector2(vs.x, vs.y)]), PackedColorArray([col, clear, clear, col]))
	draw.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(edge, edge), Vector2(edge, vs.y - edge), Vector2(0, vs.y)]), PackedColorArray([col, clear, clear, col]))
	draw.draw_polygon(PackedVector2Array([Vector2(vs.x, 0), Vector2(vs.x, vs.y), Vector2(vs.x - edge, vs.y - edge), Vector2(vs.x - edge, edge)]), PackedColorArray([col, col, clear, clear]))

func _draw_compass(center: Vector2, p: Player) -> void:
	var heading := fposmod(-rad_to_deg(p.rotation.y), 360.0)
	var width := 360.0
	_panel(Rect2(center.x - width * 0.5, center.y - 16, width, 30))
	for deg in range(0, 360, 15):
		var rel := wrapf(deg - heading, -180.0, 180.0)
		if absf(rel) > 56.0:
			continue
		var x := center.x + rel / 60.0 * width * 0.5
		var label: String = {0: "N", 90: "E", 180: "S", 270: "W"}.get(deg, "")
		if label != "":
			_txt(Vector2(x - 8, center.y + 6), label, 15, UITheme.ACCENT if label == "N" else UITheme.TEXT)
		else:
			draw.draw_line(Vector2(roundf(x / 2.0) * 2.0, center.y - 4), Vector2(roundf(x / 2.0) * 2.0, center.y + 4), Color(1, 1, 1, 0.4), 2.0)
	draw.draw_line(Vector2(center.x, center.y + 14), Vector2(center.x, center.y + 20), UITheme.ACCENT, 2.0)

# ------------------------------------------------------------------ HELIX

const STAGE_COLORS := [Color(0.56, 0.56, 0.52), Color(0.86, 0.62, 0.2), Color(0.8, 0.58, 0.14), Color(0.78, 0.2, 0.16), Color(0.86, 0.14, 0.4)]

func _stage_col(idx: int) -> Color:
	return STAGE_COLORS[clampi(idx, 0, STAGE_COLORS.size() - 1)]

## MedTac diagnostic strip: infection level with tier and critical marks, a pulse
## trace that quickens with the level, suppression underneath, and spike feedback.
func _draw_helix_meter(o: Vector2, p: Player, t: float) -> void:
	var inf: Dictionary = Profile.infection
	var lvl := Infection.level(inf)
	var idx := Infection.stage_index(inf)
	var col := _stage_col(idx)
	var critical := Infection.is_critical(inf)
	var w := 336.0
	var eff := Infection.effective_activity(inf)
	var arrow := "▲" if eff > 12.0 else ("►" if eff > 4.0 else "▼")
	var head := "HELIX %d%% %s" % [int(lvl), arrow]
	if critical:
		col.a = 0.65 + 0.35 * pow(maxf(0.0, sin(t * TAU / 0.85)), 4.0)
	_txt(o + Vector2(0, 18), head, 13, col)
	var tier := Infection.tier(inf)
	var tier_txt := "Dormant"
	var tier_col := UITheme.DIM
	if Infection.adaptation_dampened(inf):
		tier_txt = "Suppressed"
		tier_col = UITheme.MED
	elif tier > 0:
		tier_txt = "Tier " + HelixController._roman(tier)
		tier_col = UITheme.BIO
	_txt(o + Vector2(0, 18), tier_txt, 12, tier_col, HORIZONTAL_ALIGNMENT_RIGHT, w)
	# Meter
	var my := o.y + 26.0
	_bar(Vector2(o.x, my), Vector2(w, 12), lvl / 100.0, col)
	if _spike_t > 0.0 and _spike_amt > 0.0:
		var a := clampf(_spike_t / 1.8, 0.0, 1.0)
		var x0 := o.x + w * maxf(0.0, lvl - _spike_amt) / 100.0
		draw.draw_rect(Rect2(x0, my, w * _spike_amt / 100.0, 12), Color(1, 1, 1, 0.75 * a * (0.6 + 0.4 * sin(t * 18.0))))
		var lx := minf(o.x + w * lvl / 100.0 + 6.0, o.x + w - 60.0)
		_txt(Vector2(lx, o.y + 18.0 - (1.0 - a) * 6.0), "+%d%%" % int(round(_spike_amt)), 13, Color(1, 1, 1, a))
	var marks := []
	for i in HelixDB.max_tier():
		marks.append([HelixDB.tier_min(i + 1), HelixController._roman(i + 1)])
	marks.append([HelixDB.critical_min(), "CRIT"])
	for m in marks:
		var mx: float = o.x + w * float(m[0]) / 100.0
		var reached := lvl >= float(m[0])
		var mc := Color(1, 1, 1, 0.55 if reached else 0.25)
		if m[1] == "CRIT":
			mc = Color(0.9, 0.2, 0.35, 0.8 if reached else 0.45)
		draw.draw_line(Vector2(mx, my - 2), Vector2(mx, my + 18), mc, 2.0)
		_txt(Vector2(mx + 5, my + 32), String(m[1]) if m[1] != "CRIT" else "!", 9, mc)
	# Suppression trace under the meter, with the dormancy threshold marked
	var sy := my + 14.0
	var sup := float(inf.suppression)
	draw.draw_rect(Rect2(o.x, sy, w * sup / 100.0, 4), UITheme.MED)
	var bx := o.x + w * Infection.suppression_block() / 100.0
	draw.draw_line(Vector2(bx, sy - 2), Vector2(bx, sy + 6), Color(UITheme.MED.r, UITheme.MED.g, UITheme.MED.b, 0.8), 1.0)
	var foot := "%s  Sup %d%%  Pot %d%%" % [Infection.stage_name(inf), int(sup), int(inf.potential)]
	var foot_col := UITheme.DIM
	if Infection.adaptation_dampened(inf):
		foot = "Sup %d%%: dormant until < %d%%" % [int(sup), int(Infection.suppression_block())]
		foot_col = UITheme.MED
	elif critical:
		foot = "Critical: spikes ×%.1f, treat %d%%" % [Infection.mod(inf, "vulnerability"), int(Infection.mod(inf, "treatment_eff") * 100.0)]
		foot_col = UITheme.DANGER
	elif lvl >= HelixDB.critical_min() - 10.0:
		foot = "Critical at %d%%: %d%% to go" % [int(HelixDB.critical_min()), ceili(HelixDB.critical_min() - lvl)]
		foot_col = UITheme.WARN
	_txt(Vector2(o.x, my + 56), UITheme.fit(foot, w), 11, foot_col)
	if critical and not p.dead:
		var ca := 0.55 + 0.45 * pow(maxf(0.0, sin(t * TAU / 0.85)), 3.0)
		_txt(Vector2(0, 104), "CRITICAL INFECTION · HELIX UNSTABLE", 15, Color(0.9, 0.18, 0.32, ca), HORIZONTAL_ALIGNMENT_CENTER, draw.size.x)

## Equipped adaptation slots, bottom centre: one symbol tile each.
func _draw_helix_slots(vs: Vector2, p: Player) -> void:
	var hx := p.helix
	if hx == null or hx.slot_count() == 0 or p.dead:
		return
	var any := false
	for s in hx.slots:
		if s.family != "":
			any = true
	if not any:
		return
	var n := hx.slot_count()
	var gap := 8.0
	var sw := 64.0
	var sh := 84.0
	var x0 := (372.0 + vs.x - 352.0) * 0.5 - (n * sw + (n - 1) * gap) * 0.5
	var y0 := vs.y - sh - 12.0
	var inf: Dictionary = Profile.infection
	for i in n:
		var st: Dictionary = hx.status(i)
		var r := Rect2(UITheme.snap(Vector2(x0 + i * (sw + gap), y0)), Vector2(sw, sh))
		var badge := r.position + Vector2((sw - 26) * 0.5, -14)
		_panel(r)
		if st.empty:
			draw.draw_rect(Rect2(r.position + Vector2(22, 38), Vector2(20, 4)), UITheme.LINE)
			_key_badge(badge, st.key, UITheme.DIM)
			continue
		var fc: Color = st.color
		var ready: bool = st.reason == "" and not st.active
		var dampened := Infection.adaptation_dampened(inf)
		var working: bool = st.passive and st.tier > 0 and not dampened
		var lit: bool = ready or st.active or working
		# A passive has nothing to press, so its frame and key stay quiet
		var pressable: bool = (ready or st.active) and not st.passive
		if st.active:
			draw.draw_rect(r, Color(fc.r, fc.g, fc.b, 0.16))
			draw.draw_rect(Rect2(r.position.x, r.end.y - 4, sw * float(st.active_frac), 4), fc)
		var tint := fc if lit else Color(UITheme.DIM.r, UITheme.DIM.g, UITheme.DIM.b, 0.55)
		if dampened and not st.active:
			tint = Color(UITheme.MED.r, UITheme.MED.g, UITheme.MED.b, 0.5)
		var tex: Texture2D = HelixIcons.icon(st.family)
		if tex != null:
			draw.draw_texture_rect(tex, Rect2(r.position + Vector2(8, 14), Vector2(48, 48)), false, tint)
		var left := float(st.active_left if st.active else st.cooldown_left)
		if left > 0.0:
			if not st.active:
				var ch := sh * float(st.cooldown_frac)
				draw.draw_rect(Rect2(r.position.x, r.end.y - ch, sw, ch), Color(0, 0, 0, 0.4))
		# Bottom row: seconds while a timer runs, otherwise tier pips
		var tier := int(st.active_tier if st.active else st.tier)
		if left > 0.0:
			_txt(r.position + Vector2(0, sh - 8), "%ds" % ceili(left), 12, fc if st.active else UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, sw)
		else:
			var px0 := r.position.x + (sw - (tier * 10.0 - 4.0)) * 0.5
			for t in tier:
				draw.draw_rect(Rect2(px0 + t * 10.0, r.end.y - 14, 6, 6), tint)
		var border := fc if pressable else UITheme.LINE
		if dampened and not st.active:
			border = tint
		if _deny_t > 0.0 and _deny_slot == i:
			border = Color(UITheme.DANGER.r, UITheme.DANGER.g, UITheme.DANGER.b, _deny_t / 0.6)
		draw.draw_rect(r.grow(-1), border, false, 2.0)
		_key_badge(badge, st.key, fc if pressable else UITheme.DIM)
	# Running after-effects (drawbacks) above the slots
	var chips := []
	for a in hx.afters:
		chips.append("%s %ds" % [String(a.label).to_upper(), ceili(a.t)])
	if not chips.is_empty():
		_txt(Vector2(0, y0 - 24), "  ·  ".join(chips), 12, UITheme.WARN, HORIZONTAL_ALIGNMENT_CENTER, vs.x)

func _key_badge(pos: Vector2, key: String, col: Color) -> void:
	draw.draw_rect(Rect2(pos, Vector2(26, 24)), Color(0, 0, 0, 0.6))
	draw.draw_rect(Rect2(pos, Vector2(26, 24)).grow(-1), col, false, 2.0)
	_txt(pos + Vector2(0, 18), key, 12, col, HORIZONTAL_ALIGNMENT_CENTER, 26)

## Injury words for the status line. A trained eye sees slight ones, then exact severity.
func injury_words(p: Player) -> Array:
	var eye := p.character.mod("injury_insight")
	if eye <= 0.0:
		return LimbInjuries.summary(Profile.injuries)
	var hurt := LimbInjuries.REGIONS.filter(func(r): return LimbInjuries.sev(Profile.injuries, r) >= (0.05 if eye >= 2.0 else 0.15))
	hurt.sort_custom(func(a, b): return LimbInjuries.sev(Profile.injuries, a) > LimbInjuries.sev(Profile.injuries, b))
	if eye < 2.0:
		return hurt.map(func(r): return LimbInjuries.SHORT[r])
	return hurt.map(func(r): return "%s %d%%" % [LimbInjuries.SHORT[r], int(LimbInjuries.sev(Profile.injuries, r) * 100.0)])

## What ordinary but trained senses pick up: sounds placed by ear as thin arcs, a watcher as a
## mark at the edge, and what can be read off an infected in plain view. Thinner and paler
## than HELIX sensing, so the two are never confused.
func _draw_senses(c: Vector2, vs: Vector2, p: Player) -> void:
	if p.ui_open or p.dead:
		return
	for cue in p.tracker.cues:
		var ang := _bearing(p, (cue.pos as Vector3) - p.global_position)
		var a: float = clampf(cue.t / RaidTracker.CUE_S, 0.0, 1.0) * (0.15 + 0.35 * cue.strength)
		var half := deg_to_rad(9.0)
		draw.draw_arc(c, 182.0, ang - half, ang + half, 10, Color(UITheme.TEXT.r, UITheme.TEXT.g, UITheme.TEXT.b, a), 4.0 if cue.heavy else 2.0, true)
	for dir in p.tracker.watchers:
		var at := _bearing(p, dir)
		var o := c + Vector2(cos(at) * vs.x * 0.4, sin(at) * vs.y * 0.38)
		draw.draw_circle(o, 5.0, Color(UITheme.DANGER.r, UITheme.DANGER.g, UITheme.DANGER.b, 0.55))
	var read := p.character.mod("infected_insight")
	var e := p.tracker.looking_at
	if read > 0.0 and e != null and is_instance_valid(e) and e.state != Infected.S.DEAD and p.focus_prompt == "":
		var mood := "calm" if e.awareness < 0.35 else ("stirring" if e.awareness < 1.0 else "hunting")
		var hurt := ""
		if read >= 2.0 and e.hp < e.max_hp * 0.95:
			hurt = ", hurt" if e.hp > e.max_hp * 0.5 else ", badly hurt"
		_txt(Vector2(0, c.y + 30), "%s: %s%s" % [e.kind.capitalize(), mood, hurt], 13, UITheme.DIM, HORIZONTAL_ALIGNMENT_CENTER, vs.x)

## Screen angle of a world direction around the crosshair.
func _bearing(p: Player, dir: Vector3) -> float:
	return atan2(dir.dot(p.global_transform.basis.x), dir.dot(-p.global_transform.basis.z)) - PI * 0.5

## Experience earned, quietly, above the weapon panel.
func _draw_feed(vs: Vector2, p: Player) -> void:
	var y := vs.y * 0.5 + 40.0
	for f in p.tracker.feed:
		var col := UITheme.DIM
		col.a = clampf(f.t, 0.0, 1.0)
		_txt(Vector2(vs.x - 340, y), f.text, 13, col, HORIZONTAL_ALIGNMENT_RIGHT, 320)
		y += 20.0

## Heard movement: soft arcs around the crosshair. They give a direction, never a position.
func _draw_disturbances(c: Vector2, p: Player) -> void:
	if p.ui_open or p.dead or p.helix.disturbances.is_empty():
		return
	var fwd := -p.global_transform.basis.z
	var right := p.global_transform.basis.x
	for d in p.helix.disturbances:
		var dir: Vector3 = d.dir
		var ang := atan2(dir.dot(right), dir.dot(fwd)) - PI * 0.5
		var st: float = d.strength
		var half := deg_to_rad(7.0 + st * 9.0)
		var col := Color(0.92, 0.52, 0.2, 0.25 + 0.6 * st) if d.heavy else Color(UITheme.BIO.r, UITheme.BIO.g, UITheme.BIO.b, 0.2 + 0.6 * st)
		var radius := 150.0 - st * 30.0
		if d.vocal:
			for k in 4:
				var a := ang - half + (2.0 * half) * (k / 3.0)
				draw.draw_circle(c + Vector2(cos(a), sin(a)) * radius, 2.0, col)
		else:
			draw.draw_arc(c, radius, ang - half, ang + half, 14, col, 5.0 if d.heavy else 3.0, true)

extends CanvasLayer
## In-raid HUD. Shows what the player needs to decide: condition, infection,
## weapon state, carry load, interaction and extraction progress. No minimap or
## enemy markers; the paper map (M) shows geography and known exits.

var raid: Raid
var draw: Control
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
var map_open := false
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
	font = ThemeDB.fallback_font
	draw = Control.new()
	draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.draw.connect(_draw_hud)
	add_child(draw)
	_build_scope()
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
	if kind == "danger":
		Sfx.ui("ui_error", -12.0)

func show_record(title: String, body: String, unlock: String) -> void:
	record_title.text = title
	record_body.text = body
	record_unlock.text = ("NEW DISCOVERY (kept if you extract): " + unlock) if unlock != "" else ""
	record_unlock.visible = unlock != ""
	record_panel.visible = true

func _build_record_panel() -> void:
	record_panel = PanelContainer.new()
	record_panel.theme = UITheme.theme()
	record_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	record_panel.custom_minimum_size = Vector2(560, 0)
	record_panel.position = Vector2(-280, -200)
	record_panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.82, 0.8, 0.72, 0.97), Color(0.4, 0.38, 0.32), 2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	record_panel.add_child(v)
	record_title = UITheme.label("", 20, Color(0.12, 0.12, 0.1))
	record_body = UITheme.label("", 15, Color(0.15, 0.14, 0.12))
	record_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	record_body.custom_minimum_size.x = 520
	record_unlock = UITheme.label("", 14, Color(0.45, 0.3, 0.02))
	record_unlock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	record_unlock.custom_minimum_size.x = 520
	v.add_child(record_title)
	v.add_child(record_body)
	v.add_child(record_unlock)
	v.add_child(UITheme.label("[F] / [Esc] close", 12, Color(0.3, 0.3, 0.28)))
	record_panel.visible = false
	add_child(record_panel)

func _build_pause() -> void:
	pause_panel = PanelContainer.new()
	pause_panel.theme = UITheme.theme()
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.position = Vector2(-200, -190)
	pause_panel.custom_minimum_size = Vector2(400, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pause_panel.add_child(v)
	v.add_child(UITheme.label("PAUSED", 24, UITheme.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UITheme.button("Resume", _toggle_pause))
	_abandon_btn = UITheme.button("Abandon raid (lose carried gear)", func():
		if not confirm_abandon:
			confirm_abandon = true
			_abandon_btn.text = "Confirm: abandon and lose everything carried"
		else:
			get_tree().paused = false
			raid.abandon())
	v.add_child(_abandon_btn)
	var controls := UITheme.label(
		"WASD move · Shift sprint · C/Ctrl crouch · Space jump\n" +
		"LMB fire · RMB aim · R reload · T cycle ammo · 1/2/3 weapons\n" +
		"F interact (hold to search) · Tab inventory · M map · L flashlight\n" +
		"4 bandage · 5 trauma kit · 6 infection treatment · G drop carried salvage
" +
		"Q / E HELIX adaptation slots (press again to end early) · V melee strike
" +
		"Inventory: drag items · R rotate while dragging · Ctrl+click quick move\n" +
		"Shift+drag split stack · right-click for options · F3 AI debug", 12, UITheme.DIM)
	v.add_child(controls)
	pause_panel.visible = false
	add_child(pause_panel)

func _toggle_pause() -> void:
	pause_panel.visible = not pause_panel.visible
	confirm_abandon = false
	_abandon_btn.text = "Abandon raid (lose carried gear)"
	get_tree().paused = pause_panel.visible
	Game.set_mouse_captured(not pause_panel.visible and not raid.player.ui_open)

func _unhandled_input(event: InputEvent) -> void:
	if raid.finished:
		return
	if event.is_action_pressed("pause"):
		if record_panel.visible:
			record_panel.visible = false
		elif raid.player.ui_open:
			return
		else:
			_toggle_pause()
		get_viewport().set_input_as_handled()
	elif record_panel.visible and event.is_action_pressed("interact"):
		record_panel.visible = false
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map") and not raid.player.ui_open:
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
	draw.queue_redraw()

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
	draw.draw_string(font, pos + Vector2(1, 1), s, align, width, size, Color(0, 0, 0, 0.7 * col.a))
	draw.draw_string(font, pos, s, align, width, size, col)

func _bar(pos: Vector2, size: Vector2, frac: float, col: Color, back := Color(0, 0, 0, 0.55)) -> void:
	draw.draw_rect(Rect2(pos, size), back)
	draw.draw_rect(Rect2(pos, Vector2(size.x * clampf(frac, 0, 1), size.y)), col)
	draw.draw_rect(Rect2(pos, size), Color(1, 1, 1, 0.12), false, 1.0)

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
	if not p.ui_open and not p.dead and w.stack != null and not p.carrying_bulky() and scope <= 0.0:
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
	# --- Interaction prompt and hold progress
	if p.focus_prompt != "" and not p.ui_open:
		var hold := p.hold_fraction()
		var key := "[F] " if not p.focus_prompt.contains("unavailable") and not p.focus_prompt.contains("Requires") else ""
		_txt(Vector2(0, c.y + 52), key + p.focus_prompt, 16, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		if hold > 0.0:
			draw.draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * hold, 40, UITheme.ACCENT, 3.0)
	if cond.using_item():
		var frac := cond.use_fraction()
		_bar(Vector2(c.x - 110, c.y + 80), Vector2(220, 6), frac, UITheme.MED)
		_txt(Vector2(0, c.y + 104), "Using %s" % ItemDB.display_name(cond.using_stack.id), 14, UITheme.MED, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# --- Compass
	_draw_compass(Vector2(c.x, 26), p)
	# --- Extraction state
	for e in raid.zone.extractions:
		if e.state == "calling":
			var frac2: float = e.progress()
			_bar(Vector2(c.x - 160, 52), Vector2(320, 8), frac2, UITheme.GOOD)
			_txt(Vector2(0, 80), "EXTRACTING: %s (%ds). Stay in the zone" % [e.display_name, ceili(e.countdown * (1.0 - frac2))], 16, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		elif e.state != "locked" and e.player_in_zone(p) and e.state == "available":
			_txt(Vector2(0, 62), "In extraction zone: %s. Signal at the beacon" % e.display_name, 14, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# --- Notifications
	var ny := 26.0
	for n in notes:
		var col2 := UITheme.kind_color(n.kind)
		col2.a = clampf(n.t, 0, 1)
		_txt(Vector2(18, ny), n.text, 14, col2)
		ny += 20.0
	# --- Bottom-left: condition
	var bx := 18.0
	var by := vs.y - 118.0
	draw.draw_rect(Rect2(bx - 8, by - 22, 300, 128), Color(0, 0, 0, 0.35))
	var hp_frac := Profile.health / 100.0
	var mh := Profile.max_health()
	_txt(Vector2(bx, by - 6), "HEALTH %d / %d" % [int(Profile.health), int(mh)], 13, UITheme.TEXT)
	_bar(Vector2(bx, by), Vector2(280, 10), hp_frac, UITheme.DANGER if Profile.health < 35 else Color(0.78, 0.76, 0.7))
	if mh < 100.0:
		draw.draw_rect(Rect2(bx + 280 * mh / 100.0, by, 280 * (1.0 - mh / 100.0), 10), Color(0.25, 0.3, 0.1, 0.8))
	_bar(Vector2(bx, by + 16), Vector2(280, 5), p.stamina / 100.0, UITheme.WARN if p.exhausted else Color(0.55, 0.65, 0.55))
	if p.max_stamina < 100.0:
		draw.draw_rect(Rect2(bx + 280 * p.max_stamina / 100.0, by + 16, 280 * (1.0 - p.max_stamina / 100.0), 5), Color(0.25, 0.3, 0.1, 0.8))
	var status := []
	if cond.bleeding:
		status.append(["BLEEDING [4]", UITheme.DANGER])
	var limbs := LimbInjuries.summary(Profile.injuries)
	if not limbs.is_empty():
		status.append([" ".join(limbs.slice(0, 2)) + (" +%d" % (limbs.size() - 2) if limbs.size() > 2 else ""), UITheme.DANGER])
	if p.exhausted:
		status.append(["WINDED", UITheme.WARN])
	if cond.drowsy > 0.0:
		status.append(["DROWSY", UITheme.WARN])
	if cond.cough_warning > 0.0:
		status.append(["COUGH IMMINENT", UITheme.WARN])
	if cond.overload > 0.0:
		status.append(["SENSORY OVERLOAD", UITheme.DANGER])
	if cond.spasm_warning > 0.0:
		status.append(["SPASM IMMINENT", UITheme.DANGER])
	_draw_thermal(Vector2(bx, by - 6), p, status)
	var sx := bx
	for s in status:
		_txt(Vector2(sx, by + 38), s[0], 12, s[1])
		sx += font.get_string_size(s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12
	_draw_helix_meter(Vector2(bx, by + 50), p, t)
	_draw_helix_slots(vs, p)
	_draw_disturbances(c, p)
	# --- Bottom-right: weapon and load
	var rx := vs.x - 18.0
	var ry := vs.y - 96.0
	draw.draw_rect(Rect2(rx - 290, ry - 24, 298, 106), Color(0, 0, 0, 0.35))
	if p.carrying_bulky():
		_txt(Vector2(rx - 280, ry - 4), "CARRYING %s" % ItemDB.display_name(p.loadout.hands.id).to_upper(), 14, UITheme.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT, 280)
		_txt(Vector2(rx - 280, ry + 18), "Weapon holstered · [G] set down", 13, UITheme.DIM, HORIZONTAL_ALIGNMENT_RIGHT, 280)
	elif w.stack != null:
		_txt(Vector2(rx - 280, ry - 4), ItemDB.display_name(w.stack.id).to_upper(), 14, UITheme.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 280)
		var mag := int(w.wdef.mag)
		var rcol := UITheme.DANGER if w.stack.rounds == 0 else (UITheme.WARN if w.stack.rounds <= mag / 4 else UITheme.TEXT)
		_txt(Vector2(rx - 280, ry + 30), "%d" % w.stack.rounds, 30, rcol, HORIZONTAL_ALIGNMENT_RIGHT, 200)
		_txt(Vector2(rx - 72, ry + 30), "/ %d" % w.reserve_count(), 16, UITheme.DIM)
		var ammo_s: String = ItemDB.get_def(w.stack.ammo_type).get("short", "")
		if w.pending_ammo != "":
			ammo_s += " → " + String(ItemDB.get_def(w.pending_ammo).get("short", ""))
		var st2: String = {"reloading": "RELOADING", "pumping": "PUMPING", "drawing": "READYING", "holstering": "SWITCHING", "clearing": "CLEARING"}.get(w.state, String(w.wdef.mode).to_upper())
		var rel := Reliability.status(w.stack) if w.state != "clearing" else ""
		if w.has_electronic_optic() and not w.optic_powered:
			rel = "OPTIC OFF" if rel == "" else rel
		if rel != "":
			st2 = rel
		var st_col := UITheme.DIM
		if w.stack.jam != "":
			st_col = UITheme.DANGER
		elif rel != "":
			st_col = UITheme.WARN
		_txt(Vector2(rx - 280, ry + 50), "%s · %s" % [ammo_s, st2], 12, st_col, HORIZONTAL_ALIGNMENT_RIGHT, 280)
	else:
		_txt(Vector2(rx - 280, ry + 10), "UNARMED", 14, UITheme.DIM, HORIZONTAL_ALIGNMENT_RIGHT, 280)
	var wt := p.carried_weight()
	var wcol := UITheme.DANGER if p.overloaded() else (UITheme.WARN if wt > p.carry_comfort() else UITheme.DIM)
	var boost := "  HELIX +%d" % int(p.helix.mod("carry_bonus")) if p.helix.mod("carry_bonus") > 0.0 else ""
	_txt(Vector2(rx - 280, ry + 72), "LOAD %.1f kg  (comfort %d · limit %d)%s" % [wt, int(p.carry_comfort()), int(p.carry_limit()), boost], 12, wcol, HORIZONTAL_ALIGNMENT_RIGHT, 280)
	if p.flashlight_on():
		_txt(Vector2(rx - 280, ry - 32), "FLASHLIGHT (you are easier to see)", 11, UITheme.WARN, HORIZONTAL_ALIGNMENT_RIGHT, 280)
	if map_open and not p.ui_open:
		_draw_map(vs, p)
	if p.dead:
		var a := clampf(_death_t / 2.0, 0, 0.85)
		draw.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.08, 0.0, 0.0, a))
		_txt(Vector2(0, c.y - 10), "YOU DIDN'T MAKE IT", 34, Color(0.85, 0.2, 0.15, a / 0.85), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		_txt(Vector2(0, c.y + 24), "Everything you carried stays in the zone.", 16, Color(0.8, 0.78, 0.7, a / 0.85), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	if raid.debug_ai:
		_txt(Vector2(18, vs.y - 150), "AI DEBUG: state and reason shown above each infected", 12, UITheme.ACCENT)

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
		label = "%s %s" % [String(c.name).to_upper(), label]
	_txt(pos, label, 13, col, HORIZONTAL_ALIGNMENT_RIGHT, 280)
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
	draw.draw_rect(Rect2(center.x - width * 0.5, center.y - 12, width, 22), Color(0, 0, 0, 0.3))
	for deg in range(0, 360, 15):
		var rel := wrapf(deg - heading, -180.0, 180.0)
		if absf(rel) > 60.0:
			continue
		var x := center.x + rel / 60.0 * width * 0.5
		var label: String = {0: "N", 90: "E", 180: "S", 270: "W"}.get(deg, "")
		if label != "":
			_txt(Vector2(x - 6, center.y + 5), label, 15, UITheme.ACCENT if label == "N" else UITheme.TEXT)
		else:
			draw.draw_line(Vector2(x, center.y - 4), Vector2(x, center.y + 4), Color(1, 1, 1, 0.4), 1.0)
	draw.draw_line(Vector2(center.x, center.y - 14), Vector2(center.x, center.y - 8), UITheme.ACCENT, 2.0)

func _draw_map(vs: Vector2, p: Player) -> void:
	var md: Dictionary = raid.zone.map_data
	var b: Rect2 = raid.zone.bounds
	var scale := minf((vs.x - 120) / b.size.x, (vs.y - 120) / b.size.y)
	var origin := vs * 0.5 - b.size * scale * 0.5
	var to_s := func(v: Vector2) -> Vector2: return origin + (v - b.position) * scale
	draw.draw_rect(Rect2(origin - Vector2(20, 40), b.size * scale + Vector2(40, 60)), Color(0.78, 0.76, 0.66, 0.97))
	draw.draw_rect(Rect2(origin, b.size * scale), Color(0.62, 0.66, 0.52, 1.0))
	for ar in md.get("areas", []):
		var rr0: Rect2 = ar.rect
		draw.draw_rect(Rect2(to_s.call(rr0.position), rr0.size * scale), ar.color)
	for r in md.roads:
		draw.draw_rect(Rect2(to_s.call(r.position), r.size * scale), Color(0.42, 0.42, 0.4))
	for bl in md.buildings:
		var rr: Rect2 = bl.rect
		draw.draw_rect(Rect2(to_s.call(rr.position), rr.size * scale), Color(0.3, 0.28, 0.25))
		draw.draw_rect(Rect2(to_s.call(rr.position), rr.size * scale), Color(0.1, 0.1, 0.1), false, 1.5)
	draw.draw_rect(Rect2(origin, b.size * scale), Color(0.2, 0.2, 0.18), false, 2.0)
	for poi in md.pois:
		_txt(to_s.call(poi.pos) + Vector2(-60, -6), poi.name, 13, Color(0.1, 0.1, 0.08), HORIZONTAL_ALIGNMENT_CENTER, 120)
	for e in raid.zone.extractions:
		if (e.extract_id == "breach" and not raid.conditions.get("breach_known", false)) or (e.extract_id == "drain" and not raid.conditions.get("drain_known", false)):
			continue
		var pos: Vector2 = to_s.call(Vector2(e.zone_pos().x, e.zone_pos().z))
		var col := Color(0.15, 0.5, 0.15) if e.state != "locked" else Color(0.6, 0.15, 0.1)
		draw.draw_circle(pos, 7.0, col)
		var note: String = "EXIT: " + e.display_name + ("" if e.state != "locked" else " (no power)")
		_txt(pos + Vector2(-80, 20), note, 12, col, HORIZONTAL_ALIGNMENT_CENTER, 160)
	var pp: Vector2 = to_s.call(Vector2(p.global_position.x, p.global_position.z))
	var fwd := Vector2(-sin(p.rotation.y), -cos(p.rotation.y))
	draw.draw_colored_polygon(PackedVector2Array([pp + fwd * 10, pp + fwd.orthogonal() * 5 - fwd * 4, pp - fwd.orthogonal() * 5 - fwd * 4]), Color(0.75, 0.1, 0.05))
	_txt(origin + Vector2(0, -16), "%s   (N ↑)   [M] close" % raid.zone.display_name.to_upper(), 15, Color(0.12, 0.12, 0.1))
	var note_y := b.size.y * scale + 16
	for id in raid.zone.discovery_notes:
		if Profile.has_discovery(id):
			_txt(origin + Vector2(0, note_y), raid.zone.discovery_notes[id], 12, Color(0.15, 0.15, 0.12))
			note_y += 16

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
	var w := 280.0
	var eff := Infection.effective_activity(inf)
	var arrow := "▲" if eff > 12.0 else ("►" if eff > 4.0 else "▼")
	var head := "HELIX %d%%  %s %s" % [int(lvl), Infection.stage_name(inf).to_upper(), arrow]
	if critical:
		col.a = 0.65 + 0.35 * pow(maxf(0.0, sin(t * TAU / 0.85)), 4.0)
	_txt(o + Vector2(0, 8), head, 13, col)
	var tier := Infection.tier(inf)
	var tier_txt := "DORMANT"
	var tier_col := UITheme.DIM
	if Infection.adaptation_dampened(inf):
		tier_txt = "SUPPRESSED"
		tier_col = UITheme.MED
	elif tier > 0:
		tier_txt = "TIER " + HelixController._roman(tier)
		tier_col = UITheme.BIO
	_txt(o + Vector2(0, 8), tier_txt, 12, tier_col, HORIZONTAL_ALIGNMENT_RIGHT, w)
	# Pulse trace: a small ECG-like line whose rate rises with the infection level.
	var tx := o.x + 170.0
	var tw := 34.0
	var rate := 0.9 + lvl / 100.0 * 1.8
	var pts := PackedVector2Array()
	for i in 18:
		var f := float(i) / 17.0
		var ph := fposmod(t * rate - f * 1.2, 1.0)
		var yv := 0.0
		if ph < 0.08:
			yv = -sin(ph / 0.08 * PI) * 5.0
		elif ph < 0.14:
			yv = sin((ph - 0.08) / 0.06 * PI) * 2.0
		pts.append(Vector2(tx + f * tw, o.y + 3.0 + yv))
	draw.draw_polyline(pts, Color(col.r, col.g, col.b, 0.7), 1.2, true)
	# Meter
	var my := o.y + 13.0
	_bar(Vector2(o.x, my), Vector2(w, 7), lvl / 100.0, col)
	if _spike_t > 0.0 and _spike_amt > 0.0:
		var a := clampf(_spike_t / 1.8, 0.0, 1.0)
		var x0 := o.x + w * maxf(0.0, lvl - _spike_amt) / 100.0
		draw.draw_rect(Rect2(x0, my, w * _spike_amt / 100.0, 7), Color(1, 1, 1, 0.75 * a * (0.6 + 0.4 * sin(t * 18.0))))
		var lx := minf(o.x + w * lvl / 100.0 - 14.0, o.x + 212.0)
		_txt(Vector2(lx, o.y + 8.0 - (1.0 - a) * 6.0), "+%d%%" % int(round(_spike_amt)), 13, Color(1, 1, 1, a))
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
		draw.draw_line(Vector2(mx, my - 2), Vector2(mx, my + 9), mc, 1.0)
		_txt(Vector2(mx - 8, my + 19), String(m[1]), 9, mc)
	# Suppression trace under the meter, with the dormancy threshold marked
	var sy := my + 9.0
	var sup := float(inf.suppression)
	draw.draw_rect(Rect2(o.x, sy, w * sup / 100.0, 2), UITheme.MED)
	var bx := o.x + w * Infection.suppression_block() / 100.0
	draw.draw_line(Vector2(bx, sy - 1), Vector2(bx, sy + 3), Color(UITheme.MED.r, UITheme.MED.g, UITheme.MED.b, 0.8), 1.0)
	var foot := "Suppression %d%% · Potential %d%%" % [int(sup), int(inf.potential)]
	var foot_col := UITheme.DIM
	if Infection.adaptation_dampened(inf):
		foot = "Suppression %d%%: adaptations dormant until < %d%%" % [int(sup), int(Infection.suppression_block())]
		foot_col = UITheme.MED
	elif critical:
		foot = "CRITICAL: spikes ×%.1f · treatment %d%%" % [Infection.mod(inf, "vulnerability"), int(Infection.mod(inf, "treatment_eff") * 100.0)]
		foot_col = UITheme.DANGER
	elif lvl >= HelixDB.critical_min() - 10.0:
		foot = "Critical at %d%%: %d%% to go" % [int(HelixDB.critical_min()), ceili(HelixDB.critical_min() - lvl)]
		foot_col = UITheme.WARN
	_txt(Vector2(o.x, my + 34), foot, 11, foot_col)
	if critical and not p.dead:
		var ca := 0.55 + 0.45 * pow(maxf(0.0, sin(t * TAU / 0.85)), 3.0)
		_txt(Vector2(0, 110), "CRITICAL INFECTION · HELIX UNSTABLE", 15, Color(0.9, 0.18, 0.32, ca), HORIZONTAL_ALIGNMENT_CENTER, draw.size.x)

## Equipped adaptation slots, bottom centre.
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
	var sw := 178.0
	var sh := 60.0
	var gap := 8.0
	var x0 := vs.x * 0.5 - (n * sw + (n - 1) * gap) * 0.5
	var y0 := vs.y - sh - 14.0
	var inf: Dictionary = Profile.infection
	for i in n:
		var st: Dictionary = hx.status(i)
		var r := Rect2(x0 + i * (sw + gap), y0, sw, sh)
		draw.draw_rect(r, Color(0, 0, 0, 0.45))
		if st.empty:
			_key_badge(r.position + Vector2(6, 6), st.key, UITheme.DIM)
			_txt(r.position + Vector2(32, 20), "No adaptation", 12, UITheme.DIM)
			draw.draw_rect(r, Color(1, 1, 1, 0.08), false, 1.0)
			continue
		var fc: Color = st.color
		var ready: bool = st.reason == "" and not st.active
		if st.active:
			draw.draw_rect(r, Color(fc.r, fc.g, fc.b, 0.16))
			draw.draw_rect(Rect2(r.position.x, r.end.y - 5, sw * float(st.active_frac), 5), fc)
		elif st.cooldown_left > 0.0:
			var cw := sw * float(st.cooldown_frac)
			draw.draw_rect(Rect2(r.end.x - cw, r.position.y, cw, sh), Color(0, 0, 0, 0.4))
		var border := fc if (ready or st.active) else Color(1, 1, 1, 0.14)
		if _deny_t > 0.0 and _deny_slot == i:
			border = Color(UITheme.DANGER.r, UITheme.DANGER.g, UITheme.DANGER.b, _deny_t / 0.6)
		draw.draw_rect(r, border, false, 2.0 if st.active else 1.0)
		_key_badge(r.position + Vector2(6, 6), st.key, fc if ready or st.active else UITheme.DIM)
		_txt(r.position + Vector2(32, 19), String(st.name).to_upper(), 12, fc if ready or st.active else UITheme.DIM)
		var tier_s := HelixController._roman(int(st.active_tier if st.active else st.tier)) if (st.active or st.tier > 0) else "—"
		_txt(r.position + Vector2(0, 21), tier_s, 16, fc if ready or st.active else UITheme.DIM, HORIZONTAL_ALIGNMENT_RIGHT, sw - 8)
		var l2 := ""
		var l2c := UITheme.TEXT
		var l3 := ""
		var l3c := UITheme.DIM
		if st.active:
			l2 = String(st.active_name)
			l3 = "ACTIVE %ds · [%s] end" % [ceili(st.active_left), st.key]
			l3c = fc
		elif st.cooldown_left > 0.0:
			l2 = String(st.tier_name) if st.tier > 0 else "Recovering"
			l3 = "RECOVERING %ds" % ceili(st.cooldown_left)
		elif Infection.adaptation_dampened(inf):
			l2 = "Suppressed"
			l2c = UITheme.MED
			l3 = "Needs suppression < %d%%" % int(Infection.suppression_block())
		elif st.tier <= 0:
			l2 = "Dormant"
			l2c = UITheme.DIM
			l3 = "Tier I at %d%% HELIX" % int(HelixDB.tier_min(1))
		else:
			l2 = String(st.tier_name)
			if st.passive:
				l3 = "PASSIVE"
				l3c = fc
			else:
				l3 = "+%d%% HELIX%s" % [int(round(float(st.cost))), (" · then " + String(st.after_label).to_lower()) if st.after_label != "" else ""]
				l3c = UITheme.WARN
		_txt(r.position + Vector2(8, 38), l2, 12, l2c)
		_txt(r.position + Vector2(8, 52), l3, 11, l3c)
		if not st.active and float(st.next_tier_at) > 0.0 and st.tier > 0:
			_txt(r.position + Vector2(0, 38), "%s @%d%%" % [HelixController._roman(int(st.tier) + 1), int(st.next_tier_at)], 10, UITheme.DIM, HORIZONTAL_ALIGNMENT_RIGHT, sw - 8)
	# Running after-effects (drawbacks) above the slots
	var chips := []
	for a in hx.afters:
		chips.append("%s %ds" % [String(a.label).to_upper(), ceili(a.t)])
	if not chips.is_empty():
		_txt(Vector2(0, y0 - 8), "  ·  ".join(chips), 12, UITheme.WARN, HORIZONTAL_ALIGNMENT_CENTER, vs.x)

func _key_badge(pos: Vector2, key: String, col: Color) -> void:
	draw.draw_rect(Rect2(pos, Vector2(20, 18)), Color(0, 0, 0, 0.5))
	draw.draw_rect(Rect2(pos, Vector2(20, 18)), col, false, 1.0)
	_txt(pos + Vector2(0, 14), key, 12, col, HORIZONTAL_ALIGNMENT_CENTER, 20)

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

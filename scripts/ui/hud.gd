extends CanvasLayer
## In-raid HUD. Shows what the player needs to decide: condition, infection,
## weapon state, carry load, interaction and extraction progress. No minimap or
## enemy markers; the map (M, map_screen.gd) shows geography and known exits.

const HelixIcons := preload("res://scripts/ui/helix_icons.gd")

var raid: Raid
var draw: Control
var _readout := 0.0
var _checked:ItemStack
var _last_action := ""
var _extracting := false
var font: Font
var _feedback := preload("res://scripts/ui/feedback.gd").new()
var _pause_keys := {}
var notes: Array = []   # {text, kind, t}
var dmg_t := 0.0
var dmg_dir := Vector3.ZERO
var record_panel: PanelContainer
var record_title: Label
var record_body: Label
var record_unlock: Label
var pause_panel: PanelContainer
var graphics_panel: GraphicsPanel
var map_screen: MapScreen:
	get:
		return raid.inventory_ui.map_screen if raid.inventory_ui else null
var map_open: bool:
	get:
		return raid.inventory_ui != null and raid.inventory_ui.is_open and raid.inventory_ui.shell.active == "Navigation"
	set(on):
		if raid.inventory_ui:
			if on:
				raid.inventory_ui.open("Navigation")
			elif map_open:
				raid.inventory_ui._set_open(false)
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
	_build_underwater()
	_build_record_panel()
	_build_pause()
	var p := raid.player
	p.weapons.hit_confirmed.connect(func(k):
		Sfx.play("hitmarker_head" if k in ["head", "kill"] else "hitmarker", -10.0 if k != "armor" else -16.0, 0.0))
	p.melee.struck.connect(func(k):
		Sfx.play("hitmarker_head" if k == "kill" else "hitmarker", -12.0, 0.0))
	p.weapons.notice.connect(notify)
	p.condition.notice.connect(notify)
	p.helix.notice.connect(notify)
	p.helix.activated.connect(func(_slot, fid, _tier, _cost):
		_pulse_t = 1.0
		_pulse_col = HelixDB.family_color(fid)
		UITheme.Design.SOUND.play("launch","HELIX",Infection.level(Profile.infection)*0.01))
	p.helix.infection_raised.connect(func(amount, _lvl):
		_spike_amt = amount
		_spike_t = 1.8)
	p.helix.denied.connect(func(slot, _why):
		_deny_slot = slot
		_deny_t = 0.6)
	p.condition.damaged.connect(func(amount, dir, _info):
		dmg_t = clampf(amount / 25.0, 0.3, 1.0)
		dmg_dir = dir)

func notify(text: String, kind := "info") -> void:
	if not _feedback.accept(text,kind):
		return
	var urgent := kind == "danger"
	var index := 0
	while not urgent and index < notes.size() and notes[index].kind == "danger":
		index += 1
	var message := "!  " + text if urgent else text
	notes.insert(index,{"text":text,"kind":kind,"t":6.0 if urgent else 4.0,"lines":_wrap(message,620.0)})
	if notes.size() > 4:
		notes.pop_back()
	if kind == "danger" and Profile.tablet.prefs.critical and not raid.player.tablet_active:
		UITheme.Design.SOUND.play("urgent")
	if raid.inventory_ui and (raid.player.tablet_active or kind == "danger"):
		raid.inventory_ui.svc.notify(text, kind == "danger")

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
	for l in [record_title, record_body, record_unlock, UITheme.label("[%s] / [Esc] close" % Game.key_hint("interact"), 12, Color(0.38, 0.32, 0.28))]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		v.add_child(l)
	record_panel.visible = false

func _build_pause() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.theme = UITheme.theme()
	add_child(holder)
	var v := UITheme.window(holder, "PAUSED", Vector2(955, 0))
	var inside := HBoxContainer.new()
	inside.add_theme_constant_override("separation",44)
	v.add_child(inside)
	var actions := VBoxContainer.new()
	actions.custom_minimum_size.x=363
	inside.add_child(actions)
	v.get_node("Title").add_theme_font_size_override("font_size",40)
	pause_panel = v.get_parent()
	UITheme.Design.brand(actions,"FIELD","FIELD OS    /    SESSION",UITheme.DIM,23)
	actions.add_child(UITheme.menu_item("Resume",_toggle_pause))
	actions.add_child(UITheme.menu_item("Graphics",_show_graphics.bind(true)))
	_abandon_btn=UITheme.menu_item(ABANDON,func():
		if Coop.active() and not Coop.result.is_empty():
			if Coop.authority():
				_toggle_pause()
			else:
				Coop.stop("Left after settlement")
			return
		if not confirm_abandon:
			confirm_abandon=true
			_abandon_btn.text="Confirm: abandon and lose everything carried"
		else:
			get_tree().paused=false
			raid.abandon())
	_abandon_btn.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	actions.add_child(_abandon_btn)
	var scene:=preload("res://scripts/ui/press.gd").horizon(raid.conditions.get("zone",""),117)
	actions.add_child(scene)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 5)
	inside.add_child(grid)
	for pair in [["move_forward move_left move_back move_right","Move"],["sprint crouch jump","Sprint, crouch, jump"],
			["fire aim","Fire, hold aim"],["reload cycle_ammo","Reload, cycle ammo"],["weapon_primary weapon_secondary holster","Primary, sidearm, holster"],
			["interact","Interact / hold to search"],["inventory map","Inventory, navigation"],["tablet","FIELD OS"],["field_medical field_operations","Medical, operations"],
			["flashlight melee drop_carry","Light, strike, drop salvage"],["jump crouch","In water · rise, sink"],["field_quick","Hold for quick use"],
			["helix_1 helix_2 helix_3","HELIX abilities"],["rotate_item","Rotate while dragging"]]:
		var keys := UITheme.label("",15,UITheme.ACCENT)
		keys.custom_minimum_size.x = 190
		keys.clip_text = true
		_pause_keys[keys] = pair[0]
		grid.add_child(keys)
		grid.add_child(UITheme.label(pair[1],15))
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
	if pause_panel.visible:
		for label in _pause_keys:
			var keys := PackedStringArray()
			for id in _pause_keys[label].split(" "):
				keys.append(Game.key_hint(id))
			label.text = " / ".join(keys)
			label.tooltip_text = label.text
			label.mouse_filter = Control.MOUSE_FILTER_PASS
	confirm_abandon = false
	_abandon_btn.text = ABANDON
	if Coop.active() and not Coop.result.is_empty():
		_abandon_btn.text = "Continue hosting" if Coop.authority() else "Leave squad and view results"
	get_tree().paused = pause_panel.visible and not Coop.active()
	if Coop.active():
		raid.player.input_enabled = not pause_panel.visible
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

func _process(dt: float) -> void:
	for n in notes:
		n.t -= dt
	notes = notes.filter(func(n): return n.t > 0.0)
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
	_readout = maxf(_readout-dt,0)
	if raid.player:
		var w := raid.player.weapons
		if _last_action in ["inspecting","reloading"] and w.state=="idle" and w.stack==_checked:
			_readout = 2.6
		if w.stack!=_checked:
			_readout=0
		_checked = w.stack
		_last_action=w.state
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

# ------------------------------------------------------------------ drawing

func _txt(pos: Vector2, s: String, size := 15, col := UITheme.TEXT, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	UITheme.draw_text(draw, pos, s, col, size, align, width)

func _bar(pos: Vector2, size: Vector2, frac: float, col: Color) -> void:
	UITheme.draw_bar(draw, Rect2(pos, size), frac, col)

func _status_row(origin: Vector2, entries: Array, width: float) -> void:
	_wash(Rect2(origin.x - 30, origin.y - 17, width + 60, 22), 0.84, 25)
	for i in entries.size():
		var entry: Array = entries[i]
		if i > 0:
			draw.draw_circle(origin + Vector2(-10, -6), 1.6, UITheme.DIM)
		_txt(origin, entry[0], 12, entry[1])
		origin.x += UITheme.text_width(entry[0], 12) + 20.0

func _wrap(text: String, width: float) -> Array:
	var out := [""]
	for w in text.split(" "):
		var next: String = w if out[-1] == "" else out[-1] + " " + w
		if out[-1] != "" and UITheme.text_width(next) > width:
			out.append(w)
		else:
			out[-1] = next
	return out

func _aim_px(p: Player) -> Vector2:
	var off := p.weapons.aim_offset_deg()
	var tf := tan(deg_to_rad(p.camera.fov) * 0.5)
	var h := draw.size.y * 0.5
	return Vector2(-tan(deg_to_rad(off.x)), -tan(deg_to_rad(off.y))) / tf * h

func _draw_hud() -> void:
	var p := raid.player
	if p == null:
		return
	var vs := draw.size
	var c := vs * 0.5
	var cond := p.condition
	var w := p.weapons
	var inf: Dictionary = Profile.infection
	var t := 0.22 if Game.settings.ui_reduce_motion else Time.get_ticks_msec() / 1000.0
	# --- Full-screen states
	_water_rect.visible = cond.underwater
	(_water_rect.material as ShaderMaterial).set_shader_parameter("choke", clampf(1.0 - cond.oxygen / PlayerCondition.OXYGEN_LOW, 0.0, 1.0))
	var scope := w.scope_overlay() if not p.ui_open else 0.0
	if scope > 0.0 and not p.dead:
		var zoom := WeaponParts.zoom_range(w.stack)
		var zoom_keys := Game.binding_label("magnify_out") + " / " + Game.binding_label("magnify_in") if p.view.third_person else "wheel"
		var zoom_text := "%d×" % w.scope_magnification() + ("  ·  " + zoom_keys if zoom.x < zoom.y else "")
		if p.view.third_person and not Game.settings.ui_reduce_motion:
			_vignette(vs, Color(0,0,0,scope * .13))
		var zoom_col := UITheme.DIM
		if w.thermal.stack != null:
			zoom_text = w.thermal.status_text(w.scope_magnification())
			zoom_col = UITheme.WARN if w.thermal.status_warn() else UITheme.DIM
		_txt(Vector2(0, w.scope_label_y(vs.y)), zoom_text, 13, zoom_col, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# Infection: advanced-stage peripheral pulse; critical adds a heartbeat-synced throb
	var stage := Infection.stage_index(inf)
	var critical := Infection.is_critical(inf)
	if stage >= 2 and not critical:
		var pulse := (0.5 + 0.5 * sin(t * 2.4)) * (0.12 if stage == 2 else 0.2)
		_vignette(vs, Color(0.35, 0.42, 0.12, pulse))
	if critical and not p.dead:
		var beat := pow(maxf(0.0, sin(t * TAU / 0.85)), 6.0)
		_vignette(vs, Color(0.42, 0.06, 0.12, 0.16 + beat * 0.22))
		if _glitch_t > 0.0 and Game.settings.ui_distortion and not Game.settings.ui_reduce_motion:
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
	if cond.bleeding:
		_vignette(vs,Color(0.59,0.06,0.09,(0.09+0.05*sin(t*3))*(1.5-Profile.health/100)))
	if Profile.health < 35.0:
		_vignette(vs, Color(0.5, 0.0, 0.0, (0.5 + 0.5 * sin(t * 4.0)) * 0.35 * (1.0 - Profile.health / 35.0)))
	if dmg_t > 0.0:
		_vignette(vs, Color(0.55, 0.02, 0.02, dmg_t * 0.5))
		if dmg_dir.length() > 0.1:
			var fwd := -p.global_transform.basis.z
			var right := p.global_transform.basis.x
			var ang := atan2(dmg_dir.dot(right), dmg_dir.dot(fwd))
			draw.draw_arc(c,vs.y*0.39,ang-1.81,ang-1.33,32,Color(UITheme.DANGER,dmg_t*0.75),5,true)
	# --- Crosshair / sights
	if p.binoculars_active():
		for side in [-1,1]:
			draw.draw_arc(c+Vector2(side*vs.y*.13,0),vs.y*.40,(-1.91 if side>0 else PI-1.91),(1.91 if side>0 else PI+1.91),90,UITheme.SHADOW,6,true)
		_txt(Vector2(0,c.y+vs.y*.34),"B03   /   SURVEY     4×",14,UITheme.TEXT,HORIZONTAL_ALIGNMENT_CENTER,vs.x)
	if not p.ui_open and not p.dead and w.stack != null and not p.carrying_bulky() and not p.swimming() and scope <= 0.0 and not p.seated():
		if p.view.shoulder_aiming():
			for arm in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
				draw.draw_line(c + arm * 4, c + arm * 10, Color(0.04,0.05,0.03,.8), 3.0, true)
				draw.draw_line(c + arm * 5, c + arm * 9, Color("f4ebca"), 1.4, true)
		if w.stack.id == Rocket.ITEM and w.ads_t > 0.8 and w.state == "idle":
			var ready := w.rocket_lock.locked() != null
			var fraction := w.rocket_lock.progress()
			var label := "EMPTY" if w.stack.rounds == 0 else "FREE FIRE"
			if fraction > 0.0:
				label = "LOCKED" if ready else "TRACKING  %d%%" % int(fraction * 100)
			var tint := Color("8cf2be") if ready else Color("ffce82")
			var center := c + _aim_px(p)
			draw.draw_arc(center, 18, 0, TAU, 48, Color(0, 0, 0, 0.55), 4, true)
			draw.draw_arc(center, 18, -PI/2, -PI/2 + TAU * maxf(0.03, fraction), 48, tint, 2, true)
			draw.draw_circle(center, 1.6, tint)
			_txt(Vector2(center.x - 110, center.y - 32), label, 14, tint, HORIZONTAL_ALIGNMENT_CENTER, 220)
		if w.laser_visible():
			draw.draw_circle(w.laser_screen_point(), 2.6, Color(1.0, 0.12, 0.08, 0.95))
		if w.dot_sight():
			draw.draw_circle(c + _aim_px(p), 2.2, Color(1.0, 0.15, 0.1, 0.95))
	if p.aircraft != null:
		AircraftHud.draw(draw, p, t)
	if p.spotted_text != "" and p.focus_prompt == "" and not p.ui_open:
		_txt(Vector2(0, c.y + 52), p.spotted_text, 14, UITheme.DIM, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# --- Interaction prompt and hold progress
	if p.focus_prompt != "" and not p.ui_open and not p.world_prompt:
		var hold := p.hold_fraction()
		var prompt := p.interaction_text()
		var width := minf(vs.x-48,UITheme.text_width(prompt)+64)
		var plate := Rect2(c.x-width/2,c.y+30,width,34)
		UITheme.Design.plate(draw,plate,UITheme.SHADOW,UITheme.LINE,7)
		UITheme.Design.bracket(draw,Rect2(plate.position+Vector2(12,10),Vector2(14,14)),UITheme.ACCENT,5)
		_txt(plate.position+Vector2(36,23),UITheme.fit(prompt,width-44),16)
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
	var acquiring := false
	for e in raid.zone.extractions:
		if e.state == "calling" and (not Coop.active() or e.player_in_zone(p)):
			acquiring = true
			if not _extracting and raid.inventory_ui:
				raid.inventory_ui.svc.notify("Extraction signal acquired   /   "+e.display_name)
			var frac2: float = e.progress()
			_bar(Vector2(c.x - 160, 44), Vector2(320, 14), frac2, UITheme.GOOD)
			_txt(Vector2(0, 80), "EXTRACTING: %s (%ds). Stay in the zone" % [e.display_name, ceili(e.countdown * (1.0 - frac2))], 16, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		elif e.state != "locked" and e.player_in_zone(p) and e.state == "available":
			_txt(Vector2(0, 62), "In extraction zone: %s. Signal at the beacon" % e.display_name, 14, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	_extracting = acquiring
	# --- Notifications
	var ny := 128.0
	for n in notes:
		var col2 := UITheme.kind_color(n.kind)
		col2.a = clampf(n.t,0,1)
		var shift := 0.0 if Game.settings.ui_reduce_motion else maxf(0,n.t-5.82)*70
		var length := 0.0
		for ln in n.lines:
			length=maxf(length,UITheme.text_width(ln))
		var rect := Rect2(16-shift,ny-18,length+32,n.lines.size()*22+4)
		_wash(rect.grow_individual(12,0,38,0),col2.a*0.77,22)
		draw.draw_line(rect.position+Vector2(1,4),rect.position+Vector2(1,rect.size.y-4),col2,2)
		for ln in n.lines:
			_txt(Vector2(30-shift, ny), ln, 14, col2)
			ny += 22.0
		ny+=8
	# --- Bottom-left: condition
	var bx := 32.0
	var by := vs.y-56
	var mh := Profile.max_health()
	var vital := EcgMonitor.current(p)
	var color:Color = EcgMonitor.COLORS[vital] if vital!="fine" else UITheme.TEXT
	_wash(Rect2(bx-30,by,250,36),0.83,26)
	draw.draw_rect(Rect2(bx+4,by+10,5,15),color)
	draw.draw_rect(Rect2(bx-1,by+15,15,5),color)
	_bar(Vector2(bx+24,by+14),Vector2(120,7),Profile.health/maxf(mh,1),color)
	_txt(Vector2(bx+150,by+23),str(ceili(Profile.health)),16,color)
	if p.stamina < p.max_stamina-0.5 or p.exhausted:
		_bar(Vector2(bx+24,by+25),Vector2(120,4),p.stamina/maxf(p.max_stamina,1),UITheme.WARN if p.exhausted else UITheme.MED)
	if critical or _spike_t>0.0:
		by-=104
		_wash(Rect2(bx - 30, by, 398, 96), 0.82, 26)
		_draw_helix_meter(Vector2(bx,by+2),p,t)
	var status := []
	if cond.bleeding:
		status.append(["BLEEDING", UITheme.DANGER])
	var limbs := injury_words(p)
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
	_draw_thermal(Vector2(bx, by), p, status)
	# One soft ground per line, sized to the actual words on this frame.
	var line := []
	var width := 0.0
	var sy := by - 10.0
	for item in status:
		var sw := UITheme.text_width(item[0], 12)
		if not line.is_empty() and width + 20.0 + sw > 420.0:
			_status_row(Vector2(bx, sy), line, width)
			width = 0
			line.clear()
			sy -= 22.0
		width += sw + (0.0 if line.is_empty() else 20.0)
		line.append(item)
	if not line.is_empty():
		_status_row(Vector2(bx, sy), line, width)
	_draw_helix_slots(vs, p)
	_draw_disturbances(c, p)
	_draw_senses(c, vs, p)
	_draw_feed(vs, p)
	# --- Bottom-right: weapon and load
	var right := Vector2(vs.x-344,vs.y-42)
	var lines := []
	if p.carrying_bulky():
		lines.append(["[%s]  " % Game.key_hint("drop_carry")+ItemDB.display_name(p.loadout.hands.id),UITheme.ACCENT])
	if p.overloaded():
		lines.append(["OVERLOADED   %.1f kg" % p.carried_weight(),UITheme.DANGER])
	if p.flashlight_on():
		lines.append(["Light on",UITheme.WARN])
	if w.stack!=null:
		var fault := Reliability.status(w.stack)
		if fault!="":
			lines.append([fault,UITheme.DANGER if w.stack.jam!="" else UITheme.WARN])
		if w.has_electronic_optic() and not w.optic_powered:
			lines.append(["Optic off",UITheme.WARN])
		if w.state in ["inspecting","reloading","clearing"]:
			lines.append([w.state.capitalize(),UITheme.ACCENT])
		if w.pending_ammo!="":
			lines.append(["Pending   "+str(ItemDB.get_def(w.pending_ammo).get("short","")),UITheme.ACCENT])
		if _readout>0:
			lines.append(["%s   %d / %d" % [ItemDB.get_def(w.stack.ammo_type).get("short",""),w.stack.rounds,w.reserve_count()],UITheme.TEXT])
		if p.character.flag("diagnose") and (_readout>0 or fault!=""):
			lines.append([Reliability.readout(w.stack,ItemThermal.ammo_mult(w.stack.ammo_type,w.stack.temp_c)),UITheme.DIM])
	for pair in lines:
		_txt(right,UITheme.fit(pair[0],320),16,pair[1],HORIZONTAL_ALIGNMENT_RIGHT,320)
		right.y-=24
	if p.dead:
		var a := clampf(_death_t / 2.0, 0, 0.85)
		draw.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.08, 0.0, 0.0, a))
		var cause:String = p.get_meta("death_cause","")
		var loss:String = {"drowning":"DROWNED","fall":"FATAL FALL","bleeding":"BLED OUT","heatstroke":"HEATSTROKE","hypothermia":"HYPOTHERMIA"}.get(cause,"CONTACT LOST")
		_txt(Vector2(0, c.y - 10), loss, 34, Color(0.85, 0.2, 0.15, a / 0.85), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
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
	if raid.conditions.get("zone")=="whiteout" and p.loadout.count_item("wo_probe")==0:
		label = ("Warming" if th.trend>.04 else ("Cooling" if th.trend< -.04 else "Steady"))+arrow
	if level > 0:
		status.append([String(c.name).to_upper()+"  "+label,col])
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

# Fade the ink toward the scenery. Keep an opaque core under the type.
func _wash(r: Rect2, alpha:float, feather:float) -> void:
	var ink:=Color(UITheme.BG,alpha)
	var clear:=Color(UITheme.BG,0)
	var core:=Rect2(r.position+Vector2(feather,0),r.size-Vector2(feather*2,0))
	draw.draw_rect(core,ink)
	for side in [-1,1]:
		var a:=Vector2(core.get_center().x+side*core.size.x*0.5,r.position.y)
		var u:=Vector2(feather*side,0)
		var v:=Vector2(0,r.size.y)
		draw.draw_polygon(PackedVector2Array([a,a+u,a+u+v,a+v]),PackedColorArray([ink,clear,clear,ink]))

func _draw_compass(center: Vector2, p: Player) -> void:
	var heading := fposmod(-rad_to_deg(p.rotation.y), 360.0)
	var width := 290.0
	_wash(Rect2(center.x-width/2-32,center.y-15,width+64,30),0.69,52)
	draw.draw_colored_polygon(PackedVector2Array([center+Vector2(-4,10),center+Vector2(4,10),center+Vector2(0,5)]),UITheme.ACCENT)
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
	var arrow := "↑" if eff > 12.0 else ("→" if eff > 4.0 else "↓")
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
		var message := "CRITICAL INFECTION · HELIX UNSTABLE"
		var warning_width := UITheme.Design.FACE.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		_wash(Rect2((draw.size.x - warning_width) * 0.5 - 52, 80, warning_width + 104, 33), 0.87, 48)
		draw.draw_string(UITheme.Design.FACE, Vector2(0, 103), message, HORIZONTAL_ALIGNMENT_CENTER, draw.size.x, 19, Color("ff9687"))

## Equipped adaptation slots, bottom centre: one symbol tile each.
func _draw_helix_slots(vs: Vector2, p: Player) -> void:
	var hx := p.helix
	if hx == null or hx.slot_count() == 0 or p.dead:
		return
	var any := false
	for j in hx.slot_count():
		var state:Dictionary=hx.slots[j]
		if state.family!="" and (state.active_t>0 or state.cooldown_t>0):
			any=true
	if not any and _deny_t<=0 and hx.afters.is_empty() and hx.feedback<=0 and hx.genome().instability<80:
		return
	var n := hx.slot_count()
	var gap := 8.0
	var sw := 64.0
	var sh := 84.0
	var x0 := (372.0 + vs.x - 352.0) * 0.5 - (n * sw + (n - 1) * gap) * 0.5
	var y0 := vs.y - sh - 12.0
	if hx.genome().crisis>0:
		_txt(Vector2(x0,y0-28),"IS   /   %.1f s"%hx.genome().crisis,16,UITheme.DANGER,HORIZONTAL_ALIGNMENT_CENTER,n*(sw+gap))
	var inf: Dictionary = Profile.infection
	for i in n:
		var st: Dictionary = hx.status(i)
		var r := Rect2(UITheme.snap(Vector2(x0 + i * (sw + gap), y0)), Vector2(sw, sh))
		var badge := r.position + Vector2((sw - 26) * 0.5, -14)
		_wash(r.grow_individual(8, 0, 8, 0), 0.76, 10)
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
		if tex==null:
			var initials := ""
			for word in st.name.split(" "):
				initials += word.left(2).to_upper()
			_txt(r.position+Vector2(0,45),initials,15,tint,HORIZONTAL_ALIGNMENT_CENTER,sw)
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

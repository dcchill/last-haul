class_name AircraftHud
extends RefCounted
## The flight HUD, drawn on the raid HUD's canvas while the player sits in an aircraft. It shows
## only what flying needs: ground speed, height over the ground, heading, fuel, the fixed
## weapons with their crosshairs, the assists and the warnings. The airframe's condition shows as
## words and symptoms, never a number; FIELD OS gives the exact readout on the ground.
##
## The crosshairs are screen-space marks where the fixed guns and rockets will land, projected
## from the aircraft's boresight. They stay put on the airframe while free-look turns the view.

const BRIEFING := "Kestrel: hold [Space] to start the engine and climb once the rotor is up to speed. [W][A][S][D] move, [Space]/[Ctrl] up and down, [Q]/[E] turn. Let go and it slows to a hover. [H] changes view. [1]/[2] select guns or rockets, LMB fires, hold RMB to aim with the mouse. Hold [Ctrl] to set down, then get out."
const BRIEFING_CLASSIC := "Kestrel (classic controls): [K] engine, then wait for rotor speed. [Space]/[Ctrl] collective, [Q]/[E] pedals, [W][A][S][D] or the mouse for the cyclic. Hold [Alt] to look around. [Z] stability, [B] hover hold, [H] view. [1]/[2] select guns or rockets, LMB fires, hold RMB to aim. Land to get out."

## Below this height and sinking faster than this, the HUD calls for a pull-up.
const PULL_UP_AGL := 30.0
const PULL_UP_SINK := 7.5
const LOW_FUEL := 0.15

## Draws the flight HUD for `p` on `ci`. `t` is the HUD's clock (fixed under reduced motion).
static func draw(ci: Control, p: Player, t: float) -> void:
	var a := p.aircraft
	if a == null or p.aircraft_view == null or p.dead:
		return
	var cam: Camera3D = p.aircraft_view.camera
	var vs := ci.size
	var c := vs * 0.5
	var k := clampf(float(Game.settings.get("aircraft_hud_scale", 1.0)), 0.75, 1.6)
	var contrast := bool(Game.settings.get("aircraft_hud_contrast", false))
	var ink := Color(0.86, 0.95, 0.82) if not contrast else Color(1, 1, 1)
	var shade := Color(0.0, 0.0, 0.0, 0.32 if not contrast else 0.62)
	var blink := fmod(t, 0.8) < 0.5
	var piloting := p.piloting()
	var f := a.flight
	var st := a.state
	if piloting and not p.ui_open:
		if a.pilot_input.aiming and not st.stores.is_empty():
			_mouse_sight(ci, cam, a, ink, shade, k)
		else:
			_crosshairs(ci, cam, a, ink, shade, k)
			_path_marker(ci, cam, a, ink, k)
		_tapes(ci, c, a, ink, shade, k)
	# Heading, under the compass.
	var hdg := posmod(roundi(rad_to_deg(f.heading())), 360)
	_plate_text(ci, Vector2(c.x, 58 * k), "%03d°" % hdg, ink, shade, 15 * k)
	# --- Warnings, top centre, most urgent first.
	var warn := _warnings(a)
	var wy := 92.0 * k
	for w: Array in warn:
		var col: Color = w[1]
		if w[2] and not blink and not Game.settings.ui_reduce_motion:
			col.a = 0.35
		_plate_text(ci, Vector2(c.x, wy), w[0], col, shade, 17 * k)
		wy += 26.0 * k
	# --- Bottom centre: engine, fuel, weapons, assists.
	var rows: Array = []
	if piloting:
		rows.append(_engine_row(a))
		rows.append(_fuel_row(a))
		var weapons := _weapon_rows(a)
		rows.append_array(weapons)
		rows.append(_assist_row(a, p))
	else:
		rows.append(["Passenger · %s" % _condition_words(st), UITheme.DIM])
	var y := vs.y - 150.0 * k
	for r: Array in rows:
		if String(r[0]) == "":
			continue
		_plate_text(ci, Vector2(c.x, y), r[0], r[1], shade, 14 * k)
		y += 21.0 * k
	if piloting:
		_fuel_bar(ci, Vector2(c.x, vs.y - 166.0 * k), st.fuel_frac(), ink, k, blink)
	var cond := _condition_words(st)
	if piloting and cond != "":
		var ccol := UITheme.WARN if st.stage() < 4 else UITheme.DANGER
		_plate_text(ci, Vector2(c.x, vs.y - 192.0 * k), cond, ccol, shade, 15 * k)

static func _mouse_sight(ci: Control, cam: Camera3D, a: Aircraft, ink: Color, shade: Color, k: float) -> void:
	var target := cam.global_position + a.pilot_input.aim_direction() * 100.0
	if not cam.is_position_behind(target):
		var ring := cam.unproject_position(target)
		ci.draw_arc(ring, 18.0 * k, 0, TAU, 48, shade, 4.0 * k, true)
		ci.draw_arc(ring, 18.0 * k, 0, TAU, 48, ink, 1.6 * k, true)
	var actual := a.weapons.rocket_point() if a.pilot_input.weapon_mode == 1 else a.weapons.boresight_point()
	if cam.is_position_behind(actual):
		return
	var center := cam.unproject_position(actual)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var start := center + d * 2.5 * k
		var end := center + d * 11.0 * k
		ci.draw_line(start, end, shade, 4.0 * k, true)
		ci.draw_line(start, end, ink, 2.0 * k, true)

## Gun pipper at the convergence range and a rocket mark below it. Heat closes the gun ring.
static func _crosshairs(ci: Control, cam: Camera3D, a: Aircraft, ink: Color, shade: Color, k: float) -> void:
	var st := a.state
	var wp := a.weapons
	if not st.pylons_of("gun").is_empty():
		var pt := wp.boresight_point()
		if not cam.is_position_behind(pt):
			var s := cam.unproject_position(pt)
			var locked := st.gun_locked()
			var col := ink if not locked else UITheme.DANGER
			var heat := st.gun_heat()
			ci.draw_arc(s, 15.0 * k, 0, TAU, 40, shade, 4.0 * k, true)
			ci.draw_arc(s, 15.0 * k, 0, TAU, 40, Color(col, 0.55), 1.4 * k, true)
			if heat > 0.02:
				var hc := UITheme.WARN if heat < 0.8 else UITheme.DANGER
				ci.draw_arc(s, 15.0 * k, -PI * 0.5, -PI * 0.5 + TAU * heat, 40, hc, 2.6 * k, true)
			ci.draw_circle(s, 1.8 * k, col)
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				ci.draw_line(s + d * 6.0 * k, s + d * 11.0 * k, col, 1.6 * k, true)
	if not st.pylons_of("rocket").is_empty():
		var rp := wp.rocket_point()
		if not cam.is_position_behind(rp):
			var s2 := cam.unproject_position(rp)
			var rcol := ink if st.rounds_of("rocket") > 0 else Color(ink, 0.35)
			var r := 9.0 * k
			var pts := PackedVector2Array([s2 + Vector2(0, -r), s2 + Vector2(r, 0), s2 + Vector2(0, r), s2 + Vector2(-r, 0), s2 + Vector2(0, -r)])
			ci.draw_polyline(pts, shade, 4.0 * k, true)
			ci.draw_polyline(pts, rcol, 1.6 * k, true)

## Where the aircraft is actually going: a ring with wings along the velocity.
static func _path_marker(ci: Control, cam: Camera3D, a: Aircraft, ink: Color, k: float) -> void:
	var v := a.linear_velocity
	if v.length() < 4.0:
		return
	var pt := cam.global_position + v.normalized() * 200.0
	if cam.is_position_behind(pt):
		return
	var s := cam.unproject_position(pt)
	var col := Color(ink, 0.7)
	ci.draw_arc(s, 5.0 * k, 0, TAU, 20, col, 1.4 * k, true)
	ci.draw_line(s + Vector2(-5, 0) * k, s + Vector2(-13, 0) * k, col, 1.4 * k, true)
	ci.draw_line(s + Vector2(5, 0) * k, s + Vector2(13, 0) * k, col, 1.4 * k, true)
	ci.draw_line(s + Vector2(0, -5) * k, s + Vector2(0, -10) * k, col, 1.4 * k, true)

## Speed on the left, height over the ground and climb on the right.
static func _tapes(ci: Control, c: Vector2, a: Aircraft, ink: Color, shade: Color, k: float) -> void:
	var f := a.flight
	var gap := 250.0 * k
	var kmh := roundi(f.ground_speed() * 3.6)
	_box(ci, c + Vector2(-gap, 0), "%d" % kmh, "KM/H", ink, shade, k)
	var agl := f.agl if f.agl < 9000.0 else -1.0
	var alt_text := "%d" % roundi(agl) if agl >= 0.0 else "---"
	var low := agl >= 0.0 and agl < 12.0 and not a.grounded()
	_box(ci, c + Vector2(gap, 0), alt_text, "M AGL", ink if not low else UITheme.WARN, shade, k)
	var vsp := f.vertical_speed()
	if absf(vsp) >= 0.3:
		var arrow := "▲" if vsp > 0.0 else "▼"
		var col := ink if vsp > -PULL_UP_SINK else UITheme.DANGER
		UITheme.draw_text(ci, c + Vector2(gap - 60 * k, 44 * k), "%s %.1f m/s" % [arrow, absf(vsp)], col, int(13 * k), HORIZONTAL_ALIGNMENT_CENTER, 120 * k)

static func _box(ci: Control, at: Vector2, value: String, unit: String, col: Color, shade: Color, k: float) -> void:
	var r := Rect2(at - Vector2(46, 18) * k, Vector2(92, 36) * k)
	ci.draw_rect(r, shade)
	ci.draw_rect(r, Color(col, 0.6), false, 1.2 * k)
	UITheme.draw_text(ci, Vector2(r.position.x, r.position.y + 26 * k), value, col, int(20 * k), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	UITheme.draw_text(ci, Vector2(r.position.x, r.end.y + 15 * k), unit, Color(col, 0.75), int(11 * k), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

static func _plate_text(ci: Control, centre: Vector2, s: String, col: Color, shade: Color, size: float) -> void:
	var w := UITheme.text_width(s, int(size)) + 22.0
	var r := Rect2(centre.x - w * 0.5, centre.y - size * 0.95, w, size * 1.3)
	ci.draw_rect(r, shade)
	UITheme.draw_text(ci, Vector2(r.position.x, centre.y), s, col, int(size), HORIZONTAL_ALIGNMENT_CENTER, w)

static func _fuel_bar(ci: Control, centre: Vector2, frac: float, ink: Color, k: float, blink: bool) -> void:
	var w := 180.0 * k
	var r := Rect2(centre.x - w * 0.5, centre.y, w, 5.0 * k)
	var col := ink if frac > LOW_FUEL else (UITheme.DANGER if blink else UITheme.WARN)
	UITheme.draw_bar(ci, r, frac, col)

static func _engine_row(a: Aircraft) -> Array:
	var f := a.flight
	var ready := float(a.def.flight.get("ready_rpm", 0.92))
	if a.state.engine_failed:
		return ["ENGINE FAILED · autorotate, keep the nose down", UITheme.DANGER]
	if not f.engine_on:
		if f.rpm > 0.02:
			return ["Rotor winding down", UITheme.DIM]
		if a.pilot_input != null and a.pilot_input.directional:
			return ["Engine off · hold [%s] to start" % Game.binding_label("aircraft_climb"), UITheme.DIM]
		return ["Engine off · [%s] start" % Game.binding_label("aircraft_engine"), UITheme.DIM]
	if f.rpm < ready:
		return ["Rotor spooling %d%%" % roundi(f.rpm / ready * 100.0), UITheme.WARN]
	return ["", UITheme.DIM]

static func _fuel_row(a: Aircraft) -> Array:
	var st := a.state
	var rate := st.burn_rate(a.flight.rpm, a.flight.load_frac, a.flight.ground_speed())
	var text := "FUEL %d L" % roundi(st.fuel_l)
	if rate > 0.05:
		text += " · %d min" % floori(st.fuel_l / rate)
	var col := UITheme.TEXT if st.fuel_frac() > LOW_FUEL else UITheme.DANGER
	return [text, col]

static func _weapon_rows(a: Aircraft) -> Array:
	var st := a.state
	var out: Array = []
	if st.loadout_id == "transport":
		return [["TRANSPORT   %d / %d" % [a.occupants.size(), a.seat_ids().size()], UITheme.TEXT]]
	if not st.pylons_of("gun").is_empty():
		var rounds := st.rounds_of("gun")
		var text := ("▶ " if a.pilot_input != null and a.pilot_input.weapon_mode == 0 else "") + "GUN %d" % rounds
		var col := UITheme.TEXT
		if st.gun_locked():
			text += " · OVERHEATED"
			col = UITheme.DANGER
		elif rounds == 0:
			text += " · empty, rearm on the ground"
			col = UITheme.WARN
		elif st.gun_heat() > 0.75:
			text += " · hot"
			col = UITheme.WARN
		out.append([text, col])
	if not st.pylons_of("rocket").is_empty():
		var n := st.rounds_of("rocket")
		out.append([("▶ " if a.pilot_input != null and a.pilot_input.weapon_mode == 1 else "") + "RKT %d" % n + (" · empty" if n == 0 else ""), UITheme.TEXT if n > 0 else UITheme.WARN])
	var why := a.weapons.blocker()
	if not out.is_empty() and why != "":
		out.append(["Weapons: %s" % why.to_lower(), UITheme.DIM])
	return out

static func _assist_row(a: Aircraft, p: Player) -> Array:
	var i := a.pilot_input
	var bits: Array[String] = []
	if i.aiming:
		bits.append("MOUSE AIM")
	if i.directional:
		bits.append("HOVER" if not i.active() and not a.grounded() else ("LANDED" if a.grounded() else "FLYING"))
		if a.searchlight_on:
			bits.append("LIGHT")
		return [" · ".join(bits), UITheme.GOOD]
	bits.append("STAB" if i.stability else "MANUAL")
	if i.hover:
		bits.append("HOVER HOLD")
	if a.searchlight_on:
		bits.append("LIGHT")
	if not i.aiming and p.free_look and bool(Game.settings.get("aircraft_mouse_cyclic", true)):
		bits.append("FREE LOOK")
	return [" · ".join(bits), UITheme.GOOD if i.stability else UITheme.WARN]

## The airframe's condition in words: what a pilot would feel and see. The exact figure is on
## FIELD OS, never here.
static func _condition_words(st: AircraftState) -> String:
	if st.destroyed():
		return "Destroyed"
	return String(st.band().get("words", ""))

## [text, colour, blinks] for each active warning.
static func _warnings(a: Aircraft) -> Array:
	var f := a.flight
	var st := a.state
	var out: Array = []
	if a.doomed:
		out.append(["LOSS OF CONTROL · BRACE", UITheme.DANGER, true])
	if f.agl < PULL_UP_AGL and f.vertical_speed() < -PULL_UP_SINK and not a.grounded():
		out.append(["PULL UP", UITheme.DANGER, true])
	if st.engine_failed and not a.doomed and not a.grounded():
		out.append(["ENGINE FAILURE · glide it down, flare to land", UITheme.DANGER, true])
	elif st.stage() >= 4 and not a.doomed:
		out.append(["ENGINE FIRE · LAND NOW" if st.health_frac() < 0.05 else "CRITICAL DAMAGE · LAND NOW", UITheme.DANGER, true])
	elif st.stage() == 3:
		out.append(["SEVERE DAMAGE", UITheme.WARN, false])
	if f.edge_warning != "":
		out.append([f.edge_warning, UITheme.WARN, false])
	if f.ceiling_warning:
		out.append(["CEILING · thin air", UITheme.WARN, false])
	if st.fuel_frac() <= LOW_FUEL and f.engine_on:
		out.append(["LOW FUEL", UITheme.DANGER if st.fuel_frac() < 0.06 else UITheme.WARN, st.fuel_frac() < 0.06])
	for w: String in a.weather.warnings:
		out.append([w, UITheme.WARN if not w.begins_with("ICING") else UITheme.DANGER, false])
	var ex := a.get_meta("extraction_status", "") as String
	if ex != "":
		out.append([ex, UITheme.GOOD, false])
	return out

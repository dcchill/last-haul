class_name AircraftWeapons
extends RefCounted
## The aircraft's fixed forward stores. Guns fire real rounds through Ballistics, alternating
## pods, with heat that locks a gun out until it cools; rockets fly as AircraftRocket. Every
## round comes from the store's count, replenished on the ground or at the hangar.
## The aim is the airframe's: free-look never steers these.

## Range at which the gun pods are boresighted to meet.
const CONVERGE_M := 350.0
const TRACER_EVERY := 4
const NOISE_EVERY_S := 0.3

var aircraft: Aircraft
## The store kind the HUD shows first ("gun" or "rocket").
var selected := ""
var _gun_wait := 0.0
var _rocket_wait := 0.0
var _gun_turn := 0
var _rocket_turn := 0
var _shot_n := 0
var _noise_t := 0.0
var _rng := RandomNumberGenerator.new()
## Why the last trigger pull did nothing, for the HUD ("" when it fired).
var gun_status := ""
var rocket_status := ""
var rounds_fired := 0
var rockets_fired := 0

func _init(a: Aircraft) -> void:
	aircraft = a
	_rng.randomize()

func cycle() -> void:
	var kinds := aircraft.state.kinds()
	if kinds.is_empty():
		selected = ""
		return
	var i := kinds.find(selected)
	selected = kinds[(i + 1) % kinds.size()]

func _ensure_selected() -> void:
	var kinds := aircraft.state.kinds()
	if selected == "" or not selected in kinds:
		selected = kinds[0] if not kinds.is_empty() else ""

func blocker() -> String:
	if aircraft.wrecked:
		return "Wrecked"
	if aircraft.flight.rpm < 0.5:
		return "No power"
	return ""

func tick(dt: float, input: AircraftInput) -> void:
	_ensure_selected()
	_rocket_wait = maxf(0.0, _rocket_wait - dt)
	_noise_t = maxf(0.0, _noise_t - dt)
	if input != null and input.fire_gun:
		gun_status = _fire_guns(dt)
	# Keep fractional cooldown between ticks without banking shots while idle or blocked.
	_gun_wait = maxf(0.0, _gun_wait - dt)
	if input != null and input.fire_rocket:
		rocket_status = _fire_rockets()

func _fire_guns(dt: float) -> String:
	var st := aircraft.state
	var pylons := st.pylons_of("gun")
	if pylons.is_empty():
		return "No guns fitted"
	var why := blocker()
	if why != "":
		return why
	if st.rounds_of("gun") <= 0:
		return "Guns empty"
	if st.gun_locked():
		return "Guns overheated"
	var w := st.store_def(pylons[0])
	var interval := 60.0 / float(w.get("rpm", 1200.0))
	var fired := 0
	# Shots exactly on the tick boundary belong to the next tick.
	while _gun_wait < dt - 1e-9 and fired < 6:
		var pylon: String = pylons[_gun_turn % pylons.size()]
		_gun_turn += 1
		if not st.take_round(pylon):
			# This pod is empty or locked out; the other one carries on.
			var any := false
			for other in pylons:
				if st.rounds(other) > 0 and not st.overheated.get(other, false):
					any = true
			if not any:
				break
			continue
		st.heat_round(pylon)
		_shoot_round(pylon, st.store_def(pylon))
		_gun_wait += interval
		fired += 1
	return ""

func _shoot_round(pylon: String, w: Dictionary) -> void:
	var a := aircraft
	var muzzle := a.global_transform * AircraftDB.vec(a.def.model.anchors.get("muzzle_" + pylon, [0, 1, -1.5]))
	var aim := boresight_point()
	var dir := (aim - muzzle).normalized()
	# Gameplay dispersion: a base cone that widens while the airframe is being thrown about.
	var motion := clampf(a.angular_velocity.length() / 1.1, 0.0, 1.0)
	var cone := deg_to_rad(float(w.spread_deg) + float(w.get("motion_spread_deg", 0.0)) * motion)
	var side := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.98 else Vector3.RIGHT
	var up := side.cross(dir).normalized()
	var r := sqrt(_rng.randf()) * cone
	var t := _rng.randf() * TAU
	dir = (dir + side * cos(t) * tan(r) + up * sin(t) * tan(r)).normalized()
	var ammo_id := String(w.ammo_item)
	var ammo: Dictionary = (ItemDB.get_def(ammo_id).get("ammo", {}) as Dictionary).duplicate()
	ammo["damage"] = float(ammo.get("damage", 40.0)) * float(w.get("damage_mult", 1.0))
	var launch := dir * float(w.get("velocity", ammo.get("velocity", 800.0))) + a.linear_velocity
	ammo["velocity"] = launch.length()
	ammo["impact_burst"] = true
	var raid = Game.raid
	_shot_n += 1
	rounds_fired += 1
	if raid != null and raid.ballistics != null:
		raid.ballistics.fire(muzzle, launch.normalized(), ammo, "aircraft_" + String(a.state.stores[pylon].weapon), _shooter(), muzzle, _shot_n % TRACER_EVERY == 0)
	a.model.muzzle_flash(pylon)
	if _shot_n % 3 == 0:
		Sfx.play_at(String(w.get("sound", "shot_lmg")), muzzle, 2.0, 260.0)
	if _noise_t <= 0.0:
		_noise_t = NOISE_EVERY_S
		a.noise.weapon("gun", muzzle, _shooter())

func _fire_rockets() -> String:
	var st := aircraft.state
	var pylons := st.pylons_of("rocket")
	if pylons.is_empty():
		return "No rockets fitted"
	var why := blocker()
	if why != "":
		return why
	if st.rounds_of("rocket") <= 0:
		return "Rockets empty"
	if _rocket_wait > 0.0:
		return ""
	for i in pylons.size():
		var pylon: String = pylons[(_rocket_turn + i) % pylons.size()]
		if st.take_round(pylon):
			_rocket_turn += i + 1
			_launch(pylon, st.store_def(pylon))
			_rocket_wait = float(st.store_def(pylon).get("interval", 0.3))
			return ""
	return "Rockets empty"

func _launch(pylon: String, w: Dictionary) -> void:
	var a := aircraft
	var muzzle := a.global_transform * AircraftDB.vec(a.def.model.anchors.get("muzzle_" + pylon, [0, 1, -1.5]))
	var dir := -a.global_basis.z
	var cone := deg_to_rad(float(w.get("spread_deg", 0.8)))
	dir = dir.rotated(a.global_basis.x, _rng.randf_range(-cone, cone)).rotated(a.global_basis.y, _rng.randf_range(-cone, cone)).normalized()
	var r := AircraftRocket.new()
	r.setup(w, _shooter(), a)
	var root: Node = Game.raid if Game.raid != null else a.get_parent()
	root.add_child(r)
	r.launch(muzzle, dir, a.linear_velocity)
	rockets_fired += 1
	a.model.muzzle_flash(pylon)
	Sfx.play_at(String(w.get("sound", "brute_slam")), muzzle, 4.0, 300.0)
	a.noise.weapon("rocket", muzzle, _shooter())

## Who fired: the pilot when a player flies it, otherwise the aircraft (whose faction speaks).
func _shooter() -> Node:
	var p := aircraft.pilot()
	return p if p is Player else aircraft

## Where the guns' fixed aim meets, in the world.
func boresight_point(range_m := CONVERGE_M) -> Vector3:
	var a := aircraft
	var mid := a.global_transform * Vector3(0.0, 0.98, -1.25)
	return mid - a.global_basis.z * range_m

## Roughly where a rocket fired now would cross the boresight range, sagging under gravity.
func rocket_point(range_m := 420.0) -> Vector3:
	var a := aircraft
	var st := a.state
	var pylons := st.pylons_of("rocket")
	var w := st.store_def(pylons[0]) if not pylons.is_empty() else AircraftDB.weapon("rocket_pod")
	var pos := a.global_transform * Vector3(0.0, 0.98, -1.25)
	var dir := -a.global_basis.z
	var vel := a.linear_velocity + dir * float(w.get("speed", 90.0))
	var t := 0.0
	var dt := 1.0 / 30.0
	var start := pos
	while t < float(w.get("life_s", 6.0)) and pos.distance_to(start) < range_m:
		var speed := vel.length()
		if speed < float(w.get("max_speed", 400.0)):
			vel += vel.normalized() * float(w.get("accel", 200.0)) * dt
		vel.y -= 9.8 * dt
		pos += vel * dt
		t += dt
	return pos

# ------------------------------------------------------------------ reloading

## Why stores cannot be loaded now. Empty means they can.
func load_blocker() -> String:
	if aircraft.wrecked:
		return "Wrecked"
	if not aircraft.grounded():
		return "Only on the ground"
	if aircraft.speed_mps() > 0.5:
		return "Wait until it is still"
	return ""

## What one reload of `pylon` from `loadout` would move: {"item", "n", "seconds"}.
func load_plan(pylon: String, loadout: Loadout) -> Dictionary:
	var st := aircraft.state
	var w := st.store_def(pylon)
	if w.is_empty():
		return {"item": "", "n": 0, "seconds": 0.0, "why": "Nothing fitted"}
	var why := load_blocker()
	var room := st.capacity(pylon) - st.rounds(pylon)
	var have := loadout.count_item(String(w.ammo_item)) if loadout != null else 0
	var n := mini(room, have)
	if why == "" and room <= 0:
		why = "Full"
	elif why == "" and have <= 0:
		why = "No %s" % ItemDB.display_name(String(w.ammo_item))
	var share := float(n) / maxf(1.0, float(st.capacity(pylon)))
	return {"item": String(w.ammo_item), "n": n, "seconds": float(w.get("load_seconds", 6.0)) * clampf(0.3 + share, 0.3, 1.0), "why": why}

## Moves rounds from the carried inventory into `pylon`. Returns the number loaded. Items are
## taken first and only what went in is taken, so nothing is made or lost.
func load_from(pylon: String, loadout: Loadout) -> int:
	var plan := load_plan(pylon, loadout)
	if String(plan.why) != "" or int(plan.n) <= 0:
		return 0
	var took := loadout.take_item(String(plan.item), int(plan.n))
	var went := aircraft.state.load_rounds(pylon, took)
	if went < took:
		# Should not happen; put back what did not fit.
		loadout.add_auto(ItemStack.create(String(plan.item), took - went))
	aircraft.refresh()
	return went

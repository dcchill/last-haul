class_name Aircraft
extends RigidBody3D
## An aircraft built from an AircraftDB definition: collision, mass, seats, cargo, damage,
## crashes and the wreck it leaves. AircraftFlight solves the movement, AircraftWeapons the
## external stores and AircraftModel draws it. The origin is on the ground between the skids;
## the nose points to -Z. Whoever holds the controls (a Player or an AircraftPilotAI) writes
## `pilot_input` each tick; nothing here reads the keyboard.

const WORLD_MASK := 1 | (1 << 6)
## Fastest an occupant can step out at, m/s, and the height above the ground they can do it from.
const EXIT_MPS := 1.6
const EXIT_AGL := 0.6
const SWING_SECONDS := 0.6
const OCCUPANT_KG := 90.0
## Scorch-free time after spawning, so a placement settle is not felt as a crash.
const SETTLE_GRACE := 1.5

signal destroyed(cause: String)
signal lifecycle_changed(from: String, to: String)

var type_id := ""
var def: Dictionary = {}
var state: AircraftState
var flight: AircraftFlight
var weapons: AircraftWeapons
## Everything the world can hear of it, and what the weather does to it.
var noise: AircraftNoise
var weather := AircraftWeather.new()
var model: AircraftModel
var cargo: InvGrid
## Seat id -> the Player or AI pilot node sitting there.
var occupants: Dictionary = {}
var pilot_input: AircraftInput = null
signal flare_deployed
const FLARE_CAPACITY := 3
const FLARE_COOLDOWN := 60.0
var _flare_timers: Array[float] = []
## An AI pilot adapter flying this aircraft, or null.
var ai_pilot: RefCounted = null
## "player" when owned by the survivor, "redline" for a Redline airframe, "" when found.
var faction := ""
## The hangar record this aircraft belongs to, or "".
var uid := ""
var found_site := ""
var searchlight_on := false
var cargo_mass := 0.0
## Opening id -> seconds left of a door swinging for someone passing through.
var swinging: Dictionary = {}
var open: Dictionary = {}
## Set when health reached zero in the air: it falls and explodes where it lands.
var doomed := false
var wrecked := false
## Impact speed of the last collision, m/s, for occupant survival.
var last_impact := 0.0
var last_landing := ""
var _points: Array = []
var _last_velocity := Vector3.ZERO
var _blow := Vector3.ZERO
var _was_grounded := true
var _airborne_vel := Vector3.ZERO
var _env_t := 0.0
var _rotor_t := 0
var _rotor_hits := 0
var _age := 0.0
var _doomed_t := 0.0
var _burn_t := 0.0
var _contacts := 0
var _lifecycle_seen := ""
var _still := 0.0
var _warn_t := 0.0

static func create(id: String) -> Aircraft:
	var d := AircraftDB.get_def(id)
	if d.is_empty():
		push_error("No aircraft '%s'" % id)
		return null
	var bad := AircraftDB.problems(d)
	if not bad.is_empty():
		push_error("Aircraft '%s' cannot be built: %s" % [id, ", ".join(bad)])
		return null
	var a := Aircraft.new()
	a.type_id = id
	a.def = d
	a.name = id.to_pascal_case()
	a._build()
	return a

func _build() -> void:
	add_to_group("aircraft")
	collision_layer = 1
	collision_mask = WORLD_MASK
	continuous_cd = true
	can_sleep = true
	contact_monitor = true
	max_contacts_reported = 8
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.4
	var mat := PhysicsMaterial.new()
	mat.friction = 0.85
	mat.bounce = 0.0
	physics_material_override = mat
	set_meta("surface", "metal")
	set_meta("pen_resist", 30.0)
	state = AircraftState.new(def, type_id)
	cargo = InvGrid.new(int(def.cargo.grid[0]), int(def.cargo.grid[1]))
	cargo.allow_bulky = false
	cargo.max_weight = float(def.cargo.max_kg)
	cargo.changed.connect(func(): set_cargo_mass(cargo.total_weight()))
	for h: Dictionary in def.hull:
		_add_hull(h)
	flight = AircraftFlight.new(self, def, state)
	weapons = AircraftWeapons.new(self)
	noise = AircraftNoise.new(self)
	model = AircraftModel.new()
	add_child(model)
	model.setup(self)
	for spec: Dictionary in def.interactions:
		var point := AircraftInteractPoint.new()
		add_child(point)
		point.setup(self, spec)
		point.refresh()
		_points.append(point)
	_apply_mass()

func _ready() -> void:
	_lifecycle_seen = state.lifecycle
	_sync_environment()

# ------------------------------------------------------------------ mass

func set_cargo_mass(kg: float) -> void:
	cargo_mass = maxf(0.0, kg)
	_apply_mass()

func _apply_mass() -> void:
	var base := float(def.mass)
	var payload := state.payload_kg()
	var people := occupants.size() * OCCUPANT_KG
	mass = base + payload + cargo_mass + people
	var cargo_c := AircraftDB.vec(def.cargo.get("center", [0, 1, 0.3]))
	center_of_mass = (AircraftDB.vec(def.center_of_mass) * (base + payload + people) + cargo_c * cargo_mass) / mass
	inertia = AircraftDB.vec(def.inertia) * (mass / maxf(1.0, base + 180.0))

## Call after changing stores, fuel or occupants from outside.
func refresh() -> void:
	_apply_mass()
	model.refresh()
	for p in _points:
		p.refresh()
	wake()

func wake() -> void:
	_still = 0.0
	sleeping = false

# ------------------------------------------------------------------ queries

func contact_count() -> int:
	return _contacts

func speed_mps() -> float:
	return linear_velocity.length()

func speed_kmh() -> float:
	return speed_mps() * 3.6

func grounded() -> bool:
	return flight.grounded

func engine_running() -> bool:
	return flight.engine_on

func is_tipped() -> bool:
	return global_basis.y.y < 0.55

## Whether people can safely step in or out right now.
func exit_blocker() -> String:
	if wrecked:
		return ""
	if flight.agl > EXIT_AGL and not grounded():
		return "Airborne"
	if speed_mps() > EXIT_MPS:
		return "Moving"
	return ""

func pilot() -> Node3D:
	return occupants.get("pilot", null)

func flares_ready() -> int:
	return FLARE_CAPACITY - _flare_timers.size()

func next_flare_seconds() -> int:
	return 0 if _flare_timers.is_empty() else ceili(_flare_timers[0])

func deploy_flare() -> bool:
	if wrecked or flares_ready() == 0:
		return false
	_flare_timers.append(FLARE_COOLDOWN)
	flare_deployed.emit()
	return true

func _tick_flares(dt: float) -> void:
	for i in range(_flare_timers.size() - 1, -1, -1):
		_flare_timers[i] -= dt
		if _flare_timers[i] <= 0.000001:
			_flare_timers.remove_at(i)

func seat_ids() -> Array:
	var ids := []
	for s: Dictionary in def.seats:
		if s.get("loadout", state.loadout_id) == state.loadout_id:
			ids.append(String(s.id))
	return ids

func seat(id: String) -> Dictionary:
	for s: Dictionary in def.seats:
		if s.id == id and s.get("loadout", state.loadout_id) == state.loadout_id:
			return s
	return {}

func seat_eye(id: String) -> Vector3:
	return AircraftDB.vec(seat(id).eye)

func seat_yaw(id: String) -> float:
	return deg_to_rad(float(seat(id).get("yaw_deg", 0.0)))

func free_seat(preferred := "") -> String:
	if preferred != "" and not occupants.has(preferred) and not seat(preferred).is_empty():
		return preferred
	for id in seat_ids():
		if not occupants.has(id):
			return id
	return ""

func has_controls(seat_id: String) -> bool:
	return bool(seat(seat_id).get("controls", false))

func sit(who: Node3D, seat_id: String) -> bool:
	if has_meta("operation") or occupants.has(seat_id) or seat(seat_id).is_empty() or wrecked:
		return false
	occupants[seat_id] = who
	swing(String(seat(seat_id).get("door", "")))
	if has_controls(seat_id):
		pilot_input = AircraftInput.new()
		flight.sync_targets()
	_apply_mass()
	wake()
	return true

func stand(who: Node3D) -> String:
	for id: String in occupants.keys():
		if occupants[id] == who:
			occupants.erase(id)
			swing(String(seat(id).get("door", "")))
			if has_controls(id):
				pilot_input = null
			_apply_mass()
			wake()
			return id
	return ""

func swing(door: String) -> void:
	if door == "":
		return
	swinging[door] = SWING_SECONDS
	if is_inside_tree():
		Sfx.play_at("door_open", global_transform * Vector3(0, 1.2, -0.9), -10.0, 20.0)

func shows_open(door: String) -> bool:
	return open.get(door, false) or swinging.get(door, 0.0) > 0.0

## Somewhere to stand after leaving seat `id`, beside its door or the other side, never
## through a wall or under the tail rotor. Null when every way out is blocked.
func find_exit(id: String, who: CollisionObject3D = null) -> Variant:
	var s := seat(id)
	var own := AircraftDB.vec(s.get("exit", [1.6, 0, -0.9]))
	var candidates: Array[Vector3] = [own, own + Vector3(0, 0, 0.8), own - Vector3(0, 0, 0.8), Vector3(-own.x, 0, own.z), Vector3(0, 0, -3.2)]
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [get_rid()]
	if who != null:
		skip.append(who.get_rid())
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.75
	var fit := PhysicsShapeQueryParameters3D.new()
	fit.shape = shape
	fit.collision_mask = 1 | (1 << 2) | (1 << 6)
	fit.exclude = skip
	var turn := Basis(Vector3.UP, atan2(global_basis.z.x, global_basis.z.z))
	var inside := global_transform * Vector3(0.0, 1.45, -0.9)
	for local in candidates:
		var at: Vector3 = global_position + turn * local
		var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.8, at + Vector3.DOWN * 3.0, WORLD_MASK, skip)
		var ground := space.intersect_ray(down)
		if ground.is_empty():
			continue
		var feet: Vector3 = ground.position
		fit.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 0.95)
		if not space.intersect_shape(fit, 1).is_empty():
			continue
		var sight := PhysicsRayQueryParameters3D.create(inside, feet + Vector3.UP * 1.0, WORLD_MASK, skip)
		if not space.intersect_ray(sight).is_empty():
			continue
		if WaterBody.submersion(get_tree(), feet) > 1.1:
			continue
		return feet
	return null

# ------------------------------------------------------------------ engine and switches

func start_engine() -> String:
	var why := flight.start_engine()
	if why == "" and is_inside_tree():
		Sfx.play_at("power_on", global_transform * Vector3(0, 2.2, 0.4), -6.0, 60.0)
		# The starter and first turns of the rotor are heard at once, wherever the last
		# noise left the hordes.
		noise.event("startup")
	wake()
	return why

func stop_engine() -> void:
	flight.stop_engine()

func toggle_searchlight() -> void:
	searchlight_on = not searchlight_on and not wrecked

# ------------------------------------------------------------------ cargo

func cargo_blocker() -> String:
	if wrecked:
		return ""
	if not grounded() or speed_mps() > 0.6:
		return "Only on the ground"
	return ""

func open_cargo(anchor: Node3D) -> void:
	if cargo_blocker() == "" and Game.raid != null and Game.raid.inventory_ui != null:
		Game.raid.inventory_ui.open_grid(cargo, "%s cargo" % def.name if not wrecked else "%s wreck" % def.name, anchor)

# ------------------------------------------------------------------ damage

func apply_ballistic(info: DamageInfo) -> void:
	if wrecked:
		return
	var local := to_local(info.point)
	_through_canopy(local, info)
	_take(info.amount * float(def.health.get("ballistic_mult", 0.35)), "gunfire", info.source)
	model.hit_spark(info.point, info.direction)

func apply_explosion(amount: float, at: Vector3, source: Node) -> void:
	if wrecked:
		return
	_take(amount * float(def.health.get("explosion_mult", 1.0)), "explosion", source)
	var push := (global_position - at).normalized() * amount * 6.0
	apply_central_impulse(push)
	for who in occupants.values():
		if who is Player:
			var info := DamageInfo.ballistic(amount * 0.12, 0.0, (who as Player).global_position + Vector3.UP, push.normalized(), source, "explosion")
			info.kind = DamageInfo.Kind.ENVIRONMENT
			(who as Player).apply_damage(info)

## Rounds through the canopy can reach whoever sits behind it.
func _through_canopy(local: Vector3, info: DamageInfo) -> void:
	if local.y < 0.9 or local.z > 0.2:
		return
	for id: String in occupants:
		var who = occupants[id]
		if not who is Player:
			continue
		var eye := seat_eye(id)
		if absf(local.x - eye.x) > 0.55 or absf(local.z - eye.z) > 0.8:
			continue
		var through := DamageInfo.ballistic(info.amount * 0.6, info.penetration, info.point, info.direction, info.source, info.weapon_id)
		through.zone = "torso"
		(who as Player).apply_damage(through)
		return

func take_melee(info: DamageInfo, _attacker: Node3D) -> void:
	_take(info.amount * float(def.health.get("melee_mult", 0.15)), "claws", info.source)

## Generic damage. Health at zero on the ground destroys it at once; in the air it falls.
func _take(amount: float, cause: String, _source: Node = null) -> void:
	if amount <= 0.0 or wrecked:
		return
	if get_parent() is Raid:
		get_parent().provoke_redline(_source,self)
	var was := state.stage()
	state.damage(amount)
	if state.stage() > was:
		model.refresh()
		if is_inside_tree() and state.stage() >= 2:
			Sfx.play_at("relay_click", global_transform * Vector3(0, 1.6, -1.2), -4.0, 12.0)
	if state.health <= 0.0:
		if flight.agl > 2.5 and not grounded():
			if not doomed:
				doomed = true
				flight.engine_on = false
				state.force_lifecycle(AircraftState.EMERGENCY)
		else:
			destroy(cause)

## Destroys the aircraft: the fixed explosion, occupants thrown clear or killed by the impact,
## and a burnt wreck left where it lies for the rest of the raid.
func destroy(cause: String) -> void:
	if wrecked:
		return
	wrecked = true
	doomed = false
	state.health = 0.0
	state.force_lifecycle(AircraftState.DESTROYED)
	flight.engine_on = false
	flight.rpm = 0.0
	pilot_input = null
	searchlight_on = false
	_burn_t = float(def.damage.get("burn_out_s", 7.0))
	var impact := last_impact
	var fatal := float(def.landing.get("fatal_mps", 26.0))
	var survivors: Array = []
	for id: String in occupants.keys():
		var who = occupants[id]
		if who is Player:
			var p := who as Player
			if impact >= fatal:
				p.condition.kill("crash")
			else:
				survivors.append(p)
		elif who != null and who.has_method("on_aircraft_lost"):
			who.on_aircraft_lost(self, impact)
	for p: Player in survivors:
		p.leave_aircraft(true)
		var hurt := maxf(0.0, impact - 6.0) * 4.5 + 18.0
		var info := DamageInfo.new()
		info.kind = DamageInfo.Kind.ENVIRONMENT
		info.amount = hurt
		info.point = p.global_position + Vector3.UP
		p.apply_damage(info)
	occupants.clear()
	_scorch_cargo()
	model.set_wrecked(true)
	if is_inside_tree():
		var at := global_transform * Vector3(0, 1.6, 0.2)
		var survivable := not survivors.is_empty()
		Explosion.blast(self, at, 7.0 if not survivable else 5.0, 380.0 if not survivable else 110.0, 60.0, self, "aircraft_crash", float(def.noise.get("explosion", 900.0)))
		noise.event("crash")
	destroyed.emit(cause)

## Fire takes part of what was in the hold; the rest stays lootable in the wreck.
func _scorch_cargo() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s-%d" % [uid, int(state.km * 100.0)])
	for s: ItemStack in cargo.stacks():
		if r.randf() < 0.35:
			cargo.remove(s)
	# Gun rounds left in the pods spill into the wreck; rockets cook off with it.
	for pylon in state.pylons_of("gun"):
		var n := int(state.rounds(pylon) * 0.5)
		var ammo := String(state.store_def(pylon).ammo_item)
		while n > 0:
			var st := ItemStack.create(ammo, mini(n, int(ItemDB.get_def(ammo).get("stack", 40))))
			n -= st.count
			if not cargo.add_auto(st):
				break
	state.unload_all()

# ------------------------------------------------------------------ the world around it

## The cabin is half open: it keeps off some of the rain and wind, and in flight the slipstream
## through the doorways is wind of its own.
func apply_cabin(env: ThermalSample) -> void:
	if wrecked:
		return
	var seal := float(def.get("cabin_seal", 0.4))
	env.rain *= 1.0 - seal
	env.snow *= 1.0 - seal
	env.wind = maxf(env.wind * (1.0 - seal), speed_mps() * 0.08)
	env.shelter = maxf(env.shelter, seal * 0.5)

## The nearest point of the cabin to `from`, at `from`'s height: where something on the ground
## outside can reach the aircraft.
func reach_point(from: Vector3) -> Vector3:
	var local := to_local(from)
	local.x = clampf(local.x, -0.95, 0.95)
	local.z = clampf(local.z, -2.1, 1.3)
	local.y = 0.0
	var p := to_global(local)
	p.y = from.y
	return p

func _sync_environment() -> void:
	var raid = Game.raid
	if raid == null:
		return
	if raid.thermal != null:
		var w := float(raid.thermal.state.wind)
		var dir_angle := float(hash("wind-%d" % int(raid.conditions.get("seed", 1))) % 628) / 100.0
		var dir := Vector3(sin(dir_angle), 0.0, cos(dir_angle))
		flight.wind = dir * w * 0.8
		var rain := float(raid.thermal.state.rain)
		flight.turbulence = clampf(w / 14.0 + rain * 0.5, 0.0, 1.2)
		state.ambient_c = float(raid.thermal.state.ambient_c)
	weather.update(raid, flight.engine_on and not flight.grounded, flight.agl, 1.0)
	flight.weather_gust = weather.gust
	flight.icing = weather.icing
	noise.set_weather(weather.rain, weather.snow, weather.wind)
	var z = raid.zone
	if z != null:
		flight.area = z.bounds
		flight.play_limit = z.play_limit
		var cfg: Dictionary = AircraftDB.section("zones").get(String(raid.conditions.get("zone", "")), {})
		flight.ceiling_y = float(cfg.get("ceiling_msl", INF))
		flight.ceiling_agl = float(cfg.get("ceiling_agl", INF))
		if z.get("terrain") != null and z.terrain.has_method("height_at"):
			flight.height_sampler = z.terrain.height_at

## How far the aircraft is heard right now, metres. See AircraftNoise.
func engine_noise() -> float:
	return noise.radius

func _world_tick(dt: float) -> void:
	_env_t -= dt
	if _env_t <= 0.0:
		_env_t = 1.0
		_sync_environment()
	noise.tick(dt)
	_warning_tone(dt)

## The cockpit's warning horn: a repeating tone for whoever sits inside while something needs
## the pilot now (severe damage, a failed engine, the last of the fuel, ice on the rotor).
func _warning_tone(dt: float) -> void:
	if occupants.is_empty() or not is_inside_tree():
		return
	_warn_t -= dt
	if _warn_t > 0.0:
		return
	var urgent := state.stage() >= 3 or state.engine_failed or (flight.engine_on and state.fuel_frac() < 0.06) or doomed
	var caution := weather.icing > 0.05 or (flight.engine_on and state.fuel_frac() < 0.15)
	if not urgent and not caution:
		return
	_warn_t = float(def.damage.get("warning_interval_s", 2.4)) * (0.5 if urgent else 1.0)
	for who in occupants.values():
		if who is Player and not (who as Player).dead:
			Sfx.play("extract_beep" if urgent else "relay_click", -12.0 if urgent else -16.0)
			return

## Who the noise belongs to: the pilot when there is one, so hostile ears treat it as theirs.
func noise_source() -> Node:
	var p := pilot()
	return p if p != null else self

func _noise_source() -> Node:
	return noise_source()

## Spinning blades are checked against the world with a few rays in the rotor plane.
func _rotor_check() -> void:
	_rotor_t += 1
	if flight.rpm < 0.25 or _rotor_t % 2 != 0:
		return
	var hub := global_transform * AircraftDB.vec(def.model.anchors.rotor_hub)
	var radius := float(def.body.rotor_radius) * 0.96
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [get_rid()]
	var hit_any := false
	for i in 6:
		var a := float(i) / 6.0 * TAU + float(_rotor_t) * 0.37
		var dir := global_basis * Vector3(cos(a), 0.0, sin(a))
		var q := PhysicsRayQueryParameters3D.create(hub + dir * 0.6, hub + dir * radius, WORLD_MASK, skip)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			hit_any = true
			model.hit_spark(hit.position, -dir)
			break
	if hit_any:
		_rotor_hits += 1
		var dmg := float(def.damage.get("rotor_strike", 220.0)) * flight.rpm
		flight.rpm *= 0.72
		Sfx.play_at("impact_metal", hub, 6.0, 120.0)
		Stimuli.emit(hub, 120.0, "impact", _noise_source())
		_take(dmg, "rotor strike")
		if _rotor_hits >= 3 and not wrecked:
			last_impact = maxf(last_impact, speed_mps())
			destroy("rotor strike")
	else:
		_rotor_hits = maxi(0, _rotor_hits - 1) if _rotor_t % 60 == 0 else _rotor_hits

## Collisions are speed changes the rotor and the air could not make in one tick. Touchdowns
## are judged on how fast the skids met the ground.
func _feel_impacts(dt: float) -> void:
	var expected := Vector3.DOWN * 9.8 * dt + global_basis.y * flight.thrust_n / mass * dt
	var change := linear_velocity - _last_velocity - expected
	var before := _last_velocity
	_last_velocity = linear_velocity
	if _age < SETTLE_GRACE:
		_was_grounded = grounded()
		return
	var now_grounded := grounded()
	if now_grounded and not _was_grounded:
		# The touchdown is judged by itself; its jolt is not also a collision.
		_was_grounded = true
		_blow = Vector3.ZERO
		_touchdown(before)
		return
	if not now_grounded:
		_airborne_vel = linear_velocity
	_was_grounded = now_grounded
	if change.length() > 2.0:
		_blow += change
		return
	if _blow == Vector3.ZERO:
		return
	var hard := _blow.length()
	_blow = Vector3.ZERO
	var d: Dictionary = def.damage
	if hard <= float(d.impact_threshold):
		return
	last_impact = maxf(last_impact * 0.5, hard)
	Sfx.play_at("impact_metal", global_position + Vector3.UP, 4.0, 80.0)
	Stimuli.emit(global_position, 90.0, "impact", _noise_source())
	_take((hard - float(d.impact_threshold)) * float(d.impact_per_mps), "impact")
	_hurt_occupants(hard)

## How the skids met the ground. Returns the verdict for tests and the HUD.
func _touchdown(v: Vector3) -> String:
	var l: Dictionary = def.landing
	var vs := maxf(0.0, -v.y)
	var hs := Vector2(v.x, v.z).length()
	var tilt := rad_to_deg(acos(clampf(global_basis.y.y, -1.0, 1.0)))
	var verdict := "smooth"
	var dmg := 0.0
	if vs > float(l.crash_vspeed) or hs > float(l.crash_speed):
		verdict = "crash"
		dmg = pow(maxf(vs, hs * 0.6), 2.0) * 9.0
	elif vs > float(l.hard_vspeed):
		verdict = "heavy"
		dmg = pow(vs - float(l.safe_vspeed), 2.0) * 6.0
	elif vs > float(l.safe_vspeed) or hs > float(l.safe_speed):
		verdict = "hard"
		dmg = maxf(vs - float(l.safe_vspeed), 0.0) * 25.0 + maxf(hs - float(l.safe_speed), 0.0) * 12.0
	if tilt > float(l.get("max_slope_deg", 14.0)) + 12.0:
		verdict = "rollover" if verdict != "crash" else verdict
		dmg += 160.0
	last_landing = verdict
	if verdict != "smooth":
		var impact := maxf(vs, hs * 0.5)
		last_impact = maxf(last_impact * 0.5, impact)
		Sfx.play_at("impact_metal", global_position + Vector3.UP * 0.4, 2.0 + minf(vs, 10.0), 60.0 + vs * 8.0)
		_take(dmg, "landing")
		if verdict in ["heavy", "crash"]:
			_hurt_occupants(impact)
	if doomed:
		last_impact = maxf(last_impact, maxf(vs, hs * 0.6))
		destroy("crash")
	return verdict

func _hurt_occupants(impact: float) -> void:
	var l: Dictionary = def.landing
	if impact <= float(l.hard_vspeed):
		return
	for who in occupants.values():
		if who is Player:
			var info := DamageInfo.new()
			info.kind = DamageInfo.Kind.ENVIRONMENT
			info.amount = (impact - float(l.hard_vspeed)) * float(l.get("hurt_per_mps", 7.0)) * 0.6
			info.point = (who as Player).global_position + Vector3.UP
			(who as Player).apply_damage(info)

# ------------------------------------------------------------------ physics

func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	_contacts = s.get_contact_count()

func _physics_process(dt: float) -> void:
	_age += dt
	if wrecked:
		_wreck_tick(dt)
		return
	if not _flare_timers.is_empty():
		_tick_flares(dt)
	if has_meta("operation"):
		_world_tick(dt)
		_rotor_check()
		return
	if ai_pilot != null:
		ai_pilot.think(dt)
	# Doors swing shut whether or not the airframe is awake.
	for id: String in swinging.keys():
		swinging[id] -= dt
		if swinging[id] <= 0.0:
			swinging.erase(id)
	var idle := sleeping and pilot_input == null and not flight.engine_on and flight.rpm <= 0.0
	if idle:
		_last_velocity = Vector3.ZERO
		return
	flight.step(dt, pilot_input)
	weapons.tick(dt, pilot_input)
	_feel_impacts(dt)
	_rotor_check()
	_world_tick(dt)
	if doomed:
		_doomed_t += dt
		# Out of control: the tail spins it and nothing answers.
		apply_torque(global_basis * Vector3(0.0, 2.4, 0.0) * inertia.y)
		if _doomed_t > 12.0:
			last_impact = maxf(last_impact, speed_mps())
			destroy("crash")
	if state.lifecycle != _lifecycle_seen:
		lifecycle_changed.emit(_lifecycle_seen, state.lifecycle)
		_lifecycle_seen = state.lifecycle
	if pilot_input != null or flight.engine_on or flight.rpm > 0.0 or linear_velocity.length() > 0.08 or angular_velocity.length() > 0.08:
		_still = 0.0
		return
	_still += dt
	if _still >= 1.0:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		sleeping = true

func _wreck_tick(dt: float) -> void:
	_burn_t = maxf(0.0, _burn_t - dt)
	model.burn(_burn_t / float(def.damage.get("burn_out_s", 7.0)))
	if linear_velocity.length() < 0.05 and angular_velocity.length() < 0.05 and _age > 2.0 and not freeze:
		_still += dt
		if _still > 2.0:
			freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
			freeze = true

# ------------------------------------------------------------------ persistence

func to_dict() -> Dictionary:
	return {"type": type_id, "state": state.to_dict(), "cargo": cargo.to_dict(), "faction": faction}

func from_dict(d: Dictionary) -> void:
	state.from_dict(d.get("state", {}))
	var saved := InvGrid.from_dict(d.get("cargo", {}))
	cargo.clear()
	for e in saved.entries:
		cargo.place(e.stack, e.pos, e.rot)
	faction = String(d.get("faction", faction))
	set_cargo_mass(cargo.total_weight())
	if state.destroyed():
		wrecked = true
		model.set_wrecked(true)
	refresh()

# ------------------------------------------------------------------ collision

func _add_hull(h: Dictionary) -> void:
	var cs := CollisionShape3D.new()
	match String(h.type):
		"box":
			var b := BoxShape3D.new()
			b.size = AircraftDB.vec(h.size)
			cs.shape = b
			cs.position = AircraftDB.vec(h.center)
		"capsule":
			var a := AircraftDB.vec(h.from)
			var b2 := AircraftDB.vec(h.to)
			var c := CapsuleShape3D.new()
			c.radius = float(h.radius)
			c.height = a.distance_to(b2) + c.radius * 2.0
			cs.shape = c
			cs.position = (a + b2) * 0.5
			var axis := (b2 - a).normalized()
			cs.basis = Basis(Quaternion(Vector3.UP, axis))
		"ellipsoid":
			var r := AircraftDB.vec(h.radii)
			var pts := PackedVector3Array()
			for i in 9:
				var lat := lerpf(-PI * 0.5, PI * 0.5, i / 8.0)
				for j in 12:
					var lon := j / 12.0 * TAU
					pts.append(Vector3(cos(lat) * cos(lon) * r.x, sin(lat) * r.y, cos(lat) * sin(lon) * r.z))
			var shape := ConvexPolygonShape3D.new()
			shape.points = pts
			cs.shape = shape
			cs.position = AircraftDB.vec(h.center)
	add_child(cs)

class_name Vehicle
extends RigidBody3D
## A vehicle built from a VehicleDB definition: collision, mass, the parked state, what is
## open, who is aboard and how they get out. VehicleDrive solves the movement and
## VehicleModel draws it. The origin is on the ground between the wheels at rest; the nose
## points to -Z.

const WORLD_MASK := 1 | (1 << 6)
## Fastest a driver can step out at or change seats. Above this the door stays shut.
const EXIT_KMH := 8.0
## Seconds a vehicle with nobody in it must lie still before its physics sleeps.
const SETTLE_SECONDS := 1.0
## How long a door stays swung while someone climbs through it.
const SWING_SECONDS := 0.55
## Impacts above this height in vehicle space are on the glass.
const GLASS_Y := 1.3

var type_id := ""
var def: Dictionary = {}
var drive: VehicleDrive
var access := VehicleAccess.new()
## Components, fuel, battery, temperature and wear.
var state: VehicleState
## What is stowed in the back. Its weight is on the car.
var cargo: InvGrid
var model: VehicleModel
## Null while nobody is driving: the vehicle then holds itself on the parking brake.
var input: VehicleInput = null
var cargo_mass := 0.0
var lights_on := false
## Opening id -> true while it stands open.
var open: Dictionary = {}
## Opening id -> seconds left of a door swinging for someone passing through.
var swinging: Dictionary = {}
var occupant: Node3D = null
## Each seat has one owner. Legacy occupant references prefer the driver.
var occupants := {}

func sit(who: Player, id: String) -> bool:
	if seat(id).is_empty() or occupants.has(id) or who in occupants.values():
		return false
	occupants[id] = who
	if id=="driver":
		input = VehicleInput.new()
	occupant = occupants.get("driver",who)
	return true

func stand(who: Player) -> void:
	var id = occupants.find_key(who)
	if id==null:
		return
	occupants.erase(id)
	if id=="driver":
		input = null
	occupant = null if occupants.is_empty() else occupants.get("driver",occupants.values()[0])
var _still := 0.0
var _points: Array = []
## Rain on the road, 0..1, and the cabin's own air.
var _rain := 0.0
var cabin_c := 16.0
var _env_t := 0.0
var _noise_t := 0.0
var ram_kills := 0
var _wildlife_contacts := {}
var _last_velocity := Vector3.ZERO
## Speed change of the collision being taken, summed while it lasts.
var _blow := Vector3.ZERO

static func create(id: String) -> Vehicle:
	var d := VehicleDB.get_def(id)
	if d.is_empty():
		push_error("No vehicle '%s'" % id)
		return null
	var bad := VehicleDB.problems(d)
	if not bad.is_empty():
		push_error("Vehicle '%s' cannot be built: %s" % [id, ", ".join(bad)])
		return null
	var v := Vehicle.new()
	v.type_id = id
	v.def = d
	v.name = id.to_pascal_case()
	v._build()
	return v

func _build() -> void:
	add_to_group("vehicles")
	collision_layer = 1
	collision_mask = WORLD_MASK
	continuous_cd = true
	can_sleep = true
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	# Air resistance is the drive's job; the engine's default damping would hide it.
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.15
	var mat := PhysicsMaterial.new()
	mat.friction = 0.45
	mat.bounce = 0.0
	physics_material_override = mat
	set_meta("surface", "metal")
	state = VehicleState.new(def)
	cargo = InvGrid.new(int(def.cargo.grid[0]), int(def.cargo.grid[1]))
	cargo.allow_bulky = true
	cargo.max_weight = float(def.cargo.max_kg)
	cargo.changed.connect(func(): set_cargo_mass(cargo.total_weight()))
	_apply_mass()
	for hull: Dictionary in def.hull:
		_add_hull(hull.profile, float(hull.half_width))
	drive = VehicleDrive.new(self)
	model = VehicleModel.new()
	add_child(model)
	model.setup(self)
	for spec: Dictionary in def.interactions:
		var point := VehicleInteractPoint.new()
		add_child(point)
		point.setup(self, spec)
		_points.append(point)
	for spec: Dictionary in def.slots:
		var part := VehiclePartPoint.new()
		add_child(part)
		part.setup(self, spec)
		_points.append(part)
	refresh()

## Call after changing parts or openings from outside: points move and the car re-settles.
func refresh() -> void:
	for p in _points:
		p.refresh()
	cargo.max_weight = float(def.cargo.max_kg) + state.mod_add("cargo_kg_add")
	_apply_mass()
	wake()

func set_cargo_mass(kg: float) -> void:
	cargo_mass = maxf(0.0, kg)
	_apply_mass()
	wake()

func _apply_mass() -> void:
	var base: float = float(def.mass) + (state.mod_mass() if state != null else 0.0)
	mass = base + cargo_mass
	center_of_mass = (_vec(def.center_of_mass) * base + _vec(def.cargo_center) * cargo_mass) / mass

func wake() -> void:
	_still = 0.0
	sleeping = false

## Forward speed in m/s; negative when rolling backwards.
func forward_speed() -> float:
	return linear_velocity.dot(-global_basis.z)

func speed_kmh() -> float:
	return linear_velocity.length() * 3.6

func is_overturned() -> bool:
	return global_basis.y.y < 0.3

## On its side or roof: nobody gets in or works on it until it is righted.
func is_tipped() -> bool:
	return global_basis.y.y < 0.5

## Hung up with half its wheels in the air.
func is_stuck() -> bool:
	return not is_tipped() and speed_kmh() < 2.0 and drive.grounded_count() <= 2

# ------------------------------------------------------------------ openings

func is_open(id: String) -> bool:
	return open.get(id, false) or not can_shut(id)

## False for a door that is gone or broken off its latch.
func can_shut(id: String) -> bool:
	var part := state.slot_for("door", "door", id)
	return part == "" or state.condition(part) > 0.0

## No glass left in the door's window.
func window_gone(id: String) -> bool:
	var part := state.slot_for("window", "door", id)
	return part != "" and state.condition(part) <= 0.0

func set_open(id: String, on: bool) -> void:
	if is_open(id) == on:
		return
	open[id] = on
	_door_sound()
	refresh()

## A door opening and shutting again as someone goes through it.
func swing(id: String) -> void:
	open.erase(id)
	swinging[id] = SWING_SECONDS
	_door_sound()

func shows_open(id: String) -> bool:
	return is_open(id) or swinging.get(id, 0.0) > 0.0

func _door_sound() -> void:
	if is_inside_tree():
		Sfx.play_at("door_open", global_transform * Vector3(0, 1.0, 0), -8.0, 25.0)

func _process(dt: float) -> void:
	for id: String in swinging.keys():
		swinging[id] -= dt
		if swinging[id] <= 0.0:
			swinging.erase(id)

# ------------------------------------------------------------------ cargo

func open_cargo(anchor: Node3D) -> void:
	if speed_kmh() <= EXIT_KMH and Game.raid != null and Game.raid.inventory_ui != null:
		Game.raid.inventory_ui.open_grid(cargo, "%s cargo" % def.name, anchor)

# ------------------------------------------------------------------ damage

## A projectile that struck the body.
func apply_ballistic(info: DamageInfo) -> void:
	if has_meta("event_faction") and get_parent() is Raid:
		get_parent().provoke_redline(info.source,self)
	var local := to_local(info.point)
	# Judged before the hit: the round that breaks a pane is stopped by it.
	_through_glass(local, info)
	state.hit(local, info.amount)
	refresh()

## A round that lands on a window with no glass in it carries on into the cabin.
func _through_glass(local: Vector3, info: DamageInfo) -> void:
	if not occupant is Player or local.y < GLASS_Y:
		return
	var p := occupant as Player
	var eye := seat_eye(p.seat_id)
	if absf(local.z - eye.z) > 0.7 or signf(local.x) != signf(eye.x):
		return
	var door := String(seat(p.seat_id).door)
	if not window_gone(door):
		return
	var through := DamageInfo.ballistic(info.amount * 0.7 * state.mod_mult("glass_leak_mult"), info.penetration, info.point, info.direction, info.source, info.weapon_id)
	if through.amount > 0.0:
		through.zone = "torso"
		p.apply_damage(through)

## Whether `seat_id` has an opening to shoot through: a seat that is not the driver's, with
## its window out or its door open.
func firing_blocker(seat_id: String) -> String:
	if seat_id == "driver" or seat(seat_id).is_empty():
		return "Hands on the wheel"
	if occupant == null:
		return "Nobody aboard"
	var door := String(seat(seat_id).door)
	if window_gone(door) or is_open(door):
		return ""
	return "Nothing to shoot through"

# ------------------------------------------------------------------ the world around it

## Weather as the raid has it. Rain only slicks the road past a minimum.
func set_weather(rain: float, ambient_c: float) -> void:
	_rain = clampf(rain, 0.0, 1.0) if rain >= float(VehicleDB.data().world.rain_min) else 0.0
	state.ambient_c = ambient_c

func rain_level() -> float:
	return _rain

func _sync_environment() -> void:
	var raid = Game.raid
	if raid != null and raid.thermal != null:
		set_weather(raid.thermal.state.rain, raid.thermal.state.ambient_c)

## How shut in the cabin is, 0..1: the shell's best, less for each open door and each missing pane.
func cabin_seal() -> float:
	var c: Dictionary = VehicleDB.data().world.cabin
	var seal := float(c.sealed_shelter)
	var doors := 0
	var glass := 0
	for id: String in (def.model.openings as Dictionary).keys():
		if String(id).begins_with("door") and is_open(id):
			doors += 1
		if String(id).begins_with("door") and window_gone(id):
			glass += 1
	seal -= doors * float(c.open_door_penalty) + glass * float(c.broken_window_penalty) * state.mod_mult("glass_leak_mult")
	return clampf(seal, 0.0, float(c.sealed_shelter))

## The weather a person in the cabin feels: the shell keeps off rain and wind and holds a
## warmer or cooler air of its own.
func apply_cabin(env: ThermalSample) -> void:
	var s := cabin_seal()
	env.rain *= 1.0 - s
	env.snow *= 1.0 - s
	env.wind *= 1.0 - s
	env.shelter = maxf(env.shelter, s)
	env.air_c = lerpf(env.air_c, cabin_c, s)
	env.ground_c = lerpf(env.ground_c, cabin_c, s)

func _cabin_tick(dt: float) -> void:
	var c: Dictionary = VehicleDB.data().world.cabin
	var target := state.ambient_c
	if drive.engine_running:
		target += float(c.warm_c)
	cabin_c = Thermal.relax(cabin_c, target, lerpf(900.0, 90.0, 1.0 - cabin_seal()), dt)

## Radius at which the running engine is heard now.
func engine_noise() -> float:
	if not drive.engine_running:
		return 0.0
	var n: Dictionary = VehicleDB.data().world.noise
	var load_frac := clampf(speed_kmh() / float(def.max_speed_kmh), 0.0, 1.0)
	var r := lerpf(float(n.idle), float(n.drive), clampf(speed_kmh() / 20.0, 0.0, 1.0))
	r = lerpf(r, float(n.flat_out), load_frac * load_frac)
	# A tired engine is louder.
	return r * lerpf(1.4, 1.0, state.factor("engine"))

func honk() -> void:
	if not state.powered() or not is_inside_tree():
		return
	Stimuli.emit(global_position, float(VehicleDB.data().world.noise.horn), "horn", occupant)

func _world_tick(dt: float) -> void:
	_env_t -= dt
	if _env_t <= 0.0:
		_env_t = 1.0
		_sync_environment()
	_cabin_tick(dt)
	if drive.engine_running:
		_noise_t -= dt
		if _noise_t <= 0.0:
			_noise_t = float(VehicleDB.data().world.noise.interval)
			Stimuli.emit(global_position, engine_noise(), "engine", occupant)

## A living animal can survive a glancing impact. Count each pass once.
func _ram() -> void:
	var r: Dictionary = VehicleDB.data().world.ram
	var heading := linear_velocity
	heading.y = 0.0
	var kmh := heading.length() * 3.6
	if kmh < float(r.min_kmh):
		_wildlife_contacts.clear()
		return
	heading = heading.normalized()
	var half_len := float(def.body.length) * 0.5
	var half_w := float(def.body.width) * 0.5 + float(r.width) * 0.5
	var origin := global_position
	var touched := {}
	var bodies := get_tree().get_nodes_in_group("infected")
	bodies.append_array(get_tree().get_nodes_in_group("wildlife"))
	for e: Node in bodies:
		var animal := e.is_in_group("wildlife")
		if animal and e.dead:
			continue
		if not animal and (not e is Infected or e.state == Infected.S.DEAD):
			continue
		var rel: Vector3 = e.global_position - origin
		if absf(rel.y) > 1.6:
			continue
		var ahead := rel.dot(heading)
		if ahead < -0.3 or ahead > half_len + float(r.reach):
			continue
		var side := (rel - heading * ahead)
		side.y = 0.0
		if side.length() > half_w:
			continue
		if animal:
			var key := e.get_instance_id()
			if _wildlife_contacts.has(key):
				touched[key] = true
				continue
			var q := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * .65, e.eye_pos(), WORLD_MASK, [get_rid()])
			if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				continue
			touched[key] = true
		_run_down(e, kmh, heading, r)
	_wildlife_contacts = touched

func _run_down(actor: CharacterBody3D, kmh: float, heading: Vector3, r: Dictionary) -> void:
	# A drifter can return its proxy to the pool during death.
	var point := actor.global_position + Vector3.UP
	var heavy: bool = actor is Infected and actor.sense_signature().get("heavy", false)
	var force_mult := state.mod_mult("ram_mult")
	var amount := (kmh - float(r.min_kmh) + 4.0) * float(r.damage_per_kmh) * force_mult
	var info := DamageInfo.melee(amount, point, heading, occupant, 0.0, 0.0)
	info.zone = "torso"
	# The ragdoll inherits velocity when die() starts the simulation.
	actor.velocity = heading * minf(kmh * float(r.knock_per_kmh) * force_mult, 10.0)
	if actor is Infected:
		if actor.raid_ref == null:
			info.source = null
		actor.die(info)
		ram_kills += 1
	else:
		info.kind = DamageInfo.Kind.ENVIRONMENT
		actor.apply_damage(info)
	var d: Dictionary = def.damage
	state.impact("front", float(d.impact_threshold) + kmh * float(r.self_per_kmh) * state.mod_mult("ram_self_mult") / float(d.impact_per_mps))
	linear_velocity *= float(r.slow) * (0.9 if heavy else 1.0)
	refresh()
	if is_inside_tree():
		Sfx.play_at("impact_flesh", point, 2.0, 30.0)
		Stimuli.emit(global_position, float(VehicleDB.data().world.noise.crash), "impact", occupant)

## A blow from an infected at the car. The shell takes it; whoever sits behind an open door or
## an empty window frame on that side takes part of it.
func take_melee(info: DamageInfo, attacker: Node3D) -> void:
	var cfg: Dictionary = VehicleDB.data().world.claw
	# The blow lands on the shell on the attacker's side, level with the door.
	var local := to_local(attacker.global_position)
	local.x = signf(local.x) * 0.82
	local.z = clampf(local.z, -float(def.body.length) * 0.5, float(def.body.length) * 0.5)
	local.y = 0.9
	var amount := info.amount * float(cfg.damage_mult) * state.mod_mult("claw_mult")
	state.hit(local, amount)
	refresh()
	if not occupant is Player:
		return
	var p := occupant as Player
	var eye := seat_eye(p.seat_id)
	if signf(local.x) != signf(eye.x) or absf(local.z - eye.z) > 1.0:
		return
	var door := String(seat(p.seat_id).door)
	var share := 0.0
	if is_open(door):
		share = 1.0
	elif window_gone(door):
		share = float(cfg.glass_leak) * state.mod_mult("glass_leak_mult")
	if share > 0.0:
		var through := DamageInfo.melee(info.amount * share, p.global_position + Vector3.UP, info.direction, info.source, info.bleed_chance, info.exposure)
		through.zone = "torso"
		p.apply_damage(through)

## Which face a push of `change` (vehicle space) came from.
static func impact_zone(change: Vector3) -> String:
	var a := change.abs()
	if a.y > a.x and a.y > a.z:
		return "bottom" if change.y > 0.0 else "top"
	if a.x > a.z:
		return "left" if change.x > 0.0 else "right"
	return "front" if change.z > 0.0 else "rear"

## A collision is a speed change no tyre or spring could make in one tick.
func _feel_impacts(dt: float) -> void:
	var change := linear_velocity - _last_velocity - Vector3.DOWN * VehicleDrive.GRAVITY * gravity_scale * dt
	_last_velocity = linear_velocity
	if change.length() > 0.9:
		_blow += change
		return
	if _blow == Vector3.ZERO:
		return
	var hard := _blow.length()
	var zone := impact_zone(global_basis.inverse() * _blow)
	_blow = Vector3.ZERO
	var d: Dictionary = def.damage
	if hard <= float(d.impact_threshold):
		return
	state.impact(zone, hard)
	refresh()
	if is_inside_tree():
		Sfx.play_at("impact_metal", global_position + Vector3.UP, 2.0, 60.0)
	if occupant is Player and hard > float(d.hurt_threshold):
		_hurt_occupant(zone, (hard - float(d.hurt_threshold)) * float(d.hurt_per_mps))

## A broken door or a bent shell lets more of a crash through.
func _hurt_occupant(zone: String, amount: float) -> void:
	var p := occupant as Player
	var side := String(seat(p.seat_id).door)
	if zone in ["left", "right"]:
		var door := state.slot_for("door", "door", side)
		amount *= 2.0 - (state.factor(door) if door != "" else 1.0)
	amount *= 2.0 - state.factor("chassis")
	var info := DamageInfo.new()
	info.kind = DamageInfo.Kind.ENVIRONMENT
	info.amount = amount
	info.point = p.global_position + Vector3.UP
	p.apply_damage(info)

# ------------------------------------------------------------------ recovery

## Why `p` cannot right the vehicle. Empty means they can.
func recovery_blocker(p: Player) -> String:
	var r: Dictionary = VehicleDB.data().recovery
	if not is_tipped() and not is_stuck():
		return "It does not need recovering"
	if occupant != null:
		return "Not while someone is aboard"
	if speed_kmh() > float(r.max_kmh) or angular_velocity.length() > 0.5:
		return "Wait for it to stop moving"
	if p.loadout.count_item(r.tool) <= 0:
		return "Needs a %s" % ItemDB.display_name(r.tool).to_lower()
	return "" if find_recovery_pose() != null else "No room to right it here"

## A level resting place at or beside where it lies, reachable without passing through
## anything. Null when there is none.
func find_recovery_pose() -> Variant:
	var heading := -global_basis.z
	heading.y = 0.0
	# Standing on its nose or tail, the roof or floor still says which way it points.
	if heading.length() < 0.3:
		heading = global_basis.y
		heading.y = 0.0
	var facing := Basis.looking_at(heading.normalized(), Vector3.UP)
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [get_rid()]
	var from := global_transform * center_of_mass + Vector3.UP * 0.2
	for offset: Vector3 in [Vector3.ZERO, Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.5), Vector3(0, 0, -1.5)]:
		var at: Vector3 = global_position + facing * offset
		var heights: Array[float] = []
		for w in drive.wheels:
			var spot: Vector3 = at + facing * Vector3(w.mount.x, 0.0, w.mount.z)
			var down := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 2.0, spot + Vector3.DOWN * 4.0, WORLD_MASK, skip)
			var ground := space.intersect_ray(down)
			if not ground.is_empty():
				heights.append(ground.position.y)
		# Not onto an edge or a slope too steep to stand on.
		if heights.size() < 4 or heights.max() - heights.min() > 0.8:
			continue
		var pose := Transform3D(facing, Vector3(at.x, heights.max() + 0.08, at.z))
		var sight := PhysicsRayQueryParameters3D.create(from, pose * Vector3(0, 1.0, 0), WORLD_MASK, skip)
		if space.intersect_ray(sight).is_empty() and _room_at(pose, skip):
			return pose
	return null

func _room_at(pose: Transform3D, skip: Array[RID]) -> bool:
	var space := get_world_3d().direct_space_state
	for cs in get_children():
		if not cs is CollisionShape3D:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cs.shape
		q.transform = pose * cs.transform
		q.collision_mask = WORLD_MASK | (1 << 1) | (1 << 2)
		q.exclude = skip
		if not space.intersect_shape(q, 1).is_empty():
			return false
	return true

func recover() -> bool:
	var pose = find_recovery_pose()
	if pose == null:
		return false
	global_transform = pose
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	# Being set down is not a crash.
	_last_velocity = Vector3.ZERO
	_blow = Vector3.ZERO
	reset_physics_interpolation()
	refresh()
	return true

## Aimed at the body itself, the vehicle only offers to be righted.
func get_prompt(p: Player) -> String:
	if p.vehicle != null or not (is_tipped() or is_stuck()):
		return ""
	var why := recovery_blocker(p)
	var what := "Right the vehicle" if is_tipped() else "Winch the vehicle free"
	return what if why == "" else "%s: %s" % [what, why.to_lower()]

func get_interact_time(p: Player) -> float:
	return float(VehicleDB.data().recovery.seconds) * p.character.mod("service_time_mult") if recovery_blocker(p) == "" else 0.0

func on_hold_start(p: Player) -> void:
	Stimuli.emit(global_position, float(VehicleDB.data().recovery.noise), "interaction", p)
	Sfx.play_at("impact_metal", global_position, -4.0, 30.0)

func interact(p: Player) -> void:
	if recovery_blocker(p) == "":
		recover()
		Stimuli.emit(global_position, float(VehicleDB.data().recovery.noise), "slam", p)

# ------------------------------------------------------------------ persistence

## Everything about this vehicle a save keeps.
func to_dict() -> Dictionary:
	return {"type": type_id, "state": state.to_dict(), "access": access.to_dict(), "cargo": cargo.to_dict()}

func from_dict(d: Dictionary) -> void:
	state.from_dict(d.get("state", {}))
	access.from_dict(d.get("access", {}))
	var saved := InvGrid.from_dict(d.get("cargo", {}))
	cargo.clear()
	for e in saved.entries:
		cargo.place(e.stack, e.pos, e.rot)
	set_cargo_mass(cargo.total_weight())
	refresh()

# ------------------------------------------------------------------ seats

func seat_ids() -> Array:
	return (def.seats as Array).map(func(s): return String(s.id))

func seat(id: String) -> Dictionary:
	for s: Dictionary in def.seats:
		if s.id == id:
			return s
	return {}

## The occupant's eye, in vehicle space.
func seat_eye(id: String) -> Vector3:
	return _vec(seat(id).eye)

## Somewhere to stand after leaving seat `id`: its own door first, then the other side,
## the back and the front. Null when every way out is blocked.
func find_exit(id: String, who: CollisionObject3D = null) -> Variant:
	var s := seat(id)
	var own := _vec(s.exit)
	var half: float = float(def.body.length) * 0.5
	var candidates: Array[Vector3] = [
		own, own + Vector3(0, 0, 0.7), own - Vector3(0, 0, 0.7),
		Vector3(-own.x, 0.0, own.z),
		Vector3(0.0, 0.0, half + 0.8), Vector3(0.0, 0.0, -half - 0.8),
	]
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [get_rid()]
	if who != null:
		skip.append(who.get_rid())
	var body_shape := CapsuleShape3D.new()
	body_shape.radius = 0.32
	body_shape.height = 1.75
	var fit := PhysicsShapeQueryParameters3D.new()
	fit.shape = body_shape
	fit.collision_mask = 1 | (1 << 2) | (1 << 6)
	if who != null:
		fit.exclude = [who.get_rid()]
	# Offsets turn with the car's heading only, so a car on its side still lets you out level.
	var turn := Basis(Vector3.UP, atan2(global_basis.z.x, global_basis.z.z))
	var inside := global_transform * Vector3(0.0, 1.35, float(s.eye[2]))
	for local in candidates:
		var at: Vector3 = global_position + turn * local
		var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.6, at + Vector3.DOWN * 2.5, WORLD_MASK, skip)
		var ground := space.intersect_ray(down)
		if ground.is_empty():
			continue
		var feet: Vector3 = ground.position
		fit.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 0.95)
		if not space.intersect_shape(fit, 1).is_empty():
			continue
		# Nothing solid between the cabin and there, so nobody steps through a wall.
		var sight := PhysicsRayQueryParameters3D.create(inside, feet + Vector3.UP * 1.0, WORLD_MASK, skip)
		if not space.intersect_ray(sight).is_empty():
			continue
		if WaterBody.submersion(get_tree(), feet) > 1.1:
			continue
		return feet
	return null

# ------------------------------------------------------------------ physics

func _physics_process(dt: float) -> void:
	if has_meta("operation"):
		return
	# Leaks and lamps carry on while it stands asleep.
	var idle := sleeping and input == null
	drive.step_state(dt)
	if idle:
		_last_velocity = Vector3.ZERO
		_cabin_tick(dt)
		return
	_feel_impacts(dt)
	_ram()
	drive.step(dt, input)
	if input != null or linear_velocity.length() > 0.08 or angular_velocity.length() > 0.08:
		_still = 0.0
		return
	_still += dt
	if _still >= SETTLE_SECONDS:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		sleeping = true

static func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

## A prism across the width from a side profile of [z, y] points.
func _add_hull(profile: Array, half_w: float) -> void:
	var points := PackedVector3Array()
	for p: Array in profile:
		points.append(Vector3(-half_w, p[1], p[0]))
		points.append(Vector3(half_w, p[1], p[0]))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var cs := CollisionShape3D.new()
	cs.shape = shape
	add_child(cs)

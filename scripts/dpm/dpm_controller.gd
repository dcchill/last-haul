class_name DPMController
extends RefCounted
## One continuous physical simulation. Actions change which forces apply and the shape
## of the capsule. They inherit the body's velocity and hand it on when they end.

const Stance := DPMState.Stance
const Action := DPMState.Action

var body: Player
var cfg: DPMConfig
var state := DPMState.new()
var mods := DPMCondition.new()
var balance := DPMBalance.new()
var weapon := DPMWeapon.new()
var env: DPMEnv
var surfaces: DPMSurfaceLibrary
## Optional zone contact. X is speed, Y is grip, Z is exertion.
var ground_query: Callable
var contact := Vector3.ONE

var _coyote := 0.0
var _jump_buffer := 0.0
var _prone := false
var _belly := false
var _notice_cd := 0.0
var _slide_noise := 0.0
var _stroke_t := 0.0
var _rise_done := false
var _route_land := Vector3.ZERO
var _route_top := 0.0
var _route_exit := Vector3.ZERO
var _stuck := 0
var _ladder_route: Array[Vector3] = []
## Distance left to carry the body level onto a stair tread.
var _step_carry := 0.0

func _init(b: Player, c: DPMConfig = null) -> void:
	body = b
	cfg = c if c != null else DPMConfig.shared()
	surfaces = DPMSurfaceLibrary.shared()
	env = DPMEnv.new(b, cfg)
	state.surface = surfaces.lookup("concrete")
	state.height = cfg.stand_height
	state.eye = cfg.eye_stand

## Advances the simulation one physics tick.
func step(dt: float, i: DPMIntent) -> void:
	var s := state
	s.tick += 1
	s.camera_yaw = i.yaw
	s.camera_pitch = i.pitch
	s.travel_facing = body.face_travel() and not i.aiming
	_notice_cd = maxf(0.0, _notice_cd - dt)
	mods.evaluate(body, cfg)
	var v0 := body.velocity
	if s.action == Action.VAULT or s.action == Action.MANTLE:
		s.water_depth = WaterBody.submersion(body.get_tree(), body.global_position)
		_step_route(dt,i)
	else:
		_update_water()
		if s.swimming:
			_step_swim(dt, i)
		else:
			_step_free(dt, i)
	s.velocity = body.velocity
	s.acceleration = (body.velocity - v0) / dt
	_update_rotation(dt, i)
	balance.update(s, mods, cfg, dt)
	s.eye = move_toward(s.eye, _eye_for(s.height), cfg.eye_rate * dt)
	i.consume_edges()

# ------------------------------------------------------------------ free movement

func _step_free(dt: float, i: DPMIntent) -> void:
	var s := state
	var on_floor := body.is_on_floor() or _step_carry > 0.0
	s.grounded = on_floor
	if on_floor:
		if body.is_on_floor():
			s.ground_normal = body.get_floor_normal()
			s.slope_deg = rad_to_deg(acos(clampf(s.ground_normal.y, -1.0, 1.0)))
		_coyote = cfg.coyote_time
		if s.tick % cfg.surface_sample_ticks == 0:
			if ground_query.is_valid():
				contact = ground_query.call(body.global_position)
			s.surface = surfaces.lookup("water" if s.water_depth > 0.12 else env.surface_id(body.global_position))
	else:
		_coyote = maxf(0.0, _coyote - dt)
	_jump_buffer = cfg.jump_buffer if i.jump_pressed else maxf(0.0, _jump_buffer - dt)
	if _recovering():
		s.action_t -= dt
		if s.action_t <= 0.0:
			s.action = Action.NONE

	var wish := _wish(i)
	_handle_requests(i, wish, on_floor)
	if s.action == Action.VAULT or s.action == Action.MANTLE:
		_step_route(dt,i)
		return
	_resolve_stance(dt, i)
	s.sprinting = on_floor and s.action == Action.NONE and s.stance == Stance.STAND \
		and i.sprint and i.move.length() > 0.3 and mods.can_sprint and not i.aiming
	if s.sprinting and s.travel_facing:
		# Brake through the plant before driving off the new leading leg.
		s.sprinting = wish.normalized().dot(Vector3.FORWARD.rotated(Vector3.UP, s.body_yaw)) > 0.55

	var v := body.velocity
	var hv := Vector3(v.x, 0.0, v.z)
	match s.action:
		Action.SLIDE:
			hv = _slide(hv, wish, dt, i)
		Action.DIVE:
			hv = _air(hv, wish, cfg.air_accel * cfg.dive_air_mult, i, dt)
		_:
			hv = _ground(hv, wish, i, dt) if on_floor else _air(hv, wish, cfg.air_accel, i, dt)
	if not on_floor:
		v.y -= cfg.gravity * dt
		s.fall_speed = maxf(s.fall_speed, -v.y)
	v.x = hv.x
	v.z = hv.z
	body.velocity = v
	var before := body.global_position
	# External pressure uses the same collision sweep and never accumulates.
	var pressure := body.crowd_push
	body.velocity += pressure
	body.move_and_slide()
	if not pressure.is_zero_approx():
		body.velocity.x = v.x
		body.velocity.z = v.z
	if _step_carry > 0.0:
		var flat := Vector2(body.global_position.x - before.x, body.global_position.z - before.z)
		_step_carry = maxf(0.0, _step_carry - flat.length()) if hv.length() > 0.3 else 0.0
	if on_floor and body.is_on_wall() and hv.length() > 0.2:
		_walk_up_step(hv)
	if body.is_on_floor() and not on_floor:
		_land(i)
	s.grounded = body.is_on_floor() or _step_carry > 0.0

## Rises onto a stair or curb the capsule stopped against and restores the speed the
## contact removed. The rounded capsule base overhangs the tread edge at first, so the
## body is carried level until its center is over the tread. The eye eases up.
func _walk_up_step(hv: Vector3) -> void:
	var dir := hv.normalized()
	var end := env.step_up(body.global_transform, dir, cfg.step_reach)
	if end == Vector3.INF:
		return
	state.eye -= end.y - body.global_position.y
	body.global_position = end
	body.velocity.x = hv.x
	body.velocity.z = hv.z
	_step_carry = cfg.capsule_radius

func _wish(i: DPMIntent) -> Vector3:
	var m := i.move.limit_length(1.0)
	return Vector3(m.x, 0.0, m.y).rotated(Vector3.UP, i.yaw)

func _forward(i: DPMIntent) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, i.yaw)

## Top speed for this stance and direction of travel relative to the view.
func _target_speed(i: DPMIntent) -> float:
	var s := state
	var base := cfg.walk_speed
	var lateral := cfg.walk_lateral_eff
	var back := cfg.walk_back_eff
	if s.sprinting:
		base = cfg.sprint_speed
		lateral = cfg.sprint_lateral_eff
		back = cfg.sprint_back_eff
	elif s.stance == Stance.PRONE:
		base = cfg.prone_speed
	elif s.stance == Stance.CROUCH:
		base = cfg.crouch_speed
	if i.aiming:
		base *= cfg.aim_speed_mult
	if i.busy:
		base *= cfg.item_speed_mult
	if _recovering():
		base *= cfg.recover_speed_mult
	if s.water_depth > cfg.wade_depth:
		var wade := clampf((s.water_depth - cfg.wade_depth) / (cfg.swim_enter_depth - cfg.wade_depth), 0.0, 1.0)
		base *= lerpf(1.0, cfg.wade_speed_mult, wade)
	var n := i.move.normalized()
	var fw := maxf(-n.y, 0.0)
	var bk := maxf(n.y, 0.0)
	var lat := absf(n.x)
	var total := fw + bk + lat
	var eff := (fw + bk * back + lat * lateral) / total if total > 0.0 else 1.0
	if s.travel_facing and s.stance != Stance.PRONE:
		var grade := -s.ground_normal.dot(_wish(i).normalized()) if s.grounded else 0.0
		eff = 1.0 - 0.32 * maxf(grade, 0.0)
	return base * eff * mods.speed * body.dev_speed_scale

func _ground(hv: Vector3, wish: Vector3, i: DPMIntent, dt: float) -> Vector3:
	var surf := state.surface
	# A raised dev speed needs matching acceleration and braking to stay controllable.
	var boost := maxf(1.0, body.dev_speed_scale)
	var brake := cfg.decel * surf.friction * mods.handling * boost * contact.y
	var amount := wish.length()
	if amount < 0.01:
		return hv.move_toward(Vector3.ZERO, brake * dt)
	var dir := wish / amount
	var target := _target_speed(i) * amount * contact.x
	if state.travel_facing:
		var alignment := dir.dot(Vector3.FORWARD.rotated(Vector3.UP, state.body_yaw))
		target *= lerpf(0.32, 1.0, smoothstep(-0.85, 0.65, alignment))
	var along := hv.dot(dir)
	var side := hv - dir * along
	var rate := brake
	if along < target:
		var nearness := clampf(along / maxf(cfg.sprint_speed, 0.1), 0.0, 1.0)
		rate = cfg.accel * contact.y * surf.traction * mods.handling * boost * (1.0 - cfg.accel_falloff * nearness * nearness)
		if state.travel_facing:
			rate *= 0.8
		if along < 0.0:
			rate = maxf(rate, brake)
	along = move_toward(along, target, rate * dt)
	var sprint_k := clampf(hv.length() / cfg.sprint_speed, 0.0, 1.2)
	var steady := lerpf(cfg.balance_grip_min, 1.0, state.balance)
	var grip := cfg.turn_grip * contact.y * surf.friction * mods.handling * steady / (1.0 + cfg.sprint_turn_resist * sprint_k * sprint_k)
	return dir * along + side.move_toward(Vector3.ZERO, grip * dt)

## Air control can redirect momentum but cannot add speed past the larger of the
## current speed and the running target.
func _air(hv: Vector3, wish: Vector3, accel: float, i: DPMIntent, dt: float) -> Vector3:
	var limit := maxf(hv.length(), _target_speed(i))
	return (hv + wish * accel * dt).limit_length(limit)

func _slide(hv: Vector3, wish: Vector3, dt: float, i: DPMIntent) -> Vector3:
	var s := state
	var n := s.ground_normal
	var downhill := Vector3.DOWN - n * Vector3.DOWN.dot(n)
	hv += Vector3(downhill.x, 0.0, downhill.z) * cfg.gravity * cfg.slide_slope_gain * dt
	var speed := hv.length()
	var drag := cfg.slide_drag * s.surface.slide_drag * (cfg.belly_drag_mult if _belly else 1.0)
	speed = move_toward(speed, 0.0, drag * dt)
	var dir := hv.normalized() if hv.length() > 0.01 else _forward(i)
	if wish.length() > 0.1 and wish.dot(dir) > -0.2:
		var a := dir.signed_angle_to(wish.normalized(), Vector3.UP)
		dir = dir.rotated(Vector3.UP, clampf(a, -cfg.slide_steer * dt, cfg.slide_steer * dt))
	speed = minf(speed, cfg.slide_max_speed)
	_slide_noise -= dt
	if _slide_noise <= 0.0:
		_slide_noise = cfg.slide_noise_interval
		Sfx.play("step_" + s.surface.sound, -16.0, 0.2)
		Stimuli.emit(body.global_position, cfg.slide_noise_radius * s.surface.noise * body.character.mod("noise_mult"), "footstep", body)
	var ended := speed < cfg.slide_exit_speed or not body.is_on_floor()
	if not _belly and not i.crouch:
		ended = true
	if ended:
		s.action = Action.NONE
		if _belly:
			_prone = true
		_belly = false
	return dir * speed

# ------------------------------------------------------------------ water

func _update_water() -> void:
	var s := state
	s.water_depth = WaterBody.submersion(body.get_tree(), body.global_position)
	if s.swimming:
		if s.water_depth < cfg.swim_exit_depth:
			s.swimming = false
			s.swim_fast = false
	elif s.water_depth >= cfg.swim_enter_depth:
		_start_swim()

func _start_swim() -> void:
	var s := state
	var impact := maxf(s.fall_speed, -body.velocity.y)
	s.swimming = true
	s.action = Action.NONE
	s.sprinting = false
	s.grounded = false
	s.fall_speed = 0.0
	_prone = false
	_belly = false
	_coyote = 0.0
	_jump_buffer = 0.0
	_step_carry = 0.0
	_stroke_t = cfg.swim_stroke_interval
	# Water takes the fall: no landing, no injury.
	body.velocity.y *= 0.5
	body.weapons.interrupt_for_swim()
	body.condition.interrupt_for_swim()
	if impact > 2.0:
		Sfx.play("splash", clampf(impact - 14.0, -12.0, 0.0), 0.1)
		Stimuli.emit(body.global_position, (8.0 + impact) * body.character.mod("noise_mult"), "footstep", body)

## Free movement in three dimensions. Jump rises, crouch sinks, and looking down while
## swimming forward ducks under. A heavy load, or no breath left to kick, drags you down.
func _step_swim(dt: float, i: DPMIntent) -> void:
	var s := state
	s.grounded = false
	s.sprinting = false
	s.stance = Stance.STAND
	_prone = false
	if s.height < cfg.stand_height:
		var h := minf(cfg.stand_height, s.height + cfg.height_rate * dt)
		if env.clear_above(body.global_position, h):
			_set_height(h)

	if i.jump_pressed and s.water_depth <= cfg.swim_float_depth + 0.25:
		var ahead := _wish(i).normalized() if i.move.length() > 0.1 else _forward(i)
		if _try_route(ahead):
			s.swimming = false
			s.swim_fast = false
			_step_route(dt,i)
			return

	s.swim_fast = i.sprint and i.move.length() > 0.3 and mods.can_sprint and not body.exhausted
	var speed := (cfg.swim_fast_speed if s.swim_fast else cfg.swim_speed) * mods.speed * body.dev_speed_scale
	var target := _wish(i) * speed
	var under := s.water_depth > cfg.swim_float_depth + 0.2
	var rise := 0.0
	var steering := true
	if i.jump_held:
		rise = cfg.swim_vertical_speed
	elif i.crouch:
		rise = -cfg.swim_vertical_speed
	elif i.move.y < -0.3 and (under or i.pitch < -cfg.swim_dive_pitch):
		rise = sin(i.pitch) * speed
		target *= cos(i.pitch)
	else:
		steering = false
		rise = clampf((s.water_depth - cfg.swim_float_depth) * 1.5, -0.6, 0.5)
	var sink := maxf(0.0, body.load_factor() - cfg.swim_sink_load) * cfg.swim_sink_rate
	if body.exhausted:
		sink += cfg.swim_exhausted_sink
	if body.overloaded() or body.carrying_bulky():
		sink = cfg.swim_overload_sink
		_tell("Your load is dragging you under")
	rise -= sink

	var v := body.velocity
	var rate := cfg.swim_accel + maxf(0.0, v.length() - speed) * cfg.swim_entry_drag
	v = v.move_toward(Vector3(target.x, rise, target.z), rate * dt)
	# Nobody swims up out of the water: rising stops at floating height.
	if v.y > 0.0:
		v.y = minf(v.y, maxf(0.0, s.water_depth - cfg.swim_float_depth) / dt)
	body.velocity = v
	body.move_and_slide()

	_stroke_t -= dt
	if _stroke_t <= 0.0 and (i.move.length() > 0.3 or steering):
		_stroke_t = cfg.swim_stroke_interval * (0.65 if s.swim_fast else 1.0)
		# Strokes under the surface are all but silent to anything above it.
		if not under:
			Sfx.play("swim_stroke", -8.0 if s.swim_fast else -14.0, 0.12)
			var radius := cfg.swim_fast_noise if s.swim_fast else cfg.swim_stroke_noise
			Stimuli.emit(body.global_position, radius * body.character.mod("noise_mult"), "footstep", body)

# ------------------------------------------------------------------ requests

func _handle_requests(i: DPMIntent, wish: Vector3, on_floor: bool) -> void:
	var s := state
	if i.prone_pressed and on_floor and s.action != Action.DIVE:
		_prone = not _prone
		if s.action == Action.SLIDE:
			s.action = Action.NONE
			_belly = false
	elif i.crouch_pressed and _prone:
		_prone = false
	if i.dive_pressed:
		_try_dive(i, wish, on_floor)
	if _jump_buffer > 0.0 and s.action != Action.DIVE:
		var dir := wish.normalized() if wish.length() > 0.1 else _forward(i)
		if _try_route(dir):
			_jump_buffer = 0.0
		elif _coyote > 0.0 and _try_jump():
			_jump_buffer = 0.0
	if i.crouch_pressed and on_floor and s.action == Action.NONE and s.stance == Stance.STAND:
		_try_slide(i)

func _try_jump() -> bool:
	var s := state
	if not mods.can_jump:
		_tell("Too heavy to jump")
		return false
	if s.action == Action.STAGGER or body.stamina <= cfg.jump_min_stamina:
		return false
	if not env.clear_above(body.global_position, cfg.stand_height):
		return false
	_prone = false
	_belly = false
	if s.action == Action.SLIDE or s.action == Action.RECOVER:
		s.action = Action.NONE
	body.velocity.y = cfg.jump_velocity * mods.jump
	body._spend_stamina(cfg.jump_stamina * body.character.mod("agility_stamina_mult"))
	_coyote = 0.0
	_step_carry = 0.0
	return true

func _try_slide(i: DPMIntent) -> void:
	var s := state
	var hv := Vector3(body.velocity.x, 0.0, body.velocity.z)
	var cost := cfg.slide_stamina * body.character.mod("agility_stamina_mult")
	if hv.length() < cfg.slide_min_speed or body.stamina < cost:
		return
	body._spend_stamina(cost)
	if not body.safe_mode:
		body.character.award("slide", {"source": body.tracker.cell()})
	var boosted := minf(hv.length() + cfg.slide_boost * mods.handling, cfg.slide_max_speed)
	hv = hv.normalized() * boosted
	body.velocity.x = hv.x
	body.velocity.z = hv.z
	s.action = Action.SLIDE
	_belly = false
	_slide_noise = 0.0

func _try_dive(i: DPMIntent, wish: Vector3, on_floor: bool) -> void:
	var s := state
	if not on_floor and s.action != Action.SLIDE:
		return
	if s.action == Action.DIVE or s.action == Action.STAGGER or s.stance == Stance.PRONE:
		return
	if not mods.can_jump:
		_tell("Too heavy to dive")
		return
	var cost := cfg.dive_stamina * body.character.mod("agility_stamina_mult")
	if body.stamina < cost:
		_tell("Too exhausted to dive")
		return
	body._spend_stamina(cost)
	if not body.safe_mode:
		body.character.award("dive", {"source": body.tracker.cell()})
	var dir := _forward(i)
	if wish.length() > 0.1:
		dir = wish.normalized()
	elif Vector2(body.velocity.x, body.velocity.z).length() > 0.5:
		dir = Vector3(body.velocity.x, 0.0, body.velocity.z).normalized()
	# Backward input is a defensive fall: a short drop away, not a backward dive.
	var backward := i.move.y > 0.5 and absf(i.move.x) < 0.5
	var impulse := cfg.fall_back_impulse if backward else cfg.dive_impulse
	var up := cfg.fall_back_up if backward else cfg.dive_up
	var hv := Vector3(body.velocity.x, 0.0, body.velocity.z) + dir * impulse * mods.handling
	hv = hv.limit_length(cfg.dive_max_speed)
	body.velocity = Vector3(hv.x, up * mods.jump, hv.z)
	s.action = Action.DIVE
	_prone = false
	_belly = false
	_coyote = 0.0
	_step_carry = 0.0

func _try_route(dir: Vector3) -> bool:
	var s := state
	if s.stance == Stance.PRONE or _recovering():
		return false
	var feet := body.global_position
	var reach := mods.max_ledge
	# Floating, the feet hang far below the bank, so measure the reach from the surface.
	if s.swimming and reach > 0.0:
		reach = maxf(reach, s.water_depth + cfg.swim_climb_reach)
		# A ladder reaches down to a swimmer from banks too high to haul out on.
		reach = maxf(reach, WaterLadder.reach(body.get_tree(), feet, dir))
	if not env.find_ledge(feet, dir, reach):
		if env.ledge_fail == DPMEnv.Fail.NO_ROOM:
			_tell("No room to climb")
		return false
	var cost := cfg.traverse_stamina * body.character.mod("traverse_stamina_mult")*body.helix.mod("traverse_mult")
	var spent := body.character.flag("climb_spent") and body.stamina > 1.0
	# Hauling out of water is never refused for want of breath: it would be a death trap.
	if body.stamina < cost and not spent and not s.swimming:
		_tell("Too exhausted to climb")
		return false
	body._spend_stamina(cost)
	var entry := Vector2(body.velocity.x, body.velocity.z).length()
	_route_land = env.ledge_land
	_route_top = env.ledge_top
	if env.ledge_vault:
		s.action = Action.VAULT
		_route_exit = dir * maxf(entry * cfg.vault_keep, cfg.vault_exit_min)
	else:
		s.action = Action.MANTLE
		_route_exit = dir * entry * cfg.mantle_keep
	_rise_done = false
	_stuck = 0
	_step_carry = 0.0
	_belly = false
	s.sprinting = false
	if s.height > cfg.crouch_height:
		_set_height(cfg.crouch_height)
	return true

func _recovering() -> bool:
	return state.action == Action.RECOVER or state.action == Action.STAGGER

## An outside shove, such as a brute's blow. Heavy, steady bodies resist being staggered.
func apply_knockback(dv: Vector3) -> void:
	dv *= body.helix.mod("displacement_mult")
	var s := state
	if s.action == Action.VAULT or s.action == Action.MANTLE:
		_end_route(false)
	body.velocity += dv
	balance.shove(dv, s.body_yaw, cfg.shove_gain)
	var resist := (mods.mass / (cfg.body_mass + cfg.reference_load)) * mods.balance * body.helix.mod("stagger_resist_mult") * body.character.mod("stagger_resist_mult")
	var flat := Vector2(dv.x, dv.z).length()
	if flat * body.helix.mod("stumble_mult") / maxf(resist, 0.1) >= cfg.stagger_impulse and s.action != Action.DIVE:
		body.helix.interrupt()
		s.action = Action.STAGGER
		s.action_t = cfg.stagger_time / mods.recovery
		_belly = false

func _tell(text: String) -> void:
	if _notice_cd <= 0.0:
		_notice_cd = 1.5
		body.condition.notice.emit(text, "info")

# ------------------------------------------------------------------ traversal

## Moves along the validated route with real collision. Blocked geometry ends the
## action and returns the body to free movement. It never teleports.
func _step_route(dt: float,i: DPMIntent) -> void:
	if not _ladder_route.is_empty():
		_step_ladder(dt,i)
		return
	var s := state
	var pos := body.global_position
	var motion := Vector3.ZERO
	if not _rise_done:
		var dy := _route_top - pos.y
		if dy <= 0.005:
			_rise_done = true
		else:
			motion = Vector3.UP * minf(dy, cfg.rise_speed * mods.handling * dt)
	if _rise_done:
		var to := Vector3(_route_land.x - pos.x, 0.0, _route_land.z - pos.z)
		var dist := to.length()
		if dist <= 0.01:
			_end_route(true)
			return
		motion = to / dist * minf(dist, maxf(cfg.cross_speed, _route_exit.length()) * dt)
	body.move_and_collide(motion)
	var moved := body.global_position - pos
	body.velocity = moved / dt
	_stuck = _stuck + 1 if moved.length() < motion.length() * 0.3 else 0
	if _stuck >= cfg.traverse_stuck_ticks:
		_tell("Climb blocked")
		_end_route(false)

func _end_route(completed: bool) -> void:
	_ladder_route.clear()
	var s := state
	s.action = Action.NONE
	s.grounded = false
	s.fall_speed = 0.0
	_coyote = 0.0
	body.velocity = _route_exit if completed else Vector3.ZERO
	if completed and not body.safe_mode:
		if body.helix.combat.route!="": body.helix.credit(body.helix.combat.route)
		body.character.award("traverse", {"source": body.tracker.cell()})

## Building ladders use the existing climbing action, collision, weapon and pose rules.
func begin_ladder(points: Array[Vector3], mutation := false) -> bool:
	if points.is_empty() or points.size()>8 or state.action!=Action.NONE or state.stance!=Stance.STAND or body.dead:
		return false
	var at := body.global_transform
	for point in points:
		if not point.is_finite() or at.origin.distance_to(point)>20 or body.test_move(at,point-at.origin): return false
		at.origin=point
	var cost := cfg.traverse_stamina*body.character.mod("traverse_stamina_mult")*body.helix.mod("traverse_mult")
	if mutation: cost = 0.0
	if body.stamina<cost: return false
	body._spend_stamina(cost)
	_ladder_route=points.duplicate()
	_route_exit=Vector3.ZERO
	_stuck=0
	_step_carry=0
	state.action=Action.MANTLE
	state.sprinting=false
	return true

func _step_ladder(dt: float,i: DPMIntent) -> void:
	var to := _ladder_route[0]-body.global_position
	if to.length()<0.01:
		_ladder_route.pop_front()
		if _ladder_route.is_empty(): _end_route(true)
		return
	var speed := cfg.rise_speed*mods.handling
	match body.helix.combat.route:
		"pounce": speed = 11.5
		"tendril_grapple": speed = 21.0
		"wall_grip":
			if i.jump_pressed or i.move.y>.5:
				_end_route(false)
				return
			if _ladder_route.size()==2 and i.move.y>-.1:
				body.velocity = Vector3.ZERO
				return
			speed *= 1.35
	var motion := to.normalized()*minf(to.length(),speed*dt)
	var before := body.global_position
	body.move_and_collide(motion)
	var moved := body.global_position-before
	body.velocity=moved/dt
	_stuck=_stuck+1 if moved.length()<motion.length()*0.3 else 0
	if _stuck>=cfg.traverse_stuck_ticks or body.dead:
		_tell("Climb blocked")
		_end_route(false)

# ------------------------------------------------------------------ landing

func _land(i: DPMIntent) -> void:
	var s := state
	var was_dive := s.action == Action.DIVE
	var impact := s.fall_speed * s.surface.landing_hardness
	s.fall_speed = 0.0
	s.last_impact = impact
	if impact > cfg.land_feedback_speed:
		body._land_dip = clampf(impact * 0.02, 0.0, 0.12)
		Sfx.play("land", -8.0)
		Stimuli.emit(body.global_position, (8.0 + impact) * s.surface.noise * body.character.mod("noise_mult"), "footstep", body)
	var limit := cfg.dive_injury_speed if was_dive else cfg.injury_speed
	if impact > limit:
		var hurt_regions: Array = ["torso", "shoulder_l", "shoulder_r"] if was_dive else ["leg_l", "leg_r"]
		body.condition.take_fall_damage((impact - limit) * cfg.injury_per_speed, hurt_regions)
	var hspeed := Vector2(body.velocity.x, body.velocity.z).length()
	if was_dive:
		# The body lands flat and keeps sliding on what is left of its momentum.
		_belly = true
		s.action = Action.SLIDE
		_slide_noise = 0.0
		if hspeed < cfg.slide_exit_speed:
			s.action = Action.NONE
			_belly = false
			_prone = true
	elif impact > cfg.stagger_speed:
		var k := clampf((impact - cfg.stagger_speed) / maxf(cfg.injury_speed, 0.1), 0.0, 1.0)
		s.action = Action.RECOVER
		s.action_t = lerpf(cfg.recover_min, cfg.recover_max, k) / mods.recovery
	elif i.crouch and hspeed >= cfg.slide_min_speed:
		s.action = Action.SLIDE
		_belly = false
		_slide_noise = 0.0

# ------------------------------------------------------------------ stance

func _resolve_stance(dt: float, i: DPMIntent) -> void:
	var s := state
	var want := Stance.STAND
	if _prone or s.action == Action.DIVE or _belly:
		want = Stance.PRONE
	elif i.crouch or s.action == Action.SLIDE:
		want = Stance.CROUCH
	var feet := body.global_position
	# Rising needs real headroom. Otherwise stay at the tallest posture that fits.
	if want == Stance.STAND and not env.clear_above(feet, cfg.stand_height):
		want = Stance.CROUCH
	if want == Stance.CROUCH and not env.clear_above(feet, cfg.crouch_height):
		want = Stance.PRONE
	s.stance = want
	var target := _height_for(want)
	var h := move_toward(s.height, target, cfg.height_rate * dt)
	if h > s.height and not env.clear_above(feet, h):
		h = s.height
	if h != s.height:
		_set_height(h)

func _height_for(st: int) -> float:
	match st:
		Stance.PRONE: return cfg.prone_height
		Stance.CROUCH: return cfg.crouch_height
	return cfg.stand_height

func _set_height(h: float) -> void:
	state.height = h
	body.capsule.height = h
	body.collider.position.y = h * 0.5

func _eye_for(h: float) -> float:
	if h >= cfg.crouch_height:
		return remap(h, cfg.crouch_height, cfg.stand_height, cfg.eye_crouch, cfg.eye_stand)
	return remap(h, cfg.prone_height, cfg.crouch_height, cfg.eye_prone, cfg.eye_crouch)

# ------------------------------------------------------------------ rotation

## The body follows travel and view with its own angular inertia. The camera does not
## wait for it, so looking stays immediate.
func _update_rotation(dt: float, i: DPMIntent) -> void:
	var s := state
	var hv := Vector3(s.velocity.x, 0.0, s.velocity.z)
	s.move_dir = hv.normalized() if hv.length() > 0.05 else Vector3.ZERO
	var goal := i.yaw
	var free := s.travel_facing and s.action == Action.NONE and not s.swimming
	if body.search_posture != 0:
		goal = body.search_yaw
	elif free:
		var wish := _wish(i)
		goal = s.body_yaw
		if wish.length_squared() > 0.0025:
			goal = atan2(-wish.x, -wish.z)
	elif s.sprinting and s.move_dir != Vector3.ZERO:
		goal = atan2(-s.move_dir.x, -s.move_dir.z)
	var diff := wrapf(goal - s.body_yaw, -PI, PI)
	s.pivot = 0.0
	var turn := diff * (1.0 - exp(-cfg.body_turn_rate * mods.handling * dt))
	if free and s.grounded:
		var limit := (5.2 if s.sprinting else 10.5) * dt * mods.handling
		turn = clampf(turn, -limit, limit)
		if s.stance != Stance.PRONE:
			s.pivot = signf(turn) * smoothstep(0.55, 2.2, absf(diff))
	s.body_yaw = wrapf(s.body_yaw + turn, -PI, PI)
	s.angular_velocity = turn / dt

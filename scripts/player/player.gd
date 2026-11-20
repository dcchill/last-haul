class_name Player
extends CharacterBody3D
## First-person survivor controller: grounded, deliberate movement with stamina and
## carry-weight tradeoffs; interaction ray; routes input to weapons and condition.

signal interacted(target)
signal died

const WALK := 3.4
const SPRINT := 5.6
const CROUCH := 1.7
const ACCEL := 20.0
const DECEL := 24.0
const AIR_ACCEL := 3.0
const JUMP_V := 4.1
const STAND_H := 1.75
const CROUCH_H := 1.15
const EYE_STAND := 1.62
const EYE_CROUCH := 1.04
const INTERACT_RANGE := 2.3
const CARRY_COMFORT := 30.0
const CARRY_LIMIT := 55.0

var head: Node3D
var camera: Camera3D
var collider: CollisionShape3D
var capsule: CapsuleShape3D
var weapons: PlayerWeapons
var condition: PlayerCondition
var loadout: Loadout

var stamina := 100.0
var max_stamina := 100.0
var _stamina_delay := 0.0
var exhausted := false
var crouching := false
var sprinting := false
var _crouch_t := 0.0
var _pitch := 0.0
var _yaw := 0.0
var _stride := 0.0
var _bob_t := 0.0
var _land_dip := 0.0
var _was_on_floor := true
var _fall_speed := 0.0
var move_input := Vector2.ZERO
var input_enabled := true
var ui_open := false
var dead := false

## Interaction state
var focus: Node = null
var focus_prompt := ""
var hold_target: Node = null
var hold_progress := 0.0
var hold_time := 0.0

## Raid statistics
var distance_moved := 0.0

func _init() -> void:
	name = "Player"
	collision_layer = 1 << 1
	collision_mask = 1 | (1 << 2) | (1 << 6)
	floor_max_angle = deg_to_rad(46)
	floor_snap_length = 0.35

func _ready() -> void:
	add_to_group("player")
	capsule = CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = STAND_H
	collider = CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = STAND_H * 0.5
	add_child(collider)
	head = Node3D.new()
	head.name = "Head"
	head.position.y = EYE_STAND
	add_child(head)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.near = 0.02
	camera.far = 600.0
	camera.fov = Game.settings.fov
	head.add_child(camera)
	camera.current = true
	condition = PlayerCondition.new()
	condition.player = self
	add_child(condition)
	weapons = PlayerWeapons.new()
	weapons.player = self
	add_child(weapons)
	_yaw = rotation.y
	rotation = Vector3.ZERO
	weapons.equip_initial()
	flashlight = SpotLight3D.new()
	flashlight.name = "Flashlight"
	flashlight.light_color = Color(1.0, 0.95, 0.85)
	flashlight.light_energy = 2.4
	flashlight.spot_range = 22.0
	flashlight.spot_angle = 26.0
	flashlight.spot_attenuation = 1.2
	flashlight.shadow_enabled = true
	flashlight.position = Vector3(0.12, -0.08, 0.0)
	flashlight.visible = false
	camera.add_child(flashlight)

var flashlight: SpotLight3D

func flashlight_on() -> bool:
	return flashlight != null and flashlight.visible

func on_stimulus(pos: Vector3, radius: float, kind: String, source: Node, _d: float) -> void:
	condition.on_loud_sound(pos, radius, kind)

func setup(l: Loadout) -> void:
	loadout = l

# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if dead or not input_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = Game.settings.mouse_sensitivity * weapons.sensitivity_mult()
		_yaw -= event.relative.x * sens * 0.01
		_pitch = clampf(_pitch - event.relative.y * sens * 0.01, deg_to_rad(-88), deg_to_rad(88))
		weapons.add_sway(event.relative)

func add_recoil(pitch_deg: float, yaw_deg: float) -> void:
	_pitch = clampf(_pitch + deg_to_rad(pitch_deg), deg_to_rad(-88), deg_to_rad(88))
	_yaw += deg_to_rad(yaw_deg)

func look_dir() -> Vector3:
	return -camera.global_transform.basis.z

func eye_pos() -> Vector3:
	return camera.global_position

# ------------------------------------------------------------------ movement

func carried_weight() -> float:
	return loadout.total_weight() if loadout else 0.0

## 0 at comfortable weight, 1 at the carry limit, >1 overloaded.
func load_factor() -> float:
	return (carried_weight() - CARRY_COMFORT) / (CARRY_LIMIT - CARRY_COMFORT)

func overloaded() -> bool:
	return carried_weight() > CARRY_LIMIT

func carrying_bulky() -> bool:
	return loadout != null and loadout.hands != null

func speed_mult() -> float:
	var lf := clampf(load_factor(), 0.0, 1.0)
	var m := 1.0 - 0.35 * lf
	if overloaded():
		m = 0.5
	if carrying_bulky():
		m *= 0.8
	return m * condition.speed_mult()

func _physics_process(dt: float) -> void:
	if dead:
		velocity.x = move_toward(velocity.x, 0, DECEL * dt)
		velocity.z = move_toward(velocity.z, 0, DECEL * dt)
		velocity.y -= 9.8 * dt
		move_and_slide()
		return
	rotation.y = _yaw
	head.rotation.x = _pitch
	var can_act := input_enabled and not ui_open
	move_input = Input.get_vector("move_left", "move_right", "move_forward", "move_back") if can_act else Vector2.ZERO
	max_stamina = 100.0 * condition.max_stamina_mult()

	# Crouch (toggle-free hold or press; prevent standing under low ceilings)
	var want_crouch := can_act and Input.is_action_pressed("crouch")
	if not want_crouch and crouching and _blocked_above():
		want_crouch = true
	crouching = want_crouch
	_crouch_t = move_toward(_crouch_t, 1.0 if crouching else 0.0, dt * 6.0)
	capsule.height = lerpf(STAND_H, CROUCH_H, _crouch_t)
	collider.position.y = capsule.height * 0.5
	var eye := lerpf(EYE_STAND, EYE_CROUCH, _crouch_t)

	# Sprint
	var moving_fwd := move_input.y < -0.3
	var want_sprint := can_act and Input.is_action_pressed("sprint") and moving_fwd and not crouching and not overloaded() and not exhausted and not weapons.is_aiming()
	sprinting = want_sprint and is_on_floor()
	if sprinting:
		weapons.interrupt_for_sprint()

	var base := WALK
	if sprinting:
		base = SPRINT
	elif crouching:
		base = CROUCH
	if weapons.is_aiming():
		base *= 0.62
	if condition.using_item():
		base *= 0.55
	var target_speed := base * speed_mult()
	var dir := (global_transform.basis * Vector3(move_input.x, 0, move_input.y))
	dir.y = 0
	if dir.length() > 1.0:
		dir = dir.normalized()
	var target := dir * target_speed
	var hv := Vector3(velocity.x, 0, velocity.z)
	if is_on_floor():
		var rate := ACCEL if target.length() > hv.length() else DECEL
		hv = hv.move_toward(target, rate * dt)
	else:
		hv = hv.move_toward(target, AIR_ACCEL * dt)
		velocity.y -= 9.8 * dt
		_fall_speed = maxf(_fall_speed, -velocity.y)

	# Jump: costs stamina, not available when overloaded or carrying bulky salvage.
	if can_act and Input.is_action_just_pressed("jump") and is_on_floor() and not crouching and stamina > 15.0 and not overloaded() and not carrying_bulky():
		velocity.y = JUMP_V * (1.0 - 0.25 * clampf(load_factor(), 0.0, 1.0))
		_spend_stamina(14.0)
	velocity.x = hv.x
	velocity.z = hv.z
	var before := global_position
	move_and_slide()
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	distance_moved += moved

	# Stamina
	var lf := clampf(load_factor(), 0.0, 1.0)
	if sprinting and hv.length() > 0.5:
		var drain := 13.0 * (1.0 + lf) * (1.5 if carrying_bulky() else 1.0)
		_spend_stamina(drain * dt)
	else:
		if _stamina_delay > 0.0:
			_stamina_delay -= dt
		else:
			var regen := 17.0 * condition.stamina_regen_mult() * (1.0 - 0.4 * lf)
			if move_input == Vector2.ZERO:
				regen *= 1.4
			stamina = minf(max_stamina, stamina + regen * dt)
	if exhausted and stamina > 30.0:
		exhausted = false
	stamina = minf(stamina, max_stamina)

	# Landing
	if is_on_floor() and not _was_on_floor:
		if _fall_speed > 3.0:
			_land_dip = clampf(_fall_speed * 0.02, 0.0, 0.12)
			Sfx.play("land", -8.0)
			Stimuli.emit(global_position, 8.0 + _fall_speed, "footstep", self)
			if _fall_speed > 9.0:
				condition.take_fall_damage((_fall_speed - 9.0) * 9.0)
		_fall_speed = 0.0
	_was_on_floor = is_on_floor()

	# Footsteps and head motion
	var speed := hv.length()
	if is_on_floor() and speed > 0.3:
		var stride := 2.0 if sprinting else (1.05 if crouching else 1.55)
		_stride += moved
		_bob_t += moved / stride * PI
		if _stride >= stride:
			_stride = 0.0
			_footstep(speed)
	var bob := 0.0
	if Game.settings.head_bob and is_on_floor() and not weapons.is_aiming():
		bob = sin(_bob_t * 2.0) * clampf(speed / SPRINT, 0.0, 1.0) * (0.03 if sprinting else 0.016)
	_land_dip = move_toward(_land_dip, 0.0, dt * 0.4)
	head.position.y = eye + bob - _land_dip
	camera.fov = lerpf(camera.fov, weapons.target_fov(), clampf(dt * 14.0, 0.0, 1.0))

	if can_act and Input.is_action_just_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
		Sfx.play("ui_click", -10.0)
	_update_interaction(dt, can_act)
	if global_position.y < -30.0:
		condition.kill("fell")

func _spend_stamina(n: float) -> void:
	stamina = maxf(0.0, stamina - n)
	_stamina_delay = 1.1
	if stamina <= 0.0:
		exhausted = true
		Sfx.play("breath_heavy", -10.0)

func _blocked_above() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.3
	q.shape = s
	q.transform = Transform3D(Basis(), global_position + Vector3(0, STAND_H - 0.3, 0))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _surface_below() -> String:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.2, global_position + Vector3.DOWN * 0.4, 1)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return "concrete"
	var c: Object = hit.collider
	return c.get_meta("surface", "concrete") if c else "concrete"

func _footstep(speed: float) -> void:
	var surf := _surface_below()
	var vol := -14.0
	var radius := 9.0
	if sprinting:
		vol = -7.0
		radius = 20.0
	elif crouching:
		vol = -22.0
		radius = 3.0
	radius *= 1.0 + 0.4 * clampf(load_factor(), 0.0, 1.5)
	if carrying_bulky():
		radius *= 1.2
	Sfx.play("step_" + surf, vol, 0.12)
	Stimuli.emit(global_position, radius, "footstep", self)

# ------------------------------------------------------------------ interaction

func _resolve_interactable(c: Object) -> Node:
	var n := c as Node
	while n != null:
		if n.has_meta("interactable"):
			return n.get_meta("interactable")
		if n.has_method("interact") and n.has_method("get_prompt"):
			return n
		n = n.get_parent()
		if n is Raid or n == null:
			break
	return null

func _update_interaction(dt: float, can_act: bool) -> void:
	focus = null
	focus_prompt = ""
	var q := PhysicsRayQueryParameters3D.create(eye_pos(), eye_pos() + look_dir() * INTERACT_RANGE, 1 | (1 << 4) | (1 << 6))
	q.collide_with_areas = true
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var it := _resolve_interactable(hit.collider)
		if it != null and is_instance_valid(it):
			var p: String = it.get_prompt(self)
			if p != "":
				focus = it
				focus_prompt = p
	if not can_act:
		_cancel_hold()
		return
	if Input.is_action_just_pressed("interact") and focus != null and not weapons.busy_with_item():
		var t: float = focus.get_interact_time(self) if focus.has_method("get_interact_time") else 0.0
		if t <= 0.0:
			focus.interact(self)
			interacted.emit(focus)
		else:
			hold_target = focus
			hold_time = t
			hold_progress = 0.0
			if focus.has_method("on_hold_start"):
				focus.on_hold_start(self)
	if hold_target != null:
		if not Input.is_action_pressed("interact") or focus != hold_target or not is_instance_valid(hold_target):
			_cancel_hold()
		else:
			hold_progress += dt
			if hold_target.has_method("on_hold_tick"):
				hold_target.on_hold_tick(self, dt)
			if hold_progress >= hold_time:
				var t2 := hold_target
				hold_target = null
				hold_progress = 0.0
				t2.interact(self)
				interacted.emit(t2)

func _cancel_hold() -> void:
	if hold_target != null and is_instance_valid(hold_target) and hold_target.has_method("on_hold_cancel"):
		hold_target.on_hold_cancel(self)
	hold_target = null
	hold_progress = 0.0

func hold_fraction() -> float:
	return clampf(hold_progress / hold_time, 0.0, 1.0) if hold_target != null and hold_time > 0.0 else 0.0

# ------------------------------------------------------------------ damage

func apply_damage(info: DamageInfo) -> void:
	condition.apply_damage(info)

func hearing_mult() -> float:
	return 1.0

func on_death() -> void:
	if dead:
		return
	dead = true
	weapons.set_process(false)
	var tw := create_tween()
	tw.tween_property(head, "position:y", 0.35, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(head, "rotation:z", deg_to_rad(70), 0.9)
	died.emit()

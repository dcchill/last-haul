class_name Player
extends CharacterBody3D
## Local or replicated survivor. DPMController solves movement. This node owns stamina, carry
## weight and the interaction ray, and routes input to weapons and condition.

signal interacted(target)
signal died

const SPRINT := 5.6
const DECEL := 24.0
const STAND_H := 1.75
const EYE_STAND := 1.62
const INTERACT_RANGE := 2.3
const CARRY_COMFORT := 30.0
const CARRY_LIMIT := 55.0
const NOCLIP_SPEED := 8.0
const NOCLIP_FAST := 3.0
const BASE_MAX_STAMINA := 300.0

var head: Node3D
var camera: Camera3D
var collider: CollisionShape3D
var _ballistic_hitboxes: Array[Hitbox] = []
var capsule: CapsuleShape3D
var weapons: PlayerWeapons
var condition: PlayerCondition
var helix: HelixController
var melee: PlayerMelee
var thermal: PlayerThermal
var visor := preload("res://scripts/player/thermal_visor.gd").new()
var loadout: Loadout
## Replicas never bind the local input, camera, audio listener or profile.
var survivor := Profile
var remote := false
var down := false
var downs := 0
var bleed_left := 0.0
var rescue_scale := 1.0
var evacuating := 0
var evacuated := 0
## This survivor's own traits, skills and perks. Other systems ask it for modifiers.
var character: CharacterProgression = Profile.character
var tracker: RaidTracker

var stamina := BASE_MAX_STAMINA
var max_stamina := BASE_MAX_STAMINA
var _stamina_delay := 0.0
var exhausted := false
var crouching := false
var sprinting := false
var _pitch := 0.0
## Small camera roll from the free-aim weapon swinging, set by PlayerWeapons.
var free_aim_roll := 0.0
var _yaw := 0.0
var _stride := 0.0
var _bob_t := 0.0
var _land_dip := 0.0
var move_input := Vector2.ZERO
## Dynamic Procedural Movement: the solver and its shared physical state.
var dpm: DPMController
## When set, DPM reads this instead of local input (tests, future remote commands).
var intent_override: DPMIntent = null
var _local_intent := DPMIntent.new()
var _dpm_debug: DPMDebug = null
var _aim_debug: DPMAimDebug = null
var body: PlayerBody
var view: DPMView
## Set before entering the tree: safe hubs keep movement without raid simulation.
var safe_mode := false
var start_in_first_person := false
var interaction_range := INTERACT_RANGE
var input_enabled := true
var ui_open := false
var survey_glasses := false

func binoculars_active() -> bool:
	return survey_glasses and not ui_open and not dead and not sprinting and not traversing() \
		and weapons.stack == null and not condition.using_item() and not carrying_bulky() \
		and Input.is_action_pressed("survey_glasses")

var tablet_active := false
var spatial_inventory := false
var search_posture := 0 # 0 clear, 1 standing, 2 kneeling
var search_yaw := 0.0
var replica_orbit := false
var _on_foot_third := false
var tablet_typing := false
var release_mouse_actions := false
var dead := false

func orbiting() -> bool:
	return replica_orbit if remote else view != null and view.third_person

func face_travel() -> bool:
	return orbiting() and not down and not evacuating and not seated() and not traversing() \
		and melee._pending < 0.0 and not weapons.is_aiming() and not weapons.aim_held \
		and (remote or not Input.is_action_pressed("fire"))

## Interaction state
var focus: Node = null
var interact_consumed := false
var focus_prompt := ""
var world_prompt := false
var focus_anchor := Vector3.ZERO
## Something too far off to use, but made out by good eyes.
var spotted_text := ""
var hold_target: Node = null
var crowd_push := Vector3.ZERO
var grab_speed := 1.0
var hold_progress := 0.0
var hold_time := 0.0

## The vehicle this player sits in, or null on foot. Seated, the car takes the input and
## _yaw and _pitch are measured from the car's nose.
var vehicle: Vehicle = null
var seat_id := ""
var vehicle_view: VehicleView = null
## Start in chase view. Remember the last choice separately for driving and flying.
var _vehicle_third_person := true
## Eye height of the head node over the seated body's origin.
const SEAT_EYE := 0.62
## A seated driver looks a little down the hood, with the dashboard in view.
const SEAT_PITCH := -0.12
## The aircraft this player sits in, or null. Like `vehicle`, but flown: the pilot's seat feeds
## the aircraft's controls, and `_yaw` and `_pitch` are a free-look offset from the nose.
var aircraft: Aircraft = null
var aircraft_view: AircraftView = null
## Held free-look: the mouse turns the view, not the cyclic.
var free_look := false
var _aim_motion := Vector2.ZERO
var _aircraft_third_person := true
## The pilot looks over the instrument panel at the horizon.
const AIR_SEAT_PITCH := -0.07

## Dev console cheats.
var noclip := false
var dev_speed_scale := 1.0

## Raid statistics
var distance_moved := 0.0

func _init() -> void:
	name = "Player"
	collision_layer = 1 << 1
	collision_mask = 1 | (1 << 2) | (1 << 6)
	floor_max_angle = deg_to_rad(46)
	floor_snap_length = 0.35

func _ready() -> void:
	if not remote:
		add_child(preload("res://scripts/ui/world_prompt.gd").new())
	add_to_group("player")
	capsule = CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = STAND_H
	collider = CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = STAND_H * 0.5
	add_child(collider)
	var torso_shape := CapsuleShape3D.new()
	torso_shape.radius = 0.25
	torso_shape.height = 0.9
	_add_ballistic_hitbox("torso", torso_shape, self, Vector3(0, 0.88, 0))
	head = Node3D.new()
	head.name = "Head"
	head.position.y = EYE_STAND
	add_child(head)
	var head_shape := SphereShape3D.new()
	head_shape.radius = 0.15
	_add_ballistic_hitbox("head", head_shape, head, Vector3(0, -0.05, 0), 2.5)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.near = 0.02
	camera.far = 600.0
	camera.fov = Game.settings.fov
	# Physics stops while paused, where the graphics page is; keep its preview true.
	Game.settings_changed.connect(func():
		if get_tree().paused:
			camera.fov = weapons.target_fov())
	head.add_child(camera)
	camera.current = not remote
	helix = HelixController.new()
	helix.player = self
	helix.setup(survivor.helix_loadout)
	add_child(helix)
	condition = PlayerCondition.new()
	condition.player = self
	add_child(condition)
	thermal = PlayerThermal.new()
	thermal.player = self
	add_child(thermal)
	weapons = PlayerWeapons.new()
	weapons.player = self
	add_child(weapons)
	melee = PlayerMelee.new()
	melee.player = self
	add_child(melee)
	tracker = RaidTracker.new()
	tracker.player = self
	tracker.character = character
	add_child(tracker)
	_yaw = rotation.y
	rotation = Vector3.ZERO
	dpm = DPMController.new(self)
	dpm.state.body_yaw = _yaw
	weapons.equip_initial()
	if safe_mode:
		condition.god_mode = true
	body = PlayerBody.new()
	body.player = self
	body.stepped.connect(_step_sound)
	add_child(body)
	# Other players' optics see this body; this player's own optic skips it.
	var sig := ThermalSignature.attach(self, "player", body, func(): return thermal.body.core_c)
	sig.holder = self
	view = DPMView.new()
	view.player = self
	add_child(view)
	if not remote and not start_in_first_person and Game.settings.get("start_third_person", true):
		view.set_third_person(true)
	flashlight = SpotLight3D.new()
	flashlight.name = "Flashlight"
	# Slightly warm, with a visible falloff: it reveals form and texture, not everything.
	flashlight.light_color = Color(1.0, 0.9, 0.72)
	flashlight.light_energy = FLASHLIGHT_ENERGY
	flashlight.spot_range = 26.0
	flashlight.spot_angle = 30.0
	flashlight.spot_angle_attenuation = 1.6
	flashlight.spot_attenuation = FLASHLIGHT_FALLOFF
	flashlight.light_volumetric_fog_energy = 1.5
	flashlight.shadow_enabled = true
	flashlight.position = Vector3(0.12, -0.08, 0.0)
	flashlight.visible = false
	camera.add_child(flashlight)
	if remote:
		input_enabled = false
		intent_override = DPMIntent.new()
		view.set_process(false)
		if weapons.viewmodel:
			weapons.viewmodel.hide()

var flashlight: SpotLight3D
## How much further infected and scavs notice someone with the current beam on.
const HAND_LAMP_DETECT := 1.5
var _light_detect := HAND_LAMP_DETECT

func light_detect_mult() -> float:
	if flashlight_on():
		return _light_detect
	var conceal := helix.mod("concealment") if helix else 0.0
	if conceal<=0:
		return 1.0
	var exposed := 1.0
	for slot in ["armor","helmet","face","gloves"]:
		if loadout.slots.get(slot):
			exposed *= .65
	return 1.0-conceal*exposed*(1.0 if low_light() else .45)

## Energy and distance falloff of the hand lamp. The falloff is gentle enough to show a
## threat at 10 m (art direction Phase 2, V5). A weapon light shares the falloff.
const FLASHLIGHT_ENERGY := 3.2
const FLASHLIGHT_FALLOFF := 0.95
const FLASHLIGHT_REST := Transform3D(Basis.IDENTITY, Vector3(0.12, -0.08, 0.0))

## A weapon light takes the beam over: brighter, narrower, and pointed where the weapon is.
func aim_flashlight(lamp: Node3D, profile := {}) -> void:
	if flashlight == null:
		return
	if lamp != null and lamp.is_inside_tree():
		flashlight.global_transform = lamp.global_transform.orthonormalized()
	else:
		flashlight.transform = FLASHLIGHT_REST
	var mounted: Dictionary = profile if lamp != null else {}
	flashlight.light_energy = float(mounted.get("energy", FLASHLIGHT_ENERGY))
	flashlight.spot_range = float(mounted.get("range", 26.0))
	flashlight.spot_angle = float(mounted.get("angle", 30.0))
	flashlight.light_color = Color(String(mounted.get("color", "ffe6b8")))
	_light_detect = float(mounted.get("detect", HAND_LAMP_DETECT))

func flashlight_on() -> bool:
	return flashlight != null and flashlight.visible

func on_stimulus(pos: Vector3, radius: float, kind: String, source: Node, d: float) -> void:
	condition.on_loud_sound(pos, radius, kind)
	tracker.heard(pos, radius, kind, source, d)
	if hold_target != null and source != self and kind in RaidTracker.LOUD and character.flag("distractible"):
		if hold_progress > hold_time * 0.15:
			condition.notice.emit("You lose your place", "info")
		hold_progress *= 0.4

func setup(l: Loadout, c: CharacterProgression = null) -> void:
	loadout = l
	if c != null:
		character = c

# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if dead or not input_enabled or ui_open:
		return
	if (down or evacuating) and not event is InputEventMouseMotion:
		return
	if event.is_action_pressed("helmet_thermal") and not tablet_active:
		visor.toggle(self)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and aircraft != null:
		# At the controls the mouse is the cyclic unless free-look is held.
		if piloting() and Input.is_action_pressed("aircraft_mouse_aim"):
			_aim_motion += event.relative
		elif piloting() and not free_look:
			aircraft.pilot_input.add_mouse(event.relative)
		else:
			var look_sens: float = Game.settings.mouse_sensitivity
			turn_camera(Vector2(event.relative.x, -event.relative.y) * rad_to_deg(look_sens * 0.01))
			if aircraft_view != null:
				aircraft_view.looked()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = Game.settings.mouse_sensitivity * weapons.sensitivity_mult()
		# The weapon takes the mouse first; the camera turns by what its free-aim region hands on.
		var cam := weapons.free_input(Vector2(event.relative.x, -event.relative.y) * rad_to_deg(sens * 0.01))
		turn_camera(cam)
		weapons.add_sway(event.relative)

## Turns the camera by degrees (x right, y up).
func turn_camera(deg: Vector2) -> void:
	_yaw -= deg_to_rad(deg.x)
	_pitch = clampf(_pitch + deg_to_rad(deg.y), deg_to_rad(-88), deg_to_rad(88))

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

## How heavy the load feels. A well-packed backpack rides lighter than it weighs, but the
## real weight still decides momentum and the carry limit.
func burden() -> float:
	var w := carried_weight()
	var pack: ItemStack = loadout.slots.get("backpack") if loadout else null
	if pack != null:
		w -= pack.total_weight() * (1.0 - character.mod("pack_weight_mult"))
	return w

## Carry thresholds; HELIX Overdrive can raise both temporarily.
func carry_comfort() -> float:
	return CARRY_COMFORT * helix.mod("carry_mult") + helix.mod("carry_bonus") + character.mod("carry_comfort_add")

func carry_limit() -> float:
	return CARRY_LIMIT * helix.mod("carry_mult") + helix.mod("carry_bonus") + character.mod("carry_limit_add")

## 0 at comfortable weight, 1 at the carry limit, >1 overloaded.
func load_factor() -> float:
	return (burden() - carry_comfort()) / (carry_limit() - carry_comfort())

## The extra cost of bulky salvage, scaled by how well the survivor handles it.
func bulky_mult(full: float) -> float:
	return 1.0 + (full - 1.0) * character.mod("bulky_strain_mult") if carrying_bulky() else 1.0

func overloaded() -> bool:
	return carried_weight() > carry_limit()

func carrying_bulky() -> bool:
	return loadout != null and loadout.hands != null

func speed_mult() -> float:
	var lf := clampf(load_factor(), 0.0, 1.0)
	var m := 1.0 - 0.35 * lf
	if overloaded():
		m = 0.5
	if carrying_bulky():
		m *= 0.8
	return m * rescue_scale * grab_speed * condition.speed_mult() * helix.mod("speed_mult") * EFrame.mobility(loadout)

func _process(_dt: float) -> void:
	if remote:
		return
	var feet := get_global_transform_interpolated().origin
	var active := not dead and not noclip
	RenderingServer.global_shader_parameter_set(&"lh_foliage_player", Vector4(feet.x, feet.y, feet.z, float(active)))

func _exit_tree() -> void:
	if remote:
		if survivor != Profile:
			survivor.free()
		return
	visor.shutdown(camera)
	RenderingServer.global_shader_parameter_set(&"lh_foliage_player", Vector4.ZERO)

func _physics_process(dt: float) -> void:
	if evacuated and down:
		return
	if dead:
		if aircraft != null:
			# The body stays strapped in; the controls go slack.
			if aircraft.pilot() == self:
				aircraft.pilot_input = null
			_air_seat_pose()
			return
		if vehicle != null:
			leave_vehicle(true)
		velocity.x = move_toward(velocity.x, 0, DECEL * dt)
		velocity.z = move_toward(velocity.z, 0, DECEL * dt)
		velocity.y -= 9.8 * dt
		move_and_slide()
		return
	if vehicle != null:
		_drive_seated(dt)
		return
	if aircraft != null:
		_fly_seated(dt)
		return
	rotation.y = _yaw
	head.rotation.x = _pitch
	if noclip:
		_noclip_move(dt)
		return
	var can_act := input_enabled and not ui_open and not down and rescue_scale == 1.0
	move_input = Input.get_vector("move_left", "move_right", "move_forward", "move_back") if can_act else Vector2.ZERO
	max_stamina = BASE_MAX_STAMINA * condition.max_stamina_mult()
	if can_act and not safe_mode:
		for i in helix.slot_count():
			if Input.is_action_just_pressed("helix_%d" % (i + 1)):
				if Coop.authority():
					helix.request(i)
				else:
					Coop.request("ability",{"index":i})
		if Input.is_action_just_pressed("melee"):
			if Coop.authority():
				melee.request()
			else:
				Coop.request("strike")

	# All movement is solved by DPM from this tick's intent.
	var intent := intent_override if intent_override != null else _local_intent
	if intent_override == null:
		intent.read_local(can_act)
		if tablet_active and input_enabled and not tablet_typing and not spatial_inventory:
			intent.move = Input.get_vector("move_left", "move_right", "move_forward", "move_back") * 0.36
	if spatial_inventory:
		intent.move = Vector2.ZERO
		intent.crouch = crouching
		intent.sprint = false
		intent.jump_held = false
		intent.consume_edges()
	intent.yaw = _yaw
	intent.pitch = _pitch
	intent.aiming = weapons.is_aiming()
	if down or rescue_scale < 1.0:
		intent.crouch = false
		if not remote and input_enabled and not ui_open:
			intent.move = Input.get_vector("move_left","move_right","move_forward","move_back")
		intent.sprint = false
		intent.jump_held = false
		intent.consume_edges()
		if down:
			intent.move = intent.move.limit_length(0.28)
			intent.prone_pressed = dpm.state.stance != DPMState.Stance.PRONE
	intent.busy = condition.using_item()
	move_input = intent.move
	var before := global_position
	var was_low := crouching
	dpm.step(dt, intent)
	crouching = dpm.state.stance != DPMState.Stance.STAND
	character.set_condition("crouched", crouching)
	if was_low and not crouching and character.flag("stand_noise"):
		Sfx.play("step_wood", -16.0, 0.2)
		Stimuli.emit(global_position, 6.0, "footstep", self)
	sprinting = dpm.state.sprinting
	if sprinting:
		weapons.interrupt_for_sprint()
	var hv := Vector3(velocity.x, 0, velocity.z)
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	distance_moved += moved
	if can_act and Input.is_action_just_pressed("dpm_debug"):
		_toggle_dpm_debug()
	if can_act and Input.is_action_just_pressed("aim_debug"):
		_toggle_aim_debug()
	if can_act and Input.is_action_just_pressed("view_toggle"):
		view.toggle()

	# Stamina
	var lf := clampf(load_factor(), 0.0, 1.0)
	if swimming():
		_swim_stamina(dt, intent, lf)
	elif sprinting and hv.length() > 0.5:
		var drain := 13.0 * (1.0 + lf) * bulky_mult(1.5) * helix.mod("sprint_drain_mult") * thermal.sprint_drain_mult() * LimbInjuries.drain_mult(condition.felt_injuries()) * character.mod("sprint_drain_mult")
		_spend_stamina(drain * dpm.contact.z * dt)
	elif weapons.aim_drain() > 0.0:
		# Holding a weapon on target tires the arms; nothing comes back until it is lowered.
		_spend_stamina(weapons.aim_drain() * dt)
	elif dpm.contact.z > 1.4 and hv.length() > .5 and dpm.state.grounded:
		_spend_stamina(1.7 * (dpm.contact.z-1.0) * dt)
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

	# Footsteps and head motion
	var speed := hv.length()
	var eye := dpm.state.eye
	if dpm.state.grounded and speed > 0.3 and dpm.state.action == DPMState.Action.NONE:
		var stride := 2.0 if sprinting else (1.05 if crouching else 1.55)
		_stride += moved
		# The view dips as the visible feet land.
		_bob_t = body.phase() * TAU - 0.9 if body.is_processing() else _bob_t + moved / stride * PI
		if _stride >= stride:
			_stride = 0.0
			_step_noise()
	var bob := 0.0
	if Game.settings.head_bob and is_on_floor() and not weapons.is_aiming():
		bob = sin(_bob_t * 2.0) * clampf(speed / SPRINT, 0.0, 1.0) * (0.03 if sprinting else 0.016)
	_land_dip = move_toward(_land_dip, 0.0, dt * 0.4)
	head.position.y = eye + bob - _land_dip
	camera.fov = lerpf(camera.fov, 20.0 if binoculars_active() else weapons.target_fov(), clampf(dt * 14.0, 0.0, 1.0))
	if not remote:
		view.physics_update(dt)
		_update_eyes(dt)
	elif replica_orbit:
		view.remote_aim(dt)

	if can_act and Input.is_action_just_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
		Sfx.play("ui_click", -10.0)
	if not down and not evacuating:
		_update_interaction(dt, can_act and (safe_mode or Coop.authority()))
	if global_position.y < -30.0:
		condition.kill("fell")

func set_noclip(on: bool) -> void:
	noclip = on
	collider.disabled = on
	velocity = Vector3.ZERO
	_cancel_hold()
	# The solver resumes from rest: no leftover action, momentum or fall to land from.
	dpm.state.action = DPMState.Action.NONE
	dpm.state.grounded = false
	dpm.state.sprinting = false
	dpm.state.fall_speed = 0.0
	dpm.state.swimming = false
	sprinting = false

## Puts the player in a seat of `v`. Only the driver's seat feeds the car; looking around
## still works and the body rides the seat.
func board(v: Vehicle, seat := "driver") -> void:
	if seated() or v == null or not v.sit(self,seat):
		return
	vehicle = v
	seat_id = seat
	v.set_cargo_mass(v.cargo.total_weight())
	v.wake()
	var door: String = v.seat(seat).door
	v.swing(door)
	# The key goes in with whoever carries it.
	if v.access.has_key(loadout):
		v.access.authorized = true
	collider.disabled = true
	velocity = Vector3.ZERO
	_cancel_hold()
	sprinting = false
	crouching = false
	dpm.state.stance = DPMState.Stance.STAND
	dpm.state.action = DPMState.Action.NONE
	dpm.state.grounded = false
	dpm.state.sprinting = false
	dpm.state.fall_speed = 0.0
	dpm.state.swimming = false
	_on_foot_third = view.third_person
	if view.third_person:
		view.set_third_person(false)
	flashlight.visible = false
	body.visible = false
	if weapons.viewmodel != null:
		weapons.viewmodel.visible = false
	_yaw = 0.0
	_pitch = SEAT_PITCH
	if remote:
		_seat_pose()
		reset_physics_interpolation()
		return
	vehicle_view = VehicleView.new()
	vehicle_view.player = self
	vehicle_view.third_person = _vehicle_third_person
	add_child(vehicle_view)
	_seat_pose()
	reset_physics_interpolation()

## Gets out through the seat's door, or whichever way is clear. Refused while the car is
## moving or boxed in, unless `force` (death).
func leave_vehicle(force := false) -> bool:
	if vehicle == null:
		return false
	if not force and vehicle.speed_kmh() > Vehicle.EXIT_KMH:
		return false
	var out = vehicle.find_exit(seat_id, self)
	if out == null:
		if not force:
			condition.notice.emit("Every way out is blocked", "info")
			return false
		out = vehicle.global_position + Vector3.UP * 0.2
	var v := vehicle
	v.stand(self)
	v.swing(String(v.seat(seat_id).door))
	_yaw = atan2(v.global_basis.z.x, v.global_basis.z.z) + _yaw
	vehicle = null
	seat_id = ""
	_pitch = 0.0
	if vehicle_view:
		_vehicle_third_person = vehicle_view.third_person
		vehicle_view.queue_free()
		vehicle_view = null
	_cancel_hold()
	collider.disabled = false
	body.visible = true
	camera.rotation = Vector3.ZERO
	if not remote:
		camera.make_current()
	rotation = Vector3(0.0, _yaw, 0.0)
	head.position.y = EYE_STAND
	global_position = out
	velocity = Vector3.ZERO
	dpm.state.action = DPMState.Action.NONE
	dpm.state.grounded = false
	dpm.state.fall_speed = 0.0
	reset_physics_interpolation()
	if _on_foot_third and not remote and not dead:
		view.set_third_person(true)
	return true

## Moves to the next seat while the car is all but still.
func change_seat() -> bool:
	if vehicle == null or vehicle.speed_kmh() > Vehicle.EXIT_KMH:
		return false
	var ids := vehicle.seat_ids()
	var next := ""
	for i in range(1,ids.size()):
		var id: String = ids[(ids.find(seat_id)+i)%ids.size()]
		if not vehicle.occupants.has(id):
			next = id
			break
	if next=="":
		return false
	vehicle.stand(self)
	vehicle.sit(self,next)
	seat_id = next
	vehicle.wake()
	_cancel_hold()
	_yaw = 0.0
	_pitch = SEAT_PITCH
	_seat_pose()
	reset_physics_interpolation()
	return true

## The body rides the seat, level, facing where the occupant looks.
func _seat_pose() -> void:
	var eye := vehicle.global_transform * vehicle.seat_eye(seat_id)
	var heading := atan2(vehicle.global_basis.z.x, vehicle.global_basis.z.z)
	global_transform = Transform3D(Basis(Vector3.UP, heading + _yaw), eye - Vector3.UP * SEAT_EYE)
	head.position.y = SEAT_EYE
	head.rotation = Vector3(_pitch, 0.0, 0.0)

## Seated tick: read the driving keys, ride the seat, and handle the car's switches.
func _drive_seated(dt: float) -> void:
	if remote:
		_yaw = clampf(_yaw,-VehicleView.LOOK_LIMIT,VehicleView.LOOK_LIMIT)
		_seat_pose()
		return
	var can_act := input_enabled and not ui_open and not down and not dead
	_yaw = clampf(_yaw, -VehicleView.LOOK_LIMIT, VehicleView.LOOK_LIMIT) if not vehicle_view.third_person else wrapf(_yaw, -PI, PI)
	world_prompt = false
	focus = null
	spotted_text = ""
	if weapons.viewmodel != null:
		weapons.viewmodel.visible = false
	if seat_id=="driver" and vehicle.input != null:
		if can_act:
			vehicle.input.read_local()
		else:
			vehicle.input.throttle = 0.0
			vehicle.input.steer = 0.0
			vehicle.input.handbrake = false
	_seat_pose()
	var still := vehicle.speed_kmh() <= Vehicle.EXIT_KMH
	focus_prompt = "Get out" if still else "Exit unavailable while moving"
	if not can_act:
		_cancel_hold()
		return
	if Input.is_action_just_pressed("view_toggle"):
		vehicle_view.toggle()
	if Input.is_action_just_pressed("scope_zoom_in"):
		vehicle_view.zoom(-0.8)
	if Input.is_action_just_pressed("scope_zoom_out"):
		vehicle_view.zoom(0.8)
	if not Coop.authority():
		Coop.world.fleet.local_switches(self)
		return
	if seat_id == "driver":
		if Input.is_action_just_pressed("vehicle_lights"):
			vehicle.lights_on = not vehicle.lights_on
			Sfx.play("ui_click", -10.0)
		if Input.is_action_just_pressed("vehicle_horn"):
			vehicle.honk()
		_ignition(dt)
	if Input.is_action_just_pressed("vehicle_seat_next"):
		change_seat()
	elif Input.is_action_just_pressed("interact"):
		leave_vehicle()

## The key turns the engine over. Without it, holding the same key bypasses the ignition.
func _ignition(dt: float) -> void:
	var drive := vehicle.drive
	if hold_target == vehicle:
		focus_prompt = "Bypassing ignition  /  Hold " + Game.key_hint("vehicle_ignition")
		if not Input.is_action_pressed("vehicle_ignition"):
			_cancel_hold()
			return
		hold_progress += dt * helix.mod("interaction_mult")
		if hold_progress >= hold_time:
			finish_bypass()
		return
	if not Input.is_action_just_pressed("vehicle_ignition"):
		return
	if drive.engine_running or drive.cranking > 0.0:
		drive.stop_engine()
	elif vehicle.access.ignition_ready(loadout):
		var trouble := vehicle.state.start_blocker()
		if trouble != "":
			condition.notice.emit(trouble, "info")
		drive.start_engine()
	else:
		var why := vehicle.access.bypass_blocker(loadout, character)
		if why != "":
			condition.notice.emit(why, "info")
			return
		hold_target = vehicle
		hold_progress = 0.0
		hold_time = VehicleAccess.BYPASS_SECONDS * character.mod("service_time_mult")
		Stimuli.emit(vehicle.global_position, 6.0, "interaction", self)

func finish_bypass() -> void:
	_cancel_hold()
	if vehicle == null or loadout.take_item(VehicleAccess.BYPASS_TOOL, 1) < 1:
		return
	vehicle.access.authorized = true
	vehicle.drive.start_engine()

# ------------------------------------------------------------------ aircraft seat

## Climbs into seat `seat` of `a`. The seat with controls makes this player the pilot. The
## camera blends from where the player stood into the seat.
func board_aircraft(a: Aircraft, seat := "pilot") -> bool:
	if aircraft != null or vehicle != null or a == null or a.wrecked:
		return false
	var standing := camera.global_transform
	if not a.sit(self, seat):
		return false
	aircraft = a
	seat_id = seat
	if a.pilot() == self and a.pilot_input != null:
		_take_controls(a)
	_settle_in_seat()
	_pitch = AIR_SEAT_PITCH
	free_look = false
	_aim_motion = Vector2.ZERO
	if remote:
		_air_seat_pose()
		reset_physics_interpolation()
		return true
	aircraft_view = AircraftView.new()
	aircraft_view.player = self
	aircraft_view.third_person = _aircraft_third_person
	add_child(aircraft_view)
	aircraft_view.begin_from(standing)
	_air_seat_pose()
	reset_physics_interpolation()
	return true

## The pilot's seat flies with the scheme chosen in the settings: directional by default.
func _take_controls(a: Aircraft) -> void:
	a.pilot_input.directional = String(Game.settings.get("aircraft_controls", "simple")) != "classic"
	a.pilot_input.stability = bool(Game.settings.get("aircraft_stability_default", true))
	a.flight.sync_targets()

## Gets out beside the seat's door, or anywhere clear. Refused in the air or while moving,
## unless `force` (thrown clear of a crash).
func leave_aircraft(force := false) -> bool:
	if aircraft == null:
		return false
	var a := aircraft
	if not force:
		var why := a.exit_blocker()
		if why != "":
			condition.notice.emit("Can't get out: %s" % why.to_lower(), "info")
			return false
	var out = a.find_exit(seat_id, self)
	if out == null:
		if not force:
			condition.notice.emit("Every way out is blocked", "info")
			return false
		# Thrown clear: beside the airframe, on whatever is underneath.
		var side := a.global_basis.x.slide(Vector3.UP).normalized()
		out = a.global_position + (side if side.length() > 0.1 else Vector3.RIGHT) * 2.4 + Vector3.UP * 0.6
	a.stand(self)
	_yaw = atan2(a.global_basis.z.x, a.global_basis.z.z) + a.seat_yaw(seat_id) + _yaw
	aircraft = null
	seat_id = ""
	free_look = false
	_aim_motion = Vector2.ZERO
	_pitch = 0.0
	if aircraft_view:
		_aircraft_third_person = aircraft_view.third_person
		aircraft_view.queue_free()
		aircraft_view = null
	_stand_from_seat(out)
	return true

## Moves to the next free seat, only while the aircraft could be left.
func change_aircraft_seat() -> bool:
	if aircraft == null:
		return false
	var why := aircraft.exit_blocker()
	if why != "":
		condition.notice.emit("Can't change seats: %s" % why.to_lower(), "info")
		return false
	var ids := aircraft.seat_ids()
	var next := ""
	for i in range(1, ids.size()):
		var id: String = ids[(ids.find(seat_id) + i) % ids.size()]
		if not aircraft.occupants.has(id):
			next = id
			break
	if next == "":
		return false
	aircraft.stand(self)
	_aim_motion = Vector2.ZERO
	aircraft.sit(self, next)
	seat_id = next
	if aircraft.pilot() == self and aircraft.pilot_input != null:
		_take_controls(aircraft)
	_cancel_hold()
	_yaw = 0.0
	_pitch = AIR_SEAT_PITCH
	_air_seat_pose()
	reset_physics_interpolation()
	return true

## The vehicle or aircraft this player sits in, or null on foot.
func shell() -> RigidBody3D:
	return vehicle if vehicle != null else aircraft

## Whether this player sits in a vehicle or an aircraft.
func seated() -> bool:
	return vehicle != null or aircraft != null

## The seat camera in use, or null on foot.
func seat_view() -> Node:
	if vehicle_view != null:
		return vehicle_view
	return aircraft_view

## Seated in an aircraft, the pilot flies it whenever free-look is off.
func piloting() -> bool:
	return aircraft != null and aircraft.pilot() == self and aircraft.pilot_input != null

func _settle_in_seat() -> void:
	collider.disabled = true
	velocity = Vector3.ZERO
	_cancel_hold()
	sprinting = false
	crouching = false
	dpm.state.stance = DPMState.Stance.STAND
	dpm.state.action = DPMState.Action.NONE
	dpm.state.grounded = false
	dpm.state.sprinting = false
	dpm.state.fall_speed = 0.0
	dpm.state.swimming = false
	_on_foot_third = view.third_person
	if view.third_person:
		view.set_third_person(false)
	flashlight.visible = false
	body.visible = false
	if weapons.viewmodel != null:
		weapons.viewmodel.visible = false
	_yaw = 0.0

func _stand_from_seat(out: Vector3) -> void:
	_cancel_hold()
	collider.disabled = false
	body.visible = true
	camera.rotation = Vector3.ZERO
	if not remote:
		camera.make_current()
	rotation = Vector3(0.0, _yaw, 0.0)
	head.position.y = EYE_STAND
	global_position = out
	velocity = Vector3.ZERO
	dpm.state.action = DPMState.Action.NONE
	dpm.state.grounded = false
	dpm.state.fall_speed = 0.0
	reset_physics_interpolation()
	if _on_foot_third and not remote and not dead:
		view.set_third_person(true)

## The body rides the aircraft seat upright, facing where the occupant looks.
func _air_seat_pose() -> void:
	var xf := aircraft.global_transform
	var eye := xf * aircraft.seat_eye(seat_id)
	var heading := atan2(xf.basis.z.x, xf.basis.z.z) + aircraft.seat_yaw(seat_id)
	global_transform = Transform3D(Basis(Vector3.UP, heading + _yaw), eye - Vector3.UP * SEAT_EYE)
	head.position.y = SEAT_EYE
	head.rotation = Vector3(_pitch, 0.0, 0.0)

func _update_aircraft_aim(i: AircraftInput) -> void:
	if not i.aiming:
		var view := -aircraft_view.camera.global_basis.z
		i.aim = Vector2(atan2(view.x, -view.z), asin(clampf(view.y, -1.0, 1.0)))
	i.aiming = true
	var scale_rad := float(Game.settings.mouse_sensitivity) * 0.01 * float(Game.settings.aircraft_mouse_sens)
	var limit := deg_to_rad(float(aircraft.flight.f.assist_tilt_deg[0]))
	i.aim.x = wrapf(i.aim.x + _aim_motion.x * scale_rad, -PI, PI)
	var vertical := _aim_motion.y if Game.settings.aircraft_invert_pitch else -_aim_motion.y
	i.aim.y = clampf(i.aim.y + vertical * scale_rad, -limit, limit * 0.7)
	# Keep the normal seat offsets current so releasing aim preserves the view.
	var look := i.aim_direction()
	if aircraft_view.third_person:
		_yaw = angle_difference(i.aim.x, aircraft.flight.heading())
		_pitch = i.aim.y
	else:
		look = aircraft.global_basis.inverse() * look
		_yaw = atan2(-look.x, -look.z)
		_pitch = asin(clampf(look.y, -1.0, 1.0))
	aircraft_view.looked()

## Seated tick in an aircraft: flight controls for the pilot, free-look for everyone, the
## switches, and getting out.
func _fly_seated(dt: float) -> void:
	var a := aircraft
	if remote:
		_yaw = clampf(_yaw,-AircraftView.LOOK_LIMIT,AircraftView.LOOK_LIMIT)
		_pitch = clampf(_pitch,-1.25,1.0)
		_air_seat_pose()
		return
	var can_act := input_enabled and not ui_open and not down and not dead
	var flying := piloting()
	# Passengers always look around; so does a pilot flying by direction, whose mouse is only
	# the camera. A classic pilot looks while holding free-look, or always when the mouse is
	# set not to fly.
	var directional := flying and a.pilot_input.directional
	var aiming := can_act and flying and Input.is_action_pressed("aircraft_mouse_aim")
	free_look = can_act and (not flying or directional or Input.is_action_pressed("aircraft_free_look") or not bool(Game.settings.get("aircraft_mouse_cyclic", true)))
	if aiming:
		free_look = true
	if aircraft_view.third_person:
		_yaw = wrapf(_yaw, -PI, PI)
	else:
		_yaw = clampf(_yaw, -AircraftView.LOOK_LIMIT, AircraftView.LOOK_LIMIT)
	_pitch = clampf(_pitch, -1.25, 1.0)
	world_prompt = false
	focus = null
	spotted_text = ""
	if weapons.viewmodel != null:
		weapons.viewmodel.visible = false
	if flying:
		if can_act:
			a.pilot_input.read_local(free_look, float(Game.settings.get("aircraft_mouse_sens", 1.0)), bool(Game.settings.get("aircraft_invert_pitch", false)))
			if aiming:
				_update_aircraft_aim(a.pilot_input)
			else:
				a.pilot_input.aiming = false
		else:
			a.pilot_input.clear()
	_aim_motion = Vector2.ZERO
	# A gamepad's right stick looks around instead of flying while free-look is held.
	if can_act and not aiming and Input.is_action_pressed("aircraft_free_look") and not Input.get_connected_joypads().is_empty():
		var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if stick.length() > Game.JOY_DEADZONE:
			turn_camera(Vector2(stick.x, -stick.y) * 150.0 * dt)
			aircraft_view.looked()
			if flying:
				a.pilot_input.cyclic = Vector2.ZERO
				a.pilot_input.climb = 0.0
				a.pilot_input.yaw = 0.0
	_air_seat_pose()
	var why := a.exit_blocker()
	focus_prompt = "Get out" if why == "" else ""
	if not can_act:
		_cancel_hold()
		return
	if Input.is_action_just_pressed("view_toggle"):
		aircraft_view.toggle()
	if Input.is_action_just_pressed("scope_zoom_in"):
		aircraft_view.zoom(-0.8)
	if Input.is_action_just_pressed("scope_zoom_out"):
		aircraft_view.zoom(0.8)
	if not Coop.authority():
		Coop.world.fleet.local_switches(self)
		return
	if flying:
		# Flying by direction there is no start-up drill: asking to climb with the engine off
		# starts it, and the climb follows once the rotor is up to speed.
		if directional and Input.is_action_just_pressed("aircraft_climb") and not a.engine_running() and a.flight.rpm < 0.5:
			var why_not := a.start_engine()
			condition.notice.emit(why_not if why_not != "" else "Engine starting · keep holding to lift off at rotor speed", "info")
		if Input.is_action_just_pressed("aircraft_engine"):
			if a.engine_running():
				a.stop_engine()
			else:
				var no := a.start_engine()
				if no != "":
					condition.notice.emit(no, "info")
		if Input.is_action_just_pressed("aircraft_stability") and not directional:
			a.pilot_input.stability = not a.pilot_input.stability
			a.flight.sync_targets()
			condition.notice.emit("Stability assist %s" % ("on" if a.pilot_input.stability else "off"), "info")
		if Input.is_action_just_pressed("aircraft_hover") and not directional:
			a.pilot_input.hover = not a.pilot_input.hover
			condition.notice.emit("Hover hold %s" % ("on" if a.pilot_input.hover else "off"), "info")
		if Input.is_action_just_pressed("aircraft_flare"):
			var status := "Flare deployed" if a.deploy_flare() else "Flares empty"
			condition.notice.emit("%s · %d ready · next in %ds" % [status, a.flares_ready(), a.next_flare_seconds()], "info")
		if Input.is_action_just_pressed("aircraft_searchlight"):
			a.toggle_searchlight()
			Sfx.play("ui_click", -10.0)
	if Input.is_action_just_pressed("aircraft_seat_next"):
		change_aircraft_seat()
	elif Input.is_action_just_pressed("interact"):
		leave_aircraft()

## Free flight along the view in place of the movement solver. Makes no noise.
func _noclip_move(dt: float) -> void:
	var can_act := input_enabled and not ui_open
	move_input = Input.get_vector("move_left", "move_right", "move_forward", "move_back") if can_act else Vector2.ZERO
	if can_act:
		var dir := camera.global_transform.basis * Vector3(move_input.x, 0.0, move_input.y)
		dir.y += Input.get_axis("crouch", "jump")
		var speed := NOCLIP_SPEED * dev_speed_scale * (NOCLIP_FAST if Input.is_action_pressed("sprint") else 1.0)
		global_position += dir.limit_length(1.0) * speed * dt
		if Input.is_action_just_pressed("view_toggle"):
			view.toggle()
		if Input.is_action_just_pressed("flashlight"):
			flashlight.visible = not flashlight.visible
	stamina = max_stamina
	head.position.y = dpm.state.eye
	camera.fov = lerpf(camera.fov, weapons.target_fov(), clampf(dt * 14.0, 0.0, 1.0))
	view.physics_update(dt)
	_update_interaction(dt, can_act)

func _spend_stamina(n: float) -> void:
	n *= helix.mod("consumption_mult")
	if n<=0:
		return
	stamina = maxf(0.0, stamina - n)
	_stamina_delay = 1.1 * character.mod("stamina_delay_mult")
	if stamina <= 0.0:
		exhausted = true
		Sfx.play("breath_heavy", -10.0)

## Mid-vault, mid-climb or swimming: the hands are busy and the weapon cannot be used.
func traversing() -> bool:
	return dpm != null and (dpm.state.swimming or dpm.state.action in [DPMState.Action.VAULT, DPMState.Action.MANTLE])

func swimming() -> bool:
	return dpm != null and dpm.state.swimming

## Swimming costs breath; floating still at the surface gets a little back.
func _swim_stamina(dt: float, i: DPMIntent, lf: float) -> void:
	var cfg := dpm.cfg
	if i.move.length() > 0.3 or i.jump_held or i.crouch:
		if stamina > 0.0:
			var rate := cfg.swim_fast_stamina if dpm.state.swim_fast else cfg.swim_stamina
			_spend_stamina(rate * (1.0 + lf) * character.mod("sprint_drain_mult") * dt)
	elif dpm.state.water_depth <= cfg.swim_float_depth + 0.2:
		stamina = minf(max_stamina, stamina + cfg.swim_tread_regen * dt)

## Developer-only free-aim overlay; does nothing in release builds.
func _toggle_aim_debug() -> void:
	if not DPMAimDebug.enabled():
		return
	if _aim_debug != null:
		_aim_debug.queue_free()
		_aim_debug = null
		return
	_aim_debug = DPMAimDebug.new()
	_aim_debug.player = self
	add_child(_aim_debug)

func _toggle_dpm_debug() -> void:
	if _dpm_debug != null:
		_dpm_debug.queue_free()
		_dpm_debug = null
		return
	_dpm_debug = DPMDebug.new()
	_dpm_debug.player = self
	add_child(_dpm_debug)

## The sound of a visible foot landing.
func _step_sound() -> void:
	if not dpm.state.grounded or dpm.state.action != DPMState.Action.NONE:
		return
	var vol := -14.0
	if sprinting:
		vol = -7.0
	elif dpm.state.stance == DPMState.Stance.PRONE:
		vol = -26.0
	elif crouching:
		vol = -22.0
	var cue := "step_" + str(dpm.state.surface.sound)
	if dpm.ground_query.is_valid() and dpm.contact != Vector3.ONE:
		cue = "wo_step_wet" if dpm.contact.y < .4 else "wo_step_dry"
	Sfx.play(cue, vol, 0.12)

## What the infected hear, spaced by distance walked.
func _step_noise() -> void:
	var radius := 9.0
	if sprinting:
		radius = 20.0
	elif dpm.state.stance == DPMState.Stance.PRONE:
		radius = 1.5
	elif crouching:
		radius = 3.0
	radius *= dpm.state.surface.noise * (1.0 + 0.4 * clampf(load_factor(), 0.0, 1.5))
	radius *= bulky_mult(1.2) * character.mod("noise_mult")
	Stimuli.emit(global_position, radius, "footstep", self)

# ------------------------------------------------------------------ eyes

## Distance blur, and what trained eyes make of poor light. Exposure multiplies the light that
## is there, so a black room stays black.
const BLUR_FROM := 16.0
var _eyes: CameraAttributesPractical = null

func _update_eyes(dt: float) -> void:
	var blur := character.flag("far_blur") and weapons.scope_overlay() <= 0.0
	var inventory_blur: bool = spatial_inventory and not Game.settings.ui_reduce_motion
	var gain := maxf(1.0, character.mod("dark_exposure")) if low_light() else 1.0
	if low_light():
		gain *= helix.mod("dark_mult")
	elif helix.is_active("nocturnal_adaptation") and not Game.settings.ui_reduce_motion:
		gain = 1.14
	if _eyes == null:
		if not blur and not inventory_blur and gain <= 1.0:
			return
		_eyes = CameraAttributesPractical.new()
		_eyes.dof_blur_far_distance = BLUR_FROM
		_eyes.dof_blur_far_transition = 14.0
		_eyes.dof_blur_amount = 0.12
		camera.attributes = _eyes
	_eyes.dof_blur_far_enabled = blur or inventory_blur
	_eyes.dof_blur_amount = .035 if inventory_blur and not blur else .12
	_eyes.exposure_multiplier = move_toward(_eyes.exposure_multiplier, gain, dt * 0.4)

## Dusk, or indoors without power, and no flashlight lit.
func low_light() -> bool:
	if flashlight_on() or tracker == null:
		return false
	if character.condition("dusk"):
		return true
	return Game.raid != null and not tracker.outdoors() and not Game.raid.grid_powered()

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
	# Build mode can consume the press before this physics tick polls Input.
	if interact_consumed:
		can_act = false
		interact_consumed = false
	var previous := focus if world_prompt else null
	world_prompt = false
	focus = null
	focus_prompt = ""
	spotted_text = ""
	var reach := interaction_range + maxf(character.mod("spot_range_add"), character.mod("record_range_add"))
	var q := PhysicsRayQueryParameters3D.create(eye_pos(), eye_pos() + view.use_direction(reach) * reach, 1 | (1 << 4) | (1 << 6))
	q.collide_with_areas = true
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var it := _resolve_interactable(hit.collider)
		var far := eye_pos().distance_to(hit.position) - interaction_range
		if it != null and far > 0.0:
			var limit := character.mod("record_range_add") if it is RecordNote else character.mod("spot_range_add")
			if far <= limit and it.has_method("spotted"):
				spotted_text = it.spotted(self)
		elif it != null and is_instance_valid(it):
			var p: String = it.get_prompt(self)
			if p != "":
				focus = it
				focus_prompt = p
				world_prompt = it is LootContainer or it is LooseItem or it is RecordNote \
					or (it is VehicleInteractPoint and it.kind == "cargo" and not it.vehicle.is_tipped()) \
					or (it is BuildPiece and p.begins_with("[F] Inspect ")) \
					or (it is Infected and p.begins_with("Search "))
				if world_prompt and (previous != it or it.to_global(focus_anchor).distance_to(hit.position) > 0.55):
					focus_anchor = it.to_local(hit.position)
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
			hold_progress += dt * helix.mod("interaction_mult")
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

func interaction_key() -> String:
	if focus_prompt.containsn("unavailable") or focus_prompt.begins_with("Requires") or focus_prompt in ["Seat occupied","Owner permission required"] or focus_prompt.begins_with("Extraction inbound"):
		return ""
	if seated() and focus_prompt.begins_with("Bypassing"):
		return ""
	var timed := not seated() and is_instance_valid(focus) and focus.has_method("get_interact_time") and float(focus.get_interact_time(self)) > 0
	return ("Hold " if timed else "") + Game.key_hint("interact")

func interaction_text() -> String:
	var key := interaction_key()
	return ("[%s]  " % key if key != "" else "") + focus_prompt.trim_prefix("[F] ")

func hold_fraction() -> float:
	return clampf(hold_progress / hold_time, 0.0, 1.0) if hold_target != null and hold_time > 0.0 else 0.0

# ------------------------------------------------------------------ damage

func apply_damage(info: DamageInfo) -> void:
	condition.apply_damage(info)

func apply_hit(info: DamageInfo, hb: Hitbox) -> Dictionary:
	if dead:
		return {"killed": false}
	info.amount *= hb.multiplier
	apply_damage(info)
	return {"killed": dead}

func _add_ballistic_hitbox(zone: String, shape: Shape3D, parent: Node3D, offset: Vector3, mult := 1.0) -> void:
	var hb := Hitbox.make(self, zone, mult, shape)
	parent.add_child(hb)
	hb.position = offset
	_ballistic_hitboxes.append(hb)

func hearing_mult() -> float:
	return character.mod("hearing_range_mult") * helix.mod("hearing_mult")

func on_death() -> void:
	if dead:
		return
	dead = true
	helix.end_all()
	visor.shutdown(camera)
	weapons.set_process(false)
	view.set_third_person(false)
	var tw := create_tween()
	tw.tween_property(head, "position:y", 0.35, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(head, "rotation:z", deg_to_rad(70), 0.9)
	died.emit()

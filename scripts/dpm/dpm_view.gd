class_name DPMView
extends Node
## Presents one simulation through two cameras. In third person the crosshair
## selects a convergence point for the camera and the held weapon.

var player: Player
var third_person := false
var chase: Camera3D
var _showing := false
var _boom := 0.0
var _roll := 0.0
var _kick := 0.0
var _ray := PhysicsRayQueryParameters3D.new()
var _sweep := PhysicsShapeQueryParameters3D.new()
var _sphere := SphereShape3D.new()
enum Mode { FIRST, EXPLORE, SHOULDER, ADS, LOOT, INSPECT, TABLET, VEHICLE }
var mode := Mode.FIRST
var shoulder := 1.0
var sights := 0.0
var _side := 1.0
var _aim := 0.0
var _offset := Vector3.ZERO
var _aim_target := Vector3.ZERO
var _has_aim_target := false
var _boom_basis := Basis.IDENTITY
var _compose := false
var _composition := Transform3D.IDENTITY
var _from := Transform3D.IDENTITY
var _from_fov := 0.0
var _composition_fov := 50.0
var _elapsed := 1.0
var _inspecting := false
var _clear := 1.0
var _aim_side := 1.0
var _was_aiming := false
const HANDOFF := .72

func _ready() -> void:
	name = "View"
	var c := player.dpm.cfg
	_boom = c.chase_distance
	_ray.exclude = [player.get_rid(), player._ballistic_hitboxes[0].get_rid(), player._ballistic_hitboxes[1].get_rid()]
	_sweep.exclude = [player.get_rid()]
	_sweep.collision_mask = DPMEnv.WORLD_AND_DOORS
	_sphere.radius = c.chase_clearance
	_sweep.shape = _sphere
	# The first-person eye sits inside the head, so upper-body parts are not drawn to it.
	player.camera.cull_mask &= ~PlayerBody.UPPER_LAYER
	chase = Camera3D.new()
	chase.name = "ChaseCamera"
	chase.top_level = true
	chase.near = 0.05
	chase.far = player.camera.far
	chase.cull_mask &= ~(PlayerBody.FP_ONLY_LAYER | ThermalSignature.PROXY_LAYER)
	chase.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(chase)

func showing_chase() -> bool:
	return third_person and (_compose or (sights < 1.0 and not player.binoculars_active()))

func shoulder_aiming() -> bool:
	return mode == Mode.SHOULDER and sights < .12 and player.weapons.aim_held

func compose(pose: Transform3D, fov: float) -> void:
	_from = chase.global_transform if _showing else player.camera.global_transform
	_from_fov = chase.fov if _showing else player.camera.fov
	_composition = pose
	_composition_fov = fov
	_compose = true
	_elapsed = 0.0
	_sync()
	_present()

func release_composition() -> void:
	if not _compose:
		return
	_from = chase.global_transform
	_from_fov = chase.fov
	_compose = false
	_inspecting = false
	_elapsed = 0.0
	_sync()

func _unhandled_input(e: InputEvent) -> void:
	if not third_person or player.remote or player.dead or player.ui_open or not player.input_enabled:
		return
	if e.is_action_pressed("shoulder_swap"):
		shoulder = -shoulder
		get_viewport().set_input_as_handled()

func set_third_person(on: bool) -> void:
	if player.remote:
		return
	third_person = on
	if not on:
		release_composition()
		_elapsed = 1.0
		_aim = 0.0
		sights = 0.0
		_was_aiming = false
	elif not _showing and player.is_inside_tree():
		_update_boom(0.0)
		_present()
	_sync()

func toggle() -> void:
	set_third_person(not third_person)

## Changes the live camera only when the view changes, so other cameras are left alone.
func _sync() -> void:
	var tp := showing_chase()
	if tp != _showing:
		_showing = tp
		if tp:
			chase.make_current()
		else:
			player.camera.make_current()
	if player.weapons.viewmodel != null:
		player.weapons.viewmodel.visible = (not tp or (sights >= HANDOFF and not _compose)) and not player.down and not player.seated()
	if not third_person:
		player.camera.rotation = Vector3.ZERO

## Called once per physics tick, after the head has been positioned.
func physics_update(dt: float) -> void:
	_update_first_person(dt)
	if not third_person:
		mode = Mode.TABLET if player.tablet_active else Mode.FIRST
		_sync()
		return
	var aiming := player.weapons.aim_held and not player.ui_open and not player.down and not player.traversing()
	if aiming and not _was_aiming:
		_aim_side = shoulder
	elif not aiming and _was_aiming:
		shoulder = _aim_side
	_was_aiming = aiming
	var instant: bool = Game.settings.ui_reduce_motion
	var step := 1.0 if instant else dt / player.dpm.cfg.sight_transition
	_side = move_toward(_side, shoulder, step * 2.0)
	_aim = move_toward(_aim, float(aiming), step * 1.25)
	sights = move_toward(sights, float(aiming and player.weapons.wants_sights()), step)
	mode = Mode.SHOULDER if aiming else Mode.EXPLORE
	if sights > 0.0:
		mode = Mode.ADS
	if _compose:
		mode = Mode.INSPECT if _inspecting else Mode.LOOT
	if third_person:
		_update_boom(dt)
		_converge_aim()
		_present()
	_sync()

## Small, comfort-limited roll from real sideways acceleration, slides and dives.
func _update_first_person(dt: float) -> void:
	var c := player.dpm.cfg
	var s := player.dpm.state
	var want := 0.0
	var pitch_kick := 0.0
	if Game.settings.head_bob and not player.weapons.is_aiming():
		want = -s.lean.x * c.camera_roll_gain
		match s.action:
			DPMState.Action.SLIDE: want += deg_to_rad(c.camera_slide_roll)
			DPMState.Action.DIVE: want += deg_to_rad(c.camera_slide_roll * 1.4)
			DPMState.Action.STAGGER: want += s.lean.x * 0.3
		pitch_kick = clampf(player._land_dip * c.camera_land_pitch, 0.0, 0.08)
	var limit := deg_to_rad(c.camera_max_roll)
	_roll = lerpf(_roll, clampf(want, -limit, limit), 1.0 - exp(-c.camera_rate * dt))
	_kick = lerpf(_kick, pitch_kick, 1.0 - exp(-c.camera_rate * 1.5 * dt))
	player.head.rotation.z = _roll + player.free_aim_roll
	player.head.rotation.x = clampf(player._pitch - _kick, deg_to_rad(-89), deg_to_rad(89))

func _view_basis() -> Basis:
	return Basis(Vector3.UP, player._yaw) * Basis(Vector3.RIGHT, player._pitch)

func _pivot(origin: Vector3) -> Vector3:
	return origin + Vector3.UP * (player.dpm.state.eye + player.dpm.cfg.chase_height)

## Sweep from inside the capsule, including the rise to the pivot under a ceiling.
func safe_fraction(start: Vector3, motion: Vector3) -> float:
	if motion.is_zero_approx() or player.noclip:
		return 1.0
	_sweep.transform = Transform3D(Basis.IDENTITY, start)
	_sweep.motion = motion
	var space := player.get_world_3d().direct_space_state
	if not space.intersect_shape(_sweep,1).is_empty():
		return 0.0
	var frac := space.cast_motion(_sweep)
	return frac[0] if not frac.is_empty() else 1.0

func safe_origin() -> Vector3:
	return player.global_position + Vector3.UP * minf(player.dpm.state.eye, player.dpm.state.height - 0.33)

func _update_boom(dt: float) -> void:
	var c := player.dpm.cfg
	var b := _view_basis()
	var k := smoothstep(0.0,1.0,_aim)
	# Within 16 cm of the eye at the handoff, so the open ends of the
	# first-person arm mesh stay behind the near field on either shoulder.
	var zoom := smoothstep(0.0,.91,sights)
	var distance := lerpf(c.chase_distance, c.shoulder_distance, k)
	if not Game.settings.ui_reduce_motion:
		distance += .24 * smoothstep(3.5, 5.6, player.dpm.state.horizontal_speed()) * (1.0-k)
	var lateral := lerpf(c.chase_shoulder, c.shoulder_offset, k) * sin(_side * PI * .5)
	var start := safe_origin()
	var goal := _pivot(player.global_position) + b.z * distance
	# Move alongside the head before closing the remaining distance to the sight.
	var delta := goal.lerp(player.eye_pos(),zoom) + b.x * lateral * (1.0-smoothstep(.43,.95,sights)) - start
	var free := safe_fraction(start, delta)
	_clear = free if free < _clear else lerpf(_clear, free, 1.0-exp(-c.chase_return_rate*dt))
	_boom = distance * _clear * (1.0-zoom)
	# Keep the swept offset and its heading together. Mouse input can change
	# yaw and pitch between ticks, shifting the survivor in the frame.
	_boom_basis = b
	_offset = start + delta * _clear - player.global_position

## The host derives convergence itself. A guest cannot supply a target or ray origin.
func remote_aim(dt: float) -> void:
	_aim = move_toward(_aim,float(player.weapons.aim_held),dt*5.0)
	_side = move_toward(_side,shoulder,dt*8.0)
	_update_boom(dt)
	_converge_aim()

func _converge_aim() -> void:
	var c := player.dpm.cfg
	var b := _view_basis()
	_has_aim_target = false
	if sights >= 1.0 or _compose:
		player.camera.rotation = Vector3.ZERO
		return
	var view_from := player.global_position + _offset
	var forward: Vector3 = b * Vector3.FORWARD
	_ray.from = view_from
	_ray.to = view_from + forward * c.chase_aim_range
	_ray.collision_mask = DPMEnv.WORLD_AND_DOORS | (1 << 2) | (1 << 3)
	_ray.collide_with_areas = true
	var hit := player.get_world_3d().direct_space_state.intersect_ray(_ray)
	var target: Vector3 = hit.position if not hit.is_empty() else _ray.to
	var eye := player.camera.global_position
	var to := target - eye
	# Very close targets can sit beside or behind the eye. Then simply aim straight.
	if to.length() < 0.6 or to.normalized().dot(forward) < 0.5:
		player.camera.rotation = Vector3.ZERO
		return
	_aim_target = target
	_has_aim_target = true
	player.camera.look_at(target, Vector3.UP)

func muzzle_aim(origin: Vector3, direction: Vector3) -> Vector3:
	if not _has_aim_target:
		return direction
	var forward := player.look_dir()
	var toward := origin.direction_to(_aim_target)
	if toward.dot(forward) <= 0.5:
		return direction
	return Quaternion(forward, toward) * direction

## A trigger may sit in front of the scenery selected for ballistics. Give the
## use ray its own convergence point, keeping its origin and reach at the eye.
func use_direction(reach: float) -> Vector3:
	if not player.orbiting() or sights > .0 or _compose or player.weapons.aim_held:
		return player.look_dir()
	var forward := -_view_basis().z
	_ray.from = player.global_position + _offset
	_ray.to = _ray.from + forward * (reach + _offset.length())
	_ray.collision_mask = DPMEnv.WORLD_AND_DOORS | (1 << 4)
	_ray.collide_with_areas = true
	var hit := player.get_world_3d().direct_space_state.intersect_ray(_ray)
	if not hit.is_empty():
		var to: Vector3 = hit.position - player.eye_pos()
		if to.dot(forward) > .1 and to.normalized().dot(forward) > .5:
			return to.normalized()
	return player.look_dir()

func _process(dt: float) -> void:
	if player.seated():
		mode = Mode.VEHICLE
		return
	if not third_person or player == null or player.dead:
		return
	_elapsed += dt
	_present()

func _present() -> void:
	var b := _boom_basis.slerp(player.camera.global_basis.orthonormalized(),smoothstep(.6,1.0,sights))
	var origin := player.get_global_transform_interpolated().origin + _offset
	var goal := Transform3D(b,origin)
	var fov := lerpf(float(Game.settings.fov) - 9.0 * _aim, player.camera.fov, smoothstep(0.0,1.0,sights))
	if _compose:
		goal = _composition
		fov = _composition_fov
	var t := 1.0 if Game.settings.ui_reduce_motion else smoothstep(0.0, .32 if _compose else .16, _elapsed)
	if t < 1.0:
		goal = _from.interpolate_with(goal,t)
		var start := safe_origin()
		goal.origin = start.lerp(goal.origin, safe_fraction(start,goal.origin-start))
		fov = lerpf(_from_fov,fov,t)
	chase.global_transform = goal
	chase.fov = fov
	chase.attributes = player.camera.attributes
	var inside := not _compose and ((_boom < .36 and _clear < .9) or sights >= HANDOFF)
	chase.cull_mask = player.camera.cull_mask if inside else (player.camera.cull_mask | PlayerBody.UPPER_LAYER) & ~PlayerBody.FP_ONLY_LAYER
	chase.near = player.camera.near if inside else .05

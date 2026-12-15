class_name DPMView
extends Node
## Presents one simulation through two cameras. Switching changes only what is drawn.
## The first-person camera stays the aim authority. In third person it is turned toward
## whatever is under the crosshair, so shots land where the player is looking.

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

func _ready() -> void:
	name = "View"
	var c := player.dpm.cfg
	_boom = c.chase_distance
	_ray.exclude = [player.get_rid()]
	_sweep.exclude = [player.get_rid()]
	_sweep.collision_mask = 1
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

## Third person is dropped while aiming, so sights and scopes keep working.
func showing_chase() -> bool:
	return third_person and not player.weapons.is_aiming()

func set_third_person(on: bool) -> void:
	third_person = on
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
		player.weapons.viewmodel.visible = not tp
	if not third_person:
		player.camera.rotation = Vector3.ZERO

## Called once per physics tick, after the head has been positioned.
func physics_update(dt: float) -> void:
	_sync()
	_update_first_person(dt)
	if third_person:
		_update_boom(dt)
		_converge_aim()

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

## How far the camera can sit behind the character without entering geometry.
func _update_boom(dt: float) -> void:
	var c := player.dpm.cfg
	var b := _view_basis()
	var from := _pivot(player.global_position)
	var offset: Vector3 = b * Vector3(c.chase_shoulder, 0.0, c.chase_distance)
	var space := player.get_world_3d().direct_space_state
	_sweep.transform = Transform3D(Basis.IDENTITY, from)
	_sweep.motion = offset
	var frac: PackedFloat32Array = space.cast_motion(_sweep)
	var free := c.chase_distance * (frac[0] if frac.size() > 0 else 1.0)
	# Pull in immediately so walls never block the view, then ease back out.
	_boom = free if free < _boom else lerpf(_boom, free, 1.0 - exp(-c.chase_return_rate * dt))

func _converge_aim() -> void:
	var c := player.dpm.cfg
	var b := _view_basis()
	var view_from := _pivot(player.global_position) + b * (Vector3(c.chase_shoulder, 0.0, c.chase_distance) * (_boom / c.chase_distance))
	var forward: Vector3 = b * Vector3.FORWARD
	_ray.from = view_from
	_ray.to = view_from + forward * c.chase_aim_range
	_ray.collision_mask = 1 | (1 << 2) | (1 << 3)
	_ray.collide_with_areas = true
	var hit := player.get_world_3d().direct_space_state.intersect_ray(_ray)
	var target: Vector3 = hit.position if not hit.is_empty() else _ray.to
	var eye := player.camera.global_position
	var to := target - eye
	# Very close targets can sit beside or behind the eye. Then simply aim straight.
	if to.length() < 0.6 or to.normalized().dot(forward) < 0.5:
		player.camera.rotation = Vector3.ZERO
		return
	player.camera.look_at(target, Vector3.UP)

func _process(_dt: float) -> void:
	if not third_person or player == null or player.dead:
		return
	var c := player.dpm.cfg
	var b := _view_basis()
	var origin := player.get_global_transform_interpolated().origin
	var offset := Vector3(c.chase_shoulder, 0.0, c.chase_distance) * (_boom / c.chase_distance)
	chase.global_transform = Transform3D(b, _pivot(origin) + b * offset)
	chase.fov = player.camera.fov

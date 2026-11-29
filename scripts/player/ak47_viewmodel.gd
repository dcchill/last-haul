extends Node3D
## Standalone first-person AK-47. Add this node as a child of any Camera3D.
## Last Haul itself draws the gun through PlayerWeapons; this is a drop-in example for
## other scenes and projects, and only needs the GLB from tools/weapons/ak47/build_ak47.py.
## Inputs are optional: an action missing from the InputMap is ignored.

signal fired(muzzle: Transform3D)
signal reload_finished

@export var model_path := "res://assets/weapons/ak47/ak47.glb"
@export var fire_action := &"fire"
@export var reload_action := &"reload"
@export var aim_action := &"aim"
## Off: you call fire(), reload() and toggle_aim() yourself.
@export var read_input := true

@export_group("Pose")
## Where the pistol grip sits at the hip, in camera space.
@export var hip_position := Vector3(0.15, -0.2, -0.3)
## Distance from the eye to the rear sight when aiming.
@export var eye_relief := 0.22
@export var aim_speed := 9.0

@export_group("Fire")
@export var rounds_per_minute := 600.0
@export var kick_back := 0.035
@export var kick_up_degrees := 2.2
@export var trigger_degrees := 18.0
@export var handle_travel := 0.055

@export_group("Motion")
@export var sway_per_pixel := 0.0006
@export var sway_limit := 0.05
@export var bob_amount := 0.011
@export var bob_rate := 9.0

var aiming := false
var reloading := false

var gun: Node3D
var magazine: Node3D
var charging_handle: Node3D
var trigger: Node3D
var muzzle_point: Node3D
var ads_point: Node3D

# Offsets the tweens write and _process adds on top of the hip / ADS pose.
var _kick := 0.0
var _reload_tilt := 0.0
var _aim_t := 0.0
var _sway := Vector2.ZERO
var _bob_t := 0.0
var _move := 0.0
var _last_pos := Vector3.ZERO
var _cooldown := 0.0
var _ads_local := Vector3.ZERO
var _mag_rest := Vector3.ZERO
var _handle_rest := Vector3.ZERO
var _fire_tween: Tween
var _handle_tween: Tween
var _reload_tween: Tween

func _ready() -> void:
	var scene := load(model_path) as PackedScene
	if scene == null:
		push_error("AK-47 model not found: " + model_path)
		set_process(false)
		set_process_input(false)
		return
	gun = scene.instantiate() as Node3D
	add_child(gun)
	magazine = gun.find_child("Magazine", true, false) as Node3D
	charging_handle = gun.find_child("ChargingHandle", true, false) as Node3D
	trigger = gun.find_child("Trigger", true, false) as Node3D
	muzzle_point = gun.find_child("Muzzle_Point", true, false) as Node3D
	ads_point = gun.find_child("ADS_Point", true, false) as Node3D
	for n in [magazine, charging_handle, trigger, muzzle_point, ads_point]:
		if n == null:
			push_error("%s is missing an AK-47 part" % model_path)
			set_process(false)
			set_process_input(false)
			return
	_mag_rest = magazine.position
	_handle_rest = charging_handle.position
	# ADS_Point in the gun's own frame, however deep the importer nested it.
	_ads_local = gun.global_transform.affine_inverse() * ads_point.global_position
	for mi in gun.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_last_pos = global_position
	_place()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_sway += (event as InputEventMouseMotion).relative * sway_per_pixel
		_sway = _sway.limit_length(sway_limit)

func _process(dt: float) -> void:
	_cooldown = maxf(0.0, _cooldown - dt)
	if read_input:
		if _pressed(aim_action):
			toggle_aim()
		if _pressed(reload_action):
			reload()
		if InputMap.has_action(fire_action) and Input.is_action_pressed(fire_action):
			fire()
	_aim_t = lerpf(_aim_t, 1.0 if aiming and not reloading else 0.0, 1.0 - exp(-aim_speed * dt))
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
	# Speed is measured from the node itself, so any kind of player controller works.
	var moved := global_position - _last_pos
	_last_pos = global_position
	var speed := Vector2(moved.x, moved.z).length() / maxf(dt, 0.0001)
	_move = lerpf(_move, clampf(speed / 4.0, 0.0, 1.2), 1.0 - exp(-8.0 * dt))
	_bob_t += dt * bob_rate * _move
	_place()

func _pressed(action: StringName) -> bool:
	return InputMap.has_action(action) and Input.is_action_just_pressed(action)

func _place() -> void:
	var aim := smoothstep(0.0, 1.0, _aim_t)
	# With the gun unrotated, this puts ADS_Point exactly on the camera's forward axis.
	var ads_position := Vector3(0, 0, -eye_relief) - _ads_local
	var loose := 1.0 - aim * 0.9
	var pos := hip_position.lerp(ads_position, aim)
	pos += Vector3(sin(_bob_t), -absf(cos(_bob_t)), 0.0) * bob_amount * _move * loose
	pos += Vector3(-_sway.x, _sway.y, 0.0) * 0.25 * loose
	pos += Vector3(0.0, 0.0, kick_back) * _kick * (1.0 - aim * 0.4)
	pos += Vector3(-0.04, 0.02, 0.04) * _reload_tilt
	var rot := Vector3(_sway.y, _sway.x, _sway.x * 0.6) * loose
	rot.x += deg_to_rad(kick_up_degrees) * _kick * (1.0 - aim * 0.6)
	rot.z += sin(_bob_t) * 0.02 * _move * loose
	rot += Vector3(0.3, 0.12, -0.4) * _reload_tilt
	gun.position = pos
	gun.rotation = rot

# ------------------------------------------------------------------ actions

func toggle_aim() -> void:
	aiming = not aiming

## One shot. Returns false while reloading or between rounds.
func fire() -> bool:
	if reloading or _cooldown > 0.0:
		return false
	var cycle := 60.0 / rounds_per_minute
	_cooldown = cycle
	_stop(_fire_tween)
	_fire_tween = create_tween().set_parallel()
	_fire_tween.tween_property(self, "_kick", 1.0, cycle * 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_fire_tween.tween_property(self, "_kick", 0.0, 0.18).set_delay(cycle * 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_fire_tween.tween_property(trigger, "rotation:x", deg_to_rad(trigger_degrees) * -1.0, cycle * 0.2)
	_fire_tween.tween_property(trigger, "rotation:x", 0.0, cycle * 0.5).set_delay(cycle * 0.4)
	_pull_handle(cycle * 0.3, cycle * 0.55)
	fired.emit(muzzle_point.global_transform)
	return true

func reload() -> void:
	if reloading:
		return
	reloading = true
	_stop(_reload_tween)
	var t := create_tween()
	_reload_tween = t
	t.tween_property(self, "_reload_tilt", 1.0, 0.25).set_trans(Tween.TRANS_SINE)
	# Magazine rocks forward out of the catch, then drops.
	t.tween_property(magazine, "rotation:x", 0.35, 0.12).set_trans(Tween.TRANS_SINE)
	t.tween_property(magazine, "position", _mag_rest + Vector3(0.0, -0.45, -0.03), 0.3) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_interval(0.25)
	# A fresh one comes up, hooks in at the front and rocks back.
	t.tween_property(magazine, "position", _mag_rest + Vector3(0.0, -0.012, -0.004), 0.35) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(magazine, "rotation:x", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(magazine, "position", _mag_rest, 0.14).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.12)
	t.tween_callback(_pull_handle.bind(0.16, 0.08))
	t.tween_interval(0.3)
	t.tween_property(self, "_reload_tilt", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_reload_done)

func _reload_done() -> void:
	reloading = false
	reload_finished.emit()

func _pull_handle(back: float, forward: float) -> void:
	_stop(_handle_tween)
	_handle_tween = create_tween()
	_handle_tween.tween_property(charging_handle, "position:z", _handle_rest.z + handle_travel, back) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_handle_tween.tween_property(charging_handle, "position:z", _handle_rest.z, forward) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func _stop(t: Tween) -> void:
	if t != null and t.is_valid():
		t.kill()

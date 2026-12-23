class_name VehicleView
extends Node
## The seated player's two cameras and the little they are told on screen. First person sits
## at the seat's eye and tilts with the body; third person follows the car and stays level.
## The player's yaw and pitch are relative to the car while seated.

const LOOK_LIMIT := deg_to_rad(150.0)
const CHASE_MIN := 4.0
const CHASE_MAX := 14.0

var player: Player
var camera := Camera3D.new()
var third_person := false
var distance := 6.0
var _label: Label
var _layer := CanvasLayer.new()
var _sway := Vector3.ZERO
var _last_velocity := Vector3.ZERO
var _accel := Vector3.ZERO
var _sweep := PhysicsShapeQueryParameters3D.new()
var _sphere := SphereShape3D.new()

func _ready() -> void:
	name = "VehicleView"
	camera.top_level = true
	camera.near = 0.04
	camera.far = player.camera.far
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# The first-person body is hidden while seated; keep its layers out of this view too.
	camera.cull_mask &= ~(PlayerBody.UPPER_LAYER | PlayerBody.FP_ONLY_LAYER | ThermalSignature.PROXY_LAYER)
	add_child(camera)
	camera.make_current()
	_sphere.radius = 0.25
	_sweep.shape = _sphere
	_sweep.collision_mask = Vehicle.WORLD_MASK
	add_child(_layer)
	_label = UITheme.label("", 15, UITheme.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.offset_right = -24
	_label.offset_bottom = -110
	_label.add_theme_stylebox_override("normal",UITheme.surface(UITheme.SHADOW,UITheme.Design.RUST,14,8,4))
	_layer.add_child(_label)
	_place(1.0)

func toggle() -> void:
	third_person = not third_person

func zoom(step: float) -> void:
	distance = clampf(distance + step, CHASE_MIN, CHASE_MAX)

## Felt movement, from the car's change of velocity each tick.
func _physics_process(dt: float) -> void:
	var v := player.vehicle
	if v == null or dt <= 0.0:
		return
	_accel = v.global_basis.inverse() * ((v.linear_velocity - _last_velocity) / dt)
	_last_velocity = v.linear_velocity

func _process(dt: float) -> void:
	if player.vehicle == null:
		return
	_place(dt)
	_layer.visible = not player.tablet_active
	_hud()

func _place(dt: float) -> void:
	camera.set_cull_mask_value(11,third_person)
	var v := player.vehicle
	var xf := v.get_global_transform_interpolated()
	camera.fov = Game.settings.fov
	if third_person:
		var heading := atan2(xf.basis.z.x, xf.basis.z.z)
		var turn := Basis(Vector3.UP, heading + player._yaw) * Basis(Vector3.RIGHT, clampf(player._pitch - 0.2, -1.1, 0.45))
		var target := xf.origin + Vector3.UP * 1.8
		var offset := turn * Vector3(0.0, 0.0, distance)
		var space := player.get_world_3d().direct_space_state
		_sweep.exclude = [v.get_rid(), player.get_rid()]
		_sweep.transform = Transform3D(Basis.IDENTITY, target)
		_sweep.motion = offset
		var free: PackedFloat32Array = space.cast_motion(_sweep)
		camera.global_transform = Transform3D(turn, target + offset * (free[0] if free.size() > 0 else 1.0))
		return
	var want := Vector3.ZERO
	if Game.settings.head_bob:
		want = (-_accel * 0.0025).limit_length(0.035)
	_sway = _sway.lerp(want, 1.0 - exp(-8.0 * dt))
	var body := xf.basis.orthonormalized()
	var eye := xf * v.seat_eye(player.seat_id) + body * _sway
	camera.global_transform = Transform3D(body * Basis(Vector3.UP, player._yaw) * Basis(Vector3.RIGHT, player._pitch), eye)

## First person reads the dashboard; third person gets the few figures it needs.
func _hud() -> void:
	var v := player.vehicle
	var d := v.drive
	var lines: Array[String] = []
	if d.flooded:
		lines.append("ENGINE FLOODED")
	elif d.cranking > 0.0:
		lines.append("Starting...")
	elif not d.engine_running and player.seat_id == "driver":
		lines.append("Engine off  [%s]" % Game.key_hint("vehicle_ignition"))
	var st := v.state
	if third_person:
		lines.append("%d km/h   fuel %d%%" % [roundi(v.speed_kmh()), ceili(100.0 * st.fuel_l / maxf(st.fuel_capacity(), 0.01))])
		if st.overheating():
			lines.append("OVERHEATING")
		if st.fuel_l < VehicleState.LOW_FUEL_L:
			lines.append("LOW FUEL")
		if not st.can_crank():
			lines.append("BATTERY FLAT")
		if st.condition("engine") < 0.5:
			lines.append("ENGINE DAMAGED")
	if v.is_overturned():
		lines.append("OVERTURNED")
	lines.append("%s   [%s] Seat  [%s] View%s" % [v.seat(player.seat_id).name, Game.key_hint("vehicle_seat_next"), Game.key_hint("view_toggle"), "  [%s] Lights" % Game.key_hint("vehicle_lights") if player.seat_id == "driver" else ""])
	_label.text = "\n".join(lines)
	_label.visible = not player.ui_open
	_label.add_theme_color_override("font_color",UITheme.WARN if d.flooded or st.overheating() else UITheme.TEXT)

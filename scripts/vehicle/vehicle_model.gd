class_name VehicleModel
extends Node3D
## Draws a Vehicle from its GLB: wheels on their suspension, openings, broken windows,
## steering wheel, dashboard and headlights. The nodes are named by the definition's
## "model" block. Presentation only; it reads the vehicle and changes nothing in it.

const SWING_DEG_PER_S := 170.0
const NEEDLE_SWEEP := deg_to_rad(120.0)

var vehicle: Vehicle
var spec: Dictionary
var _scene: Node3D
## Opening id -> {node, axis, target (radians), angle}
var _openings: Dictionary = {}
var _windows: Dictionary = {}
var _needles: Dictionary = {}
var _warnings: Dictionary = {}
var _steering: Node3D
var _lamps: Array[SpotLight3D] = []
var _wheel_meshes: Array[Node3D] = []
var _painted := ""
## Body surfaces named "Paint" in the GLB: [mesh, surface index, the material to tint].
var _paint_surfaces: Array = []

func setup(v: Vehicle) -> void:
	vehicle = v
	spec = v.def.model
	name = "Model"
	_scene = (load(spec.scene) as PackedScene).instantiate()
	# The GLB's nose is +Z; the vehicle's is -Z.
	_scene.rotation.y = PI
	add_child(_scene)
	for id: String in spec.openings:
		var o: Dictionary = spec.openings[id]
		var node := _find(o.node)
		if node != null:
			_openings[id] = {"node": node, "axis": Vehicle._vec(o.axis).normalized(), "target": deg_to_rad(o.degrees), "angle": 0.0}
	for id: String in spec.windows:
		_windows[id] = _find(spec.windows[id])
	for id: String in spec.needles:
		_needles[id] = _find(spec.needles[id].node)
	for id: String in spec.warnings:
		_warnings[id] = _find(spec.warnings[id])
		if _warnings[id] != null:
			_warnings[id].visible = false
	_steering = _find(spec.steering.node)
	for i in v.drive.wheels.size():
		var mesh := _find(spec.wheels[i])
		if mesh == null:
			continue
		var wheel: VehicleDrive.Wheel = v.drive.wheels[i]
		var pivot := Node3D.new()
		pivot.position = Vector3(wheel.mount.x, float(v.def.wheels.radius), wheel.mount.z)
		mesh.get_parent().remove_child(mesh)
		mesh.owner = null
		pivot.add_child(mesh)
		mesh.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		v.add_child(pivot)
		wheel.visual = pivot
		_wheel_meshes.append(mesh)
	for at: Array in spec.headlights:
		var lamp := SpotLight3D.new()
		lamp.position = Vehicle._vec(at)
		lamp.rotation.x = deg_to_rad(-4.0)
		lamp.light_color = Color(1.0, 0.92, 0.76)
		lamp.light_energy = 6.0
		lamp.spot_range = 45.0
		lamp.spot_angle = 32.0
		lamp.spot_attenuation = 0.9
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)

## Tints every surface the model calls Paint. Each gets its own copy of the material so
## other vehicles built from the same scene keep theirs.
func apply_paint(id: String) -> void:
	if id == _painted:
		return
	_painted = id
	if _paint_surfaces.is_empty():
		for mi in _scene.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			for i in m.mesh.get_surface_count():
				var mat := m.mesh.surface_get_material(i)
				if mat is StandardMaterial3D and String(mat.resource_name) == "Paint":
					var own := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					m.set_surface_override_material(i, own)
					_paint_surfaces.append(own)
	var c: Array = (VehicleDB.data().get("paints", {}) as Dictionary).get(id, {}).get("color", [])
	if c.size() < 3:
		return
	for own: StandardMaterial3D in _paint_surfaces:
		own.albedo_color = Color(c[0], c[1], c[2])

func painted_surfaces() -> int:
	return _paint_surfaces.size()

func _find(node_name: String) -> Node3D:
	var n := _scene.find_child(node_name, true, false) as Node3D
	if n == null:
		push_error("Vehicle model %s has no node '%s'" % [spec.scene, node_name])
	return n

func opening_node(id: String) -> Node3D:
	return _openings[id].node if _openings.has(id) else null

func window_node(id: String) -> Node3D:
	return _windows.get(id)

func needle_node(id: String) -> Node3D:
	return _needles.get(id)

func _process(dt: float) -> void:
	if vehicle == null:
		return
	for id: String in _openings:
		var o: Dictionary = _openings[id]
		var want: float = o.target if vehicle.shows_open(id) else 0.0
		if o.angle != want:
			o.angle = move_toward(o.angle, want, deg_to_rad(SWING_DEG_PER_S) * dt)
			(o.node as Node3D).basis = Basis(o.axis, o.angle)
	var st := vehicle.state
	apply_paint(st.paint)
	for id: String in _windows:
		if _windows[id] != null:
			_windows[id].visible = not vehicle.window_gone(id)
	for id: String in _openings:
		var door := st.slot_for("door", "door", id)
		if door != "":
			(_openings[id].node as Node3D).visible = st.installed(door)
	for i in _wheel_meshes.size():
		var tyre := st.slot_for("tire", "wheel", i)
		_wheel_meshes[i].visible = tyre == "" or st.installed(tyre)
		_wheel_meshes[i].scale = Vector3.ONE * st.wheel_radius(i)
	for i in _lamps.size():
		var health := st.lamp(i)
		_lamps[i].visible = vehicle.lights_on and st.powered() and health > 0.0
		_lamps[i].light_energy = 6.0 * health
	_dashboard(dt)

func _dashboard(dt: float) -> void:
	var d := vehicle.drive
	if _steering != null:
		_steering.basis = Basis(Vehicle._vec(spec.steering.axis).normalized(), -d.steer_angle * float(spec.steering.ratio))
	var st := vehicle.state
	var values := {"speed": vehicle.speed_kmh(), "rpm": d.rpm, "fuel": st.fuel_l / maxf(st.fuel_capacity(), 0.01),
		"temp": remap(st.temp_c, 20.0, float(vehicle.def.cooling.cutout), 0.0, 1.0)}
	for id: String in _needles:
		var needle: Node3D = _needles[id]
		if needle == null:
			continue
		var frac := clampf(float(values.get(id, 0.0)) / float(spec.needles[id].max), 0.0, 1.0)
		var want := lerpf(-NEEDLE_SWEEP, NEEDLE_SWEEP, frac)
		needle.rotation.z = lerp_angle(needle.rotation.z, want, 1.0 - exp(-14.0 * dt))
	for id: String in _warnings:
		if _warnings[id] == null:
			continue
		var lit := false
		match id:
			"engine": lit = d.flooded or st.overheating() or st.condition("engine") < 0.5
			"battery": lit = d.cranking > 0.0 or not st.can_crank()
			"fuel": lit = st.fuel_l < VehicleState.LOW_FUEL_L
		_warnings[id].visible = lit

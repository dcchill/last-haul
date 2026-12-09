class_name ThermalSignature
extends Node
## A heat signature a thermal optic can see: players, scavengers, infected, corpses, fires and running
## machinery. It runs no temperature simulation of its own. It reads the actor's existing one (an
## infected's InfectedThermal tissue temperature, a player's core temperature, a machine's running
## state) and shapes it with a profile from thermal.json "thermal_optic.profiles".
##
## Only while some thermal optic is imaging (set_imaging) does it build proxies: copies of the actor's
## MeshInstance3Ds sharing their mesh, skin and skeleton, on PROXY_LAYER, which only a thermal scope
## camera renders. They are real geometry in the world, so walls, terrain and doors hide them exactly as
## they hide the actor, and nothing is ever seen through a wall. The main camera never draws the layer.

const PROXY_LAYER := 1 << 19
const PROXY_SHADER := preload("res://assets/shaders/thermal/thermal_proxy.gdshader")

## Every signature in the scene tree.
static var registry: Array = []
## Thermal optics currently imaging. Proxies exist only while this is above zero.
static var _viewers := 0
static var _material: ShaderMaterial

var profile := "human"
## The node whose meshes are copied.
var root: Node3D
## Returns the actor's own temperature in Celsius ("tissue" and "body" profiles).
var source := Callable()
## Machines: returns whether it is running.
var running := Callable()
var machine_type := ""
## The player this signature belongs to; that player's own optic skips it.
var holder: Object = null
## Set by whatever reads the signature: what the sensor receives, after the atmosphere.
var apparent_c := NAN
var _dead_at := -1.0
var _dead_c := 0.0
var _proxies: Array = []

## Adds a signature under `owner` that copies the meshes below `mesh_root`.
static func attach(owner: Node, kind: String, mesh_root: Node3D, temperature := Callable()) -> ThermalSignature:
	var s := ThermalSignature.new()
	s.name = "ThermalSignature"
	s.profile = kind
	s.root = mesh_root
	s.source = temperature
	owner.add_child(s)
	return s

static func cfg() -> Dictionary:
	return ThermalOptic.cfg().get("profiles", {})

func _enter_tree() -> void:
	if not self in registry:
		registry.append(self)
	if _viewers > 0:
		_build_proxies.call_deferred()

func _exit_tree() -> void:
	registry.erase(self)
	_free_proxies()

## Reference-counted by the optics that are imaging: the first builds every proxy, the last frees them.
static func set_imaging(on: bool) -> void:
	var before := _viewers
	_viewers = maxi(0, _viewers + (1 if on else -1))
	if before == 0 and _viewers > 0:
		for s in registry:
			s._build_proxies()
	elif before > 0 and _viewers == 0:
		for s in registry:
			s._free_proxies()

static func imaging() -> bool:
	return _viewers > 0

## Simulation time the signatures cool on: the raid's thermal clock when there is one.
static func now() -> float:
	if Game.raid != null and Game.raid.get("thermal") != null:
		return (Game.raid.thermal as ThermalWorld).sim_time
	return Time.get_ticks_msec() / 1000.0

func world_position() -> Vector3:
	var at: Node = root if root != null and is_instance_valid(root) else get_parent()
	return (at as Node3D).global_position if at is Node3D and at.is_inside_tree() else Vector3.ZERO

## The actor died at `now` (seconds): from here on it is a corpse cooling toward the air.
func mark_dead(now: float, ambient_c: float) -> void:
	if _dead_at >= 0.0:
		return
	_dead_c = surface_c(ambient_c, now)
	_dead_at = now
	for p in _proxies:
		if is_instance_valid(p):
			p.set_instance_shader_parameter("irregular", 0.0)

func is_corpse() -> bool:
	return _dead_at >= 0.0

func is_fire() -> bool:
	return profile == "machine" and bool(_machine_cfg().get("fire", false)) and _is_running()

func _machine_cfg() -> Dictionary:
	return (ThermalOptic.cfg().get("machines", {}) as Dictionary).get(machine_type, {})

func _is_running() -> bool:
	return running.is_valid() and bool(running.call())

## Surface temperature in Celsius at simulation time `now`, given the air around it.
func surface_c(ambient_c: float, now: float) -> float:
	var p: Dictionary = cfg().get(profile, {})
	if _dead_at >= 0.0:
		var tau := float(cfg().get("corpse", {}).get("cool_tau_s", 900.0))
		return Thermal.relax(_dead_c, ambient_c, tau, now - _dead_at)
	var t := ambient_c
	match String(p.get("kind", "fixed")):
		"fixed":
			t = float(p.get("surface_c", 33.0))
		"body":
			t = (float(source.call()) if source.is_valid() else 37.0) + float(p.get("skin_offset_c", -4.0))
		"tissue":
			t = (float(source.call()) if source.is_valid() else ambient_c) + float(p.get("offset_c", 0.0))
		"machine":
			var m := _machine_cfg()
			if _is_running():
				t = float(m.running_c) if m.has("running_c") else ambient_c + float(m.get("running_add_c", 8.0))
	# Low-contrast skin (the stalker) sits closer to the air around it.
	return lerpf(ambient_c, t, float(p.get("contrast", 1.0)))

## Patchy heat across the body, 0..1 (the brute's irregular distribution).
func irregular() -> float:
	return 0.0 if _dead_at >= 0.0 else float(cfg().get(profile, {}).get("irregular", 0.0))

## Pushes what the sensor sees into the proxies.
func display(apparent: float, ambient_c: float) -> void:
	apparent_c = apparent
	for p in _proxies:
		if is_instance_valid(p):
			p.set_instance_shader_parameter("heat_c", apparent)
			p.set_instance_shader_parameter("ambient_c", ambient_c)

func proxy_count() -> int:
	return _proxies.size()

func _build_proxies() -> void:
	_free_proxies()
	if root == null or not is_instance_valid(root) or not is_inside_tree():
		return
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = PROXY_SHADER
	for src in root.find_children("*", "MeshInstance3D", true, false) + ([root] if root is MeshInstance3D else []):
		var mi := src as MeshInstance3D
		if mi.mesh == null or mi.has_meta("thermal_proxy"):
			continue
		var proxy := MeshInstance3D.new()
		proxy.name = "ThermalProxy"
		proxy.set_meta("thermal_proxy", true)
		proxy.mesh = mi.mesh
		proxy.skin = mi.skin
		proxy.layers = PROXY_LAYER
		proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		proxy.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		proxy.material_override = _material
		proxy.extra_cull_margin = mi.extra_cull_margin
		mi.add_child(proxy)
		var skeleton := mi.get_node_or_null(mi.skeleton) if not mi.skeleton.is_empty() else null
		if skeleton is Skeleton3D:
			proxy.skeleton = proxy.get_path_to(skeleton)
		proxy.set_instance_shader_parameter("irregular", irregular())
		proxy.set_instance_shader_parameter("seed", float(get_instance_id() % 977))
		if not is_nan(apparent_c):
			proxy.set_instance_shader_parameter("heat_c", apparent_c)
		_proxies.append(proxy)
	# A machine whose own model is small (a fire site's marker) radiates from a body of this size.
	var size: Array = _machine_cfg().get("size", []) if profile == "machine" else []
	if size.size() == 3:
		var heat := MeshInstance3D.new()
		heat.name = "ThermalProxy"
		heat.set_meta("thermal_proxy", true)
		var bm := BoxMesh.new()
		bm.size = Vector3(float(size[0]), float(size[1]), float(size[2]))
		heat.mesh = bm
		heat.position = Vector3.UP * float(size[1]) * 0.5
		heat.layers = PROXY_LAYER
		heat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		heat.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		heat.material_override = _material
		root.add_child(heat)
		if not is_nan(apparent_c):
			heat.set_instance_shader_parameter("heat_c", apparent_c)
		_proxies.append(heat)

func _free_proxies() -> void:
	for p in _proxies:
		if is_instance_valid(p):
			p.queue_free()
	_proxies.clear()

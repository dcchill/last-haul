class_name ThermalMachines
extends Node
## Places and runs a raid's machines. Rooms get theirs by kind from data, so a new
## building gains refrigeration or heating without any per-building code. Placement
## uses its own seeded RNG so it never shifts loot or spawns.

var world: ThermalWorld
var circuit := PowerCircuit.new()
var machines: Array[ThermalMachine] = []

func _ready() -> void:
	name = "ThermalMachines"

func setup(w: ThermalWorld, zone: Zone, seed_value: int) -> void:
	world = w
	world.ticked.connect(_on_tick)
	if zone.switchgear != null:
		zone.switchgear.powered.connect(func(): circuit.set_grid(true))
		if zone.switchgear.powered_on:
			circuit.set_grid(true)
	var r := RandomNumberGenerator.new()
	r.seed = hash("machines-%d" % seed_value)
	var cfg: Dictionary = ThermalDB.data().get("machines", {})
	_place_room_machines(zone, cfg, r)
	_place_floods(zone, cfg, r)
	for site in zone.machine_sites:
		_place_site(site)

func _place_room_machines(zone: Zone, cfg: Dictionary, r: RandomNumberGenerator) -> void:
	var by_room: Dictionary = cfg.get("rooms", {})
	var counts: Dictionary = {}
	for info in zone.thermal_rooms:
		if bool(info.get("ruin", false)):
			continue
		var rule: Dictionary = by_room.get(String(info.get("kind", "")), {})
		if rule.is_empty():
			continue
		var type_id := String(rule.type)
		if int(counts.get(type_id, 0)) >= int(rule.get("max", 99)) or r.randf() > float(rule.get("chance", 1.0)):
			continue
		counts[type_id] = int(counts.get(type_id, 0)) + 1
		var box: AABB = info.aabb
		var at := Vector3(box.get_center().x, box.position.y + 2.45, box.end.z - 0.14)
		var bld := String(info.get("building", ""))
		var m := add_machine(type_id, at, world.innermost(box.get_center()), bld)
		m.build_visual(true)
		Interactables.add_trigger_box(m, Vector3(1.0, 0.7, 0.4))

func _place_site(site: Dictionary) -> void:
	var at: Vector3 = site.pos
	var m := add_machine(String(site.type), at, world.innermost(at + Vector3.UP), String(site.get("building", "")))
	m.build_visual(false)
	Interactables.add_trigger_box(m, Vector3(1.6, 1.4, 1.6), Vector3(0, 0.7, 0))

func _place_floods(zone: Zone, cfg: Dictionary, r: RandomNumberGenerator) -> void:
	var rule: Dictionary = cfg.get("flood", {})
	if rule.is_empty():
		return
	var made := 0
	for info in zone.thermal_rooms:
		if made >= int(rule.get("max", 0)):
			return
		if String(info.get("kind", "")) not in rule.get("kinds", []) or r.randf() > float(rule.get("chance", 0.0)):
			continue
		var box: AABB = info.aabb
		var depth := float(rule.get("depth_m", 0.3))
		world.add_water(AABB(box.position, Vector3(box.size.x, depth, box.size.z)))
		add_child(_water_plane(box, depth, flood_drips_enabled(zone)))
		made += 1

static func flood_drips_enabled(zone: Zone) -> bool:
	return not zone.area_ambience_enabled

func _water_plane(box: AABB, depth: float, play_drips: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(box.size.x, box.size.z)
	mi.mesh = plane
	mi.position = Vector3(box.get_center().x, box.position.y + depth, box.get_center().z)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.13, 0.17, 0.16, 0.72)
	mat.roughness = 0.08
	mat.metallic = 0.3
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if play_drips and DisplayServer.get_name() != "headless":
		mi.add_child(Sfx.make_loop_3d("drip_loop", -9.0, 13.0))
	return mi

## Creates one machine and registers it with the thermal world.
func add_machine(type_id: String, at: Vector3, room: ThermalVolume, building: String) -> ThermalMachine:
	var m := ThermalMachine.new()
	add_child(m)
	m.global_position = at
	var vols: Array = []
	if building != "":
		for v in world.volumes:
			if v.label == building or v.label.begins_with(building + "/"):
				vols.append(v)
	m.configure(type_id, circuit, room, building, vols)
	world.add_source(m)
	machines.append(m)
	return m

func _on_tick(dt: float) -> void:
	for m in machines:
		m.tick(dt)

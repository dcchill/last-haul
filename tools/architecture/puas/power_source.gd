extends RefCounted
## Copy-only trial: existing generator outside a shuttered repair shop.
## Card reader has its own low-voltage supply. Emergency bypass needs
## continuous local power. Neither route opens the physical door.
const Access := preload("res://scripts/world/puas/city_access.gd")
const Finish := preload("res://scripts/world/puas/city_finish.gd")
const Layout := preload("res://scripts/world/puas/runtime.gd")
const RELEASE := "Emergency release / Start outside backup"


static func place(host: Node3D, plan: Dictionary) -> bool:
	var spec: Dictionary = plan.get("backup",{})
	if spec.is_empty():
		return true
	if plan.access != "conditional" or Access.rule_for(plan).get("portal") != spec.get("portal") \
			or not Access._finite(spec.get("at"),3) or not Access._finite(spec.get("operator"),2):
		return false
	if host.has_node("ExteriorBackup") or absf(spec.pitch)>5. or absf(spec.roll)>5.:
		return false
	var generator := MeshInstance3D.new()
	generator.name = "ExteriorBackup"
	generator.mesh = Finish.valley().meshes.get("generator")
	if not generator.mesh:
		generator.free()
		return false
	generator.position = Layout.point(spec.at)
	generator.rotation_degrees = Vector3(spec.pitch,spec.get("yaw",0.),spec.roll)
	host.add_child(generator)
	var box := generator.get_aabb()
	var body := Interactables.add_solid_box(generator,box.size,box.get_center(),"metal")
	body.name = "Housing"
	generator.set_meta("portal",spec.portal)
	generator.set_meta("operator",spec.operator)
	print("CITY backup site=",plan.id," position=",generator.position," dimensions=",box)
	return true


static func _ready_to_release(machine: ThermalMachine, area: String) -> bool:
	return is_instance_valid(machine) and machine.is_inside_tree() and machine.running \
		and machine.building == area and machine.circuit.is_powered(area)


static func install(raid: Raid, buildings: Dictionary) -> bool:
	for row: Dictionary in buildings.values():
		var generator := row.host.get_node_or_null("ExteriorBackup") as MeshInstance3D
		if not generator:
			continue
		var key: String = generator.get_meta("portal")
		var door := row.host.get_node_or_null("Door_" + key) as Door
		var reader := row.host.get_node_or_null("Reader_" + key) as Access.Station
		if not door or not door.locked or not reader or not reader.live() or reader.devices.has(RELEASE):
			return false
		if not raid.machines:
			raid.machines = ThermalMachines.new()
			raid.add_child(raid.machines)
			raid.machines.world = raid.thermal
			raid.thermal.ticked.connect(raid.machines._on_tick)
		var machine := raid.machines.add_machine("backup_power",generator.global_position,null,row.plan.id)
		machine.build_visual(false)
		Interactables.tag(generator.get_node("Housing"),machine)
		if machine.running or machine.def.get("provides_power") != "building" or machine.fuel_s <= 0:
			return false
		reader.register(RELEASE,Access._reading.bind(door),{"available":_ready_to_release.bind(machine,row.plan.id)},Access._release.bind(door))
		door.set_meta("access_hint","Start outside backup or collect a pass. " + str(door.get_meta("access_hint")))
	return true

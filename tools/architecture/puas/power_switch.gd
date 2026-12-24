extends RefCounted
const Power := preload("power_source.gd")
const Access := preload("res://scripts/world/puas/city_access.gd")

var test
var machine: ThermalMachine
var generator: MeshInstance3D
var gate: Door
var reader: Access.Station
var fallback := false


func _support() -> void:
	var bounds := generator.get_aabb()
	var body := generator.get_node("Housing") as StaticBody3D
	var state := generator.get_world_3d().direct_space_state
	var worst := 0.
	for i in 5:
		for j in 3:
			var floor_point := bounds.position + Vector3(i*.25,0,j*.5)*bounds.size
			var p := generator.to_global(floor_point)
			var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.13,p-Vector3.UP*.13,1,[body.get_rid()])
			var hit := state.intersect_ray(query)
			test._check(hit.get("collider") and hit.collider.is_in_group("city_surface"),"generator on street surface")
			worst = maxf(worst,absf(hit.position.y-p.y))
	test._check(worst<.025,"grade contact across the generator housing")
	print("CITY backup grade 15 samples, max difference m=",snappedf(worst,.0001))


func _trip(start: bool) -> void:
	var stand: Array = generator.get_meta("operator")
	var spawn: Array = test.plan.spawn
	var opening := Access.public_entry(test.plan)
	var front := Power.Layout.point(opening.at) + Access.outward(opening)*1.15
	await test._go(spawn[0],spawn[2],true)
	await test._go(stand[0],stand[1],true)
	var target := generator.to_global(Vector3(0,1.13,.63))
	test._check(machine.running != start and machine.get_interact_time(test.player) > 0.0,"local manual switch")
	await test._use(machine,target,machine.get_interact_time(test.player))
	test._check(machine.running == start and machine.circuit.is_powered(test.plan.id) == start
		and not machine.circuit.grid_on,"local circuit switched")
	for other in test.raid.buildings:
		if other != test.plan.id:
			test._check(not machine.circuit.is_powered(other),"no current to " + other)
	if start:
		test._check(Stimuli.recent.any(func(s): return s.kind=="machinery" and s.source==test.player and s.pos.is_equal_approx(machine.global_position) and s.radius > 0.),"audible machinery event")
	test._check(not test.tablet.svc.valid_device(reader,Power.RELEASE),"release unavailable away from door")
	await test._go(spawn[0],spawn[2],true)
	await test._go(front.x,front.z,true)
	await test._ticks(25)
	print("CITY machine running=",machine.running," building=",machine.building," hold=",machine.get_interact_time(test.player)," fuel=",machine.fuel_s)


func _send(active: bool, interrupt: bool) -> void:
	var service = test.tablet.svc
	test._check(service.connected(reader) and test.tablet.open("Network"),"local reader connected")
	await test._ticks(45)
	test._check(not service.valid_device(reader,reader.devices.keys()[0]),"no credential")
	test._check(service.valid_device(reader,Power.RELEASE)==active,"backup checked")
	test.tablet.shell.page._command(reader,Power.RELEASE)
	test._check(service.commands.has(Power.RELEASE)==active and gate.locked,"command admission")
	if interrupt:
		await test._ticks(9)
		test._check(service.commands.has(Power.RELEASE),"command in progress")
		# Inject either a cut-out or fuel starvation before the normal
		# service delay ends. This is the only simulated fault.
		if fallback:
			machine.tick(machine.fuel_s / machine.fuel_rate + .1)
		else:
			machine.switched_on = false
			machine.refresh()
		test._check(not machine.running and not machine.circuit.is_powered(test.plan.id),"backup cut")
	await test._ticks(54)
	test._check(not service.commands.has(Power.RELEASE) and gate.locked == (not active or interrupt)
		and not gate.is_open and not gate.get_node("Threshold").enabled,"latch and threshold state")
	test.tablet.abort()
	await test._ticks(24)
	print("CITY emergency release active=",active," interrupt=",interrupt," fuel=",machine.fuel_s," locked=",gate.locked)


func run(walk, portal: Dictionary) -> bool:
	test = walk
	gate = test.site.get_node("Door_"+portal.id)
	reader = test.site.get_node("Reader_"+portal.id)
	generator = test.site.get_node("ExteriorBackup")
	machine = generator.get_node("Housing").get_meta("interactable")
	_support()
	fallback = "city-fuel" in OS.get_cmdline_user_args()
	test._check(not machine.running and machine.building == test.plan.id and machine.fuel_s > 0.,"local backup initially off")
	test._check(not machine.circuit.is_powered(test.plan.id) and reader.devices.size()==2,"no initial current")
	var starting_fuel := machine.fuel_s
	await _send(false,false)
	await _trip(true)
	test._check(machine.fuel_s < starting_fuel,"native thermal fuel consumption")
	await _send(true,true)
	if fallback:
		test._check(machine.fuel_s == 0. and machine.get_interact_time(test.player)==0,"empty backup requires credential")
		return false
	await _trip(true)
	await _send(true,false)
	await _trip(false)
	test._check(not machine.circuit.is_powered(test.plan.id) and not gate.locked and not gate.is_open,
		"safe mechanical egress after disconnect")
	test._check(not test.tablet.svc.data.files.has("credential/"+test.plan.condition),"no forged pass")
	var inside: Vector3 = gate.doorway_center() - gate.get_meta("outward")*1.26 - Vector3.UP
	test._check(not test._connected(test.player.global_position,inside),"manual opening still required")
	return true

extends RefCounted
## Keep separate random streams for travel, latches and badge locations.
const Bulkhead := preload("res://scripts/world/whiteout/bulkhead.gd")
const Station := preload("res://scripts/field_os/station.gd")
const Program := preload("res://scripts/world/whiteout/program.gd")
const SLICE := ["D01","B1-07","B2-07","B3-07","B3-06"]
const REMOTE := ["A01","A02","B01","C01","C02","C03","D04","E01","E02","E03","E05","F04","G03","G04","H01","H05",
	"B1-01","B1-03","B1-05","B2-01","B2-03","B2-04","B2-08","B2-09","B3-01","B3-02","B3-03","B3-04","B3-05"]
var zone: Zone
var rolls := RandomNumberGenerator.new()

func build(owner: Zone) -> void:
	zone = owner
	rolls.seed = hash("staff-%d" % int(zone.conditions.seed))
	for block in zone.survey.catalogue.values():
		_doors(block)
		if block.code in SLICE:
			_terminal(block)
			_ambient(block)
	_shift()
	_sockets()
	_exits()
	zone.fitout.populate(zone,self)

func console_at(block: Node3D, xf: Transform3D) -> void:
	var post := Node3D.new()
	post.transform = xf
	block.add_child(post)
	var top := (Props.entry("desk").mesh as Mesh).get_aabb().end.y
	var computer := zone.place(post,"terminal",Vector3(-.32,top,.06),0,false)
	var public := []
	for idx in block.decks[0].rooms.size():
		if Program.access(block.code,block.decks[0].rooms[idx][0])=="":
			public.append(idx)
	var guide := preload("res://scripts/world/whiteout/directory.gd").new()
	guide.mount(block,0,public,xf*Vector3(.394,top+.58,-.221))
	guide.basis = xf.basis
	_network(block,computer)

func _door_room(d: Dictionary, axis: int, offset: float, center: float) -> Array:
	for r in d.rooms:
		if r[5]!=axis:
			continue
		var wall := float(r[(2-axis)+(2 if r[6]>0 else 0)])
		if absf(wall-offset)<.01 and center>r[axis+1] and center<r[axis+3]:
			return r
	return []

func _clearance(code: String, title: String) -> String:
	return Program.access(code,title)

func _doors(block: Node3D) -> void:
	var power: bool = not zone.conditions.facility.disabled.has(str(block.code).left(1))
	for d in block.decks:
		for w in d.walls:
			for gap in w[5]:
				if gap[2] not in ["door","portal"]:
					continue
				var axis := int(w[0])
				var offset := float(w[1])
				var u := float(gap[0])
				var external: bool = gap[2]=="portal"
				var r := _door_room(d,axis,offset,u)
				var leaf := Bulkhead.new()
				var direction := -signf(offset) if external else 1.0
				var access := ""
				if r.size():
					direction = float(r[6])*(1 if axis else -1)
					leaf.label = r[0]
					access = _clearance(block.code,r[0])
				var span := float(gap[1])-.12
				leaf.position = Vector3(u-span*.5,d.y+.013,offset) if not axis else Vector3(offset,d.y+.013,u-span*.5)
				leaf.rotation.y = -PI*.5 if axis else 0
				block.add_child(leaf)
				var rule := ""
				if not power and not external:
					rule = "fail-locked" if access!="" else ("fail-open" if rolls.randf()<.5 else "hold")
				var state := rolls.randi_range(0,2)
				if external:
					state = 2 if offset>0 else 0
				leaf.commission(span,2.68 if external else 2.23,direction,state,access,rule,external)
				zone.bulkheads.append(leaf)
				if access!="" and DisplayServer.get_name()!="headless":
					var signboard := MeshKit.new()
					signboard.box("steel_dark",Vector3(span+.18,1.36,-direction*.129),Vector3(.18,.31,.085),.012)
					signboard.box("light_red" if leaf.jammed else "light_amber",Vector3(span+.18,1.426,-direction*.178),Vector3(.125,.044,.02))
					leaf.add_child(signboard.build_instance(false))

func _shift() -> void:
	var d := zone.get_node("D01") as MapBuilding
	for p in [["desk",-29.0,14.7,180],["chair",-29.18,13.44,-8],["filing_cabinet",-31.5,15.9,90],
			["workbench",26,-15.8,0],["tool_trolley",29.4,-14.1,60],["water_pump",25.1,-6.1,25],
			["water_pump",27.7,-6.1,25],["locker",-31.64,10,90],["locker",-31.64,11,90]]:
		d.furnish(p[0],Transform3D(Basis(Vector3.UP,deg_to_rad(p[3])),Vector3(p[1],0,p[2])),true,"abandoned")
	# The authored piece pass has already finished when the zone adds encounters.
	d.finish()
	var b := zone.get_node("B1-07") as MapBuilding
	for j in 3:
		b.furnish("workbench",Transform3D(Basis.IDENTITY,Vector3(-16+j*2.46,0,-20.82)),true,"abandoned")
	b.finish()

func _sockets() -> void:
	var cards := [
		["D01","locker",-31.64,8.8,90,"Engineer locker","locker"],
		["D01","filing_cabinet",-26.0,15.9,180,"Shift files","filing_drawer"],
		["B1-07","tool_chest",-15.8,-3,90,"Fitter's chest","tool_cabinet"]]
	var index := rolls.randi_range(0,cards.size()-1)
	for i in cards.size():
		var c := _container(cards[i])
		if i==index:
			_insert(c,"wo_technical")
		elif i==(index+1)%cards.size():
			_insert(c,"wo_pass")
		else:
			_insert(c,"wo_probe")
	for site in [
		["D01","electronics_case",22,-15,0,"Telemetry spares","electronics_case"],
		["D01","tool_chest",25,14,180,"Filter tools","tool_cabinet"],
		["B1-07","duffel_bag",-12,-3.25,45,"Night shift bag","quick_bag"],
		["B1-07","metal_crate",14,6.7,-90,"Undelivered stock","crate"],
		["B2-07","medical_case",4,-11,0,"Responder kit","medical_case"],
		["B2-07","research_case",-15,17,0,"Treatment records","wo_restricted"],
		["B3-07","electronics_case",16,-14,0,"Panel spares","wo_compute"],
		["B3-06","electronics_case",-5,-20.3,90,"Gamma reserve","wo_compute"]]:
		var cache := _container(site)
		if site[5]=="Treatment records":
			_insert(cache,"bio_samples")
			_insert(cache,"bio_plate")

func _container(site: Array) -> LootContainer:
	return zone.container(zone.get_node(site[0]),site[1],Vector3(site[2],0,site[3]),site[4],site[5],site[6])

func _insert(c: LootContainer, id: String) -> void:
	var badge := ItemStack.create(id)
	badge.found_in_raid = true
	if not c.grid.add_auto(badge):
		# A full shelf still leaves its key on the adjoining floor.
		zone.loose(zone,c.global_position+Vector3(.7,.02,0),id)

func _terminal(block: Node3D) -> void:
	var desk := Vector3(-25,0,5.5) if block.code=="D01" else Vector3(4,0,-4.68)
	if block.code=="B3-06":
		desk = Vector3(-4.6,0,8.4)
	# The Terminal prop is a portable computer, with its origin on the desk.
	var surface := zone.place(block,"desk",desk)
	var top := (surface.get_child(0) as MeshInstance3D).mesh.get_aabb().end.y
	var hardware := zone.place(block,"terminal",desk+Vector3(-.33,top,.09),0,false)
	var public := []
	var floor_rooms: Array = block.decks[0].rooms
	for idx in floor_rooms.size():
		if _clearance(block.code,floor_rooms[idx][0]).is_empty():
			public.append(idx)
	var directory := preload("res://scripts/world/whiteout/directory.gd").new()
	directory.name = "Directory"
	directory.mount(block,0,public,desk+Vector3(.39,top+.58,-.23))
	if DisplayServer.get_name()!="headless":
		var tray := []
		var items := [["chipped_ceramic_mug",-.63,-.14,24],["torn_shipping_envelope",.38,.219,-9]]
		if block.code.begins_with("B2"):
			items[0] = ["wash_bottle",-.635,-.16,10]
		elif block.code.begins_with("B3"):
			items[1] = ["coiled_extension_cord",.305,.17,14]
		for spec in items:
			var p := desk+Vector3(spec[1],top+.002,spec[2])
			tray.append([spec[0],Transform3D(Basis(Vector3.UP,deg_to_rad(spec[3])),p),{"solid":false}])
		var fittings := KitLib.merge(tray,block.global_position.y)
		MapKit.settle(fittings,15)
		block.add_child(fittings)
		var task := OmniLight3D.new()
		task.light_color = Color("ffd59b") if block.code=="D01" else Color("d1e5ff")
		task.position = desk+Vector3(.21,2.27,.73)
		task.light_energy = 1.15
		task.omni_range = 3.65
		task.distance_fade_enabled = true
		task.distance_fade_begin = 12
		task.distance_fade_length = 7
		block.add_child(task)
	_network(block,hardware)

func _network(block: Node3D, hardware: Node3D) -> void:
	var port := Station.new()
	port.station_id = "Borealis/"+str(block.code)
	port.sector = str(block.code)
	port.wired = true
	port.positioning = true
	port.powered = block.level=="B3" or not zone.conditions.facility.disabled.has(str(block.code).left(1))
	port.position = Vector3.UP*.18
	hardware.add_child(port)
	var camera := Camera3D.new()
	camera.name = "Gallery"
	camera.fov = 74
	camera.far = 46
	var mount := Vector3(-.41,6.61,12.84) if block.code=="D01" else Vector3(16,3.83,-4.2)
	if block.code=="B3-06":
		mount = Vector3(16,3.85,11.5)
	elif block.code not in SLICE:
		mount = Vector3(-.51,minf(4.2,block.decks[0].h-.65),block.footprint.end.y-1.4)
	block.add_child(camera)
	camera.clear_current(false)
	camera.position = mount
	camera.look_at(block.to_global(Vector3(0,1.5,11.5 if block.code=="B3-06" else 0)))
	var alarm := preload("res://scripts/world/whiteout/security.gd").new()
	block.add_child(alarm)
	var risk := float(zone.conditions.facility.surveillance)
	var active: bool = block.code=="D01" or block.code=="B3-06" or (port.powered and rolls.randf()<risk)
	alarm.install(block,camera,port,active)
	for idx in block.decks.size():
		port.catalog[zone.survey.id_for(block,idx)] = zone.survey.descriptor(block,idx)
	port.catalog["survey/whiteout"] = {"type":"map","zone":"whiteout","title":"Borealis survey","mb":64,"seconds":6}
	port.catalog["software/plans"] = {"type":"software","app":"Plan reader","title":"Plan reader","mb":9,"seconds":3}
	for leaf in zone.bulkheads:
		if leaf.get_parent()==block and leaf.required=="technical":
			port.register_door(leaf.label,leaf,{"level":1,"available":func(): return port.live()})
			break

func _ambient(block: Node3D) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var loop := Sfx.make_loop_3d("hum_loop" if block.level=="B3" else "buzz_loop",-19,22)
	loop.position = Vector3(3,2.4,-2)
	block.add_child(loop)

func _exits() -> void:
	var cable: bool = zone.conditions.get("cable",false)
	var e := zone.extraction("cable_car","Cable Car",Vector3(-7,98.12,321),Vector3.ZERO,"" if cable else "Cable service suspended",2.4)
	e.countdown = 14
	zone.cable_exit = e
	var transfer := zone.extraction("service_tunnel","Emergency Service Tunnel",Vector3(-13,72.12,29),Vector3.ZERO,"Duty card required",2.7)
	transfer.countdown = 16
	zone.service_exit = transfer

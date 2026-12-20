extends Node3D
class TestRaid extends Raid:
	var recovered: ItemStack
	func spawn_loose_item(item: ItemStack,_pos: Vector3) -> LooseItem:
		recovered = item
		return null

var raid: Raid = TestRaid.new()
var craft
var observer := Camera3D.new()
var p := Player.new()

func capture(id: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://Documentation/DeCay/"+id+".jpg",0.91)

func _ready() -> void:
	Profile.save_path = "user://decay_flight_%d.json"%OS.get_process_id()
	Profile.new_profile()
	Profile.decay = DeCay.eco.start(421)
	if OS.get_environment("DECAY_MAP")!="":
		raid.free()
		raid = Raid.new()
		await outdoors()
		return
	Profile.begin_raid()
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(60,1,60)
	ground.add_child(shape)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = BoxMesh.new()
	floor_mesh.mesh.size = shape.shape.size
	ground.add_child(floor_mesh)
	ground.position.y = -0.5
	add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,30,0)
	sun.shadow_enabled = true
	add_child(sun)
	add_child(observer)
	observer.position = Vector3(3.3,2,-2.2)
	observer.look_at(Vector3(0,1.65,-0.4))
	raid.player = p
	p.setup(Profile.loadout,Profile.character)
	add_child(p)
	p.body.set_process(true)
	p.view.set_third_person(true)
	observer.current = true
	var item := ItemStack.create("med_bandage")
	p.loadout.pockets.add_auto(item)
	Profile.decay.pickup = {"buyer":"0","price":100,"lot":DeCay.signature(item),"state":"Inbound"}
	Profile.decay.people["0"].cash -= 100
	var balance := Profile.currency
	var count: int = Profile.decay.people["0"].bag.size()
	craft = DeCay.Courier.new()
	craft.raid = raid
	DeCay.field = {"drone":craft,"item":item,"raid":raid}
	DeCay.set_process(false)
	craft.ended.connect(DeCay.resolve)
	craft.origin = Vector3(4,68,0)
	add_child(craft)
	craft.position = Vector3(0,4,-0.51)
	craft.phase = "Descending"
	await get_tree().create_timer(0.25).timeout
	await capture("approach")
	for t in [1.6,3.55,4.15,4.65,5.95]:
		while is_instance_valid(craft) and craft.hold<t:
			await get_tree().physics_frame
		assert(is_instance_valid(craft))
		print("handoff ",craft.hold," attached ",craft.carrying)
		await capture("hand_"+str(int(t*100)))
		if t==1.6:
			p.view.set_third_person(false)
			p.camera.current = true
		if t==3.55:
			p.view.set_third_person(true)
			observer.current = true
	assert(not p.loadout.holds(item) and Profile.currency==balance)
	await get_tree().create_timer(0.16).timeout
	await capture("depart")
	while is_instance_valid(craft):
		await get_tree().physics_frame
	assert(Profile.currency==balance+78 and Profile.decay.people["0"].bag.size()==count+1)
	assert(not Profile.decay.has("pickup") and p.body.parcel_pose<0)
	print("PASS physical transfer")
	for after in [false,true]:
		var lot := ItemStack.create("med_bandage")
		var cash: int = Profile.decay.people["0"].cash
		var pos := p.loadout.pockets.find_space(lot)
		assert(p.loadout.pockets.place(lot,pos.pos,pos.rot))
		Profile.decay.pickup = {"buyer":"0","price":100,"lot":DeCay.signature(lot),"state":"Inbound"}
		Profile.decay.people["0"].cash -= 100
		craft = DeCay.Courier.new()
		craft.raid = raid
		craft.ended.connect(DeCay.resolve)
		DeCay.field = {"drone":craft,"item":lot,"raid":raid}
		add_child(craft)
		craft.position = Vector3(0,3,-0.5)
		if after:
			assert(DeCay.take_cargo())
			craft.carrying = true
		var hit := DamageInfo.new()
		hit.amount = 125
		craft.apply_ballistic(hit)
		while is_instance_valid(craft):
			await get_tree().physics_frame
		assert(Profile.decay.people["0"].cash==cash)
		assert(Profile.currency==balance+78)
		assert(p.loadout.holds(lot)!=after)
		if after:
			assert(raid.recovered==lot)
	print("PASS crash before and after latch")
	raid.free()
	get_tree().quit()

func outdoors() -> void:
	p.free()
	Profile.bunker.instances.pc = {"def":"personal_computer","phase":"completed","container":"","upgrade":{}}
	var cond := Raid.roll_conditions(Profile.begin_raid(), [], OS.get_environment("DECAY_MAP"))
	cond.population = "none"
	raid.setup(cond)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	p = raid.player
	p.condition.god_mode = true
	await get_tree().create_timer(1).timeout
	var item := ItemStack.create("med_bandage")
	var grid = p.loadout.pockets
	var place = grid.find_space(item)
	if place.is_empty():
		grid = p.loadout.carried_grids().back()
		place = grid.find_space(item)
	assert(grid.place(item,place.pos,place.rot))
	var svc = raid.inventory_ui.svc
	print("FIELD ",p.global_position," link ",svc.gain()," ",DeCay.online(svc))
	var why := DeCay.transact(svc,"post",{"r":0,"item":item,"amount":100,"kind":"sale","hours":6})
	assert(why=="",why)
	DeCay.dispatch(Profile.decay.people["0"])
	craft = DeCay.field.drone
	Engine.time_scale = 3.0
	while is_instance_valid(craft) and craft.phase=="Inbound" and craft.clock<155:
		await get_tree().physics_frame
	Engine.time_scale = 1.0
	if not is_instance_valid(craft) or craft.phase!="Descending":
		print("NO ROUTE")
		get_tree().quit(1)
		return
	print("CORRIDOR ",craft.origin," approach ",craft.clock)
	while is_instance_valid(craft) and craft.global_position.y>p.global_position.y+5 and craft.clock<190:
		await get_tree().physics_frame
	var reached: float = craft.clock
	p.view.set_third_person(true)
	add_child(observer)
	observer.position = p.global_position+p.global_basis*Vector3(2.4,1.55,-1.9)
	observer.look_at(p.global_position+Vector3.UP*1.65-p.global_basis.z*0.42)
	observer.current = true
	for t in [0.0,1.5,3.7,4.3,5.4,6.0]:
		while is_instance_valid(craft) and craft.hold<t and craft.clock<reached+18:
			await get_tree().physics_frame
		if not is_instance_valid(craft) or craft.clock>=reached+18:
			print("BLOCKED")
			get_tree().quit(1)
			return
		await capture("field_"+str(int(t*100)))
		if t==1.5:
			p.view.set_third_person(false)
			p.camera.current = true
		if t==3.7:
			p.view.set_third_person(true)
			observer.current = true
	observer.position += Vector3.UP*1.15
	observer.look_at(p.global_position+Vector3.UP*2.9)
	await get_tree().create_timer(0.18).timeout
	await capture("field_depart")
	print("FIELD TRANSFER ",craft.carrying)
	Engine.time_scale = 3.0
	while is_instance_valid(craft) and craft.clock<reached+140:
		await get_tree().physics_frame
	print("FIELD END ",Profile.decay.messages.front())
	get_tree().quit(0 if Profile.decay.rep==1 else 1)

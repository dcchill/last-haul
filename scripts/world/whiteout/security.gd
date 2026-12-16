extends Node
## Each building has its own short-lived encounter. No shared map alert.
const Unit := preload("res://scripts/world/whiteout/watch.gd")
const STAGES := ["Normal","Suspicious","Alert","Containment","Recovery"]
var incident_until := 0.0
var stage := 0
var time := .0
var cooldown := .0
var retest := .0
var units := []
var zone: Zone
var building: Node3D
var gate: AnimatableBody3D
var gate_y := 0.0
var gate_check: PhysicsShapeQueryParameters3D
var local_target: Node3D
var area := Vector3.ZERO
var raid: Raid

func install(block: Node3D, camera: Camera3D, port: Node3D, active: bool) -> void:
	building = block
	zone = block.get_parent()
	zone.security[block.code]=self
	raid = zone.get_parent() as Raid
	var eye := _device(camera.position,"Camera",port.powered)
	eye.rotation.y = camera.rotation.y
	eye.feed = camera
	# Put the viewpoint beyond its own shell. Keep the collision and the
	# remaining cameras visible in the rendered scene.
	camera.translate_object_local(Vector3.FORWARD*.54)
	port.register("Gallery",func(): return "Local video",{"available":eye.live},Callable(),camera)
	port.register("Sector",func(): return STAGES[stage] if active and eye.live() else "Local recording only",{})
	if active:
		if block.code=="D01":
			_device(Vector3(0,7.93,0),"SD-4",true)
		else:
			_device(Vector3(.7,minf(4.75,block.decks[0].h-.62),-3),"Turret",true)
		_shutter(block.code=="D01")
	area = Vector3(0,0,10.8) if block.code=="B3-06" else Vector3.ZERO
	set_physics_process(raid!=null and active and not zone.conditions.get("whiteout_clear",false))

func _device(p: Vector3, kind: String, enabled: bool) -> Unit:
	var u := Unit.new()
	u.name = kind
	u.assemble(p,kind,enabled)
	building.add_child(u)
	units.append(u)
	return u

func _shutter(barrier: bool) -> void:
	# Guard a secondary threshold only. Egress and stair enclosures remain open.
	for leaf in zone.bulkheads:
		if leaf.get_parent()!=building or leaf.required=="":
			continue
		gate = AnimatableBody3D.new()
		gate.name = "Barrier" if barrier else "Shutter"
		gate.sync_to_physics = false
		gate.set_meta("surface","metal")
		leaf.add_child(gate)
		var h := .43 if barrier else 2.24
		var w := float(leaf.width)-.02
		gate_y = 1.04 if barrier else h*.5
		gate.position = Vector3(w*.5,gate_y+2.42,-leaf.inside*.24)
		Zone.add_boxes(gate,[[Vector3.ZERO,Vector3(w,h,.081)]],Transform3D.IDENTITY)
		gate_check = PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(w+.4,2.28,1.26)
		gate_check.shape = box
		gate_check.collision_mask = 2|4
		gate_check.transform = leaf.global_transform*Transform3D(Basis.IDENTITY,Vector3(w*.5,1.16,0))
		if DisplayServer.get_name()!="headless":
			var m := MeshKit.new()
			m.box("metal_galv",Vector3.ZERO,Vector3(w,h,.08))
			for i in floori(h/.145):
				m.box("steel_dark",Vector3(0,h*.5-i*.145,0),Vector3(w,.019,.097))
			m.box("paint_orange",Vector3(0,-h*.5+.12,0),Vector3(w,.18,.11))
			gate.add_child(m.build_instance())
		gate.collision_layer = 0
		return

func _eligible(actor: Node3D) -> bool:
	if not raid.is_valid_combatant(actor):
		return false
	var p := building.to_local(actor.global_position)
	if absf(p.y)>2.84 or (p-area).length_squared()>58.0:
		return false
	if actor is Player:
		return actor.loadout.count_item("wo_security")==0
	return actor.get_meta("faction","")!="mercenary"

func _nearby() -> Node3D:
	if _eligible(raid.player):
		return raid.player
	for group in [raid.infected,raid.scavengers]:
		for actor in group:
			if is_instance_valid(actor) and _eligible(actor):
				return actor
	return null

func advance(dt: float, occupied: bool) -> void:
	time += dt
	cooldown -= dt
	var prior := stage
	match stage:
		0:
			if occupied:
				stage = 1
		1:
			if not occupied:
				stage = 4
			elif time>=2.4:
				stage = 2
		2:
			if not occupied:
				stage = 4
			elif time>=3.1:
				stage = 3
		3:
			if not occupied or time>=9:
				stage = 4
		4:
			if time>=7:
				stage = 0
	if stage!=prior:
		time = 0
		for unit in units:
			unit.display(stage)
		if stage in [1,2,3]:
			Sfx.play_at("extract_beep",building.to_global(area+Vector3.UP*2),-10 if stage==1 else -2,22)
			Stimuli.emit(building.to_global(area),11,"alarm",null)
	if gate:
		var down := stage==3
		if down and not building.get_world_3d().direct_space_state.intersect_shape(gate_check,1).is_empty():
			down = false
		var next := move_toward(gate.position.y,gate_y+(.0 if down else 2.42),dt*1.38)
		gate.position.y = next
		gate.collision_layer = 1 if next<gate_y+2.3 and down else 0

func _physics_process(dt: float) -> void:
	if not raid.started or raid.finished:
		return
	if incident_until<=raid.elapsed and stage==0 and building.global_position.distance_squared_to(raid.player.global_position)>96*96:
		return
	for unit in units:
		unit.patrol(dt)
	retest -= dt
	if retest<=0:
		retest = .25
		local_target = _nearby() if units[0].live() else null
	advance(dt,is_instance_valid(local_target) or incident_until>raid.elapsed)
	if stage==3 and cooldown<=0 and units[1].live() and is_instance_valid(local_target) and _eligible(local_target):
		cooldown = 2.2
		var harm := DamageInfo.new()
		harm.kind = DamageInfo.Kind.ENVIRONMENT
		harm.source = units[1]
		harm.point = local_target.global_position+Vector3.UP
		harm.amount = 9
		if local_target is Infected:
			local_target.apply_melee(harm)
		else:
			local_target.apply_damage(harm)

extends RefCounted
## Reuse the raid roster, damage, skinned meshes, sound responses and AI LOD.
## Only Whiteout changes the thermal response or uniforms.
const RIME := preload("res://shaders/whiteout_rime.gdshader")
var zone: Zone
var sleepers := []
var crews := []
var _coats := {}
var _time := .0

func build(owner: Zone) -> void:
	zone = owner
	_seed("D01",Vector3(22,0,10),"drifter")
	_seed("B2-07",Vector3(9,0,-4.1),"brute")
	# These are work assignments, so groups can arrive or be absent by
	# shift. Keep them out of the insertion and departure areas.
	for id in ["F01","F03","F06","G01","G02","H02","D04","G03"]:
		_crew(id,"freight",.76)
	for id in ["A01","A02","C01","C02","E01","E05","B2-09","B3-01"]:
		_crew(id,"contract",.81)
	for patch in [[244,279],[306,15],[-119,284],[-254,58]]:
		var point: Vector3 = zone.terrain.ground(Vector2(patch[0],patch[1]))
		if _clear(point):
			zone.spawn(point,["scavenger"],"forest",[],false,35,.52,"woodcutters")
			zone.enemy_spawns.back().coat = "freight"
	for sector in zone.sectors:
		var code: String = sector.code
		var research: bool = sector.level=="B2"
		var core: bool = sector.level=="B3"
		var crowded: bool = code in ["B2-02","B2-03","B2-04","B2-08","B2-10"]
		var pts := [Vector3(0,0,-8.8),Vector3(0,0,14.7),Vector3(7,0,-11.5),Vector3(-10,0,11.5)]
		if code in ["A00","A03","C00"]:
			pts = [Vector3(0,0,2.0)]
		elif sector.decks[0].has("station"):
			pts[2] = Vector3(-4.37,0,-2)
			pts[3] = Vector3(6.1,0,1.1)
		for idx in mini(pts.size(),4 if crowded else (3 if research else (1 if core else 2))):
			var point: Vector3 = sector.to_global(pts[idx])
			if research and idx==1:
				_seed(code,pts[idx],"brute" if code in ["B2-03","B2-08"] else "drifter",.93)
			else:
				zone.spawn(point,["drifter","stalker"] if idx%2==0 else ["drifter"],code,[],idx>0,24.0,.96 if research else (.55 if core else .76))
	for code in ["B04","C03","C04","D03","E04","F02","F04","F05","H01","G05"]:
		var b: Node3D = zone.get_node(code)
		var pos := Vector3(0,0,-b.footprint.size.y*.26)
		if code in ["B04","D03","E04","H01"]:
			_seed(code,pos,"brute" if code=="D03" else "drifter",.78)
		else:
			zone.spawn(b.to_global(pos),["drifter","stalker"],code,[],false,22.0,.76)

func _clear(p: Vector3) -> bool:
	for entry in zone.insertions:
		if p.distance_squared_to(entry.pos)<65*65:
			return false
	for exit in zone.extractions:
		if p.distance_squared_to(exit.zone_pos())<22*22:
			return false
	return true

func _crew(code: String, uniform_name: String, chance: float) -> void:
	var block: Node3D = zone.get_node(code)
	var reach: float = block.footprint.size.y*.29
	var a := block.to_global(Vector3(0,0,-reach))
	var b := block.to_global(Vector3(0,0,reach))
	if not _clear(a) or not _clear(b):
		return
	zone.spawn(a,["scavenger"],code,[b,a],false,34,chance,code)
	zone.enemy_spawns.back().coat = uniform_name
	if code in ["A01","G01","E01","C02"]:
		zone.spawn(b,["scavenger"],code,[a,b],false,34,.61,code)
		zone.enemy_spawns.back().coat = uniform_name

func _seed(code: String, at: Vector3, kind: String, chance := 1.0) -> void:
	var b := zone.get_node(code) as Node3D
	zone.spawn(b.to_global(at),[kind],code,[],true,21.0,chance)
	zone.enemy_spawns.back().hibernant = true

func _coat(meshes: Array, theme: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var human := theme in ["freight","contract"]
	if not _coats.has(theme):
		var ice := ShaderMaterial.new()
		ice.shader = RIME
		ice.set_shader_parameter("uniform_coat",human)
		ice.set_shader_parameter("frost",1.18 if theme=="brute" else .91)
		if human:
			ice.set_shader_parameter("tint",Color("b86632") if theme=="freight" else Color("cfdce4"))
		_coats[theme]=ice
	for mesh: MeshInstance3D in meshes:
		if not mesh.mesh:
			continue
		for idx in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(idx)
			if mat:
				var garment := mat.duplicate() as Material
				garment.next_pass = _coats[theme]
				mesh.set_surface_override_material(idx,garment)

func uniform(actor: Scavenger, role: String) -> void:
	if actor is ScavAgent:
		# A native scav: the simulation owns its faction, senses and activation, so only the
		# uniform is applied here.
		if actor._model:
			_coat(actor._model.skeleton.find_children("*","MeshInstance3D",true,false),role)
		return
	crews.append(actor)
	if role=="contract":
		actor.set_meta("faction","mercenary")
		actor.name = "Contract_"+str(actor.get_index())
		actor.vision *= 1.12
		actor.move_speed *= 1.09
	if actor._model:
		_coat(actor._model.skeleton.find_children("*","MeshInstance3D",true,false),role)

func adapt(actor: Infected) -> void:
	actor.set_meta("hibernant",true)
	actor.name = "Hibernant_"+actor.name
	actor.set_state(Infected.S.REST,"icebound")
	sleepers.append({"actor":actor,"pace":actor.run_speed,"sense":actor.awareness_rate})
	_coat(actor.meshes,actor.kind)
	if DisplayServer.get_name()!="headless":
		# A broken mantle of ice catches the light along the deformed shoulder.
		var ridge := MeshKit.new()
		for i in 9:
			var p := Vector3(-.127+.033*i,.031+sin(i*2.74)*.029,.023)
			var tip := p+Vector3(.03,.053+.064*absf(cos(i*1.9)),-.025)
			ridge.tube("glass_blue",p,tip,.047,.012,5)
		var plates := ridge.build_instance()
		plates.layers = Zone.CHARACTER_LAYER
		plates.position.y = -.028
		actor.joints["shoulder_l"].add_child(plates)

func step(dt: float) -> void:
	if not zone:
		return
	_time -= dt
	if _time>0:
		return
	_time = .75
	var raid := zone.get_parent() as Raid
	if raid and raid.player:
		var observer := raid.player.global_position
		for actor: Scavenger in crews:
			if not is_instance_valid(actor) or actor.state==Scavenger.S.DEAD:
				continue
			var dist := observer.distance_squared_to(actor.global_position)
			var active := dist < 112*112 or (actor.is_physics_processing() and dist < 145*145)
			actor.set_physics_process(active)
			actor.set_process(active)
			actor.visible = dist<165*165
	for unit in sleepers:
		var actor: Infected = unit.actor
		if is_instance_valid(actor) and actor.state!=Infected.S.DEAD and not actor.sleeping:
			respond(unit,actor._air_c)

func respond(unit: Dictionary, air: float) -> void:
	var actor: Infected = unit.actor
	var thaw := smoothstep(-22,12,air)
	var large := actor is Brute
	actor.run_speed = unit.pace*lerpf(.72 if large else .57,1.06 if large else 1.14,thaw)
	actor.awareness_rate = unit.sense*lerpf(.33,1.13,thaw)
	if actor.target or actor._refuge_active:
		return
	if actor.state==Infected.S.REST and air>3 and actor.state_t>(35 if large else 18):
		actor.investigate_pos = actor.home+Vector3.RIGHT
		actor.set_state(Infected.S.INVESTIGATE,"thaw")
	elif actor.state in [Infected.S.IDLE,Infected.S.PATROL] and air< -6 and actor.state_t>3:
		actor.set_state(Infected.S.REST,"dormant")

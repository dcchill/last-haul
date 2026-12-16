extends RefCounted
## Only presentation nodes on guests. Build one spatial index per service
## interval and independently cap the distance-sorted set for each observer.
const CELL := 100.0
const MAX_NEAR := 36
const TTL := 1.2
var buckets := {}
var replicas := {}
var serial := 0

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func index(raid: Raid) -> void:
	buckets.clear()
	for list in [raid.infected,raid.scavengers]:
		for actor in list:
			if not raid.is_valid_combatant(actor) or not actor.is_visible_in_tree():
				continue
			if not actor.has_meta("coop_id"):
				serial += 1
				actor.set_meta("coop_id",serial)
			var key := _cell(actor.global_position)
			if not buckets.has(key):
				buckets[key] = []
			buckets[key].append(actor)

func send(slot: String, observer: Player, tick: int) -> void:
	var pos := observer.global_position
	var key := _cell(pos)
	var nearby := []
	for x in range(-1,2):
		for y in range(-1,2):
			for actor in buckets.get(key+Vector2i(x,y),[]):
				var d := pos.distance_squared_to(actor.global_position)
				if d < CELL*CELL:
					nearby.append([d,actor])
	nearby.sort_custom(func(a,b): return a[0] < b[0])
	var batch := []
	for i in mini(nearby.size(),MAX_NEAR):
		if nearby[i][0] > 2500 and tick%12 != 0:
			continue
		var actor = nearby[i][1]
		var p: Vector3 = actor.global_position
		var kind: String = actor.kind if actor is Infected else "scav"
		var style: String = actor._look if actor is Scavenger else ""
		batch.append([actor.get_meta("coop_id"),kind,roundi(p.x*100),roundi(p.y*100),roundi(p.z*100),
			roundi(actor._facing*1000),roundi(actor.velocity.length()*10),style])
		if batch.size() >= 12:
			_flush(slot,batch,tick)
			batch = []
	if not batch.is_empty():
		_flush(slot,batch,tick)

func _flush(slot: String, batch: Array, tick: int) -> void:
	Coop.send_to(slot,{"op":"visible","raid":Coop.raid_id,"data":batch,"tick":tick},2)

func receive(scene: Raid, packet: Dictionary) -> void:
	if DisplayServer.get_name() == "headless" or not packet.get("data") is Array or packet.data.size()>12:
		return
	for row in packet.data:
		if not row is Array or row.size()!=8 or not row[1] in ["scav","stalker","brute","runner","drifter"]:
			continue
		var id := int(row[0])
		var pos := Vector3(row[2],row[3],row[4])*0.01
		if not replicas.has(id):
			if replicas.size() >= MAX_NEAR*2:
				continue
			var model: Node3D
			if row[1]=="scav":
				model = ScavModel.create(row[7] if row[7] in ScavModel.KINDS else ScavModel.KINDS[0])
			else:
				model = InfectedModels.build(row[1])
			if not model:
				continue
			scene.add_child(model)
			model.global_position = pos
			replicas[id] = {"node":model,"tick":-1}
		var sample: Dictionary = replicas[id]
		if packet.tick > sample.tick:
			sample.merge({"pos":pos,"yaw":row[5]*0.001,"speed":row[6]*0.1,"age":0.0,"tick":packet.tick},true)

func animate(dt: float) -> void:
	for id in replicas.keys():
		var sample: Dictionary = replicas[id]
		var node: Node3D = sample.node
		sample.age += dt
		if sample.age > TTL:
			node.queue_free()
			replicas.erase(id)
			continue
		var alpha := 1.0-exp(-15*dt)
		node.global_position = node.global_position.lerp(sample.pos,alpha)
		node.rotation.y = lerp_angle(node.rotation.y,sample.yaw,alpha)
		if node is ScavModel:
			node.animate(dt,sample.speed,Vector3.ZERO)

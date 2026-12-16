extends RefCounted
## Discrete inventory commands use the last owner-only snapshot and a host
## object handle. A client never supplies item definitions, grid contents or positions.
const Manifest := preload("res://scripts/coop/manifest.gd")
var versions := {}
var revision := 0
var loose := {}
var removed := {}
var dynamic := {}
var remains := {}
var dirty := {}

func index(scene: Raid) -> void:
	for li in scene.get_tree().get_nodes_in_group("loose_items"):
		if not scene.is_ancestor_of(li):
			continue
		var key := "%s/%s" % [li.stack.id,li.global_position.snapped(Vector3.ONE*0.01)]
		_register(li,key)

func _register(li: LooseItem, key: String) -> void:
	loose[key] = li
	if Coop.authority():
		li.tree_exiting.connect(_gone.bind(key))

func _gone(key: String) -> void:
	if Coop.phase!="active" or not Coop.authority():
		return
	loose.erase(key)
	var msg := {"op":"taken","raid":Coop.raid_id,"key":key}
	if not dynamic.erase(key):
		removed[key] = msg
	for slot in Coop.roster:
		Coop.send_to(slot,msg)

func spawn(li: LooseItem) -> void:
	var key := "d/%d" % li.stack.uid
	var pos := li.global_position
	var packet := {"op":"loose","raid":Coop.raid_id,"key":key,
		"pos":[pos.x,pos.y,pos.z],"id":li.stack.id,"count":li.stack.count}
	_register(li,key)
	dynamic[key] = packet
	for slot in Coop.roster:
		Coop.send_to(slot,packet)

func resync(slot: String) -> void:
	Coop.send_to(slot,{"op":"reset_loose","raid":Coop.raid_id})
	for msg in removed.values()+dynamic.values()+remains.values():
		Coop.send_to(slot,msg)

func receive(scene: Raid, msg: Dictionary) -> void:
	if msg.op=="corpse" and Coop.world.actors.has(msg.slot) and not remains.has(msg.slot):
		remains[msg.slot] = msg
		make_body(scene,Coop.world.actors[msg.slot],msg)
	elif msg.op=="reset_loose":
		for key in dynamic:
			if is_instance_valid(loose.get(key)):
				loose[key].queue_free()
			loose.erase(key)
		dynamic.clear()
	elif msg.op=="taken":
		if is_instance_valid(loose.get(msg.key)):
			loose[msg.key].queue_free()
		loose.erase(msg.key)
		dynamic.erase(msg.key)
	elif msg.op=="loose" and not loose.has(msg.key) and ItemDB.has(msg.id):
		var li := LooseItem.new()
		scene.add_child(li)
		li.global_position = Vector3(msg.pos[0],msg.pos[1],msg.pos[2])
		li.setup(ItemStack.create(msg.id,int(msg.count)))
		_register(li,msg.key)
		dynamic[msg.key] = msg

func publish(slot: String, p: Player) -> void:
	if slot==Coop.mine:
		return
	var refs := []
	for s in p.loadout.all_stacks_flat():
		refs.append(s.uid)
	var version: int = versions.get(slot,0)+1
	if Coop.send_to(slot,{"op":"plan","raid":Coop.raid_id,"data":Manifest.pack(p.survivor),"refs":refs,"version":version}):
		versions[slot] = version

func install(p: Player, msg: Dictionary) -> void:
	if not Manifest.valid(msg.get("data")) or not msg.get("refs") is Array or msg.version<=revision:
		return
	var incoming := Loadout.from_dict(msg.data.loadout)
	var items := incoming.all_stacks_flat()
	if items.size()!=msg.refs.size():
		return
	for i in items.size():
		items[i].set_meta("handle",int(msg.refs[i]))
	revision = int(msg.version)
	# Preserve UI, equipment and condition signal subscriptions on the local kit.
	var kit := p.loadout
	kit.set_block_signals(true)
	kit.clear()
	for slot in Loadout.SLOTS+["hands"]:
		if incoming.get_slot(slot):
			kit.equip(slot,incoming.unequip(slot))
	for e in incoming.pockets.entries:
		kit.pockets.place(e.stack,e.pos,e.rot)
	kit.set_block_signals(false)
	kit.changed.emit()
	Manifest.vitals(p.survivor,msg.data)

func request(s: ItemStack, command: String, target := "") -> void:
	Coop.request("item",{"handle":s.get_meta("handle",-1),"version":revision,"command":command,"target":target})

func apply(scene: Raid, slot: String, p: Player, msg: Dictionary) -> bool:
	if p.down or p.dead or p.evacuating or p.evacuated or p.condition.using_item() or p.traversing() or p.swimming() or p.weapons.busy_with_item():
		return false
	if not versions.has(slot) or versions[slot]!=msg.get("version") or not Manifest.integer(msg.get("handle"),1,2147483647):
		return false
	for s: ItemStack in p.loadout.all_stacks_flat():
		if s.uid != msg.handle:
			continue
		match msg.get("command"):
			"drop":
				var dest := p.global_position-p.global_basis.z*0.8+Vector3.UP*0.3
				var space := p.get_world_3d().direct_space_state
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(p.eye_pos(),dest,1|64)).is_empty():
					return false
				if not p.loadout.remove_stack(s):
					return false
				scene.spawn_loose_item(s,dest)
				Stimuli.emit(p.global_position,4.0,"interaction",p)
			"use","treat":
				var patient: Player
				if msg.command=="treat":
					var id = msg.get("target")
					if not id is String or not Coop.roster.has(id) or not Coop.roster[id].live or Coop.roster[id].state!="alive":
						return false
					patient = Coop.world.actors.get(id)
					if not patient:
						return false
				if p.condition.start_use(s,patient)!="":
					return false
				dirty[slot] = true
			"equip":
				for place in Loadout.SLOTS:
					if not p.loadout.get_slot(place) and p.loadout.slot_accepts(place,s):
						if p.loadout.remove_stack(s):
							p.loadout.equip(place,s)
						break
			"unequip":
				var held := p.loadout.slots.find_key(s)
				if not held:
					return false
				for g in p.loadout.carried_grids():
					var pos: Dictionary = g.find_space(s)
					if not pos.is_empty():
						p.loadout.unequip(held)
						g.place(s,pos.pos,pos.rot)
						break
			"split":
				for g in p.loadout.all_grids():
					if g.contains(s) and s.count>1:
						var pos: Dictionary = g.find_space(s)
						if not pos.is_empty():
							g.place(s.split(s.count/2),pos.pos,pos.rot)
						break
			_:
				return false
		publish(slot,p)
		return true
	return false

func make_body(scene: Node3D, p: Player, msg: Dictionary) -> LootContainer:
	var corpse := LootContainer.new()
	corpse.label = "Survivor "+msg.slot
	corpse.search_time = 1.4
	corpse.grid = InvGrid.new(12,16)
	corpse.grid.allow_bulky = true
	scene.add_child(corpse)
	corpse.global_position = Vector3(msg.pos[0],msg.pos[1],msg.pos[2])
	corpse.rotation.y = msg.yaw
	Interactables.add_trigger_box(corpse,Vector3(0.9,0.6,1.95),Vector3(0,0.28,0))
	p.set_meta("remains",true)
	p.body.reparent(corpse,true)
	p.body.settle_body(corpse.global_position,msg.yaw)
	return corpse

func casualty(scene: Raid, p: Player, slot: String) -> void:
	if remains.has(slot):
		return
	var pos := p.global_position
	var query := PhysicsRayQueryParameters3D.create(pos+Vector3.UP*0.45,pos-Vector3.UP*2.0,1)
	var hit := scene.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		pos = hit.position
	var msg := {"op":"corpse","slot":slot,"raid":Coop.raid_id,"pos":[pos.x,pos.y,pos.z],"yaw":p.rotation.y}
	remains[slot] = msg
	var body := make_body(scene,p,msg)
	for id in Coop.roster:
		Coop.send_to(id,msg)
	for s in Coop.Escrow.roots(p.loadout):
		if not body.grid.add_auto(s):
			scene.spawn_loose_item(s,pos)

func spill(scene: Raid, p: Player) -> void:
	# Copy only the list of roots. Nested grids and parts move with their owner.
	var drops := Coop.Escrow.roots(p.loadout)
	for i in drops.size():
		var a := i*2.39996
		var offset := Vector3(cos(a),0,sin(a))*(0.24+sqrt(i)*0.19)
		scene.spawn_loose_item(drops[i],p.global_position+offset+Vector3.UP*0.3)

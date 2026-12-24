extends Node
## One per playable scene. The server drives ordinary Player/DPM instances.
## Clients own their local view and predict motion, never supply positions.
const Manifest := preload("res://scripts/coop/manifest.gd")
const Rescue := preload("res://scripts/coop/rescue.gd")
const Presentation := preload("res://scripts/coop/survivor_pose.gd")
const FieldReports := preload("res://scripts/events/field_reports.gd")
const FieldStation := preload("res://scripts/lore/field_station.gd")
const PERIOD := 1.0/30.0
const SILENCE := 350
const PLAYING := ["alive","down"]
var scene
var raid := false
var actors := {}
var inputs := {}
var samples := {}
var tick := 0
var budget := preload("res://scripts/coop/budget.gd").new()
var last_tick := -1
var clock := 0.0
var history := {}
var controls := {}
var evacuation := preload("res://scripts/coop/evacuation.gd").new()
var _lifting := false
var lift_requests := {}
var relevance := preload("res://scripts/coop/relevance.gd").new()
var ack := {}
var focus := {}
var deaths := {}
var watching := ""
var doors := {}
var changed_doors := {}
var exits := {}
var views := {}
var actions := {}
var _status: Label
var _edges := 0
var _ready_sent := false
var _layout_hash := {}
var fixes := {}
var shared := {}
var intel := preload("res://scripts/coop/intel.gd").new()
var readable := {}
var items := preload("res://scripts/coop/items.gd").new()
var storage := preload("res://scripts/coop/storage.gd").new()
var fleet := preload("res://scripts/coop/fleet.gd").new()
var commands := {}
var _deployed := false
var _ping_time := {}
var _distress_time := {}
var distress := {}
var _calling := false

func _distress(slot: String) -> void:
	if not actors.has(slot) or not actors[slot].down or not Coop.voice.eligible(slot) or tick<_distress_time.get(slot,0):
		return
	_distress_time[slot] = tick+150
	var origin: Vector3 = actors[slot].global_position
	for other in actors:
		if other==slot or Coop.voice.connection(slot,other,origin.distance_to(actors[other].global_position))<0.08:
			continue
		if other==Coop.mine:
			distress[slot] = tick+240
		else:
			Coop.send_to(other,{"op":"distress","raid":Coop.raid_id,"from":slot})

func _radio() -> bool:
	return raid and scene.inventory_ui != null and scene.inventory_ui.svc.gain() > 0.0

func announce(event: String, recipients := {}) -> bool:
	var sent := false
	for slot in actors:
		if slot==Coop.mine or recipients.has(slot) or not Coop.roster[slot].live or Coop.roster[slot].state not in PLAYING:
			continue
		if inputs.get(slot,{}).get("radio",false)==true and Coop.voice.radio_limit(slot,true)>0.0:
			if Coop.send_to(slot,{"op":"announcement","raid":Coop.raid_id,"event":event}):
				recipients[slot] = true
				sent = true
	return sent

# Physical receiver state replicates independently of the radio message.
# The guest still has to walk up and inspect it to get a field copy.
func receiver_state(site: String, active: bool, to := "") -> void:
	if not raid or not Coop.authority():
		return
	for slot in actors:
		if slot!=Coop.mine and (to=="" or slot==to) and Coop.roster[slot].live:
			Coop.send_to(slot,{"op":"receiver","raid":Coop.raid_id,"site":site,"active":active})

func can_read(slot: String, id: String) -> bool:
	return intel.allowed(id,Coop.plans.get(slot,{}).get("dispatch",""))

func read_record(p: Player, id: String) -> void:
	var slot = actors.find_key(p)
	if not Coop.authority() or slot==null or Coop.roster[slot].state!="alive" or not can_read(slot,id):
		return
	if intel.read(slot,id,Coop.plans[slot].get("dispatch","")):
		p.character.award("research",{"source":id})
	if slot==Coop.mine:
		readable[id] = true
		scene.show_record(id)
	else:
		Coop.send_to(slot,{"op":"record","raid":Coop.raid_id,"id":id})

func _forward(slot: String, id: String) -> void:
	if not actors.has(slot) or Coop.roster[slot].state!="alive" or tick<_ping_time.get(slot,0):
		return
	_ping_time[slot] = tick+30
	for peer in actors:
		if peer==slot or not Coop.roster[peer].live or Coop.roster[peer].state!="alive":
			continue
		if Coop.voice.connection(slot,peer,actors[peer].global_position.distance_to(actors[slot].global_position))<0.08:
			continue
		if not (_radio() if peer==Coop.mine else inputs.get(peer,{}).get("radio",false)==true):
			continue
		if intel.forward(slot,peer,id):
			if peer==Coop.mine:
				_copy_record(slot,id)
			else:
				Coop.send_to(peer,{"op":"copy","raid":Coop.raid_id,"id":id,"from":slot})

func _copy_record(slot: String, id: String) -> void:
	if _radio() and scene.inventory_ui.svc.observe_record(id):
		scene.inventory_ui.svc.notify("Document from survivor %s   /   %s" % [slot,RecordNote.RECORDS[id].title])

func share(note: Dictionary) -> void:
	if not _radio() or note.is_empty() or not note.floor.is_empty():
		scene.notify("Surface map and working radio required","warn")
		return
	if note.points.size() > 128:
		scene.notify("Route exceeds 128 points","warn")
		return
	Coop.request("mark",{"points":note.points})

func _share(slot: String, msg: Dictionary) -> void:
	if not raid or Coop.roster[slot].state not in PLAYING or not msg.get("points") is Array or msg.points.size() not in range(1,129):
		return
	for pair in msg.points:
		if not pair is Array or pair.size()!=2 or not Manifest.number(pair[0],-50000,50000) or not Manifest.number(pair[1],-50000,50000):
			return
	if tick < _ping_time.get(slot,0):
		return
	_ping_time[slot] = tick+30
	var packet := {"op":"mark","raid":Coop.raid_id,"from":slot,"points":msg.points.duplicate(true)}
	for id in actors:
		if not Coop.roster[id].state in PLAYING:
			continue
		if Coop.voice.connection(slot,id,actors[id].global_position.distance_to(actors[slot].global_position))<0.08:
			continue
		if id == Coop.mine:
			_mark(packet)
		elif inputs.get(id,{}).get("radio",false)==true:
			Coop.send_to(id,packet)

func _mark(msg: Dictionary) -> void:
	if _radio():
		shared[msg.from] = msg.points
		scene.inventory_ui.svc.notify("Survivor %s shared a map mark" % msg.from)

func _fixes() -> void:
	if not _radio() or not scene.inventory_ui.svc.positioning():
		return
	for id in actors:
		if id == Coop.mine or not Coop.roster[id].live or not Coop.roster[id].state in PLAYING:
			continue
		if not actors[id].get_meta("broadcasting",false):
			continue
		var p: Vector3 = actors[id].global_position
		fixes[id] = {"pos":Vector2(p.x,p.z),"at":scene.elapsed,"time":scene.inventory_ui.svc.stamp()}

func _ready() -> void:
	scene = get_parent()
	raid = scene is Raid
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	Coop.world = self
	Coop.gameplay.connect(_packet)
	if raid:
		scene.player.input_enabled = false
		items.index(scene)
		for e in scene.zone.extractions:
			exits[e.extract_id] = e
			if Coop.authority():
				e.state_changed.connect(_exits.bind(""))
		for door in get_tree().get_nodes_in_group("doors"):
			if door is Door and scene.is_ancestor_of(door):
				var key := str(door.global_position.snapped(Vector3.ONE*0.01))
				doors[key] = door
				if Coop.authority():
					door.toggled.connect(_door.bind(key))
	_status = UITheme.label("",16,UITheme.ACCENT)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_status)
	_status.position = Vector2(28,90)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.hide()

func _exit_tree() -> void:
	if Coop.world == self:
		Coop.voice.clear()
		Coop.world = null

func _door(open: bool, key: String) -> void:
	changed_doors[key] = {"op":"door","raid":Coop.raid_id,"key":key,"open":open,"lock":doors[key].locked}
	for slot in Coop.roster:
		Coop.send_to(slot,changed_doors[key])

func _exits(only: String) -> void:
	var rows := {}
	for key in exits:
		var e: ExtractionPoint = exits[key]
		rows[key] = [e.state,e._t,e.countdown,e.requirement]
	for slot in Coop.roster:
		if only=="" or slot==only:
			Coop.send_to(slot,{"op":"exits","raid":Coop.raid_id,"rows":rows})

func resync(slot: String) -> void:
	storage.sessions.erase(slot)
	fleet.known.erase(slot)
	ack.erase(slot)
	inputs.erase(slot)
	commands.erase(slot)
	actions.erase(slot)
	focus.erase(slot)
	_sync_pack(slot)
	items.resync(slot)
	for id in intel.originals.get(slot,[]):
		Coop.send_to(slot,{"op":"record","raid":Coop.raid_id,"id":id,"silent":true})
	for site in actors[slot].get_meta("visited_desks",[]):
		Coop.send_to(slot,{"op":"field_visit","raid":Coop.raid_id,"site":site,"silent":true})
	for packet in changed_doors.values():
		Coop.send_to(slot,packet)
	if raid and scene.world_events:
		for e in scene.world_events.active.values():
			if e.id=="receiver_fault":
				receiver_state(e.anchor.site,true,slot)
			if e.has("recipients"):
				e.recipients.erase(slot)
	_exits(slot)

func _formation(p: Player, index: int) -> Vector3:
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var shape := PhysicsShapeQueryParameters3D.new()
	shape.shape = p.capsule
	shape.collision_mask = 1|2|4|64
	var origin: Vector3 = scene.player.global_position
	for attempt in 48:
		var angle := TAU*(index+attempt)/8.0
		var pos := origin + Vector3(cos(angle),0,sin(angle))*(1.4+floorf(attempt/8.0)*0.75)
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP,pos-Vector3.UP,1))
		if ground.is_empty() or ground.normal.y < 0.75:
			continue
		pos = ground.position + Vector3.UP*0.06
		shape.transform = Transform3D(Basis.IDENTITY,pos+Vector3.UP*0.9)
		if space.intersect_shape(shape,1).is_empty() and space.intersect_ray(PhysicsRayQueryParameters3D.create(origin+Vector3.UP,pos+Vector3.UP,1|64)).is_empty():
			return pos
	return Vector3.INF

func _spawn(slot: String) -> bool:
	var p := Player.new()
	p.set_meta("pose_seed",slot)
	p.remote = true
	p.safe_mode = not raid
	var profile = Profile.get_script().new()
	profile.new_profile()
	profile.coop_pending = true
	if Coop.authority() and raid:
		Manifest.initialize(profile,Coop.plans[slot])
	p.survivor = profile
	p.setup(profile.loadout,profile.character)
	scene.add_child(p)
	if raid and scene.conditions.get("zone")=="whiteout":
		p.dpm.ground_query = scene.zone.snow.contact
		p.survey_glasses = true
	actors[slot] = p
	if Coop.authority():
		var pos := _formation(p,int(slot))
		if not pos.is_finite():
			return false
		p.global_position = pos
		if raid:
			Stimuli.register(p)
	else:
		p.set_physics_process(false)
		p.collision_layer = 0
		p.visible = false
		for box in p._ballistic_hitboxes:
			box.collision_layer = 0
	return true

func _roster() -> bool:
	for slot in actors.keys():
		if Coop.roster.has(slot) and Coop.active():
			continue
		if actors[slot] != scene.player:
			actors[slot].queue_free()
		actors.erase(slot)
		inputs.erase(slot)
		samples.erase(slot)
		_layout_hash.erase(slot)
		ack.erase(slot)
	if not Coop.active() or not Coop.roster.has(Coop.mine):
		return false
	actors[Coop.mine] = scene.player
	for slot in Coop.roster:
		if not actors.has(slot) and not _spawn(slot):
			Coop.stop("No safe formation space")
			return false
	return true

func _physics_process(dt: float) -> void:
	if not Coop.active() and actors.is_empty():
		return
	if not _roster():
		return
	if raid:
		if not _ready_sent:
			_ready_sent = true
			if Coop.authority():
				for slot in actors:
					Coop.Escrow.deploy(actors[slot].loadout,slot)
			scene.process_mode = Node.PROCESS_MODE_DISABLED
			Coop.loaded()
		if Coop.phase != "active":
			return
		if not _deployed and Coop.authority():
			_deployed = true
			for slot in actors:
				_sync_pack(slot)
		if scene.process_mode == Node.PROCESS_MODE_DISABLED and (Coop.authority() or last_tick >= 0):
			scene.process_mode = Node.PROCESS_MODE_PAUSABLE
			scene.player.input_enabled = true
		if Coop.authority():
			for slot in actors:
				var actor: Player = actors[slot]
				if actor.remote and not actor.dead and not actor.down and not actor.evacuated:
					AROptic.tick(AROptic.fitted(actor.weapons.stack), dt, false)
		_display()
	elif Coop.phase != "bunker":
		return
	var local: Player = scene.player
	if raid and local.input_enabled and not local.ui_open and not local.dead:
		var call_help := local.down and Input.is_key_pressed(KEY_5)
		if call_help and not _calling:
			Coop.request("distress")
		_calling = call_help
		var lift := Input.is_key_pressed(KEY_U)
		if lift and not _lifting:
			Coop.request("lift",{"shoulder":not Input.is_key_pressed(KEY_SHIFT)})
		_lifting = lift
	if not Coop.authority():
		if local.input_enabled and not local.ui_open:
			for i in 4:
				if Input.is_action_just_pressed(["jump","crouch","prone","dive"][i]):
					_edges |= 1<<i
		_interpolate(dt)
		fleet.animate(dt)
		relevance.animate(dt)
	clock += dt
	if clock < PERIOD:
		return
	clock = fmod(clock,PERIOD)
	tick += 1
	if raid and tick%15 == 0:
		_fixes()
	if Coop.authority():
		Coop.voice.update(Coop.mine,Coop.voice.settings())
		var started := Time.get_ticks_usec()
		_advance()
		_broadcast()
		budget.sample(started)
	elif not raid or Coop.roster[Coop.mine].state in PLAYING:
		Coop.request("input",_read(local))
		_edges = 0

func _read(p: Player) -> Dictionary:
	var can := p.input_enabled and not p.ui_open
	var v := Input.get_vector("move_left","move_right","move_forward","move_back") if can else Vector2.ZERO
	var flags := 0
	if can:
		if raid and Input.is_key_pressed(KEY_6):
			flags |= 128
		for i in 7:
			if Input.is_action_pressed(["sprint","crouch","jump","interact","fire","reload","aim"][i]):
				flags |= 1<<i
	if can and Game.settings.toggle_sprint and not p.seated():
		flags = (flags & ~1) | int(p._local_intent.sprint)
	var radio := _radio()
	return {"axis":[v.x,v.y,p._yaw,p._pitch],"flags":flags,"edges":_edges if can else 0,"ack":last_tick,
		"orbit":p.orbiting(), "left":p.view.shoulder < 0.0, "sight":p.view.sights >= .5,
		"drive":fleet.read(p),
		"radio":radio,"gps":radio and scene.inventory_ui.svc.positioning(),"comms":Coop.voice.settings()}

## Guests send a button press for the current owner-only weapon handle.
## Charge, wear and active modes remain authoritative on the host.
func optic_input(part: ItemStack, action: String) -> void:
	var weapon: ItemStack = scene.player.weapons.stack
	if raid and AROptic.fitted(weapon) == part:
		Coop.request("optic", {"handle":weapon.get_meta("handle",-1), "button":action})

func _optic_press(p: Player, msg: Dictionary) -> void:
	var weapon := p.weapons.stack
	if not weapon or p.dead or p.down or p.evacuated or p.evacuating:
		return
	if Manifest.integer(msg.get("handle"), weapon.uid, weapon.uid) and msg.get("button") is String:
		AROptic.press(AROptic.fitted(weapon), msg.button, false)

func _packet(slot: String, msg: Dictionary) -> void:
	if raid != (Coop.phase == "active"):
		return
	if Coop.authority():
		if raid and msg.op == "optic" and slot != Coop.mine and actors.has(slot):
			_optic_press(actors[slot], msg)
			return
		if raid and msg.op=="distress":
			_distress(slot)
			return
		if raid and msg.op=="watch" and Coop.roster[slot].state not in PLAYING:
			if actors.has(msg.get("target")) and Coop.roster[msg.target].state=="alive":
				views[slot] = msg.target
			return
		if raid and msg.op in ["strike","ability","switch"] and actors.has(slot):
			actions[slot] = msg
			return
		if raid and msg.op=="storage_close":
			if storage.sessions.get(slot,{}).get("session")==msg.get("session"):
				storage.sessions.erase(slot)
			return
		if raid and msg.op in ["item","transfer"] and slot!=Coop.mine and actors.has(slot):
			if not commands.has(slot):
				commands[slot] = msg
			return
		if raid and msg.op=="lift" and msg.get("shoulder") is bool and actors.has(slot):
			lift_requests[slot] = msg.shoulder
			return
		if raid and msg.op=="forward" and msg.get("id") is String and (_radio() if slot==Coop.mine else inputs.get(slot,{}).get("radio",false)==true):
			_forward(slot,msg.id)
			return
		if msg.op == "mark" and (slot == Coop.mine or inputs.get(slot,{}).get("radio",false)==true):
			_share(slot,msg)
			return
		if msg.op != "input" or slot == Coop.mine or not msg.get("axis") is Array or msg.axis.size() != 4:
			return
		for i in 4:
			var limit := 100000.0 if i == 2 else 1.6 if i == 3 else 1.0
			if not Manifest.number(msg.axis[i],-limit,limit):
				return
		if not Manifest.integer(msg.get("flags"),0,255) or not Manifest.integer(msg.get("edges"),0,15) or not Manifest.integer(msg.get("ack"),-1,tick):
			return
		msg.time = Time.get_ticks_msec()
		if msg.get("comms") is Dictionary:
			Coop.voice.update(slot,msg.comms)
		inputs[slot] = msg
		ack[slot] = int(msg.ack)
	elif msg.op == "frame":
		_receive_frame(msg)
	elif msg.op=="distress" and raid and _radio() and actors.has(msg.get("from")):
		distress[msg.from] = tick+240
	elif msg.op == "mark" and raid:
		_mark(msg)
	elif raid and msg.op=="announcement" and msg.get("event") is String and msg.event.begins_with("rl_") and _radio():
		scene.receiver().request(msg.event,self)
	elif raid and msg.op=="announcement" and msg.get("event") is String and msg.event.begins_with(FieldReports.PREFIX) and _radio():
		FieldReports.receive(scene,msg.event.trim_prefix(FieldReports.PREFIX))
	elif raid and msg.op=="receiver" and msg.get("site") is String and msg.get("active") is bool:
		var collection := scene.zone.get_node_or_null("FieldRecords") as Node
		if collection:
			for station in collection.get_children():
				if station.site == msg.site:
					if msg.active:
						station.set_meta("receiver_fault",true)
					elif station.has_meta("receiver_fault"):
						station.remove_meta("receiver_fault")
					break
	elif raid and msg.op=="field_visit" and msg.get("site") is String:
		var collection := scene.zone.get_node_or_null("FieldRecords") as Node
		if collection:
			for station in collection.get_children():
				if station.site==msg.site:
					if msg.get("silent",false) or scene.player.ui_open or not scene.inventory_ui.can_open():
						if FieldStation.Evidence.copy(station.records):
							station.log_visit(scene.player)
					else:
						station.interact(scene.player)
					break
	elif raid and msg.op in ["record","copy"] and RecordNote.RECORDS.has(msg.get("id")):
		if msg.op=="copy":
			_copy_record(msg.from,msg.id)
		else:
			readable[msg.id] = true
			if msg.get("silent",false):
				if not Profile.has_discovery(msg.id) and msg.id not in scene.pending_discoveries:
					scene.pending_discoveries.append(msg.id)
				scene.inventory_ui.svc.observe_record(msg.id)
			else:
				scene.show_record(msg.id)
	elif msg.op == "layout" and not raid and msg.get("data") is Dictionary:
		scene.visit(msg.data)
	elif msg.op == "visible" and raid:
		relevance.receive(scene,msg)
	elif msg.op=="plan" and raid:
		items.install(scene.player,msg)
	elif raid and msg.op in ["storage","close_grid"]:
		storage.receive(scene,msg)
	elif raid and msg.op in ["fleet","motion","retire"]:
		fleet.receive(scene,actors,msg)
	elif msg.op=="vitals" and raid and Coop.roster[Coop.mine].state in PLAYING:
		_receive_vitals(scene.player,msg)
	elif msg.op=="exits" and raid:
		for key in msg.rows:
			if not exits.has(key):
				continue
			var e: ExtractionPoint = exits[key]
			var row: Array = msg.rows[key]
			if row[0]!="locked" and e.state=="locked":
				e.unlock()
			var changed: bool = e.state!=row[0]
			e.state = row[0]
			e._t = row[1]
			e.countdown = row[2]
			e.requirement = row[3]
			if changed:
				e.state_changed.emit()
	elif msg.op in ["loose","taken","reset_loose","corpse"] and raid:
		items.receive(scene,msg)
	elif msg.op == "door" and doors.has(msg.key):
		var d: Door = doors[msg.key]
		d.locked = msg.lock
		if d.is_open != msg.open:
			d.toggle(scene.player.global_position,false)

func _advance() -> void:
	for slot in actors:
		var p: Player = actors[slot]
		if raid and not Coop.roster[slot].state in PLAYING:
			continue
		if p.dead:
			_resolve(slot,"died","")
			continue
		if lift_requests.has(slot):
			var shoulder: bool = lift_requests[slot]
			lift_requests.erase(slot)
			if Coop.roster[slot].live and not p.down:
				var point := evacuation.seat_point(p)
				if point and shoulder:
					var ride = point.vehicle if point is VehicleInteractPoint else point.aircraft
					if fleet.allowed(slot,ride):
						evacuation.handoff(p,point)
				else:
					evacuation.toggle(p,actors.values(),shoulder)
		if not p.remote:
			controls[slot] = _read(p).flags
			p.condition.accepts_aid = bool(controls[slot]&128) and not p.down
			continue
		p.condition.accepts_aid = false
		if raid and commands.has(slot):
			if Coop.roster[slot].live:
				if commands[slot].op=="transfer":
					storage.transfer(slot,p,commands[slot])
					_sync_pack(slot)
				elif not items.apply(scene,slot,p,commands[slot]):
					_sync_pack(slot)
			commands.erase(slot)
		if actions.has(slot):
			var action: Dictionary = actions[slot]
			actions.erase(slot)
			if action.op=="switch" and Coop.roster[slot].live:
				fleet.apply(slot,p,action,tick)
			elif Coop.roster[slot].live and not p.down and not p.evacuating and not p.seated() and not p.traversing():
				if action.op=="strike":
					p.melee.request()
				elif Manifest.integer(action.get("index"),0,p.helix.slot_count()-1):
					p.helix.request(int(action.index))
		if items.dirty.has(slot) and not p.condition.using_item() and p.weapons.state!="reloading":
			items.dirty.erase(slot)
			_sync_pack(slot)
		var cmd: Dictionary = inputs.get(slot,{})
		var i := p.intent_override
		if cmd.is_empty() or not Coop.roster[slot].live or Time.get_ticks_msec()-cmd.time > SILENCE:
			p.weapons.aim_held = false
			p.weapons.ads_t = 0.0
			p.search_posture = 0
			if p.seated():
				fleet.drive(p,[])
			i.read_local(false)
			i.consume_edges()
			controls[slot] = 0
			continue
		var flags := int(cmd.flags)
		p.replica_orbit = cmd.get("orbit") == true
		p.view.shoulder = -1.0 if cmd.get("left") == true else 1.0
		p.view.sights = float(cmd.get("sight") == true and flags & 64)
		if not p.replica_orbit:
			p.camera.rotation = Vector3.ZERO
		p.search_posture = 0
		if storage.sessions.has(slot) and not p.down:
			var anchor = storage.sessions[slot].anchor
			if is_instance_valid(anchor):
				var direction: Vector3 = anchor.global_position - p.global_position
				p.search_yaw = atan2(-direction.x,-direction.z)
				p.search_posture = 2 if direction.y < .72 else 1
		var edges := int(cmd.edges)
		controls[slot] = flags
		p.condition.accepts_aid = bool(flags&128) and not p.down
		i.move = Vector2(cmd.axis[0],cmd.axis[1]).limit_length()
		p._yaw = wrapf(cmd.axis[2],-PI,PI)
		p._pitch = clampf(cmd.axis[3],-1.54,1.54)
		if p.seated():
			fleet.drive(p,cmd.get("drive",[]))
			focus.erase(slot)
			continue
		i.sprint = bool(flags&1)
		i.crouch = bool(flags&2)
		i.jump_held = bool(flags&4)
		i.jump_pressed = bool(edges&1)
		i.crouch_pressed = bool(edges&2)
		i.prone_pressed = bool(edges&4)
		i.dive_pressed = bool(edges&8)
		cmd.edges = 0
		if raid and not p.down and p.rescue_scale == 1.0:
			_actions(slot,p,flags)
	if not raid:
		return
	for slot in actors:
		var target: Player = actors[slot]
		if not Coop.roster[slot].state in PLAYING:
			continue
		if target.down:
			var helping := false
			for other in actors:
				if controls.get(other,0)&8 and Coop.roster[other].live and Coop.roster[other].state in PLAYING and Rescue.aid(actors[other],target,PERIOD):
					helping = true
					if not target.down:
						_sync_pack(other)
					break
			if not helping:
				Rescue.interrupt(target,PERIOD)
		var state := "down" if target.down else "alive"
		if Coop.roster[slot].state != state:
			Coop.roster[slot].state = state
			Coop._sync()
	evacuation.step(actors,Coop.roster,PERIOD)
	if tick%3==0:
		storage.check_views(actors)

func _actions(slot: String, p: Player, flags: int) -> void:
	var w := p.weapons
	w.aim_held = flags&64 and w.stack and w.can_aim() and not p.helix.hands_busy() and not p.traversing() and not p.carrying_bulky()
	w.ads_t = move_toward(w.ads_t,float(w.aim_held),PERIOD*5.0)
	if not flags&16:
		w._semi_ready = true
	elif w.stack and not p.helix.hands_busy() and not p.sprinting and not p.traversing() and not p.carrying_bulky() and not p.condition.using_item():
		w._try_fire()
	if flags&32 and w.stack and not p.helix.hands_busy() and w.state == "idle":
		w.start_reload()
		if w.state=="reloading":
			items.dirty[slot] = true
	if not flags&8 or not is_instance_valid(p.focus) or not (p.focus is RecordNote or p.focus is ExtractionPoint or p.focus is Door or p.focus is LootContainer or p.focus is LooseItem or p.focus is VehicleInteractPoint or p.focus is AircraftInteractPoint or p.focus is VehiclePartPoint):
		focus.erase(slot)
		return
	var it := p.focus
	if (it is VehicleInteractPoint or it is VehiclePartPoint) and not fleet.allowed(slot,it.vehicle):
		return
	if it is AircraftInteractPoint and (it.kind not in ["seat","fuel","cargo"] or (it.aircraft.wrecked and it.kind!="cargo") or not fleet.allowed(slot,it.aircraft)):
		return
	if not focus.has(slot) or focus[slot].node != it:
		focus[slot] = {"node":it,"held":0.0,"done":false}
		if it is LootContainer and not it.searched:
			it.on_hold_start(p)
	var f: Dictionary = focus[slot]
	if f.done:
		return
	f.held += PERIOD
	if it is LootContainer and not it.searched:
		it.on_hold_tick(p,PERIOD)
	if it.has_method("get_interact_time") and f.held < it.get_interact_time(p):
		return
	f.done = true
	if (it is VehicleInteractPoint or it is AircraftInteractPoint) and it.kind=="cargo":
		var v = it.vehicle if it is VehicleInteractPoint else it.aircraft
		storage.begin(slot,p,it,v.cargo,"%s cargo" % v.def.name)
	elif it is VehiclePartPoint or it is VehicleInteractPoint or it is AircraftInteractPoint:
		it.interact(p)
		_sync_pack(slot)
	elif it is LooseItem:
		it.interact(p)
		_sync_pack(slot)
	elif it is LootContainer:
		it.interact(p)
		if scene.world_events:
			scene.world_events.interacted(it,p)
		storage.begin(slot,p,it,it.grid,it.label)
	elif it is FieldStation:
		# This focus is the host's in-reach raycast for the remote actor.
		# Never open the host's reader or add to the host's evidence.
		it.log_visit(p)
		if scene.world_events:
			scene.world_events.interacted(it,p)
		Coop.send_to(slot,{"op":"field_visit","raid":Coop.raid_id,"site":it.site})
	else:
		it.interact(p)

func _sync_pack(slot: String) -> void:
	items.publish(slot,actors[slot])

func _vitals(slot: String, p: Player) -> void:
	var s = p.survivor
	var slots := []
	for e in p.helix.slots:
		slots.append([e.tier,roundi((scene.elapsed+e.active_t)*100) if e.active_t>0 else 0,roundi((scene.elapsed+e.cooldown_t)*100) if e.cooldown_t>0 else 0,e.get("serial",0),e.get("shield",0),e.cooldown])
	var packet := {"op":"vitals","raid":Coop.raid_id,"time":scene.elapsed,"climate":scene.thermal.sim_time,
		"shots":p.weapons.shots_fired,
		"body":[s.energy,s.hydration,p.condition.oxygen,p.condition.bleeding,p.thermal.body.core_c,p.thermal.wetness,p.stamina],
		"injuries":s.injuries,"infection":s.infection,"slots":slots,"fatigue":p.helix.afters.map(func(a): return [a.family,a.t]),"strain":[s.genome.instability,s.genome.crisis,p.helix.last_stand_used],"slow":budget.overloaded}
	var part := AROptic.fitted(p.weapons.stack)
	if part:
		packet.optic = [p.weapons.stack.uid, part.battery, part.optic, part.ar.mode, part.ar.power]
	Coop.send_to(slot,packet,2)

func _receive_vitals(p: Player, msg: Dictionary) -> void:
	if msg.time < p.get_meta("last_vitals",-1.0):
		return
	p.set_meta("last_vitals",msg.time)
	var state = msg.get("optic")
	if state is Array and state.size() == 5:
		var weapon := p.weapons.stack
		var part := AROptic.fitted(weapon)
		if part and Manifest.integer(state[0], 1, 2147483647) and weapon.get_meta("handle",-1) == state[0] \
				and Manifest.number(state[1], 0, 1) and Manifest.number(state[2], 0, 1) \
				and Manifest.integer(state[3], 0, AROptic.SCAN) and state[4] is bool:
			part.battery = state[1]
			part.optic = state[2]
			part.ar.mode = int(state[3])
			part.ar.power = state[4]
	p.set_meta("verified_shots",int(msg.get("shots",0)))
	Profile.genome.instability = msg.strain[0]
	Profile.genome.crisis = msg.strain[1]
	p.helix.last_stand_used = msg.strain[2]
	if absf(scene.elapsed-msg.time)>0.4:
		scene.elapsed = msg.time
	if absf(scene.thermal.sim_time-msg.climate)>0.5:
		scene.thermal.sim_time = msg.climate
	budget.overloaded = msg.slow
	Profile.injuries = LimbInjuries.sanitize(msg.injuries)
	for key in Profile.infection:
		Profile.infection[key] = float(msg.infection.get(key,Profile.infection[key]))
	Profile.energy = msg.body[0]
	Profile.hydration = msg.body[1]
	p.condition.oxygen = msg.body[2]
	p.condition.bleeding = msg.body[3]
	p.thermal.body.core_c = msg.body[4]
	p.thermal.wetness = msg.body[5]
	if absf(p.stamina-msg.body[6])>3.0:
		p.stamina = msg.body[6]
	for i in mini(p.helix.slots.size(),msg.slots.size()):
		var e: Dictionary = p.helix.slots[i]
		var row: Array = msg.slots[i]
		e.tier = int(row[0])
		if e.active_t>0 and row[1]==0: p.helix.Pulse.play(p,e.family,true)
		e.active_t = maxf(0,row[1]*.01-msg.time)
		e.cooldown_t = maxf(0,row[2]*.01-msg.time)
		if e.tier>0:
			if row[3]!=e.get("serial",0) and e.active_t>0:
				Sfx.play("helix_surge",-6,.05)
				p.helix.Pulse.play(p,e.family)
			e.serial = row[3]
			e.shield = row[4]
			e.def = p.helix.definition(e.family,e.tier)
			e.cooldown = row[5]
			e.duration = e.def.get("duration",0.0)
	p.helix.afters.clear()
	for pair in msg.get("fatigue",[]):
		var i := HelixProgression.slot_of(pair[0],p.helix.slots)
		if i<0: continue
		var after: Dictionary = p.helix.slots[i].def.get("after",{})
		if not after.is_empty():
			p.helix.afters.append({"family":pair[0],"t":pair[1],"label":after.label,"duration":after.duration,"effects":after.effects})
	p.helix._rebuild()

func _broadcast() -> void:
	if raid:
		fleet.refresh(scene,tick,actors)
	var frame := {}
	var appearance := {}
	for slot in actors:
		var p: Player = actors[slot]
		var x := p.global_position
		var gps: bool = inputs.get(slot,{}).get("gps",false)==true if p.remote else _radio() and scene.inventory_ui.svc.positioning()
		gps = gps and Coop.voice.radio_limit(slot,true)>0.0
		p.set_meta("broadcasting",gps)
		frame[slot] = [roundi(x.x*100),roundi(x.y*100),roundi(x.z*100),roundi(p._yaw*1000),roundi(p._pitch*1000),
			p.dpm.state.stance,roundi(p.velocity.x*100),roundi(p.velocity.y*100),roundi(p.velocity.z*100),
			roundi(p.head.position.y*100),p.sprinting,roundi(p.bleed_left),gps,p.evacuating,p.evacuated,roundi(p.rescue_scale*100),
			int(p.condition.accepts_aid)+2*int(p.condition.treating),
			roundi(wrapf(p.dpm.state.body_yaw,-PI,PI)*1000),roundi(p.weapons.ads_t*255),
			p.search_posture,p.orbiting(),roundi(p.body.phase()*255),p.dpm.state.travel_facing,p.helix.visual_state(scene.elapsed if raid else 0),p.weapons.confirmed_shot]
		if tick % 30 == 1:
			appearance[slot] = Presentation.visible_gear(p)
	history[tick] = frame
	history.erase(tick-60)
	if not raid and tick%30 == 1:
		var layout: Dictionary = scene.party_layout()
		var digest := hash(layout)
		for slot in actors:
			if slot != Coop.mine and _layout_hash.get(slot) != digest:
				if Coop.send_to(slot,{"op":"layout","raid":"","data":layout}):
					_layout_hash[slot] = digest
	var refresh := raid and tick%(6 if budget.overloaded else 3) == 0
	if refresh:
		relevance.index(scene)
	if raid and tick%30==1:
		_exits("")
	for slot in actors:
		if slot == Coop.mine or not Coop.roster[slot].live or (raid and not Coop.roster[slot].loaded):
			continue
		var base: int = ack.get(slot,-1)
		if tick%30 == 0 or not history.has(base):
			base = -1
		var delta := {}
		for id in frame:
			if base == -1 or history[base].get(id) != frame[id]:
				delta[id] = frame[id]
		var p: Player = actors[slot]
		if refresh and Coop.roster[slot].state in PLAYING:
			relevance.send(slot,p,tick)
		elif refresh and views.has(slot) and Coop.roster[views[slot]].state=="alive":
			relevance.send(slot,actors[views[slot]],tick)
		if raid and tick%6==0 and Coop.roster[slot].state in PLAYING:
			_vitals(slot,p)
		Coop.send_to(slot,{"op":"frame","raid":Coop.raid_id,"age":scene.elapsed if raid else 0.0,"tick":tick,"base":base,"data":delta,
			"appearance":appearance,"hp":p.survivor.health,"ammo":p.weapons.stack.rounds if p.weapons.stack else -1},1)

func _receive_frame(msg: Dictionary) -> void:
	if not Manifest.number(msg.get("tick"),last_tick+1,2147483647) or not msg.get("data") is Dictionary:
		return
	var base := int(msg.base)
	if base != -1 and not history.has(base):
		return
	var frame: Dictionary = history[base].duplicate() if base != -1 else {}
	frame.merge(msg.data,true)
	var initial := last_tick == -1
	last_tick = int(msg.tick)
	history[last_tick] = frame
	for old in history.keys():
		if old < last_tick-60:
			history.erase(old)
	for id in frame:
		if not actors.has(id) or not Coop.roster.has(id):
			continue
		var p: Player = actors[id]
		var a: Array = frame[id]
		var x := Vector3(a[0],a[1],a[2])*0.01
		p.down = Coop.roster[id].state == "down"
		p.bleed_left = a[11]
		p.set_meta("broadcasting",a[12])
		p.evacuating = int(a[13])
		p.evacuated = int(a[14])
		p.rescue_scale = a[15]*0.01
		p.condition.accepts_aid = bool(int(a[16])&1)
		p.condition.treating = bool(int(a[16])&2)
		if p.evacuated:
			p.head.position.y = a[9]*0.01
		if not p.remote:
			if not p.seated() and (initial or x.distance_to(p.global_position) > 1.8):
				p.global_position = x
				p.reset_physics_interpolation()
			elif not p.seated() and x.distance_to(p.global_position) > 0.15:
				p.move_and_collide((x-p.global_position)*0.2)
			if raid and Coop.roster[id].state in PLAYING:
				if msg.hp < Profile.health and p.spatial_inventory:
					scene.inventory_ui.abort()
				Profile.health = msg.hp
				if msg.ammo >= 0 and p.weapons.stack:
					p.weapons.stack.rounds = int(msg.ammo)
				if a.size()>24 and a[24] is Array:
					p.weapons.receive_confirmed_shot(a[24],float(msg.get("age",0.0)))
			continue
		if not samples.has(id):
			p.global_position = x
			p.reset_physics_interpolation()
		p.visible = not raid or Coop.roster[id].state in PLAYING
		p.velocity = Vector3(a[6],a[7],a[8])*0.01
		p.dpm.state.velocity = p.velocity
		p.dpm.state.stance = int(a[5])
		p.dpm.state.height = [p.dpm.cfg.stand_height,p.dpm.cfg.crouch_height,p.dpm.cfg.prone_height][p.dpm.state.stance]
		p.dpm.state.camera_pitch = a[4]*0.001
		p.dpm.state.camera_yaw = a[3]*0.001
		p.dpm.state.grounded = absf(p.velocity.y)<0.1
		p.dpm.state.sprinting = a[10]
		p.dpm.state.eye = a[9]*0.01
		p.head.position.y = p.dpm.state.eye
		p.head.rotation.x = a[4]*0.001
		var facing: float = a[3]*0.001
		if a.size() >= 23:
			facing = a[17]*.001
			p.weapons.ads_t = a[18]/255.0
			p.search_posture = int(a[19])
			p.replica_orbit = a[20]
			p.dpm.state.travel_facing = a[22]
			if a.size()>23:
				p.helix.receive_visual(a[23],msg.get("age",0.0))
			var phase_error := wrapf(a[21]/255.0 - p.body.phase(),-.5,.5)
			if absf(phase_error) > .05:
				p.body.anim.phase = fposmod(p.body.phase()+phase_error*.35,1.0)
		if msg.get("appearance",{}).has(id):
			Presentation.apply_gear(p,msg.appearance[id])
		if raid and a.size()>24 and a[24] is Array:
			p.weapons.receive_confirmed_shot(a[24],float(msg.get("age",0.0)))
		samples[id] = {"pos":x,"yaw":a[3]*0.001,"body":facing,"age":0.0}

func _interpolate(dt: float) -> void:
	for id in samples:
		var p: Player = actors[id]
		if p.vehicle:
			p._seat_pose()
			continue
		if p.aircraft:
			p._air_seat_pose()
			continue
		var s: Dictionary = samples[id]
		s.age += dt
		var weight := 1.0-exp(-20*dt)
		p.global_position = p.global_position.lerp(s.pos+p.velocity*minf(s.age,0.1),weight)
		p.rotation.y = lerp_angle(p.rotation.y,s.yaw,weight)
		p.dpm.state.body_yaw = lerp_angle(p.dpm.state.body_yaw,s.get("body",s.yaw),weight)
		if s.age > SILENCE * .001:
			p.search_posture = 0
			p.weapons.ads_t = 0.0

func extract(e: ExtractionPoint) -> void:
	scene.extracted_vehicle = null
	for slot in actors:
		var driver: Player = actors[slot]
		if driver.dead or driver.down or not e.player_in_zone(driver) or not Coop.roster[slot].state in PLAYING:
			continue
		var v := e.departing_vehicle(driver)
		if v and v.speed_kmh()<=Vehicle.EXIT_KMH:
			depart(v,e.display_name)
	for slot in actors:
		var p: Player = actors[slot]
		if not p.dead and not p.seated() and e.player_in_zone(p) and Coop.roster[slot].state in PLAYING:
			_resolve(slot,"extracted",e.display_name)
	e.state = "available"
	e.state_changed.emit()

func depart(v, where: String) -> void:
	var group := fleet.departing(v,actors)
	if group.is_empty():
		return
	if v is Aircraft and group.owner==Coop.mine:
		scene.set_meta("aircraft_extracted",v)
	for slot in group.members:
		var grant := {}
		if slot==group.owner:
			grant = {"air":v is Aircraft,"record":group.record,"parcels":group.parcels}
		fleet.leave(actors[slot],true)
		_resolve(slot,"extracted",where,grant)
	if v is Aircraft and scene.has_meta("aircraft_extracted"):
		scene.remove_meta("aircraft_extracted")
	v.queue_free()

func _resolve(slot: String, outcome: String, where: String, grant := {}) -> void:
	var p: Player = actors[slot]
	if Coop.roster[slot].state not in PLAYING:
		return
	var result: Dictionary
	var parcels := []
	if slot==Coop.mine and scene.inventory_ui:
		scene.inventory_ui.abort()
	if outcome=="extracted":
		scene._learn_from_extraction(p)
		parcels = Coop.Escrow.partition(p.loadout,slot,Coop.receipts)
	else:
		if p.seated():
			fleet.leave(p,true)
		if outcome=="died":
			items.casualty(scene,p,slot)
		else:
			items.spill(scene,p)
	if slot == Coop.mine:
		if outcome == "extracted":
			for id in scene.pending_discoveries:
				Profile.add_discovery(id)
		result = scene.build_result(outcome,where)
		fleet.secure_field_aircraft(scene, result.aircraft.owned, storage)
	else:
		result = {"outcome":outcome,"extract_name":where,"duration":scene.elapsed,"conditions":scene.conditions,
			"distress_assists":p.get_meta("distress_assists",0),
			"west_witness":p.get_meta("west_witness",0),
			"visited_desks":p.get_meta("visited_desks",[]).duplicate(),
			"growth":Manifest.growth(p.survivor),"learned":p.character.ledger.get("gained",{}).duplicate(),
			"helix_activations":p.helix.activations,"helix_successes":p.helix.successes.size(),"damage_taken":p.condition.damage_taken,
			"death_cause":p.get_meta("death_cause",""),"health_before":Coop.plans[slot].health,
			"infection_before":Coop.plans[slot].infection.duplicate(),
			"kills":p.get_meta("personal_kills",{}).duplicate(),"field_entries":p.get_meta("field_entries",{}).duplicate(),
			"shots":p.weapons.shots_fired,"distance":p.distance_moved,"found":[],"value_found":0,
			"health_after":p.survivor.health,"infection_after":p.survivor.infection.duplicate()}
		result.merge(intel.result(slot,outcome=="extracted"))
		for s in p.loadout.all_stacks_flat():
			if s.found_in_raid and outcome == "extracted":
				result.found.append({"id":s.id,"count":s.count,"value":s.total_value()})
				result.value_found += s.total_value()
	if not grant.is_empty():
		parcels.append_array(grant.parcels)
		if grant.air:
			if not result.has("aircraft"):
				result.aircraft = {"owned":[]}
			result.aircraft.flown_out = grant.record
		else:
			result.vehicle = grant.record
	Coop.finish(slot,result,Manifest.pack(p.survivor),parcels)
	if p.remote and outcome!="extracted":
		p.loadout.clear()

func _display() -> void:
	var local: Player = scene.player
	var lines := []
	if budget.overloaded:
		lines.append("Host simulation delayed")
	if Coop.voice.transmitting:
		lines.append("Transmitting   /   "+("Radio" if Input.is_key_pressed(KEY_F10) else "Nearby"))
	var eligible := []
	for slot in actors:
		var p: Player = actors[slot]
		var state: String = Coop.roster[slot].state
		if state not in PLAYING:
			if not deaths.has(slot):
				deaths[slot] = true
				p.dead = true
				p.hide()
				if not p.has_meta("remains"):
					p.body.hide()
				p.collision_layer = 0
				p.process_mode = Node.PROCESS_MODE_DISABLED
				for hitbox in p._ballistic_hitboxes:
					hitbox.collision_layer = 0
			continue
		if state == "down":
			var prompt := "Hold %s for EX-7   /   5 distress call" % Game.key_hint("interact") if local.loadout.count_item("treat_serum") else "5 distress call"
			if p.remote:
				if local.dead or (local.global_position.distance_to(p.global_position)>18 and distress.get(slot,0)<=tick):
					continue
				prompt = "Distress call" if distress.get(slot,0)>tick else "Needs assistance"
			if local.evacuating:
				prompt = "U at passenger door to load   /   Shift + U release"
			elif p.seated() and p.remote:
				prompt = "U at passenger door to unload"
			elif p.remote and local.global_position.distance_to(p.global_position)<1.75:
				prompt = "Hold %s for aid   /   U carry   /   Shift + U drag" % Game.key_hint("interact")
			lines.append("Survivor %s   /   %ds   /   %s" % [slot,p.bleed_left,prompt])
		elif p.remote:
			eligible.append(slot)
			if not local.dead and not local.down and local.global_position.distance_to(p.global_position)<=1.45:
				var label := "Hold 6 to accept care"
				if p.condition.accepts_aid:
					label = "Accepting care   /   Right-click medicine to treat"
				elif p.condition.treating:
					label = "Providing care"
				lines.append("Survivor %s   /   %s" % [slot,label])
	if deaths.has(Coop.mine) and not eligible.is_empty():
		if watching not in eligible or Input.is_action_just_pressed("view_toggle"):
			watching = eligible[(eligible.find(watching)+1)%eligible.size()]
			actors[watching].camera.make_current()
			if not Coop.authority():
				Coop.request("watch",{"target":watching})
		lines.append("Spectating %s   /   %s to switch" % [watching,Game.key_hint("view_toggle")])
	elif not Coop.authority() and local.focus is LootContainer:
		lines.append("%s   /   Search" % local.interaction_key())
	_status.text = "\n".join(lines)
	_status.visible = not lines.is_empty()

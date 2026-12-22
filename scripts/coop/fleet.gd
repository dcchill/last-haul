extends RefCounted
## Identity and rigid bodies remain on the authority. A client builds frozen
## presentation copies, keeping the ordinary seat cameras and input bindings.
const Manifest := preload("res://scripts/coop/manifest.gd")
const RANGE := 230.0
var nodes := {}
var targets := {}
var known := {}
var serial := 0
var cooldown := {}

func allowed(slot: String, v) -> bool:
	if slot==Coop.mine:
		return true
	if v is Vehicle and v.access.has_key(Coop.world.actors[slot].loadout):
		return true
	var owned: bool = (v.access.owned or v.has_meta("garage_uid")) if v is Vehicle else v.uid!=""
	return not owned or Coop.share_transport

func register(scene: Raid) -> void:
	for group in ["vehicles","aircraft"]:
		for v in scene.get_tree().get_nodes_in_group(group):
			if not scene.is_ancestor_of(v) or v.has_meta("operation") or v.has_meta("fleet_id") or not (v is Vehicle or v is Aircraft):
				continue
			serial += 1
			v.set_meta("fleet_id",str(serial))
			nodes[str(serial)] = v
			if (v is Vehicle and v.has_meta("garage_uid")) or (v is Aircraft and v.uid!=""):
				for item in v.cargo.stacks():
					Coop.Escrow._mark(item,Coop.mine)

## Preflight the entire group before resolving any one passenger.
func departing(v, actors: Dictionary) -> Dictionary:
	if v.has_meta("departed"):
		return {}
	var pilot = v.pilot() if v is Aircraft else v.occupants.get("driver")
	if not pilot is Player or pilot.dead or pilot.down:
		return {}
	var driver = actors.find_key(pilot)
	var owner = Coop.mine if (v.uid!="" if v is Aircraft else v.has_meta("garage_uid")) else driver
	var members := []
	for person in v.occupants.values():
		var slot = actors.find_key(person)
		if slot!=null and not person.dead and Coop.roster[slot].state in ["alive","down"]:
			members.append(slot)
	if not driver in members or not owner in members:
		return {}
	v.set_meta("departed",true)
	var parcels := Coop.Escrow.partition_cargo(v.cargo,owner,Coop.receipts)
	var record := {"type":v.type_id,"uid":v.uid if v is Aircraft else v.get_meta("garage_uid",""),"data":v.to_dict()}
	return {"members":members,"owner":owner,"record":record,"parcels":parcels}

## The host can settle while passengers are still flying. Only the owned,
## surviving aircraft listed as left behind get a recovery snapshot. Keep
## pending guest property in the live hold. Nothing is mailed to the bunker.
func secure_field_aircraft(scene: Node, owned: Array, storage: RefCounted) -> void:
	if owned.is_empty():
		return
	for a in scene.get_tree().get_nodes_in_group("aircraft"):
		if not a is Aircraft or not scene.is_ancestor_of(a) or a.wrecked or a.uid == "" or a.has_meta("departed"):
			continue
		if a.cargo.has_meta("recovery_hold") or AircraftHangar.find(Profile, a.uid) < 0:
			continue
		for row: Dictionary in owned:
			if row.uid != a.uid or row.destroyed:
				continue
			storage.seal_hold(a.cargo)
			var saved := InvGrid.new(a.cargo.width, a.cargo.height)
			saved.allow_bulky = a.cargo.allow_bulky
			for entry in a.cargo.entries.duplicate():
				if not Coop.Escrow.pending(entry.stack, Coop.mine, Coop.receipts) and a.cargo.remove(entry.stack):
					saved.entries.append(entry)
			row.data.cargo = saved.to_dict()
			# Pod rounds are already in the saved state. A later crash in
			# the live scene must not spill a second set into the wreck.
			a.state.unload_all()
			a.refresh()
			break

func refresh(scene: Raid, tick: int, actors: Dictionary) -> void:
	if tick%30==1:
		register(scene)
	for id in nodes.keys():
		var v = nodes[id]
		if not is_instance_valid(v) or v.is_queued_for_deletion() or v.has_meta("departed"):
			nodes.erase(id)
			for slot in known:
				if known[slot].erase(id):
					Coop.send_to(slot,{"op":"retire","raid":Coop.raid_id,"id":id})
			continue
		if tick%3!=0:
			continue
		var seats := {}
		for seat in v.occupants:
			var rider = actors.find_key(v.occupants[seat])
			if rider!=null:
				seats[seat] = rider
		var air := v is Aircraft
		var p: Vector3 = v.global_position
		var q: Quaternion = v.global_basis.get_rotation_quaternion()
		var vel: Vector3 = v.linear_velocity
		var pose := [p.x,p.y,p.z,q.x,q.y,q.z,q.w,vel.x,vel.y,vel.z]
		var info := {"op":"fleet","raid":Coop.raid_id,"id":id,"type":v.type_id,"air":air,"seats":seats,
			"doors":{} if air else v.open,"engine":v.flight.engine_on if air else v.drive.engine_running,
			"lights":v.searchlight_on if air else v.lights_on,"locked":false if air else v.access.locked,
			"wreck":v.wrecked if air else v.state.destroyed()}
		var digest := hash(info)
		var moving: bool = vel.length_squared()>0.0025 or not seats.is_empty() or not v.sleeping or info.engine
		for slot in actors:
			if slot==Coop.mine or not Coop.roster[slot].live or not Coop.roster[slot].loaded:
				continue
			if not known.has(slot):
				known[slot] = {}
			var observer: Player = actors[slot]
			if p.distance_squared_to(observer.global_position)>RANGE*RANGE and not slot in seats.values():
				if known[slot].erase(id):
					Coop.send_to(slot,{"op":"retire","raid":Coop.raid_id,"id":id})
				continue
			if known[slot].get(id)!=digest or tick%90==0:
				info.pose = pose
				info.state = v.state.to_dict()
				info.allowed = allowed(slot,v)
				if Coop.send_to(slot,info):
					known[slot][id] = digest
			elif moving or tick%30==0:
				Coop.send_to(slot,{"op":"motion","raid":Coop.raid_id,"tick":tick,"id":id,"pose":pose,
					"rpm":v.flight.rpm if air else v.drive.rpm,"fuel":v.state.fuel_l},2)

func receive(scene: Raid, actors: Dictionary, msg: Dictionary) -> void:
	var id: String = msg.id
	var v = nodes.get(id)
	if msg.op=="retire":
		if is_instance_valid(v):
			for rider in v.occupants.values():
				leave(rider,true)
			v.queue_free()
		nodes.erase(id)
		targets.erase(id)
		return
	if msg.op=="motion" and not is_instance_valid(v):
		return
	var values: Array = msg.pose
	var pos := Vector3(values[0],values[1],values[2])
	var q := Quaternion(values[3],values[4],values[5],values[6]).normalized()
	var pose := Transform3D(Basis(q),pos)
	if msg.op=="motion":
		if msg.tick<=targets.get(id,{}).get("tick",-1):
			return
		targets[id] = {"tick":msg.tick,"pose":pose,"age":0.0}
		if v is Aircraft:
			v.flight.rpm = msg.rpm
		else:
			v.drive.rpm = msg.rpm
		v.state.fuel_l = msg.fuel
	else:
		if not is_instance_valid(v):
			v = Aircraft.create(msg.type) if msg.air else Vehicle.create(msg.type)
			if v==null:
				return
			v.freeze = true
			v.set_meta("fleet_id",id)
			scene.add_child(v)
			v.set_physics_process(false)
			nodes[id] = v
		v.global_transform = pose
		targets.erase(id)
		v.state.from_dict(msg.state)
		v.set_meta("guest_access",msg.allowed)
		if v is Aircraft:
			v.searchlight_on = msg.lights
			v.flight.engine_on = msg.engine
			v.wrecked = msg.wreck
		else:
			v.open = msg.doors
			v.lights_on = msg.lights
			v.drive.engine_running = msg.engine
			v.access.locked = msg.locked
		v.refresh()
		for seat in v.occupants.keys():
			var rider: Player = v.occupants[seat]
			if msg.seats.get(seat)!=actors.find_key(rider):
				leave(rider,true)
		for seat in msg.seats:
			var rider: Player = actors.get(msg.seats[seat])
			if not rider or rider.dead or rider.shell()==v:
				continue
			if rider.seated():
				leave(rider,true)
			if v is Aircraft:
				rider.board_aircraft(v,seat)
			else:
				rider.board(v,seat)
	v.linear_velocity = Vector3(values[7],values[8],values[9])

func animate(dt: float) -> void:
	for id in targets:
		var v = nodes[id]
		var target: Dictionary = targets[id]
		target.age += dt
		var pose: Transform3D = target.pose
		pose.origin += v.linear_velocity*minf(target.age,0.12)
		v.global_transform = v.global_transform.interpolate_with(pose,1.0-exp(-23*dt))

func leave(p: Player, force := false) -> void:
	if p.aircraft:
		p.leave_aircraft(force)
	elif p.vehicle:
		p.leave_vehicle(force)

func local_switches(p: Player) -> void:
	var list := ["interact","vehicle_seat_next","vehicle_horn","vehicle_ignition","vehicle_lights"] if p.vehicle else ["interact","aircraft_seat_next","aircraft_engine","aircraft_searchlight","aircraft_flare","aircraft_climb"]
	for key in list:
		if Input.is_action_just_pressed(key):
			Coop.request("switch",{"id":p.shell().get_meta("fleet_id",""),"key":key})
			break
	if p.piloting() and not p.aircraft.pilot_input.directional:
		if Input.is_action_just_pressed("aircraft_stability"):
			p.aircraft.pilot_input.stability = not p.aircraft.pilot_input.stability
		if Input.is_action_just_pressed("aircraft_hover"):
			p.aircraft.pilot_input.hover = not p.aircraft.pilot_input.hover

func read(p: Player) -> Array:
	if not p.seated() or not p.input_enabled or p.ui_open or p.down:
		return []
	if p.vehicle and p.seat_id=="driver" and p.vehicle.input:
		var i := p.vehicle.input
		return [i.throttle,i.steer,i.handbrake]
	if p.piloting():
		var i := p.aircraft.pilot_input
		return [i.move.x,i.move.y,i.climb,i.yaw,i.cyclic.x,i.cyclic.y,i.collective,i.pedal,i.directional,i.stability,i.hover]
	return []

func drive(p: Player, axes) -> void:
	if p.vehicle and p.seat_id=="driver" and p.vehicle.input:
		var i := p.vehicle.input
		i.throttle = 0
		i.steer = 0
		i.handbrake = true
		if not p.down and axes is Array and axes.size()==3 and Manifest.number(axes[0],-1,1) and Manifest.number(axes[1],-1,1) and axes[2] is bool:
			i.throttle = axes[0]
			i.steer = axes[1]
			i.handbrake = axes[2]
	elif p.piloting():
		var i := p.aircraft.pilot_input
		i.clear()
		if p.down or not axes is Array or axes.size()!=11:
			return
		for n in 8:
			if not Manifest.number(axes[n],-1,1):
				return
		for n in range(8,11):
			if not axes[n] is bool:
				return
		i.move = Vector2(axes[0],axes[1]).limit_length()
		i.climb = axes[2]
		i.yaw = axes[3]
		i.cyclic = Vector2(axes[4],axes[5]).limit_length()
		i.collective = axes[6]
		i.pedal = axes[7]
		if i.directional!=axes[8] or i.stability!=axes[9]:
			p.aircraft.flight.sync_targets()
		i.directional = axes[8]
		i.stability = axes[9]
		i.hover = axes[10]

func apply(slot: String, p: Player, msg: Dictionary, tick: int) -> void:
	if p.dead or p.down or not p.seated() or p.shell().get_meta("fleet_id","")!=msg.get("id"):
		return
	var lock := slot+"/"+str(msg.id)
	if tick<cooldown.get(lock,0):
		return
	cooldown[lock] = tick+6
	var key = msg.get("key")
	if key=="interact":
		leave(p)
		return
	if not allowed(slot,p.shell()):
		return
	if p.vehicle:
		var v := p.vehicle
		if key=="vehicle_seat_next":
			p.change_seat()
		elif p.seat_id=="driver":
			match key:
				"vehicle_lights":
					v.lights_on = not v.lights_on
				"vehicle_horn":
					v.honk()
				"vehicle_ignition":
					if v.drive.engine_running or v.drive.cranking>0:
						v.drive.stop_engine()
					elif v.access.ignition_ready(p.loadout):
						v.drive.start_engine()
	elif key=="aircraft_seat_next":
		p.change_aircraft_seat()
	elif p.piloting():
		var a := p.aircraft
		match key:
			"aircraft_engine":
				if a.engine_running():
					a.stop_engine()
				else:
					a.start_engine()
			"aircraft_climb":
				if a.pilot_input.directional and not a.engine_running() and a.flight.rpm<0.5:
					a.start_engine()
			"aircraft_searchlight":
				a.toggle_searchlight()
			"aircraft_flare":
				a.deploy_flare()

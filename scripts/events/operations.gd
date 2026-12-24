extends RefCounted
## Objectives are offers to the existing group brain. The actor IDs, equipment,
## health and consequences remain owned by the raid and the two simulations.
const Unit := preload("res://scripts/world/whiteout/watch.gd")
const Pop := preload("res://scripts/ai/drifters/population.gd")
const Contacts := preload("res://scripts/wildlife/contacts.gd")
var host: Node
var units := []

func hidden(p: Vector3) -> bool:
	for player: Player in host.raid.field_squad():
		if p.distance_to(player.global_position)<45:
			return false
		var cam := player.camera
		if cam and cam.is_position_in_frustum(p+Vector3.UP) and clear(player.eye_pos(),p+Vector3.UP):
			return false
	return true

func clear(a: Vector3,b: Vector3,skip: Array[RID] = []) -> bool:
	return host.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,65,skip)).is_empty()

func roads() -> void:
	for road in RoadNetwork.load_default().roads:
		if road.w<2.3:
			continue
		var curve := Curve3D.new()
		for p in road.pts:
			if host.raid.zone.bounds.grow(-15).has_point(Vector2(p.x,p.z)):
				curve.add_point(p)
			elif curve.point_count>0:
				break
		if curve.get_baked_length()>155:
			var site: Dictionary = host.nearest(curve.sample_baked(0))
			site.road = curve

func deploy(p: Vector3,site: Dictionary,squad: String,red := true,across := Vector3.RIGHT) -> Array:
	var ids := []
	var raid: Raid = host.raid
	var map := raid.get_world_3d().navigation_map
	for side in [-1,1]:
		var at := Vector3.INF
		# Probe both doorways in vehicle space. Streamed road collision
		# can stand slightly above the terrain used by abstract groups.
		for offset in [Vector2(2.5,0),Vector2(3.3,.8),Vector2(3.8,-1.2),Vector2(4.3,1.6)]:
			var q: Vector3 = raid.routes.closest(map,p+across*side*offset.x+across.cross(Vector3.UP)*offset.y)
			if q.distance_to(p)>5 or (q-p).dot(across)*side<.8:
				continue
			if raid.zone is ZoneWoodlands:
				if raid.zone.terrain.feature_at(q.x,q.z).y>.5 or raid.zone.terrain.slope_at(q.x,q.z)>.48:
					continue
				var floor_hit := raid.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*.65,q-Vector3.UP*.4,65))
				if not floor_hit.is_empty() and floor_hit.normal.y>.8:
					q.y = floor_hit.position.y
			if q.distance_to(raid.player.global_position)<1 or (raid.drifters and not raid.drifters.habitat.clear(q)):
				continue
			at = q
			break
		if not at.is_finite():
			continue
		var sp := {"pos":at,"area":site.name,"squad_id":squad,"loadout_rng":host.rng,"patrol":[site.p,p+Vector3.FORWARD*5],"faction":"redline" if red else "scavenger"}
		if raid.scav_director:
			var id := raid.scav_director.add_spawn(sp)
			if id>0:
				ids.append(id)
				raid.scav_director.sim.offer_objective(id,site.id,"inspect",130.0)
		else:
			var a := raid.spawn_legacy_scavenger(sp)
			if a:
				ids.append(-a.get_instance_id())
	# Disembarking is visible by design. Give nearby passengers their
	# existing record's body before the aircraft or convoy moves again.
	if raid.scav_director and red and p.distance_to(raid.player.global_position)<=95:
		for id in ids:
			raid.scav_director.sim.force_representation(id,true)
		raid.scav_director._handle_requests()
	if red:
		host.resources.personnel -= ids.size()
	return ids

func scav(site: Dictionary,id: String) -> int:
	var best := 360.0
	var who := 0
	for rec in host.roster.values():
		if rec.faction!="scavenger" or rec.encounter or rec.visual_target!=0:
			continue
		if id=="retreat" and rec.hp>=65:
			continue
		var d: float = rec.pos.distance_to(site.p)
		if d > best or (id=="expedition" and d<20):
			continue
		var busy := false
		for e in host.active.values():
			if rec.id in e.members:
				busy = true
		if not busy:
			who = rec.id
			best = d
	return who

func begin(e: Dictionary,site: Dictionary) -> bool:
	match e.category:
		"horde":
			var pop: Pop = host.raid.drifters.pop
			var groups: Array = site.groups.duplicate()
			groups.sort_custom(func(a,b): return pop.groups[a].members.size()>pop.groups[b].members.size())
			for gid in groups:
				if host.active.values().any(func(job): return job.category=="horde" and gid in job.members):
					continue
				var g: Pop.Horde = pop.groups[gid]
				if (e.id=="wake") != (g.mode==Pop.Mode.DORMANT) or g.mode==Pop.Mode.PURSUE:
					continue
				if e.id=="migration" and g.members.size()<6:
					continue
				if e.id=="migration":
					var dest: Vector3 = host.raid.drifters.habitat.snap(site.p)
					if g.center.distance_to(dest)<15:
						host.raid.drifters.habitat.migrate(g,host.rng)
					else:
						g.mode = Pop.Mode.MIGRATE
						g.redirect(dest)
				else:
					var point: Vector3 = host.roster[site.scavs[0]].pos if e.id=="overrun" else site.p
					if e.id=="fragment":
						pop.signal_at(g,g.center+Vector3.RIGHT*19,.7)
						point = g.center-Vector3.RIGHT*19
					pop.signal_at(g,point,.84)
				e.members.append(gid)
				if e.id not in ["converge","fragment"] or e.members.size()>=3:
					break
			return not e.members.is_empty()
		"scav":
			var who := scav(site,e.id)
			if not who:
				return false
			var goal := site
			var kind := "inspect"
			if e.id in ["camp","retreat"]:
				kind = "shelter"
				for other in host.locations.values():
					if other.indoor and other.p.distance_to(site.p)<160 and other.count<3:
						goal = other
						break
			elif e.id in ["salvage","expedition","vehicle_search"]:
				kind = "resupply"
			if not host.raid.scav_director.sim.offer_objective(who,goal.id,kind,e.duration):
				return false
			e.p = goal.p
			var key: String = host.roster[who].group
			for r in host.roster.values():
				if r.id==who or (key!="" and r.group==key):
					e.members.append(r.id)
			e.phase = kind
			e.objective = goal.id
		"ground":
			if e.id=="convoy":
				return convoy(e,site)
			e.members = deploy(site.p,site,"detail_%d"%e.serial)
			if e.members.is_empty():
				return false
			e.phase = "on site"
		"security":
			if e.id=="lockdown":
				site.gate.incident_until = host.raid.elapsed+e.duration
				return true
			return activate(e,site)
	return true

func tick(e: Dictionary,site: Dictionary) -> void:
	if e.id=="overwatch" and e.phase=="observing" and site.has("mass_center") and host.raid.scav_director:
		var d: ScavDirector = host.raid.scav_director
		for rid in site.red:
			var group: String = host.roster[rid].group
			if not group.is_empty():
				d.sim.communicate(group,0,site.mass_center,0.0)
	if e.category=="security" and e.has("unit"):
		if not e.unit.live():
			host.finish(e,"disabled")
			return
		if e.id=="malfunction":
			e.unit.display(host.rng.randi_range(0,3))
			Stimuli.emit(e.unit.global_position,42,"alarm",e.unit)
		if e.id!="maintenance":
			engage(e,site)
		elif site.has("machine") and site.machine.has_power():
			site.machine.switched_on = true
			site.machine.refresh()
	if e.category=="horde":
		var alive := false
		for id in e.members:
			if host.raid.drifters.pop.groups.has(id):
				alive = true
		if not alive:
			host.finish(e,"dispersed")
		return
	if e.members.is_empty() or e.category=="security" or e.id=="medevac":
		return
	var survivors := []
	for id in e.members:
		if id<0:
			if is_instance_id_valid(-id) and host.raid.is_valid_combatant(instance_from_id(-id)):
				survivors.append(id)
		elif host.roster.has(id):
			survivors.append(id)
	if survivors.is_empty():
		host.trace(e.p,"aftermath")
		if e.category=="rotor":
			# A lost detail does not remove its still-flying transport.
			e.result = "lost"
			e.members.clear()
		else:
			host.finish(e,"lost")
		return
	if e.category=="rotor":
		return
	var lead: int = survivors[0]
	if lead<0:
		return
	if survivors.size()<e.members.size() and e.phase!="withdraw":
		var retreat := site
		for s in host.locations.values():
			if s.count==0 and s.p.distance_to(e.p)>32 and s.p.distance_to(e.p)<170:
				retreat = s
				break
		e.phase = "withdraw"
		host.raid.scav_director.sim.offer_objective(lead,retreat.id,"shelter",80.0)
		if e.category!="scav":
			host.radio("abort")
	elif e.phase!="withdraw" and host.roster[lead].pos.distance_to(e.p)<15:
		e.result = "reached"
		if e.id in ["containment","quarantine"] and site.count==0 and e.phase!="holding":
			e.result = "area clear"
			host.trace(e.p,"aftermath")
			e.phase = "holding"
		if e.id=="rescue" and not e.get("assisted",false):
			for wounded in site.red:
				if wounded in e.members or host.roster[wounded].hp>=125 or host.roster[lead].pos.distance_to(host.roster[wounded].pos)>3.0:
					continue
				var director: ScavDirector = host.raid.scav_director
				var effect: Dictionary = director.inventories[lead].consume(ScavInventory.Use.HEAL)
				if not effect.is_empty():
					director.sim.item_effect(wounded,effect.kind,effect.heal,effect.stop_bleed,effect.energy,effect.hydration)
					director.supplies_changed(lead)
					e.assisted = true
					e.result = "assisted wounded"
				break
		if e.id in ["research","tech_recovery","recovery","salvage","expedition"] and not e.get("collected",false):
			collect(e,lead)
		if e.id=="vehicle_search" and not e.get("opened",false) and site.flags.vehicle and host.roster[lead].pos.distance_to(site.vehicle.global_position)<4:
			if site.vehicle.access.locked:
				return
			e.opened = true
			site.vehicle.set_open("door_fl",true)
			e.result = "vehicle searched"
			Stimuli.emit(site.vehicle.global_position,35,"door",null)

# Respect native valuation and ownership. Never fabricate mission loot.
func collect(e: Dictionary, id: int) -> void:
	var d: ScavDirector = host.raid.scav_director
	var rec: Dictionary = host.roster[id]
	if rec.encounter or rec.visual_target!=0:
		return
	var inv: ScavInventory = d.inventories[id]
	for key in d.loot_nodes:
		var c: LootContainer = d.loot_nodes[key]
		if not is_instance_valid(c) or c.hidden or c.locked or not c.grid or d._player_using(c):
			continue
		if c.global_position.distance_to(rec.pos)>2.3 or not clear(rec.pos+Vector3.UP,c.global_position+Vector3.UP*.6):
			continue
		var items := []
		var features := PackedFloat32Array()
		for stack in c.grid.stacks():
			if e.id in ["research","tech_recovery"] and ItemDB.category(stack.id) not in ["electronics","biological"]:
				continue
			items.append(stack)
			features.append_array(PackedFloat32Array(inv.features(stack)))
		if items.is_empty():
			continue
		var scores: PackedFloat32Array = d.sim.evaluate_items(id,features)
		var moved := inv.take_from(c.grid,scores,items,1)
		if moved[0]>0:
			c.mark_searched()
			d.supplies_changed(id)
			d.stats.loot_moved += moved[0]
			d._update_loot(key)
			if is_instance_valid(d.agents.get(id)):
				d.agents[id].refresh_gear()
			e.collected = true
			e.result = "recovered supplies"
			return

func convoy(e: Dictionary, site: Dictionary) -> bool:
	var route: Curve3D = site.road
	if not hidden(route.sample_baked(18)) or not hidden(route.sample_baked(4)):
		return false
	e.cars = []
	e.distance = 18.0
	e.route = route
	e.phase = "moving"
	for i in 2:
		var v := Vehicle.create("suv_utility")
		v.set_meta("event_faction","redline")
		v.set_meta("operation",true)
		v.freeze = true
		v.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		v.lights_on = true
		v.refresh()
		v.position = route.sample_baked(18-i*14)
		host.raid.add_child(v)
		e.cars.append(v)
		e.nodes.append(v)
	host.resources.convoys -= 1
	host.resources.personnel -= 2
	e.reserved = 2
	return true

func drive(e: Dictionary,dt: float) -> void:
	if e.phase!="moving":
		return
	var curve: Curve3D = e.route
	e.distance += dt*8.5
	var halt: bool = e.distance>=curve.get_baked_length()-5 or e.age>=e.duration-30
	for i in e.cars.size():
		var car: Vehicle = e.cars[i]
		var d: float = e.distance-i*14
		var p := curve.sample_baked(d)+Vector3.UP*.16
		var dir := p.direction_to(curve.sample_baked(d+2)+Vector3.UP*.16)
		if dir.length_squared()>.5:
			car.global_transform = Transform3D(Basis.looking_at(dir),p)
		if car.state.destroyed() or car.state.condition("engine")<=0 or car.occupant or host.raid.player.global_position.distance_to(p)<12:
			halt = true
		if i==0:
			e.p = p
			if not clear(p+Vector3.UP,p+Vector3.UP+dir*6,[car.get_rid()]):
				halt = true
	if int(e.age)!=int(e.age-dt):
		Stimuli.emit(e.p,110,"engine",e.cars[0])
	if halt:
		e.phase = "checkpoint"
		for car: Vehicle in e.cars:
			car.remove_meta("operation")
			car.refresh()
			car.freeze = false
			car.set_open("door_fl",true)
			e.nodes.erase(car)
		host.resources.personnel += e.reserved
		e.reserved = 0
		var destination: Dictionary = host.nearest(e.p)
		e.site = destination.id
		e.members = deploy(e.p,destination,"escort_%s"%e.serial,true,e.cars[0].global_basis.x)

func activate(e: Dictionary,site: Dictionary) -> bool:
	var drone: bool = e.id in ["drone","counter_incursion","malfunction"]
	var p: Vector3 = site.p
	if not clear(p+Vector3.UP*.2,p+Vector3.UP*2.1):
		return false
	var u := Unit.new()
	u.assemble(p+Vector3.UP*(1.75 if drone else .45),"SD-4" if drone else "Rover",true)
	u.set_meta("event_faction","eidolon")
	u.set_meta("floor",p.y)
	host.add_child(u)
	u.display(1)
	site.deployed = true
	host.resources.machines -= 1
	e.unit = u
	e.members = ["security_%s"%e.serial]
	units.append(u)
	Stimuli.emit(p,60,"machinery",u)
	return true

func patrol(dt: float) -> void:
	for e in host.active.values():
		if not e.has("unit") or not e.unit.live():
			continue
		var u: Unit = e.unit
		var t: float = e.age*.48
		var flying := u.style=="SD-4"
		var delta := Vector3(sin(t)*3.5, .12*sin(t*3) if flying else 0,2*cos(t))
		var next := u.global_position.move_toward(u.anchor+delta,dt*1.6)
		if int(t*5)!=int((t-dt*.48)*5):
			e.free = clear(u.global_position,u.global_position+u.global_position.direction_to(next)*1.2,[u.get_rid()])
			if not flying and e.free:
				var q := PhysicsRayQueryParameters3D.create(next+Vector3.UP*.18,next-Vector3.UP*.72,65,[u.get_rid()])
				var hit: Dictionary = host.get_world_3d().direct_space_state.intersect_ray(q)
				e.free = not hit.is_empty() and hit.normal.y>.86
				if e.free:
					e.floor = hit.position.y+.46
		if e.get("free",false):
			next.y = e.get("floor",next.y)
			u.global_position = next
			u.rotation.y = atan2(-cos(t),sin(t))
		if u.global_position.distance_to(host.raid.player.global_position)<80:
			for fan in u.rotors:
				fan.rotate_y(dt*60)

func engage(e: Dictionary,site: Dictionary) -> void:
	var u: Unit = e.unit
	var origin := u.global_position
	var pop: Pop = host.raid.drifters.pop if host.raid.drifters else null
	if pop:
		for gid in site.groups:
			if not pop.groups.has(gid):
				continue
			for i in pop.groups[gid].members:
				var p := pop.pos[i]+Vector3.UP
				if p.distance_to(origin)<14 and clear(origin,p,[u.get_rid()]):
					u.display(3)
					Stimuli.emit(origin,75,"alarm",u)
					var info := DamageInfo.new()
					info.kind = DamageInfo.Kind.ENVIRONMENT
					info.amount = 16
					info.point = p
					info.source = u
					host.raid.drifters.hurt(i,info)
					return
	for id in site.red:
		var rec: Dictionary = host.roster[id]
		if rec.pos.distance_to(origin)<16 and clear(origin,rec.pos+Vector3.UP,[u.get_rid()]):
			u.display(3)
			host.fx.injure(rec,9,u)
			Stimuli.emit(origin,70,"alarm",u)
			if rec.rep=="abstract" and host.rng.randf()<.4:
				var response := DamageInfo.new()
				response.amount = 23
				u.apply_ballistic(response)
			return
	# Eidolon security at an active site reacts only to a visible attack
	# after all of its regular contacts have been checked.
	if host.raid.wildlife:
		for animal in host.raid.wildlife.animals:
			if not Contacts.committed(host.raid, animal):
				continue
			var point: Vector3 = animal.eye_pos()
			if origin.distance_squared_to(point) > Contacts.DEFENCE_M * Contacts.DEFENCE_M or not clear(origin, point, [u.get_rid()]):
				continue
			u.display(3)
			Stimuli.emit(origin, 70, "alarm", u)
			var harm := DamageInfo.new()
			harm.kind = DamageInfo.Kind.ENVIRONMENT
			harm.source = u
			harm.point = point
			harm.amount = 9
			animal.apply_damage(harm)
			return
	u.display(1)

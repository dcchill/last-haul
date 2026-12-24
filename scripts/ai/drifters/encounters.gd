extends RefCounted
## Event, proximity, melee and native record adapter. Timers are keyed by
## immutable raid slots. They never move into an animation or a pooled body.
const Pop := preload("res://scripts/ai/drifters/population.gd")
const Body := preload("res://scripts/ai/drifters/proxy.gd")
const Contacts := preload("res://scripts/wildlife/contacts.gd")
var owner: Node
var raid: Raid
var p: Pop
var cfg: Dictionary
var prey := []
var defending := false
var active := {}
var grips := {}
var pressure := Vector3.ZERO
var pressures := {}
var players: Array = []
var grip_targets := {}
var expired := 0
var dropped := 0
var _listeners := {}
var _indexed := -100.0
var _hearing_cursor := 0
var last_fight := {}
var rays := 0
var listener := 0
var events := []
var recent := []
var checks := 0
var _obstruction := PhysicsRayQueryParameters3D.new()

func _init(host: Node) -> void:
	owner = host
	raid = host.raid
	p = host.pop
	cfg = host.cfg
	_obstruction.collision_mask = 65

func clear(a: Vector3, b: Vector3, ignore: CollisionObject3D = null) -> bool:
	var query := _obstruction
	if ignore:
		query = PhysicsRayQueryParameters3D.create(a,b,65)
		query.exclude = [ignore.get_rid()]
	else:
		query.from = a
		query.to = b
	rays += 1
	return raid.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func connected(a: Vector3, b: Vector3) -> bool:
	if not clear(a+Vector3.UP,b+Vector3.UP):
		return false
	if owner.habitat.terrain:
		return true
	var path := raid.routes.path(raid.get_world_3d().navigation_map,a,b)
	return path.size()>=1 and path[-1].distance_to(b)<.75 and path.size()<=5

func begin_frame() -> void:
	pressure = Vector3.ZERO
	prey.clear()
	players = raid.squad() if p.swarm and Coop.active() else [raid.player]
	pressures.clear()
	for member in players:
		if raid.is_valid_combatant(member):
			prey.append(member)
	for s in raid.scavengers:
		if raid.is_valid_combatant(s):
			prey.append(s)
	defending = false
	if raid.wildlife:
		for animal in raid.wildlife.animals:
			if not raid.is_valid_combatant(animal) or not is_instance_valid(animal.threat):
				continue
			if animal.threat is Infected and raid.are_hostile(animal, animal.threat):
				prey.append(animal)
				defending = true

func emit_at(pos: Vector3, radius: float, kind: String, source: Node) -> void:
	if radius<=0 or (source is Infected and kind!="scream"):
		return
	var src := source.get_instance_id() if is_instance_valid(source) else 0
	var event := {"point":pos,"radius":radius,"kind":kind,"source":src,"at":p.now}
	if p.swarm and events.size()>=p.swarm.cfg.event_limit:
		events.pop_front()
		dropped += 1
	events.append(event)
	recent.append(event)
	if recent.size()>12:
		recent.pop_front()

# Each occupied 12 m tile contributes actual listeners. A short-lived
# snapshot is safe across merges since slots are immutable and revalidated.
func _index_listeners() -> void:
	_listeners.clear()
	_indexed = p.now
	listener = p.id.size()
	for i in p.pos.size():
		if p.group[i]:
			var key := Vector2i(floori(p.pos[i].x/12),floori(p.pos[i].z/12))
			if not _listeners.has(key):
				_listeners[key] = []
			_listeners[key].append(i)

func _listeners_for(e: Dictionary) -> Array:
	if p.now-_indexed>.3 or p.id.size()!=listener:
		_index_listeners()
	var candidates := []
	var center := Vector2i(floori(e.point.x/12),floori(e.point.z/12))
	var radius := ceili((e.radius+2)/12)
	if (radius*2+1)*(radius*2+1)>_listeners.size():
		for key: Vector2i in _listeners:
			if abs(key.x-center.x)<=radius and abs(key.y-center.y)<=radius:
				candidates.append(_listeners[key])
	else:
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				var ids = _listeners.get(center+Vector2i(x,z))
				if ids:
					candidates.append(ids)
	return candidates

func hear() -> void:
	var budget := int(p.swarm.cfg.event_work) if p.swarm else 24
	while not events.is_empty() and budget>0:
		var e: Dictionary = events.front()
		if p.swarm and p.now-e.at>1.5:
			events.pop_front()
			expired += 1
			budget -= 1
			continue
		if not e.has("groups"):
			e.groups = _listeners_for(e) if p.swarm else p.groups.keys()
			if p.swarm:
				budget -= 1
				e.offset = 0
		while not e.groups.is_empty() and budget>0:
			var witness := -1
			var g: Pop.Horde
			var point: Vector3
			if p.swarm:
				budget -= 1
				var ids: Array = e.groups.back()
				witness = ids[(_hearing_cursor+e.offset)%ids.size()]
				e.offset += 1
				if e.offset>=ids.size():
					e.groups.pop_back()
					e.offset = 0
					_hearing_cursor += 1
				if not p.group[witness]:
					continue
				g = p.groups[p.group[witness]]
				point = p.pos[witness]
			else:
				g = p.groups.get(e.groups.pop_back())
				if not g or g.center.distance_to(e.point)>e.radius+g.extent:
					continue
				point = g.center
				for sub: Array in g.clusters.values():
					if p.pos[sub[0]].distance_squared_to(e.point)<point.distance_squared_to(e.point):
						point = p.pos[sub[0]]
			var d := point.distance_to(e.point)
			if d>e.radius:
				continue
			if not p.swarm:
				budget -= 1
			var atten := 1.0 if clear(point+Vector3.UP,e.point+Vector3.UP*.65) else .48
			var score: float = clampf(float(e.radius)/45.0,.22,1.0)*atten*(1-d/e.radius)
			if AircraftNoise.is_aircraft(e.kind):
				# Nothing else in a raid is this loud for this long. A horde within earshot
				# drops what it was doing, works itself up and keeps homing on the newest
				# position of the noise, even as the aircraft moves.
				var air: Dictionary = cfg.get("aircraft",{})
				var near: float = 1.0-d/e.radius
				score = clampf(atten*sqrt(near)*float(air.get("gain",1.0)),0.0,1.0)
				g.drive_until = maxf(g.drive_until,p.now+float(air.get("drive_s",30.0))*near)
				if g.target==0 and score>=g.confidence*float(air.get("follow",.6)):
					g.confidence = minf(g.confidence,score)
			if e.kind=="scream":
				score *= .62
			if e.kind=="corpse":
				if g.id%3 or g.confidence>.1:
					continue
				score = .24
			# A louder shot from the current target confirms the chase.
			# Other sounds still give only a location to investigate.
			var known_shot: bool = e.kind=="gunshot" and e.source!=0 and e.source==g.target and score>=g.confidence
			if p.swarm and known_shot:
				# A sound can sustain an existing pursuit, never grant sight.
				p.swarm.observe(p,witness,e.point,score,0)
				g.confidence = maxf(g.confidence,score)
			else:
				p.signal_at(g,e.point,score,g.target if known_shot else 0,witness)
		if e.groups.is_empty():
			events.pop_front()

func see(g: Pop.Horde) -> void:
	if g.clusters.is_empty():
		return
	var areas := g.clusters.values()
	var cluster: Array = areas[(checks+g.id)%areas.size()]
	var i: int = cluster[(checks+g.id)%cluster.size()]
	var personal := p.swarm.confidence(i,p.now) if p.swarm else g.confidence
	var tracking := p.swarm.source[i] if p.swarm else g.target
	var fwd := Vector3(sin(p.heading[i]),0,cos(p.heading[i]))
	var best := 0.0
	var found: Node3D
	for actor: Node3D in prey:
		var diff := actor.global_position-p.pos[i]
		var reach: float = float(cfg.sight)*(.32 if g.mode==Pop.Mode.DORMANT else 1)
		if actor is Player:
			reach *= actor.light_detect_mult()*actor.helix.recognition(diff.length(),"drifter",tracking==actor.get_instance_id() and personal>.4)
			reach *= actor.character.mod("visibility_mult")*(.65 if actor.crouching else 1.0)
		elif defending and actor.is_in_group("wildlife"):
			# Human prey is considered first. Never give the horde a distant animal.
			if found or tracking or g.target:
				continue
			reach = minf(reach, Contacts.DEFENCE_M)
		var d := diff.length()
		if d>reach or (d>3 and diff.normalized().dot(fwd)<.28 and personal<.4):
			continue
		var car: RigidBody3D = actor.shell() if actor is Player else null
		var score: float = 1.0-d/reach*.42
		if score>best and clear(p.pos[i]+Vector3.UP*1.45,raid.actor_eye_pos(actor),car):
			best = score
			found = actor
	if found and defending and found.is_in_group("wildlife"):
		# Investigate the contact point without tracking a moving animal.
		p.signal_at(g, found.global_position, best * .5, 0, i)
		return
	if found:
		var first := g.target==0 and p.now-g.alerted>9
		var chosen := p.signal_at(g,found.global_position,best,found.get_instance_id(),i)
		if first and chosen.target:
			chosen.alerted = p.now
			owner.vocal(i,true)
			var emitter = owner.proxies.get(i)
			Stimuli.emit(p.pos[i],34,"scream",emitter if is_instance_valid(emitter) else owner)

func _contact(i: int, actor: Node3D) -> bool:
	if not raid.is_valid_combatant(actor):
		return false
	if actor.is_in_group("wildlife"):
		if not is_instance_valid(actor.threat) or not actor.threat is Infected or not raid.are_hostile(actor, actor.threat):
			return false
	elif not (actor is Player or actor is Scavenger):
		return false
	var car: RigidBody3D = actor.shell() if actor is Player else null
	var point := actor.global_position
	if car is Aircraft:
		point = (car as Aircraft).reach_point(p.pos[i])
	elif car:
		var local := car.to_local(p.pos[i])
		var half := Vector3(car.def.body.width*.5,0,car.def.body.length*.5)
		point = car.to_global(local.clamp(-half,half))
	var diff := point-p.pos[i]
	if absf(diff.y)>1.2 or diff.length()>cfg.reach:
		return false
	var height := .46 if p.injury[i]&12 or p.fallen[i]>p.now else 1.14
	var contact: Vector3 = actor.eye_pos() if actor.is_in_group("wildlife") else point+Vector3.UP*height
	return clear(p.pos[i]+Vector3.UP*height,contact,car)

func fight(i: int, body: Body) -> void:
	if p.stun[i]>p.now:
		return
	if grips.has(i):
		var held: Player = grip_targets.get(i,raid.player)
		if grips[i]<=p.now or not is_instance_valid(held) or held.seated() or not _contact(i,held):
			grips.erase(i)
			grip_targets.erase(i)
		else:
			p.vel[i] = Vector3.ZERO
	if active.has(i):
		var attack: Dictionary = active[i]
		var victim = instance_from_id(attack.target)
		if not is_instance_valid(victim) or not _contact(i,victim):
			active.erase(i)
			return
		p.vel[i] = Vector3.ZERO
		var toward: Vector3 = victim.global_position-p.pos[i]
		p.heading[i] = atan2(toward.x,toward.z)
		body.state = Infected.S.ATTACK
		body.state_t = p.now-attack.at
		body.action = attack.move.name
		body.impact_at = attack.move.contact
		if not attack.hit and body.state_t>=body.impact_at:
			attack.hit = true
			var move: Dictionary = attack.move
			var dir: Vector3 = (victim.global_position-p.pos[i]).normalized()
			var info := DamageInfo.melee(move.damage*p.power[i],victim.global_position+Vector3.UP,dir,body,move.bleed,move.exposure)
			if victim is Player and victim.seated():
				victim.shell().take_melee(info,body)
				owner.sound("impact_metal",p.pos[i],-3,23)
			else:
				victim.apply_damage(info)
				if move.name=="grab" and victim is Player and not victim.dead and p.group[i]:
					grips[i] = p.now+cfg.grab_s
					grip_targets[i] = victim
				owner.sound("impact_flesh",p.pos[i],-4,18)
		if body.state_t>.96:
			active.erase(i)
		return
	var closest: Node3D
	var distance := INF
	for actor: Node3D in prey:
		if defending and closest and actor.is_in_group("wildlife") and not closest.is_in_group("wildlife"):
			continue
		var diff := actor.global_position-p.pos[i]
		var d := diff.length()
		if d>5 or not _contact(i,actor):
			continue
		if actor is Player and not actor.seated() and d<1.28:
			diff.y = 0
			var force := diff.normalized()*(1.28-d)
			if actor==raid.player:
				pressure += force
			else:
				pressures[actor] = pressures.get(actor,Vector3.ZERO)+force
		if d<distance:
			closest = actor
			distance = d
	if closest and p.now>=p.attack_ready[i]:
		var choice := p.rng.randi_range(0,3)
		if (p.injury[i]&3)==3 or (p.injury[i]&3 and choice==2):
			choice = 0
		active[i] = {"at":p.now,"hit":false,"target":closest.get_instance_id(),"move":cfg.attacks[choice]}
		p.attack_ready[i] = p.now+p.rng.randf_range(cfg.cooldown[0],cfg.cooldown[1])
		p.combat[i] = p.now+4

func cancel(i: int) -> void:
	active.erase(i)
	grips.erase(i)
	var held = grip_targets.get(i)
	grip_targets.erase(i)
	if is_instance_valid(held) and not grip_targets.values().has(held):
		held.grab_speed = 1.0

func finish_frame() -> void:
	for member: Player in players:
		if not is_instance_valid(member):
			continue
		member.grab_speed = 1.0
		var force: Vector3 = pressure if member==raid.player else pressures.get(member,Vector3.ZERO)
		member.crowd_push = force.limit_length(cfg.push) if force.length()>1 else Vector3.ZERO
	for member in grip_targets.values():
		if is_instance_valid(member):
			member.grab_speed = cfg.grip

func abstract_scavs() -> void:
	var director := raid.scav_director
	if not director:
		return
	for rec in director.sim.list_records():
		if not rec.alive or rec.rep!="abstract" or rec.hp<=0:
			continue
		var victim := -1
		var best := 16.0
		var at: Vector3 = rec.pos
		for g: Pop.Horde in p.groups.values():
			if g.center.distance_to(at)>best+g.extent:
				continue
			for i in g.members:
				var distance := p.pos[i].distance_to(at)
				if distance<best and clear(p.pos[i]+Vector3.UP,at+Vector3.UP):
					victim = i
					best = distance
		if victim<0:
			continue
		p.signal_at(p.groups[p.group[victim]],at,.82,-int(rec.id)-1,victim)
		if best<cfg.reach and p.attack_ready[victim]<=p.now and p.stun[victim]<=p.now:
			p.attack_ready[victim] = p.now+p.rng.randf_range(cfg.cooldown[0],cfg.cooldown[1])
			var damage := float(cfg.attacks[p.rng.randi_range(0,3)].damage)*p.power[victim]
			if director.sim.body_damaged(rec.id,rec.gen,damage,0,0,(at-p.pos[victim]).normalized(),false) and director.sim.record_health(rec.id)<=0:
				director.sim.body_died(rec.id,rec.gen,0)
				emit_at(at,15,"corpse",null)
				continue
		if p.now<last_fight.get(rec.id,0.0) or rec.encounter:
			continue
		var inv: ScavInventory = director.inventories.get(rec.id)
		if not inv or not inv.weapon:
			continue
		last_fight[rec.id] = p.now + 1.25
		if inv.weapon.rounds<=0:
			inv.reload()
		else:
			inv.spend(1)
			Stimuli.emit(at,85,"gunshot",null)
			owner.sound("shot_rifle",at,-5,110)
			if p.rng.randf()<.45:
				var ammo := ItemDB.ammo_ids_for_caliber(inv.weapon.def().weapon.get("caliber",""))
				var damage := float(ItemDB.ammo(ammo[0]).get("damage",28)) if not ammo.is_empty() else 28.0
				owner.hurt(victim,DamageInfo.ballistic(damage,0,p.pos[victim]+Vector3.UP,(p.pos[victim]-at).normalized(),null))
		director.supplies_changed(rec.id)

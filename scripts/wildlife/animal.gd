extends CharacterBody3D
## Physical representation of a single raid-local record. No private process loop.
const Habitat := preload("res://scripts/wildlife/habitat.gd")
const Contacts := preload("res://scripts/wildlife/contacts.gd")
const Evidence := preload("res://scripts/wildlife/evidence.gd")
const Pelt := preload("res://scripts/wildlife/pelt.gd")
var raid: Raid
var record: Dictionary
var species: String
var stage: int
var apex: bool
var profile: Dictionary
var variant: Dictionary
var rng := RandomNumberGenerator.new()
var hp: float
var max_hp: float
var dead := false
var hitboxes: Array[Hitbox] = []
var pelt: Pelt
var home: Vector3
var action := "rest"
var remaining := 0.
var duration := 0.
var focus: Node3D
var threat: Node3D
var last_seen := Vector3.INF
var memory := 0.
var noise := Vector3.INF
var heard_range := 0.
var visible_body := true
var alarm := false
var ignore := 0.
var goal := Vector3.INF
var route := PackedVector3Array()
var route_age := 0.
var stuck := 0.
var temperament := 0.
var next_check := 0.
var next_step := 0.
var next_voice := 0.
var signalled := false
var floor_up := Vector3.UP
var distance := INF

func setup(owner_raid: Raid, data: Dictionary, at: Vector3) -> void:
	raid = owner_raid
	record = data
	species = data.species
	stage = int(data.stage)
	apex = data.apex
	profile = Habitat.cfg.species[species]
	variant = Habitat.cfg.stages[stage]
	rng.seed = hash(data.id)
	temperament = rng.randf()
	max_hp = profile.hp * variant.health
	hp = data.get("hp",max_hp)
	global_position = at
	home = data.get("home",at)
	record.home = home
	rotation.y = data.get("yaw",rng.randf_range(-PI,PI))
	collision_layer = 4
	collision_mask = 65
	floor_snap_length = .38
	floor_max_angle = .68
	add_to_group("wildlife")
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = profile.width*.54
	capsule.height = profile.height + profile.width*.5
	collider.position.y = capsule.height*.5
	collider.shape = capsule
	add_child(collider)
	var box := BoxShape3D.new()
	box.size = Vector3(profile.width,profile.width*1.2,profile.length)
	var body := Hitbox.make(self,"torso",1.,box)
	body.position.y = profile.height
	add_child(body)
	var skull := SphereShape3D.new()
	skull.radius = profile.width*.44
	var head := Hitbox.make(self,"head",1.85,skull)
	head.position = Vector3(0,profile.head[0],-profile.head[1])
	add_child(head)
	hitboxes.assign([body,head])
	var phase := rng.randf()
	if DisplayServer.get_name() != "headless":
		pelt = Pelt.new()
		add_child(pelt)
		pelt.build(profile,variant,apex,phase)
	signalled = data.get("signalled",false)
	_enter("feed",rng.randf_range(1.,5.))
	next_check = rng.randf()*.2
	Stimuli.register(self)

func _exit_tree() -> void:
	Stimuli.unregister(self)

func eye_pos() -> Vector3:
	return hitboxes[1].global_position

func set_in_range(enabled: bool) -> void:
	if visible_body == enabled or dead:
		return
	visible_body = enabled
	collision_layer = 4 if enabled else 0
	for hb in hitboxes:
		hb.collision_layer = 8 if enabled else 0

func _target_point(actor: Node3D) -> Vector3:
	var vehicle: RigidBody3D = actor.shell() if actor is Player else null
	if vehicle is Aircraft:
		return vehicle.reach_point(global_position)
	if vehicle:
		var half := Vector3(vehicle.def.body.width*.5,0,vehicle.def.body.length*.5)
		return vehicle.to_global(vehicle.to_local(global_position).clamp(-half,half))
	return actor.global_position

func _visible(actor: Node3D) -> bool:
	if actor is Player and actor.seated():
		return _clear(eye_pos(),_target_point(actor)+Vector3.UP*.6,actor.shell())
	if actor is Player:
		return _clear(eye_pos(),actor.global_position+Vector3.UP*(1. if actor.crouching else 1.48))
	return _clear(eye_pos(),raid.actor_eye_pos(actor))

func _clear(a: Vector3,b: Vector3,ignore: CollisionObject3D = null) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(a,b,65)
	if ignore:
		ray.exclude = [ignore.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func hearing_mult() -> float:
	return profile.hearing*variant.senses

func on_stimulus(point: Vector3, radius: float, kind: String, source: Node, d: float) -> void:
	if dead or (is_instance_valid(source) and source.is_in_group("wildlife") and source.record.group==record.group):
		return
	var loud := kind in ["gunshot","explosion","engine","scream","alarm"] or radius >= 45.
	if alarm or d>minf(radius*hearing_mult(),70.):
		return
	# Cache only a location, never the source. Occlusion checked on our turn.
	heard_range = minf(radius*hearing_mult(),70.)
	noise = point
	alarm = loud

func _enter(next: String, seconds: float, destination := Vector3.INF) -> void:
	action = next
	duration = seconds
	remaining = seconds
	goal = destination
	route.clear()
	route_age = 0
	if next not in ["warn","rush"]:
		threat = null
	if next in ["warn","call","flee","hurt"]:
		var cue: String = profile.call
		if next == "hurt":
			cue += "_distress"
		if next == "call":
			cue = "wild_wolf_howl"
		if next != "flee" or next_voice<=0:
			_sound(cue, 60. if next=="call" else 32.)
			next_voice = 4.
			if next != "hurt":
				Stimuli.emit(global_position,32. if next=="call" else 13.,"wildlife",self)
			if raid.world_events and (next=="call" or next=="warn"):
				raid.world_events.trace(global_position,"wildlife")

func _sound(cue: String, reach: float, gain := 0.) -> void:
	if raid.wildlife and raid.wildlife.has_method("vocal"):
		raid.wildlife.vocal(self,cue,reach,gain)

func _escape(point: Vector3) -> void:
	var away := point.direction_to(global_position)
	away.y = 0
	if away.is_zero_approx():
		away = -basis.z
	var arc := .66 if species=="deer" and stage>0 else .29
	var dest := global_position + away.normalized().rotated(Vector3.UP,rng.randf_range(-arc,arc))*minf(profile.territory,23.)
	focus = null
	memory = 0
	ignore = 4.5
	_enter("flee",rng.randf_range(2.3,3.8),dest)

func _see(actors: Array, visibility: float) -> Node3D:
	var best: Node3D
	var best_d := INF
	var range_m: float = profile.notice*variant.senses*visibility
	var origin := global_position
	for actor in actors:
		if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
			continue
		# Keep player light, stance and vehicle hull modifiers below. Most
		# horde bodies in adjacent cells are already outside visual range.
		if not actor is Player and origin.distance_squared_to(actor.global_position)>range_m*range_m:
			continue
		if actor==self or not raid.is_valid_combatant(actor) or (action=="warn" and actor!=threat):
			continue
		if actor.is_in_group("wildlife"):
			if actor.record.group == record.group:
				continue
			if actor.stage==0 and actor.species not in ["dog","wolf"] and species!="wolf":
				continue
		elif actor is Scavenger and actor.kind in ["collector","overseer"]:
			continue
		var delta := _target_point(actor)-global_position
		var d := delta.length()
		if d>=best_d or (d>4 and -basis.z.dot(delta.normalized()) < (-.60 if species=="deer" else -.08)):
			continue
		var reach := range_m
		if actor is Player:
			reach *= actor.light_detect_mult()*actor.character.mod("visibility_mult")*(.65 if actor.crouching else 1.)
		if d>reach or not _visible(actor):
			continue
		best = actor
		best_d = d
	return best

func _notice(actor: Node3D) -> void:
	focus = actor
	last_seen = _target_point(actor)
	memory = profile.memory*variant.memory
	if action in ["warn","rush","recover","hurt","flee"]:
		return
	var d := global_position.distance_to(last_seen)
	var animal := actor.is_in_group("wildlife")
	if animal and species!="wolf":
		_escape(last_seen)
		return
	if action not in ["watch","stalk","circle"]:
		var pause := .38+temperament*.48
		if species=="deer" and stage>0:
			pause += 1.+stage*.44
		if species=="wolf":
			pause += .65
		_enter("watch",pause)
		return
	if remaining>0:
		return
	var aggressive: bool = stage>0 and (temperament < profile.courage+.11*stage or apex)
	match species:
		"deer":
			if stage>=2 and d<3.4 and temperament<profile.courage:
				_warn()
			else:
				_escape(last_seen)
		"boar":
			if d < (5.+stage*1.65) and home.distance_to(last_seen)<profile.territory:
				_warn()
			elif d<11. and (stage==0 or not aggressive):
				_escape(last_seen)
			else:
				_enter("watch",.64)
		"dog":
			if not aggressive or (actor is Scavenger and stage<3):
				_escape(last_seen)
			elif d<7.:
				_warn()
			elif action=="watch":
				var flank := global_position.direction_to(last_seen).cross(Vector3.UP)
				_enter("circle",1.85,last_seen+flank*lerpf(-3.,3.,temperament))
			else:
				_disengage()
		"wolf":
			if not aggressive or home.distance_to(last_seen)>profile.territory:
				_escape(last_seen)
			elif d<=10. and (not apex or action=="circle"):
				_warn()
			elif action=="watch" or (apex and action=="stalk"):
				var angle := .50 if apex else .22
				var offset := last_seen.direction_to(global_position).rotated(Vector3.UP,angle)
				_enter("circle" if apex else "stalk",2.8,last_seen+offset*4.)
			else:
				_disengage()

func _warn() -> void:
	threat = focus
	_enter("warn",profile.warn)

func _disengage() -> void:
	focus = null
	memory = 0
	ignore = profile.rest+1.
	_enter("recover",profile.rest)

func can_think() -> bool:
	return not dead and action not in ["hurt","rush","flee","recover"]

func think(actors: Array, visibility: float, masking: float, leader: Node3D) -> void:
	if not can_think():
		return
	if noise.is_finite():
		var sound := noise
		var danger := alarm
		alarm = false
		noise = Vector3.INF
		var audible := heard_range*masking
		if not _clear(eye_pos(),sound+Vector3.UP*.4):
			audible *= .4
		if global_position.distance_to(sound)<audible and action!="warn":
			if danger and (stage<2 or species=="deer" or hp<max_hp*.55):
				_escape(sound)
				return
			if species in ["dog","wolf"] and action in ["rest","feed","wander"] and ignore<=0:
				var random_side := Vector3.RIGHT.rotated(Vector3.UP,TAU*temperament)
				_enter("investigate",3.+temperament,sound+random_side*2.)
			elif species=="deer" and stage==0:
				_escape(sound)
				return
	if ignore<=0:
		var seen := _see(actors,visibility)
		if seen:
			_notice(seen)
			return
	if action in ["warn","watch","circle","stalk"]:
		if memory<=0 or not is_instance_valid(focus):
			_disengage()
		elif remaining<=0 and action!="warn":
			if species in ["wolf","dog"]:
				_enter("investigate",minf(memory,2.),last_seen)
			else:
				_escape(last_seen)
		return
	if species=="wolf" and not signalled and (apex or stage>=2) and distance<58.:
		signalled = true
		_enter("call",3.)
		return
	if is_instance_valid(leader) and leader!=self and leader.action=="flee" and stage==0 and ignore<=0:
		_escape(leader.last_seen if leader.last_seen.is_finite() else leader.global_position)
		return
	if remaining>0:
		return
	var anchor := home
	if is_instance_valid(leader) and leader!=self and species in ["dog","deer"]:
		anchor = leader.global_position
	if global_position.distance_to(anchor)>8. or rng.randf()<.53:
		_enter("wander",rng.randf_range(3.,6.),anchor+Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(2.,6.))
	else:
		_enter("feed" if rng.randf()<.7 else "rest",rng.randf_range(2.,6.))

func _attack() -> void:
	if not is_instance_valid(threat) or not raid.is_valid_combatant(threat):
		_disengage()
		return
	if action=="warn" and remaining<=0:
		# Commit to the last visible line. A sidestep or cover beats the rush.
		var limit := 4. if species=="deer" else 11.
		var shell: RigidBody3D = threat.shell() if threat is Player else null
		if memory<=0 or global_position.distance_to(last_seen)>limit or not _clear(eye_pos(),last_seen+Vector3.UP*.5,shell):
			_disengage()
			return
		_enter("rush",minf(2.2,(global_position.distance_to(last_seen)+2.)/profile.run),last_seen)
	elif action=="rush":
		var delta := _target_point(threat)-global_position
		if delta.length()<=profile.reach and absf(delta.y)<.95 and -basis.z.dot(delta.normalized())>.38 and _visible(threat):
			var hit := DamageInfo.melee(profile.damage,eye_pos(),delta.normalized(),self,.12)
			Contacts.strike(threat,hit)
			_disengage()
		elif remaining<=0:
			_disengage()

func step(dt: float, wet: float) -> void:
	remaining -= dt
	if dead:
		if remaining > -1.5 and pelt:
			pelt.pose(dt,"dead",0.,floor_up,distance,wet,1.-remaining/duration)
		if remaining<=0 and not record.get("settled",false):
			record.settled = true
			Evidence.attach(self,raid,record.id,species,stage,apex)
		return
	ignore -= dt
	memory -= dt
	next_voice -= dt
	route_age -= dt
	next_step -= dt
	if action=="hurt" and remaining<=0:
		_escape(last_seen)
	if action in ["warn","rush"]:
		_attack()
	if action=="flee" and remaining<=0:
		_disengage()
	if action=="recover" and remaining<=0:
		_enter("wander",3.,home)
	if action in ["watch","warn"] and last_seen.is_finite():
		_face(last_seen,dt)
	var pace := 0.
	if goal.is_finite() and global_position.distance_to(goal)>.55:
		pace = _move(dt)
	else:
		velocity = Vector3.ZERO
	if pelt and visible_body:
		pelt.pose(dt,action,pace,floor_up,distance,wet,clampf(1.-remaining/duration,0.,1.))
	if visible_body and (not pelt or pelt.elapsed==0):
		if pace>0. or not hitboxes[0].position.is_equal_approx(floor_up*float(profile.height)):
			hitboxes[0].quaternion = Quaternion(Vector3.UP,floor_up)
			hitboxes[0].position = floor_up*float(profile.height)
		if pelt:
			hitboxes[1].global_position = pelt.head_center()
	if pace>.3 and distance<18. and next_step<=0:
		next_step = .21 if pace>profile.walk*1.5 else .39
		raid.wildlife.footfall(self)

func _face(point: Vector3, dt: float) -> void:
	var toward := point-global_position
	var normal := basis*floor_up
	rotation.y = rotate_toward(rotation.y,atan2(-toward.x,-toward.z),dt*(3.6 if species=="boar" else 5.8))
	floor_up = (basis.inverse()*normal).normalized()

func _move(dt: float) -> float:
	while not route.is_empty() and global_position.distance_to(route[0])<.52:
		route.remove_at(0)
	if (route_age<=0 or route.is_empty()) and raid.wildlife.can_route():
		route = raid.wildlife.path(self,goal)
		route_age = .66
		if route.is_empty():
			_disengage()
	if route.is_empty():
		return 0.
	_face(route[0],dt)
	var pace: float = profile.run if action in ["flee","rush","circle"] else profile.walk
	pace *= variant.speed
	if action=="stalk":
		pace *= 1.4
	if -basis.z.dot(global_position.direction_to(route[0]))<.55:
		pace = 0.
	var old := global_position
	velocity = velocity.move_toward(-basis.z*pace,dt*18.)
	velocity.y = -1.5
	move_and_slide()
	if is_on_floor():
		floor_up = (basis.inverse()*get_floor_normal()).normalized()
	var speed := old.distance_to(global_position)/dt
	stuck = stuck+dt if pace>0 and speed<.12 else 0.
	if stuck>.48 or not is_on_floor() or home.distance_to(global_position)>profile.territory+3.:
		if not is_on_floor():
			global_position = old
		stuck = 0.
		_disengage()
	return speed

func apply_hit(info: DamageInfo, hb: Hitbox) -> Dictionary:
	if dead:
		return {"killed":false}
	_damage(info,info.amount*hb.multiplier)
	return {"killed":dead}

func apply_damage(info: DamageInfo) -> void:
	_damage(info,info.amount)

func apply_melee(info: DamageInfo) -> void:
	apply_damage(info)

func _damage(info: DamageInfo, amount: float) -> void:
	if dead or amount<=0.:
		return
	hp = maxf(0.,hp-amount)
	record.hp = hp
	last_seen = global_position - info.direction
	focus = null
	_enter("hurt",.32)
	if hp>0.:
		return
	dead = true
	record.dead = true
	info.lethal = true
	Stimuli.unregister(self)
	_enter("dead",1.35)
	velocity = Vector3.ZERO
	set_deferred("collision_layer",0)
	for hb in hitboxes:
		hb.set_deferred("collision_layer",0)

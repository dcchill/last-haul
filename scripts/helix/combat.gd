extends RefCounted
## One authority-side executor per survivor. Targets are ordinary damage hitboxes.
const WORLD := 1 | 64
const TRAVEL := ["pounce","wall_grip","tendril_grapple"]
var wounds := []
var held := []
var missiles := []
var route := ""
var anchor: Node3D

func clear() -> void:
	wounds.clear()
	held.clear()
	missiles.clear()

func release(p: Player, id: String) -> void:
	if id=="tendril_lash":
		held.clear()
	if route==id:
		if p and p.dpm and not p.dpm._ladder_route.is_empty():
			p.dpm._end_route(false)
		route = ""
		anchor = null

static func ray(p: Player, a: Vector3, b: Vector3, actors := false) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a,b,WORLD | (8 if actors else 0))
	q.collide_with_areas = actors
	q.exclude = [p.get_rid()]
	if actors:
		for child in p._ballistic_hitboxes:
			q.exclude = q.exclude + [child.get_rid()]
	return p.get_world_3d().direct_space_state.intersect_ray(q)

func prepare(p: Player, d: Dictionary) -> String:
	var id: String = d.family
	if id=="predator_form":
		for side in [Vector3.LEFT,Vector3.RIGHT,Vector3.UP]:
			if p.test_move(p.global_transform,side*.16):
				return "Insufficient clearance"
	if id=="seismic_slam" and not p.dpm.state.grounded:
		return "Ground contact required"
	if id not in TRAVEL:
		return ""
	if not p.dpm.state.grounded or p.overloaded() or route!="":
		return "Requires a stable footing"
	var origin := p.global_position
	var path: Array[Vector3] = []
	var target: Node3D
	if id=="pounce":
		var dir := p.look_dir()
		dir.y = 0
		var end: Vector3 = origin+dir.normalized()*d.reach
		var ground := ray(p,end+Vector3.UP*.55,end-Vector3.UP*.75)
		if ground.is_empty() or ground.normal.y<.75:
			return "No safe landing"
		for i in range(1,9):
			var u := i/8.0
			path.append(origin.lerp(ground.position,u)+Vector3.UP*(2.1*u*(1-u)+.03))
	else:
		var best := float(d.reach)
		for ladder in p.get_tree().get_nodes_in_group("helix_anchor"):
			var foot: Vector3 = ladder.landing(false)
			var top: Vector3 = foot+Vector3.UP*ladder.climb_height
			var aim := foot+Vector3.UP*1.4 if id=="wall_grip" else top
			var dist := origin.distance_to(foot) if id=="wall_grip" else p.eye_pos().distance_to(aim)
			if dist>best or absf(origin.y-foot.y)>.65 or p.look_dir().dot(p.eye_pos().direction_to(aim))<.55:
				continue
			if not ray(p,p.eye_pos(),aim).is_empty():
				continue
			target = ladder
			best = dist
			path.assign([foot+Vector3.UP*.05,top+Vector3.UP*.05,ladder.landing(true)+Vector3.UP*.05])
		if not target:
			return "Aim at a surveyed ladder"
		if ray(p,path.back(),path.back()-Vector3.UP*.3).is_empty():
			return "Unsupported landing"
	if not p.dpm.begin_ladder(path,true):
		return "Route obstructed"
	anchor = target
	route = id
	return ""

func advance(p: Player, s: Dictionary, dt: float) -> void:
	var d: Dictionary = s.def
	if s.family==route:
		if p.dpm._ladder_route.is_empty() or (route!="pounce" and not is_instance_valid(anchor)):
			s.active_t = 0
		return
	if not d.has("windup"):
		return
	var elapsed: float = float(s.duration)-s.active_t+dt
	var lash: bool = s.family=="tendril_lash"
	var count := 5 if lash else int(d.get("count",1))
	while s.fired<count and elapsed>=d.windup+s.fired*(.05 if lash else .17):
		if lash and s.fired>0:
			s.fired += 1
			sweep(p,d,s)
			continue
		s.fired += 1
		p.helix.hostility = 12
		Stimuli.emit(p.global_position,16,"impact",p)
		Sfx.play_at("swipe",p.eye_pos(),-5,18)
		if s.family=="bio_spike":
			missiles.append({"pos":p.eye_pos(),"dir":p.look_dir(),"left":d.reach,"power":d.force*p.helix.mod("offense_mult")})
		elif s.family!="seismic_slam" or p.dpm.state.grounded:
			sweep(p,d,s)
		# A committed strike or volley recovers while the arm retracts.
		if not d.has("grab"):
			s.cooldown_t = s.cooldown

static func valid(p: Player, hb: Hitbox) -> bool:
	if not is_instance_valid(hb) or not is_instance_valid(hb.actor):
		return false
	var a = hb.actor
	if a.is_in_group("wildlife"):
		return a.is_inside_tree() and not a.dead
	if a is Player or not (a is Infected or a is Scavenger) or a.hp<=0 or not a.is_inside_tree():
		return false
	return a.raid_ref!=null and a.raid_ref.is_valid_combatant(a) and (a.raid_ref.are_hostile(p,a) or a.kind==Redline.FACTION)

static func nearby(p: Player, reach: float) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = reach
	q.shape = shape
	q.transform.origin = p.global_position+Vector3.UP
	q.collision_mask = 8
	q.collide_with_areas = true
	q.collide_with_bodies = false
	return p.get_world_3d().direct_space_state.intersect_shape(q,256)

func sweep(p: Player, d: Dictionary, s: Dictionary) -> void:
	var slam: bool = d.family=="seismic_slam"
	var origin := p.global_position+Vector3.UP*.6 if slam else p.eye_pos()
	var hits := {}
	for result in nearby(p,d.reach+.6):
		var hb := result.collider as Hitbox
		if not valid(p,hb):
			continue
		var a = hb.actor
		var delta := hb.global_position-origin
		if delta.length()>d.reach or (slam and absf(a.global_position.y-p.global_position.y)>.8):
			continue
		if s.struck.has(identity(a)):
			continue
		if d.family=="tendril_lash":
			var aim := p.look_dir()
			var yaw := atan2(aim.cross(delta).y,Vector2(aim.x,aim.z).dot(Vector2(delta.x,delta.z)))
			var step := deg_to_rad(d.arc/5.0)
			if absf(yaw-(s.fired-3)*step)>step*.5+.0001 or absf(delta.normalized().y-aim.y)>.58:
				continue
		elif not slam and p.look_dir().dot(delta.normalized())<cos(deg_to_rad(d.arc*.5)):
			continue
		if hits.has(a) and hits[a].zone=="torso":
			continue
		if ray(p,origin,hb.global_position).is_empty():
			hits[a] = hb
	for a in hits:
		var hb: Hitbox = hits[a]
		s.struck[identity(a)] = true
		var dir := origin.direction_to(hb.global_position)
		var scale := p.helix.mod("offense_mult")
		if slam:
			scale *= clampf(1-origin.distance_to(hb.global_position)/d.reach,.1,1)
		if d.family=="corrosive_expulsion":
			wounds.append({"box":hb,"ticks":int(d.ticks),"wait":0.0,"power":d.force*scale,"actor":identity(a)})
			continue
		hit(p,hb,d.family,d.force*scale,dir)
		if not valid(p,hb):
			continue
		var heavy: bool = (a is Infected and a.sense_signature().heavy) or a.max_hp>=200
		var mass := clampf(a.max_hp/100.0,.75,5.0) if heavy else 1.0
		var shove := Vector3(dir.x,0,dir.z).normalized()*5*scale/mass
		if d.has("grab") and not heavy and held.is_empty():
			held.append({"box":hb,"left":d.grab,"actor":identity(a)})
			shove *= -.7
		a.velocity += shove
		if a is Infected:
			a.unbalance(55*scale/mass)
			if slam and not heavy and "slot" in a and a.slot>=0:
				a.manager.pop.fallen[a.slot] = a.manager.pop.now+.85

static func identity(a: Node) -> int:
	return a.uid if "uid" in a else a.get_instance_id()

func hit(p: Player,hb: Hitbox,id: String,power: float,dir: Vector3) -> void:
	if not valid(p,hb):
		return
	var info := DamageInfo.melee(PlayerMelee.BASE_DAMAGE*power,hb.global_position,dir,p)
	info.zone = hb.zone
	info.weapon_id = id
	if id=="bio_spike":
		info.kind = DamageInfo.Kind.BALLISTIC
	if id=="corrosive_expulsion":
		hb.armor = maxf(0,hb.armor-.025)
		if hb.actor is Scavenger and hb.zone=="head" and hb.actor.helmet_stack:
			hb.actor.helmet_stack.durability = maxf(0,hb.actor.helmet_stack.durability-2)
	var wildlife := hb.actor.is_in_group("wildlife")
	hb.actor.apply_hit(info,hb)
	if not wildlife:
		p.helix.credit(id)
	Sfx.play_at("impact_armor" if info.blocked_by_armor else "impact_flesh",info.point,-6,20)

func tick(p: Player, dt: float) -> void:
	for shot in missiles.duplicate():
		var distance := minf(shot.left,dt*55)
		var end: Vector3 = shot.pos+shot.dir*distance
		var contact := ray(p,shot.pos,end,true)
		shot.pos = end
		shot.left -= distance
		if not contact.is_empty() or shot.left<=0:
			missiles.erase(shot)
			hit(p,contact.get("collider") as Hitbox,"bio_spike",shot.power,shot.dir)
	for w in wounds.duplicate():
		if not is_instance_valid(w.box) or not valid(p,w.box) or identity(w.box.actor)!=w.actor:
			wounds.erase(w)
			continue
		w.wait -= dt
		while w.wait<=0 and w.ticks>0 and is_instance_valid(w.box) and valid(p,w.box) and identity(w.box.actor)==w.actor:
			w.wait += 1
			w.ticks -= 1
			hit(p,w.box,"corrosive_expulsion",w.power,p.eye_pos().direction_to(w.box.global_position))
		if w.ticks==0:
			wounds.erase(w)
	for h in held.duplicate():
		h.left -= dt
		if h.left<=0 or not is_instance_valid(h.box) or not valid(p,h.box) or identity(h.box.actor)!=h.actor or p.eye_pos().distance_to(h.box.global_position)>3.1 or not ray(p,p.eye_pos(),h.box.global_position).is_empty():
			held.erase(h)
		else:
			h.box.actor.velocity *= exp(-dt*12)
			if h.box.actor is Infected:
				h.box.actor.break_attack()

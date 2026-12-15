extends RefCounted
## A raid has no births after insertion. Keep tombstones until teardown, so even
## queued damage and path results can never refer to a new occupant of a slot.
enum Detail { ABSTRACT, SIMPLE, STANDARD, FULL }
enum Mode { DORMANT, MIGRATE, INVESTIGATE, PURSUE, SEARCH, REGROUP }
const CELL := 2.5
const CONTACT := 2.4
const MEMORY := 16.0
const ARM_L := 1
const ARM_R := 2
const LEG_L := 4
const LEG_R := 8

class Horde:
	var id: int
	var members := PackedInt32Array()
	var center := Vector3.ZERO
	var extent := 0.0
	var clusters := {}
	var mode := Mode.MIGRATE
	var goal := Vector3.INF
	var target := 0
	var confidence := 0.0
	var last_seen := Vector3.INF
	var memory := []
	var route := PackedVector3Array()
	var generation := 0
	var cursor := 0
	var retry := 0.0
	var last_update := 0.0
	var alerted := -100.0
	var split_after := 0.0
	var reaction := -100.0
	var destination := -1

	func redirect(point: Vector3) -> void:
		if goal == Vector3.INF or point.distance_squared_to(goal) > 6.25:
			generation += 1
			route.clear()
			cursor = 0
			retry = 0.0
		goal = point

var rng := RandomNumberGenerator.new()
var id := PackedInt64Array()
var slots := {}
var group := PackedInt32Array()
var pos := PackedVector3Array()
var vel := PackedVector3Array()
var hp := PackedFloat32Array()
var injury := PackedByteArray()
var severed := PackedByteArray()
var outfit := PackedByteArray()
var variant := PackedInt64Array()
var lod := PackedByteArray()
var stun := PackedFloat32Array()
var fallen := PackedFloat32Array()
var burst := PackedFloat32Array()
var burst_ready := PackedFloat32Array()
var attack_ready := PackedFloat32Array()
var combat := PackedFloat32Array()
var steer_at := PackedFloat32Array()
var stride := PackedFloat32Array()
var power := PackedFloat32Array()
var heading := PackedFloat32Array()
var armor := {}
var impacts := {}
var groups := {}
var cells := {}
var corpses := {}
var dead := 0
var now := 0.0
var _serial := 0
var _base := 0
var _health := 0.0
var sealed := false
var merges := 0
var splits := 0

func _init(raid_seed: int, health: float) -> void:
	rng.seed = raid_seed
	_base = (raid_seed & 0x7fffffff) << 32
	_health = health

func new_group(dormant := false) -> Horde:
	var g := Horde.new()
	_serial += 1
	g.id = _serial
	g.mode = Mode.DORMANT if dormant else Mode.MIGRATE
	g.last_update = now
	groups[g.id] = g
	return g

func add(g: Horde, point: Vector3, clothes: int) -> int:
	if sealed:
		return -1
	var i := pos.size()
	var uid := _base + i + 1
	id.append(uid)
	slots[uid] = i
	group.append(g.id)
	g.members.append(i)
	pos.append(point)
	vel.append(Vector3.ZERO)
	hp.append(_health)
	injury.append(0)
	severed.append(0)
	outfit.append(clothes)
	variant.append(rng.randi())
	lod.append(Detail.ABSTRACT)
	stun.append(0.0)
	fallen.append(0.0)
	burst.append(0.0)
	burst_ready.append(rng.randf_range(1,9))
	attack_ready.append(0.0)
	combat.append(0.0)
	steer_at.append(rng.randf() * .5)
	stride.append(rng.randf_range(.77,1.18))
	power.append(rng.randf_range(.8,1.15))
	heading.append(rng.randf_range(-PI,PI))
	return i

func finish() -> void:
	sealed = true
	reindex()

func kill(i: int, life: float) -> bool:
	if group[i] == 0:
		return false
	var g: Horde = groups[group[i]]
	g.members.remove_at(g.members.find(i))
	if g.members.is_empty():
		groups.erase(g.id)
	else:
		# Sight and hearing sample cluster members before the next grid tick.
		_index_group(g,false)
	hp[i] = 0
	vel[i] = Vector3.ZERO
	group[i] = 0
	dead += 1
	corpses[i] = now + life
	return true

func conserved() -> bool:
	var found := {}
	for g: Horde in groups.values():
		if g.members.is_empty():
			return false
		for i in g.members:
			if found.has(i) or slots[id[i]] != i or group[i] != g.id or hp[i] <= 0:
				return false
			found[i] = true
	for i in pos.size():
		if not found.has(i) and (group[i] != 0 or hp[i] > 0):
			return false
	return found.size() + dead == id.size() and id.size() == slots.size()

static func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func reindex() -> void:
	cells.clear()
	for g: Horde in groups.values():
		_index_group(g,true)

func _index_group(g: Horde, update_cells: bool) -> void:
	g.center = Vector3.ZERO
	g.extent = 0.0
	g.clusters.clear()
	for i in g.members:
		g.center += pos[i]
		if update_cells:
			var key := cell(pos[i])
			if not cells.has(key):
				cells[key] = []
			cells[key].append(i)
		var area := Vector3i((pos[i]/9.0).floor())
		if not g.clusters.has(area):
			g.clusters[area] = []
		g.clusters[area].append(i)
	g.center /= g.members.size()
	for i in g.members:
		g.extent = maxf(g.extent,g.center.distance_squared_to(pos[i]))
	g.extent = sqrt(g.extent)

func contacts(connected: Callable) -> void:
	# Re-check membership after each union. A chain can merge in one pass.
	for i in pos.size():
		if groups.size()<2:
			return
		if not group[i]:
			continue
		var key := cell(pos[i])
		for x in range(-1,2):
			for z in range(-1,2):
				var near: Array = cells.get(key + Vector2i(x,z),[])
				for j: int in near:
					if j <= i or not group[j] or group[i] == group[j]:
						continue
					if absf(pos[i].y-pos[j].y) > 1.1 or pos[i].distance_squared_to(pos[j]) > CONTACT*CONTACT:
						continue
					if connected.is_valid() and not connected.call(pos[i],pos[j]):
						continue
					_join(groups[mini(group[i],group[j])],groups[maxi(group[i],group[j])])

func _join(a: Horde, b: Horde) -> void:
	if b.confidence > a.confidence or (a.mode == Mode.DORMANT and b.mode != Mode.DORMANT):
		a.target = b.target
		a.last_seen = b.last_seen
		a.confidence = b.confidence
		a.redirect(b.goal)
		a.mode = b.mode
		a.reaction = b.reaction
	for i in b.members:
		group[i] = a.id
	a.members.append_array(b.members)
	a.memory.append_array(b.memory)
	while a.memory.size() > 5:
		a.memory.pop_front()
	a.split_after = now + 3.0
	a.alerted = maxf(a.alerted,b.alerted)
	groups.erase(b.id)
	merges += 1

func signal_at(g: Horde, point: Vector3, score: float, source: int = 0) -> Horde:
	if score <= .04:
		return g
	g.memory.append([point,score,now,source])
	if g.memory.size() > 5:
		g.memory.pop_front()
	var competing := g.confidence > .14 and g.last_seen.distance_squared_to(point) > 100 and (not source or source != g.target)
	if competing and score > .45*g.confidence and now >= g.split_after and g.members.size() >= 2:
		var leaving := PackedInt32Array()
		var staying := PackedInt32Array()
		for cluster: Array in g.clusters.values():
			var p := pos[cluster[0]]
			var closer := p.distance_to(point) < p.distance_to(g.last_seen)
			for i in cluster:
				if group[i] == g.id:
					(leaving if closer else staying).append(i)
		if not leaving.is_empty() and not staying.is_empty() and leaving.size()+staying.size() == g.members.size():
			g.members = staying
			g.split_after = now+3
			g = new_group()
			g.split_after = now+3
			g.members = leaving
			for i in leaving:
				group[i] = g.id
				g.center += pos[i]
			g.center /= leaving.size()
			splits += 1
	if score >= g.confidence or (source and g.target == source):
		if g.confidence <= .05:
			g.reaction = now
		g.target = source
		g.mode = Mode.PURSUE if source else Mode.INVESTIGATE
		g.last_seen = point
		g.confidence = score
		g.redirect(point)
	return g

func decay(g: Horde) -> void:
	var dt := now - g.last_update
	g.last_update = now
	while not g.memory.is_empty() and now - g.memory[0][2] > MEMORY:
		g.memory.pop_front()
	if g.mode in [Mode.DORMANT,Mode.MIGRATE,Mode.REGROUP]:
		return
	g.confidence = maxf(0,g.confidence-dt/MEMORY)
	if g.confidence <= 0.0:
		g.mode = Mode.MIGRATE
		g.target = 0
		g.redirect(Vector3.INF)
	elif g.confidence < .32 or (g.target == 0 and g.center.distance_to(g.goal)<2):
		g.mode = Mode.SEARCH
		g.target = 0

func separation(i: int) -> Vector3:
	var key := cell(pos[i])
	var away := Vector3.ZERO
	for x in range(-1,2):
		for z in range(-1,2):
			var near = cells.get(key+Vector2i(x,z))
			if near == null:
				continue
			for j: int in near:
				if i == j or not group[j]:
					continue
				var diff := pos[i]-pos[j]
				var d := diff.length_squared()
				if d < 1.44:
					if d < .0001:
						away.x += 1 if i > j else -1
					else:
						away += diff * (1.2/sqrt(d)-1.0)
	away.y = 0.0
	return away.limit_length(1.5)

func steer(i: int, waypoint: Vector3, dt: float, walk: float, run: float) -> void:
	var g: Horde = groups[group[i]]
	if g.mode == Mode.DORMANT or now < g.reaction + float(variant[i]%800)*.001 or now < stun[i]:
		vel[i] = Vector3.ZERO
		return
	var diff := waypoint-pos[i]
	diff.y = 0
	var close := g.confidence > .1 and pos[i].distance_squared_to(g.last_seen)<144
	if now >= burst_ready[i]:
		if close or rng.randf() < (.34 if g.confidence>0 else .035):
			burst[i] = now + rng.randf_range(.55,1.65)
		burst_ready[i] = now + rng.randf_range(4,11)
	var speed := (run if burst[i]>now else walk)*stride[i]
	if injury[i] & 12 or fallen[i] > now:
		speed = .34*stride[i]
	var pull := g.center-pos[i]
	pull.y = 0
	var seek := diff.limit_length(1.0)
	if pull.length_squared() > 36:
		seek += pull.normalized() * (.7 if g.confidence == 0 else .28)
	var sway := sin(now*.93+float(variant[i]%1000))*.23
	var dir := seek.rotated(Vector3.UP,sway) + separation(i)*1.3
	vel[i] = vel[i].move_toward(dir.limit_length(1)*speed,dt*6.0)
	if vel[i].length_squared() > .01:
		heading[i] = atan2(vel[i].x,vel[i].z)

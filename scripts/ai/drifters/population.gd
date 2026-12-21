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
	var corridor_key := ""
	var separated_since := -1.0
	var sheltered := false
	## Until then the horde is worked up by a helicopter: more and quicker bursts of running.
	var drive_until := -100.0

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
var native_grid: RefCounted
const Swarm := preload("res://scripts/ai/drifters/swarm.gd")
var swarm: Swarm
var epoch := 0
var _contact_cursor := 0
var grid_size := 0
var cells := {}
var _slot_cells: Array[Vector2i] = []
var corpses := {}
var dead := 0
var now := 0.0
var _serial := 0
var _base := 0
var _health := 0.0
var sealed := false
# Number of living neighbours per two-metre square around a dense fight.
var crowd_cells := {}

var merges := 0
var splits := 0
## Burst chance and gap (seconds) while a horde is driven by aircraft noise. Set from tuning.
var drive_burst := .7
var drive_gap := Vector2(2.5,6.0)

func _init(raid_seed: int, health: float, use_native := true) -> void:
	if use_native and ClassDB.class_exists(&"DrifterGrid"):
		native_grid = ClassDB.instantiate(&"DrifterGrid")
	rng.seed = raid_seed
	_base = (raid_seed & 0x7fffffff) << 32
	_health = health

func configure(settings: Dictionary) -> void:
	swarm = Swarm.new(settings)
	if native_grid and not native_grid.has_method(&"flock"):
		native_grid = null
	if native_grid:
		native_grid.set_sample_limit(swarm.cfg.cell_samples)
	swarm.resize(pos.size())

func sample_index(i: int, k: int, size: int) -> int:
	if not swarm or size<=swarm.cfg.cell_samples:
		return k
	return (i*17+epoch+floori(k*size/float(swarm.cfg.cell_samples)))%size

func new_group(dormant := false) -> Horde:
	var g := Horde.new()
	_serial += 1
	g.id = _serial
	g.mode = Mode.DORMANT if dormant else Mode.MIGRATE
	g.sheltered = dormant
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

## The director calls spatial_tick immediately after a debug append.
## Refresh only the affected summary here, leaving grid sync to that tick.
func finish_append(g: Horde) -> void:
	sealed = true
	if swarm:
		swarm.resize(pos.size())
	_index_group(g)

func finish() -> void:
	sealed = true
	if swarm:
		swarm.resize(pos.size())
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
		_index_group(g)
	if not native_grid and i<_slot_cells.size():
		_remove_cell(i)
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

static func crowd_cell(point: Vector3) -> Vector3i:
	return Vector3i(floori(point.x*.5),roundi(point.y*.5),floori(point.z*.5))

static func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func _remove_cell(i: int) -> void:
	var key := _slot_cells[i]
	var ids: Array = cells[key]
	ids.erase(i)
	if ids.is_empty():
		cells.erase(key)
	grid_size = cells.size()

func sync_grid() -> void:
	epoch += 1
	if native_grid:
		grid_size = native_grid.sync(pos,group,CELL)
		return
	var previous := _slot_cells.size()
	_slot_cells.resize(pos.size())
	for i in pos.size():
		if not group[i]:
			continue
		var key := cell(pos[i])
		if i<previous:
			if _slot_cells[i]==key:
				continue
			_remove_cell(i)
		_slot_cells[i] = key
		if not cells.has(key):
			cells[key] = []
		var ids: Array = cells[key]
		ids.insert(ids.bsearch(i),i)
	grid_size = cells.size()

func reindex() -> void:
	sync_grid()
	for g: Horde in groups.values():
		_index_group(g)

func _index_group(g: Horde) -> void:
	g.center = Vector3.ZERO
	g.extent = 0.0
	g.clusters.clear()
	for i in g.members:
		g.center += pos[i]
		var area := Vector3i((pos[i]/9.0).floor())
		if not g.clusters.has(area):
			g.clusters[area] = []
		g.clusters[area].append(i)
	g.center /= g.members.size()
	for i in g.members:
		g.extent = maxf(g.extent,g.center.distance_squared_to(pos[i]))
	g.extent = sqrt(g.extent)

## Keep the index current, but spread group summaries over 12 ticks and
## connectivity over 36. Explicit reindex() still handles bulk relocation.
func spatial_tick(tick: int, connected: Callable) -> void:
	sync_grid()
	for gid: int in groups:
		if gid%12==tick%12:
			_index_group(groups[gid])
	if swarm and tick%30==0:
		for g: Horde in groups.values():
			if _fragment(g):
				break
	if groups.size()>1:
		var phase := (tick-1)%36
		contacts(connected,floori(phase*pos.size()/36.0),floori((phase+1)*pos.size()/36.0))

# Only split when a gap across the entire group persists. No pair graph
# is built here. Competing stimuli still use the existing cluster split.
func _fragment(g: Horde) -> bool:
	if g.extent<12 or g.members.size()<2 or now<g.split_after:
		g.separated_since = -1
		return false
	var first := pos[g.members[0]]
	var axis := (first-g.center).normalized()
	var left := -INF
	var right := INF
	for i in g.members:
		var proj := (pos[i]-g.center).dot(axis)
		if proj<0:
			left = maxf(left,proj)
		else:
			right = minf(right,proj)
	if right-left<10 or not is_finite(right-left):
		g.separated_since = -1
		return false
	if g.separated_since<0:
		g.separated_since = now
	if now-g.separated_since<4:
		return false
	var other := new_group(g.sheltered)
	var remain := PackedInt32Array()
	for i in g.members:
		if (pos[i]-g.center).dot(axis)<0:
			other.members.append(i)
			group[i] = other.id
		else:
			remain.append(i)
	g.members = remain
	g.separated_since = -1
	g.split_after = now+3
	other.split_after = now+3
	_index_group(g)
	_index_group(other)
	g.generation += 1
	g.route.clear()
	splits += 1
	return true

func _contact_pairs(begin: int, end: int) -> PackedInt32Array:
	if native_grid:
		return native_grid.contacts(pos,group,begin,end,CONTACT)
	var pairs := PackedInt32Array()
	for i in range(begin,end):
		if not group[i]:
			continue
		var key := cell(pos[i])
		for x in range(-1,2):
			for z in range(-1,2):
				var near: Array = cells.get(key + Vector2i(x,z),[])
				for k in (mini(near.size(),swarm.cfg.cell_samples) if swarm else near.size()):
					var j: int = near[sample_index(i,k,near.size())]
					if j <= i or not group[j] or group[i] == group[j]:
						continue
					if absf(pos[i].y-pos[j].y) > 1.1 or pos[i].distance_squared_to(pos[j]) > CONTACT*CONTACT:
						continue
					pairs.append(i)
					pairs.append(j)
	return pairs

func contacts(connected: Callable, begin := 0, end := -1) -> void:
	if groups.size()<2:
		return
	var pairs := _contact_pairs(begin,pos.size() if end<0 else end)
	var changed := {}
	var budget := 8 if swarm else pairs.size()
	for pair in range(0,pairs.size(),2):
		var n := (pair+_contact_cursor)%pairs.size()
		var i := pairs[n]
		var j := pairs[n+1]
		# Membership can change after each union in a chain.
		if group[i]==group[j] or not group[i] or not group[j]:
			continue
		if swarm:
			var a: Horde = groups[group[i]]
			var b: Horde = groups[group[j]]
			if now<maxf(a.split_after,b.split_after) or (a.mode==Mode.DORMANT)!=(b.mode==Mode.DORMANT):
				continue
			if budget<=0:
				_contact_cursor = n
				break
			budget -= 1
		if connected.is_valid() and not connected.call(pos[i],pos[j]):
			continue
		var keep := mini(group[i],group[j])
		_join(groups[keep],groups[maxi(group[i],group[j])])
		changed[keep] = true
	for gid in changed:
		if groups.has(gid):
			_index_group(groups[gid])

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

func signal_at(g: Horde, point: Vector3, score: float, source: int = 0, witness := -1) -> Horde:
	if score <= .04:
		return g
	if swarm:
		if witness<0:
			witness = g.members[0]
		var estimate := swarm.observe(self,witness,point,score,source)
		# Separate witnesses must not reset an in-flight shared query for
		# the same stationary stimulus just because their errors differ.
		if g.confidence>0 and source==g.target and g.last_seen.distance_squared_to(point)<4:
			estimate = g.last_seen
		point = estimate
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
			_index_group(g)
			g = new_group(g.sheltered if swarm else false)
			g.split_after = now+3
			g.members = leaving
			for i in leaving:
				group[i] = g.id
			_index_group(g)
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
		g.mode = Mode.DORMANT if swarm and g.sheltered else Mode.MIGRATE
		g.target = 0
		g.redirect(Vector3.INF)
	elif g.confidence < .32 or (g.target == 0 and g.center.distance_to(g.goal)<2):
		g.mode = Mode.SEARCH
		g.target = 0

func _separation(i: int) -> Vector3:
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

func _direction(i: int, waypoint: Vector3, g: Horde) -> Vector3:
	var cohesion := .7 if g.confidence==0 else .28
	# The rear ranks yield when the space ahead fills. Scale only intent,
	# leaving the full separation response to open gaps for the next row.
	if not crowd_cells.is_empty():
		var to_goal := waypoint-pos[i]
		to_goal.y = 0
		var ahead := pos[i]+to_goal.limit_length(.8)
		var occupancy: int = crowd_cells.get(crowd_cell(ahead),0)
		if occupancy>4:
			var drive := maxf(.04,1.0-(occupancy-4)*.30)
			waypoint = pos[i]+to_goal.limit_length(drive)
			cohesion *= drive
	var sway := sin(now*.93+float(variant[i]%1000))*.23
	if swarm:
		var seek := waypoint-pos[i]
		seek.y = 0
		return swarm.direction(self,i,seek.rotated(Vector3.UP,sway*.64))
	if native_grid:
		return native_grid.steering(i,pos,group,waypoint,g.center,cohesion,sway)
	var diff := waypoint-pos[i]
	diff.y = 0
	var pull := g.center-pos[i]
	pull.y = 0
	var seek := diff.limit_length(1.0)
	if pull.length_squared() > 36:
		seek += pull.normalized() * cohesion
	return seek.rotated(Vector3.UP,sway) + _separation(i)*1.3

func steer(i: int, waypoint: Vector3, dt: float, walk: float, run: float) -> void:
	var g: Horde = groups[group[i]]
	var waiting := g.mode == Mode.DORMANT or now < g.reaction + float(variant[i]%800)*.001
	if swarm:
		waiting = g.mode!=Mode.MIGRATE and not swarm.aware(i,now)
	if waiting or now < stun[i]:
		vel[i] = Vector3.ZERO
		return
	var close := g.confidence > .1 and pos[i].distance_squared_to(g.last_seen)<144
	if swarm:
		close = swarm.aware(i,now) and pos[i].distance_squared_to(swarm.cue[i])<144
	var driven := now < g.drive_until
	if now >= burst_ready[i]:
		if close or rng.randf() < (drive_burst if driven else (.34 if g.confidence>0 else .035)):
			burst[i] = now + rng.randf_range(.55,1.65)
		burst_ready[i] = now + (rng.randf_range(drive_gap.x,drive_gap.y) if driven else rng.randf_range(4,11))
	var speed := (run if burst[i]>now else walk)*stride[i]
	if injury[i] & 12 or fallen[i] > now:
		speed = .34*stride[i]
	var dir := _direction(i,waypoint,g)
	vel[i] = vel[i].move_toward(dir.limit_length(1)*speed,dt*(5.0+stride[i] if swarm else 6.0))
	if vel[i].length_squared() > .01:
		heading[i] = atan2(vel[i].x,vel[i].z)

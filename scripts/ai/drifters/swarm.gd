extends RefCounted
## Perception belongs to a slot, never a pooled actor or a group. A relay
## inherits the source deadline and sequence even across a split or a merge.
const Pop := preload("res://scripts/ai/drifters/population.gd")
var cfg: Dictionary
var ready_at := PackedFloat32Array()
var until := PackedFloat32Array()
var strength := PackedFloat32Array()
var pulse := PackedFloat32Array()
var cue := PackedVector3Array()
var source := PackedInt64Array()
var tracking := PackedFloat32Array()
var sequence := PackedInt64Array()
var hops := PackedByteArray()
var social := PackedVector3Array()
var stuck := PackedByteArray()
var grace := PackedFloat32Array()
var density := PackedInt32Array()
var due := PackedInt32Array()
var fields := {}
var serial := 0
var scans := 0
var peak_scan := 0
var budget_hits := 0
var relays := 0
var blocked := 0
var revision := 0
var _cursor := 0

func _init(settings: Dictionary) -> void:
	cfg = settings.duplicate()
	for pair in [["cell_samples",1,16],["max_hops",1,8],["visibility_budget",1,128],
			["event_limit",4,256],["event_work",1,256],["field_limit",16,4096],["route_cache",1,512]]:
		cfg[pair[0]] = clampi(int(cfg[pair[0]]),pair[1],pair[2])
	for key in ["align","cohesion","relay_gain","grace_s"]:
		cfg[key] = clampf(float(cfg[key]),0,.95)
	for key in ["memory_s","trace_s","request_life_s","route_life_s"]:
		cfg[key] = clampf(float(cfg[key]),.25,30)
	cfg.separate = clampf(cfg.separate,.5,3)

func resize(n: int) -> void:
	ready_at.resize(n)
	until.resize(n)
	strength.resize(n)
	pulse.resize(n)
	cue.resize(n)
	source.resize(n)
	tracking.resize(n)
	sequence.resize(n)
	hops.resize(n)
	social.resize(n)
	stuck.resize(n)
	grace.resize(n)
	density.resize(n)

func aware(i: int, now: float) -> bool:
	return now>=ready_at[i] and now<until[i]

func confidence(i: int, now: float) -> float:
	if not aware(i,now):
		return 0
	return strength[i]*minf(1,(until[i]-now)/maxf(.01,until[i]-ready_at[i]))

func _error(seed_value: int, meters: float) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP,float(seed_value%628)*.01)*meters

func observe(p: Pop, i: int, point: Vector3, score: float, actor: int) -> Vector3:
	# No exact coordinate in a shared corridor. Keep the offset stable for
	# consecutive sightings so a stationary target doesn't churn the route.
	var estimate := point+_error(p.variant[i],1.45)
	if (score<confidence(i,p.now) or (ready_at[i]>p.now and score<strength[i])) and (actor==0 or source[i]!=actor):
		return estimate
	serial += 1
	sequence[i] = serial
	hops[i] = 0
	source[i] = actor
	tracking[i] = p.now+.45 if actor else 0
	cue[i] = point if actor else estimate
	if until[i]<=p.now:
		ready_at[i] = p.now+.04+(p.variant[i]%310)*.001
	until[i] = p.now+cfg.memory_s*score
	strength[i] = score
	return estimate

func relay(p: Pop, i: int, j: int) -> bool:
	if not p.group[i] or not p.group[j] or hops[j]>=cfg.max_hops or sequence[i]>=sequence[j]:
		return false
	if p.pos[i].distance_squared_to(p.pos[j])>6.25 or absf(p.pos[i].y-p.pos[j].y)>.85:
		return false
	var score := confidence(j,p.now)*float(cfg.relay_gain)
	var when := p.now+.13+(p.variant[i]%430)*.001
	if score<=maxf(.07,confidence(i,p.now)) or when>=until[j]:
		return false
	if until[i]>p.now:
		# A fresh relay cannot repeatedly restart an existing reaction.
		# Stronger direct observations still supersede it in observe().
		return false
	sequence[i] = sequence[j]
	hops[i] = hops[j]+1
	until[i] = until[j]
	ready_at[i] = when
	cue[i] = cue[j]+_error(p.variant[i]+sequence[i],1.15+.55*hops[i])
	source[i] = 0
	strength[i] = score
	relays += 1
	return true

func _fallback(p: Pop) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in due:
		var away := Vector3.ZERO
		var peer := -1
		var count := 0
		var scanned := 0
		var best := -INF
		var key := Pop.cell(p.pos[i])
		for x in range(-1,2):
			for z in range(-1,2):
				var ids: Array = p.cells.get(key+Vector2i(x,z),[])
				var size := ids.size()
				for k in mini(size,cfg.cell_samples):
					scanned += 1
					var j: int = ids[p.sample_index(i,k,size)]
					if j==i or not p.group[j]:
						continue
					var diff := p.pos[i]-p.pos[j]
					var d := diff.length_squared()
					if d>6.25 or absf(diff.y)>.85:
						continue
					count += 1
					if d<.0001:
						away.x += 1 if i>j else -1
					elif d<1.44:
						away += diff*(1.2/sqrt(d)-1)
					var rank := pulse[j]*10-d
					if rank>best:
						best = rank
						peer = j
		away.y = 0
		out.append(away.limit_length(1.5))
		out.append(Vector3(peer,count,scanned))
	return out

func update(p: Pop, clear: Callable) -> void:
	if due.is_empty():
		return
	for i in due:
		pulse[i] = confidence(i,p.now)
	var data: PackedVector3Array = p.native_grid.flock(p.pos,pulse,p.group,due) if p.native_grid else _fallback(p)
	var budget: int = cfg.visibility_budget
	for n in due.size():
		var k := (n+_cursor)%due.size()
		var i := due[k]
		var info := data[2*k+1]
		var j := int(info.x)
		density[i] = int(info.y)
		scans += int(info.z)
		peak_scan = maxi(peak_scan,int(info.z))
		social[i] = data[2*k]*float(cfg.separate)
		if j<0:
			continue
		if budget<=0:
			budget_hits += 1
			continue
		budget -= 1
		if clear.is_valid() and not clear.call(p.pos[i]+Vector3.UP,p.pos[j]+Vector3.UP):
			continue
		if pulse[j]>.07:
			relay(p,i,j)
		if p.group[i]!=p.group[j] or stuck[i] or absf(p.pos[i].y-p.pos[j].y)>.3:
			continue
		var offset := p.pos[j]-p.pos[i]
		offset.y = 0
		var flow := p.vel[j].limit_length(1)*float(cfg.align)
		if density[i]<6 and offset.length_squared()>2.25:
			flow += offset.normalized()*float(cfg.cohesion)
		social[i] += flow*(.78+(p.variant[i]%44)*.01)
	_cursor = (_cursor+int(cfg.visibility_budget))%due.size()

func invalidate(current: int) -> void:
	if revision!=current:
		fields.clear()
		revision = current

func key(point: Vector3) -> Vector3i:
	return Vector3i(floori(point.x/2.5),floori(point.y/1.5),floori(point.z/2.5))

func obstacle(i: int, point: Vector3) -> void:
	stuck[i] = mini(12,stuck[i]+1)
	fields.erase(key(point))
	blocked += 1

func traversed(p: Pop, i: int, previous: Vector3) -> void:
	stuck[i] = 0
	if not cfg.traces or density[i]>5:
		return
	var cell := key(p.pos[i])
	if cell==key(previous):
		return
	if fields.size()>=cfg.field_limit and not fields.has(cell):
		fields.erase(fields.keys()[0])
	var old: Vector4 = fields.get(cell,Vector4.ZERO)
	var path := (p.pos[i]-previous).normalized()
	var weight := minf(.16,(old.z if old.w>p.now else 0.0)+.04)
	fields[cell] = Vector4(path.x,path.z,weight,p.now+cfg.trace_s)

func direction(p: Pop, i: int, seek: Vector3) -> Vector3:
	var dir := seek.limit_length(1)
	if stuck[i]:
		var turn := 1.12 if (i+floori(stuck[i]/4.0))%2 else -1.12
		dir = dir.rotated(Vector3.UP,turn)*.68
	elif density[i]<5 and not fields.is_empty():
		var trace: Vector4 = fields.get(key(p.pos[i]),Vector4.ZERO)
		if trace.w>p.now:
			var flow := Vector3(trace.x,0,trace.y)
			if flow.dot(dir)>.5:
				dir += flow*trace.z*((trace.w-p.now)/cfg.trace_s)
	return (dir+social[i]).limit_length(1)

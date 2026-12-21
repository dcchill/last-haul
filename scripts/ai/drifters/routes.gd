extends RefCounted
## Coalesce by horde, sample on the main thread and dispatch immutable nav
## snapshots. Only the main thread touches group records and scene objects.
const Pop := preload("res://scripts/ai/drifters/population.gd")
const Habitat := preload("res://scripts/ai/drifters/habitat.gd")
const Encounters := preload("res://scripts/ai/drifters/encounters.gd")

class Request:
	var gid: int
	var version: int
	var submitted: float
	var priority: float
	var task := -1
	var key := ""
	var elapsed := 0
	var revision := 0
	var query := NavigationPathQueryParameters3D.new()
	var result := NavigationPathQueryResult3D.new()

	func solve() -> void:
		var start := Time.get_ticks_usec()
		NavigationServer3D.query_path(query,result)
		elapsed = Time.get_ticks_usec()-start

var pending := {}
var active: Array[Request] = []
var done := 0
var stale := 0
var delay := 0.0
var iteration := 0
var cache := {}
var hits := 0
var worker_us := 0
var flow := {}
var indexed := false
var surface_requested := false
var surface_us := 0
var _regions: Array[RID] = []
var _polygon := 0

func index_surface(p: Pop, h: Habitat) -> void:
	indexed = false
	_polygon = 0
	_regions.clear()
	if not p.native_grid or not p.native_grid.has_method(&"classify"):
		return
	p.native_grid.reset_surface()
	_regions = NavigationServer3D.map_get_regions(h.map)

# Keep server/resource reads on the main thread. New map iterations
# discard all partial work before a different revision can be published.
func build_slice(p: Pop) -> void:
	var start := Time.get_ticks_usec()
	var remaining := 768
	while not _regions.is_empty() and remaining>0:
		var rid := _regions.back() as RID
		if not NavigationServer3D.region_get_enabled(rid) or not (NavigationServer3D.region_get_navigation_layers(rid)&1):
			_regions.pop_back()
			continue
		var owner_id := NavigationServer3D.region_get_owner_id(rid)
		var region := instance_from_id(owner_id) as NavigationRegion3D if owner_id and is_instance_id_valid(owner_id) else null
		if not region or not region.navigation_mesh:
			_regions.clear()
			return
		var total := region.navigation_mesh.get_polygon_count()
		var count := mini(remaining,total-_polygon)
		if count>0:
			p.native_grid.add_surface(region.navigation_mesh,NavigationServer3D.region_get_transform(rid),_polygon,count)
			_polygon += count
			remaining -= count
		if _polygon>=total:
			_polygon = 0
			_regions.pop_back()
	indexed = _regions.is_empty()
	surface_us += Time.get_ticks_usec()-start

func invalidate(g: Pop.Horde) -> void:
	cache.erase(g.corridor_key)
	flow.erase(g.id)
	g.corridor_key = ""

func _key(start: Vector3, goal: Vector3) -> String:
	# One Drifter traversal class per director and map. Revision also
	# invalidates in-flight results, including the first navigation sync.
	return "%d/%s/%s"%[iteration,Vector3i(start.floor()),Vector3i(goal.floor())]

func remember(key: String, path: PackedVector3Array, p: Pop) -> void:
	if cache.size()>=p.swarm.cfg.route_cache:
		cache.erase(cache.keys()[0])
	cache[key] = {"path":path.duplicate(),"expiry":p.now+p.swarm.cfg.route_life_s}

func _reuse(job: Request, g: Pop.Horde, p: Pop, h: Habitat) -> bool:
	job.key = _key(job.query.start_position,job.query.target_position)
	if not cache.has(job.key):
		return false
	var entry: Dictionary = cache[job.key]
	var path: PackedVector3Array = entry.path
	if path.size()<2 or entry.expiry<=p.now:
		cache.erase(job.key)
		return false
	if path[0].distance_squared_to(g.center)>.49 or path[-1].distance_squared_to(job.query.target_position)>1:
		return false
	var start := g.center+Vector3.UP
	var end := path[0]+Vector3.UP
	if not h.raid.drifters.encounters.clear(start,end):
		return false
	g.route = path.duplicate()
	g.cursor = 0
	g.retry = p.now+.7
	g.corridor_key = job.key
	hits += 1
	return true

func request(g: Pop.Horde, p: Pop, eye: Vector3) -> void:
	if not g.goal.is_finite() or p.now<g.retry:
		return
	if pending.has(g.id) and pending[g.id].version==g.generation:
		return
	for job in active:
		if job.gid==g.id and job.version==g.generation:
			return
	var req := Request.new()
	req.gid = g.id
	req.version = g.generation
	req.submitted = p.now
	req.priority = g.center.distance_to(eye)*.002 - g.confidence
	pending[g.id] = req

func _valid(req: Request, p: Pop) -> bool:
	if p.swarm and (p.now-req.submitted>p.swarm.cfg.request_life_s or (req.task>=0 and req.revision!=iteration)):
		return false
	return p.groups.has(req.gid) and p.groups[req.gid].generation==req.version

func tick(p: Pop, h: Habitat, limit: int) -> void:
	if h.terrain:
		return
	var current := NavigationServer3D.map_get_iteration_id(h.map)
	flow.clear()
	if current != iteration:
		cache.clear()
		if p.swarm:
			p.swarm.invalidate(current)
		if p.swarm or surface_requested:
			index_surface(p,h)
		if iteration:
			for g: Pop.Horde in p.groups.values():
				g.generation += 1
				g.route.clear()
				g.retry = 0
			pending.clear()
		iteration = current
	if not _regions.is_empty():
		build_slice(p)
	for i in range(active.size()-1,-1,-1):
		var job := active[i]
		if not WorkerThreadPool.is_task_completed(job.task):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		active.remove_at(i)
		worker_us += job.elapsed
		if not _valid(job,p):
			stale += 1
			continue
		var g: Pop.Horde = p.groups[job.gid]
		done += 1
		delay += p.now-job.submitted
		var path := job.result.path
		if path.size()>1 and path[-1].distance_to(job.query.target_position)<2.5:
			if p.swarm:
				remember(job.key,path,p)
				g.corridor_key = job.key
			g.route = path
			g.cursor = 1
			g.retry = p.now + .7
		else:
			g.retry = p.now + 2.0
			if g.mode==Pop.Mode.MIGRATE:
				h.migrate(g,p.rng)
				g.retry = p.now + 1.0
	if active.size()>=limit or pending.is_empty():
		return
	var order := pending.values()
	order.sort_custom(func(a,b): return a.priority+a.submitted<b.priority+b.submitted)
	var work := limit*3
	for job: Request in order:
		if p.swarm and work<=0:
			break
		work -= 1
		pending.erase(job.gid)
		if not _valid(job,p):
			continue
		var g: Pop.Horde = p.groups[job.gid]
		job.query.map = h.map
		job.query.start_position = g.center
		job.query.target_position = h.hop(g.center,g.goal)
		job.revision = iteration
		if p.swarm and _reuse(job,g,p,h):
			continue
		job.query.metadata_flags = 0
		job.query.path_search_max_polygons = 16000
		job.task = WorkerThreadPool.add_task(job.solve,false,"Drifter corridor")
		active.append(job)
		if active.size()>=limit:
			break

func stop() -> void:
	for job in active:
		WorkerThreadPool.wait_for_task_completion(job.task)
	active.clear()
	pending.clear()
	cache.clear()
	flow.clear()

func waypoint(p: Pop, h: Habitat, g: Pop.Horde, i: int, senses: Encounters) -> Vector3:
	if p.swarm and g.id==p.group[i] and p.swarm.aware(i,p.now):
		var cue := p.swarm.cue[i]
		if h.terrain or (p.pos[i].distance_squared_to(cue)<900 and senses.clear(p.pos[i]+Vector3.UP,cue+Vector3.UP)):
			return cue
		if cue.distance_squared_to(g.goal)>64:
			return p.pos[i]
	if not g.goal.is_finite():
		return p.pos[i]
	if h.terrain:
		return g.goal
	if g.route.is_empty():
		# Keep closing on nearby prey while the shared path is pending.
		var distance := p.pos[i].distance_to(g.goal)
		if distance<=4:
			return g.goal
		if g.mode==Pop.Mode.PURSUE and distance<=senses.cfg.sight and senses.clear(p.pos[i]+Vector3.UP,g.goal+Vector3.UP):
			return g.goal
		return p.pos[i]
	# A tail still rounding a corner must not aim straight at the lead.
	var cell := Vector3i.ZERO
	if p.swarm and g.members.size()>8 and g.route.size()>2:
		cell = p.swarm.key(p.pos[i])
		if not flow.has(g.id):
			flow[g.id] = {}
		elif flow[g.id].has(cell):
			return flow[g.id][cell]
	var nearest := g.cursor
	var d := INF
	for j in range(maxi(0,g.cursor-4),mini(g.cursor+5,g.route.size())):
		var distance := p.pos[i].distance_squared_to(g.route[j])
		if distance<d:
			nearest = j
			d = distance
	if nearest < g.route.size()-1 and (d<2.25 or (g.route[nearest+1]-g.route[nearest]).dot(p.pos[i]-g.route[nearest])>0):
		nearest += 1
	if p.swarm and g.members.size()>8 and g.route.size()>2:
		flow[g.id][cell] = g.route[nearest]
	return g.route[nearest]

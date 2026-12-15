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
	var query := NavigationPathQueryParameters3D.new()
	var result := NavigationPathQueryResult3D.new()

	func solve() -> void:
		NavigationServer3D.query_path(query,result)

var pending := {}
var active: Array[Request] = []
var done := 0
var stale := 0
var delay := 0.0
var iteration := 0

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
	return p.groups.has(req.gid) and p.groups[req.gid].generation==req.version

func tick(p: Pop, h: Habitat, limit: int) -> void:
	if h.terrain:
		return
	var current := NavigationServer3D.map_get_iteration_id(h.map)
	if current != iteration:
		if iteration:
			for g: Pop.Horde in p.groups.values():
				g.generation += 1
				g.route.clear()
				g.retry = 0
			pending.clear()
		iteration = current
	for i in range(active.size()-1,-1,-1):
		var job := active[i]
		if not WorkerThreadPool.is_task_completed(job.task):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		active.remove_at(i)
		if not _valid(job,p):
			stale += 1
			continue
		var g: Pop.Horde = p.groups[job.gid]
		done += 1
		delay += p.now-job.submitted
		var path := job.result.path
		if path.size()>1 and path[-1].distance_to(job.query.target_position)<2.5:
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
	for job: Request in order:
		pending.erase(job.gid)
		if not _valid(job,p):
			continue
		var g: Pop.Horde = p.groups[job.gid]
		job.query.map = h.map
		job.query.start_position = g.center
		job.query.target_position = h.hop(g.center,g.goal)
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

func waypoint(p: Pop, h: Habitat, g: Pop.Horde, i: int, senses: Encounters) -> Vector3:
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
	var nearest := g.cursor
	var d := INF
	for j in range(maxi(0,g.cursor-4),mini(g.cursor+5,g.route.size())):
		var distance := p.pos[i].distance_squared_to(g.route[j])
		if distance<d:
			nearest = j
			d = distance
	if nearest < g.route.size()-1 and (d<2.25 or (g.route[nearest+1]-g.route[nearest]).dot(p.pos[i]-g.route[nearest])>0):
		nearest += 1
	return g.route[nearest]

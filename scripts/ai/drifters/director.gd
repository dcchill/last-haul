extends Node3D
## One simulation per insertion. Physical callbacks are input events only.
const Pop := preload("res://scripts/ai/drifters/population.gd")
const Distant := preload("res://scripts/ai/drifters/distant.gd")
const Body := preload("res://scripts/ai/drifters/proxy.gd")
const Habitat := preload("res://scripts/ai/drifters/habitat.gd")
const Encounters := preload("res://scripts/ai/drifters/encounters.gd")
const Routes := preload("res://scripts/ai/drifters/routes.gd")
signal debug_horde_finished(placed: int, requested: int)

class DebugSpawn:
	var center: Vector3
	var radius: float
	var requested: int
	var placed := 0
	var misses := 0
	var last_slot := -1
	var jobs: PackedFloat32Array

var _spawns: Array[DebugSpawn] = []
var _spawn_frame := -1
var _nearby := 0
var _crowded := false
var packed := false
var _close_count := 0
var raid: Raid
var pop: Pop
var habitat: Habitat
var encounters: Encounters
var routes := Routes.new()
var cfg: Dictionary
var loot: Array
var proxies := {}
var gait_cache := {}
var pose_hits := 0
var _priority := {}
var _water: Node
var pool := []
var far_pool := []
var vertical := {}
var impulses := {}
var oxygen := {}
var voices: Array[AudioStreamPlayer3D] = []
var ragdolls := 0
var misses := 0
var tick := 0
var converted := 0
var backlog := 0
var mean := .0
var high := .0
var smoothed := .0
var overloaded := false
var forced := -1
var frozen := false
var step := false
var next_voice := {}
var next_step := {}
var durations := PackedFloat32Array()
var motion := PackedInt32Array()
var movement_sweeps := 0
## Benchmark-only phase breakdown in microseconds: spatial, senses, detail,
## steering, distant, walk, pose, contact. Off in normal play.
var trace := false
var phases := PackedFloat64Array([0,0,0,0,0,0,0,0])
var _mark := 0
var traced_start := 0
var traced_end := 0
var _ground_query := PhysicsRayQueryParameters3D.new()
const PERIODS := [.85,.15,1.0/15,.033]
const BUSY_PERIODS := [1.5,.25,.1,.05]
var _decide := 0
var _lod_counts := [0,0,0,0]
var _max_change := 0
var _started := false
var _view_changed := true
var _last_forward := Vector3.ZERO
var _last_fov := 0.0
## Places a helicopter landed, idled or hovered low: [{"pos", "until", "radius"}]. Hordes that
## run out of leads keep drifting back to them for a while after the noise stops.
var lures: Array = []

func begin(r: Raid) -> void:
	raid = r
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/drifters.json"))
	cfg = data.tuning
	loot = data.loot
	var zone: String = r.conditions.get("zone","perimeter")
	habitat = Habitat.new(r,data.profiles[zone])
	var seed_value := int(r.conditions.get("seed",1))
	var override_count := 0
	if OS.is_debug_build():
		seed_value = int(r.conditions.get("drifter_seed",seed_value))
		override_count = int(r.conditions.get("drifter_count",0))
	pop = Pop.new(seed_value,Scavenger.NORMAL_HEALTH*.5)
	var enabled := bool(cfg.ehis.enabled)
	if OS.is_debug_build():
		enabled = bool(r.conditions.get("ehis",enabled))
		if "--ehis" in OS.get_cmdline_user_args():
			enabled = true
		if "--legacy-drifters" in OS.get_cmdline_user_args():
			enabled = false
	if enabled:
		pop.configure(cfg.ehis)
	_water = get_tree().get_first_node_in_group(WaterBody.GROUP)
	var scale_factor: float = Raid.POPULATION.get(r.conditions.get("population"),1.0)
	if Coop.phase=="loading" and Coop.authority():
		scale_factor *= preload("res://scripts/coop/balance.gd").population(zone,Coop.roster.size())
	habitat.populate(pop,scale_factor,override_count)
	if pop.swarm and not habitat.terrain:
		# Pay the first index build while the raid is loading. Live map
		# changes use the incremental path in Routes.tick().
		routes.iteration = NavigationServer3D.map_get_iteration_id(habitat.map)
		pop.swarm.invalidate(routes.iteration)
		routes.index_surface(pop,habitat)
		while not routes._regions.is_empty():
			routes.build_slice(pop)
	encounters = Encounters.new(self)
	var air: Dictionary = cfg.get("aircraft", {})
	pop.drive_burst = float(air.get("burst_chance", .7))
	var gap: Array = air.get("burst_gap", [2.5, 6.0])
	pop.drive_gap = Vector2(float(gap[0]), float(gap[1]))
	_ground_query.collision_mask = 1
	Stimuli.register(self)
	for n in 6:
		var actor := _create()
		park(actor)
	for n in int(cfg.voices):
		var voice := AudioStreamPlayer3D.new()
		voice.bus = "SFX"
		add_child(voice)
		voices.append(voice)
	for g: Pop.Horde in pop.groups.values():
		if g.mode!=Pop.Mode.DORMANT:
			habitat.migrate(g,pop.rng)
	if OS.is_debug_build():
		var overlay := preload("res://scripts/ai/drifters/debug.gd").new()
		var layer := CanvasLayer.new()
		layer.layer = 90
		overlay.director = self
		add_child(layer)
		layer.add_child(overlay)
	_started = true
	motion.resize(4)
	_refresh_lod(true)
	assert(pop.conserved())

func _exit_tree() -> void:
	_spawns.clear()
	Stimuli.unregister(self)
	routes.stop()
	for actor in pool+far_pool:
		actor.free()
	pool.clear()
	far_pool.clear()
	if is_instance_valid(raid) and is_instance_valid(raid.player):
		for member in raid.squad():
			if is_instance_valid(member):
				member.grab_speed = 1
				member.crowd_push = Vector3.ZERO

func hearing_mult() -> float:
	return 1.0e9

func on_stimulus(point: Vector3, radius: float, kind: String, source: Node, _distance: float) -> void:
	encounters.emit_at(point,radius,kind,source)

func _create(far := false) -> Infected:
	var body = Distant.new() if far else Body.new()
	body.manager = self
	body.raid_ref = raid
	add_child(body)
	return body

func park(body: Infected) -> void:
	if body.slot>=0:
		proxies.erase(body.slot)
		vertical.erase(body.slot)
		impulses.erase(body.slot)
		encounters.cancel(body.slot)
		raid.infected.erase(body)
		for scav in raid.scavengers:
			if is_instance_valid(scav) and scav.target==body:
				scav.target = null
		if raid.wildlife:
			for animal in raid.wildlife.animals:
				if not is_instance_valid(animal):
					continue
				if animal.threat == body:
					animal.threat = null
				if animal.focus == body:
					animal.focus = null
		if raid.scav_director:
			raid.scav_director.forget_proxy(body)
		if raid.player.hold_target==body:
			raid.player._cancel_hold()
		if body._harvest_box:
			body._harvest_box.free()
			body._harvest_box = null
		if body.has_meta("coop_id"):
			body.remove_meta("coop_id")
		body.slot = -1
		body.target = null
	body.remove_from_group("infected")
	remove_child(body)
	(far_pool if body is Distant else pool).append(body)

func materialize(i: int, far := false) -> Infected:
	var body: Infected
	var available := far_pool if far else pool
	if available.is_empty():
		body = _create(far)
		misses += 1
	else:
		body = available.pop_back()
		add_child(body)
		body.add_to_group("infected")
	body.bind(pop,i)
	if pop.swarm and Coop.active():
		# Negative raid-local serials survive a body swap and JSON round trip.
		body.set_meta("coop_id",-i-1)
	raid.infected.append(body)
	proxies[i] = body
	return body

## Legacy callers may request a body at an authored marker. Only bind a
## nearby initialized survivor. This is never a source of reinforcements.
func at_marker(pos: Vector3) -> Infected:
	var best := -1
	var d := 9.0
	for i in pop.pos.size():
		if pop.group[i] and pop.pos[i].distance_squared_to(pos)<d:
			best = i
			d = pop.pos[i].distance_squared_to(pos)
	if best<0:
		return null
	if proxies.get(best) is Distant:
		park(proxies[best])
	pop.lod[best] = Pop.Detail.FULL
	pop.combat[best] = pop.now+2
	return proxies[best] if proxies.has(best) else materialize(best)

## Capture the aim point now. The console may pause the raid until closed.
func queue_debug_horde(count: int) -> bool:
	if not OS.is_debug_build() or count<1 or not _started or not raid.started or raid.finished or not raid.player:
		return false
	var forward := -raid.player.camera.global_basis.z
	forward.y = 0
	var job := DebugSpawn.new()
	job.center = raid.player.global_position + forward.normalized()*30.0
	job.requested = count
	job.radius = maxf(6.0,sqrt(float(count))*1.5)
	job.jobs = PackedFloat32Array(habitat.profile.jobs)
	_spawns.append(job)
	return true

## One slice per rendered frame, even when physics is catching up. Charge
## rejected candidates too. A blocked region must not hold up later requests.
func _spawn_slice() -> void:
	var frame := Engine.get_process_frames()
	if _spawn_frame==frame:
		return
	_spawn_frame = frame
	var job := _spawns[0]
	var deadline := Time.get_ticks_usec()+1000
	# Build the optional triangle index incrementally for large debug waves.
	if not habitat.terrain and not pop.swarm and job.requested>=32 and not routes.surface_requested:
		routes.surface_requested = true
		routes.index_surface(pop,habitat)
	var surface := pop.native_grid if routes.indexed and routes.iteration==NavigationServer3D.map_get_iteration_id(habitat.map) else null
	var limit := job.placed+(1 if overloaded and not _crowded else int(cfg.promotions))
	var horde: Pop.Horde
	var fresh := false
	for attempt in 8:
		var point := habitat._place(pop.rng,job.center,job.radius,1,surface)
		if point.is_finite():
			if not horde:
				# Live members can merge, split or die between slices.
				if job.last_slot>=0:
					horde = pop.groups.get(pop.group[job.last_slot])
				if not horde:
					horde = pop.new_group()
					fresh = true
				pop.sealed = false
			job.last_slot = pop.add(horde,point,pop.rng.rand_weighted(job.jobs))
			job.placed += 1
			job.misses = 0
		else:
			job.misses += 1
		if job.placed>=limit or job.placed==job.requested or job.misses>=120 or Time.get_ticks_usec()>=deadline:
			break
	if horde:
		pop.finish_append(horde)
		if fresh:
			habitat.migrate(horde,pop.rng)
	if job.placed==job.requested or job.misses>=120:
		_spawns.pop_front()
		debug_horde_finished.emit(job.placed,job.requested)

func _refresh_lod(initial: bool) -> void:
	var player := raid.player
	var eye := player.global_position
	var seated := player.seated()
	var projected := eye + (player.shell().linear_velocity if seated else player.velocity)*1.3
	var other_regions: Array[Vector3] = []
	if Coop.active():
		for member in raid.squad():
			if member != player and not member.dead:
				other_regions.append(member.global_position)
				if pop.swarm:
					other_regions.append(member.global_position+member.velocity*1.3)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var forward := -cam.global_basis.z
		_view_changed = _last_forward.dot(forward)<.995 or absf(cam.fov-_last_fov)>1
		_last_forward = forward
		_last_fov = cam.fov
	var change_limit := 1 if overloaded else int(cfg.promotions)
	var full := float(cfg.full)*(.72 if overloaded else 1.0)
	# Count everyone inside the normal radius, including lightweight bodies.
	# Otherwise the act of downshifting would immediately undo itself.
	var pressure := _nearby
	if not _spawns.is_empty():
		var job := _spawns[0]
		if eye.distance_to(job.center)<cfg.standard:
			pressure += job.requested-job.placed
	_crowded = pressure>=(56 if _crowded else 96)
	_nearby = 0
	var standard := float(cfg.standard)
	var hysteresis := 9.0
	var scoped := player.weapons!=null and player.weapons.scope_overlay()>0
	var camera_eye := cam.global_position if cam else eye
	if _crowded and cam and cam.fov>=50 and not scoped:
		standard = minf(standard,clampf(26.0-(pressure-200)*.025,19.0,26.0))
		hysteresis = 4.0
	# A surround can put an entire wave inside the usual full radius.
	# Keep the contact ring physical and the next ranks individually swept.
	# Use last tick's geometric count so changing tiers cannot oscillate it.
	if initial:
		_close_count = 0
		for slot in pop.pos.size():
			if pop.group[slot] and pop.pos[slot].distance_squared_to(eye)<cfg.full*cfg.full:
				_close_count += 1
	packed = _close_count>=(40 if packed else 64)
	pop.crowd_cells.clear()
	var full_margin := 4.0
	var immediate := 9.0
	var close_prey := PackedVector3Array()
	if packed:
		full = 5.0 if seated else float(cfg.reach)+.72
		full_margin = .30
		standard = full+.85
		hysteresis = .55
		immediate = full
		for actor in encounters.prey:
			if actor is Scavenger and actor.global_position.distance_squared_to(eye)<484:
				close_prey.append(actor.global_position)
	_close_count = 0
	var changes := 0
	var order: Array = []
	if pop.swarm and not _priority.is_empty() and not initial:
		order = _priority.keys()
		order.sort_custom(func(a,b): return _priority[a]<_priority[b])
	var first := _priority
	_priority = {}
	backlog = 0
	_lod_counts.fill(0)
	var visits := PackedInt32Array()
	if pop.swarm and pop.native_grid and pop.pos.size()>512 and not initial and not _view_changed and forced<0 and order.is_empty() and pop.native_grid.has_method(&"classify"):
		var observers := PackedVector3Array(other_regions)
		observers.append(eye)
		observers.append(projected)
		visits = pop.native_grid.classify(pop.pos,pop.group,pop.lod,pop.combat,observers,tick,pop.now,cfg.standard+12)
		_lod_counts[0] = visits[0]
	var count := visits.size()-1 if not visits.is_empty() else pop.pos.size()+order.size()
	for n in count:
		var i: int = order[n] if n<order.size() else n-order.size()
		if not visits.is_empty():
			i = visits[n+1]
		if n>=order.size() and not order.is_empty() and first.has(i):
			continue
		if not pop.group[i]:
			continue
		var p := pop.pos[i]
		var dist := p.distance_to(eye)
		for region in other_regions:
			dist = minf(dist,p.distance_to(region))
		if dist<cfg.full:
			_close_count += 1
		if not packed or seated:
			dist = minf(dist,p.distance_to(projected))
		if packed and dist<cfg.full:
			var key := Pop.crowd_cell(p)
			pop.crowd_cells[key] = int(pop.crowd_cells.get(key,0))+1
			for point in close_prey:
				if p.distance_squared_to(point)<6.0:
					dist = 0.0
					break
		if pop.lod[i] and (not is_instance_valid(proxies.get(i)) or proxies[i].is_queued_for_deletion()):
			proxies.erase(i)
			vertical.erase(i)
			encounters.cancel(i)
			pop.lod[i] = 0
		if dist<cfg.standard:
			_nearby += 1
		var prior := pop.lod[i]
		# Interleave distant classification only. Recheck nearby, pending
		# combat, rapid camera turns and zoom changes without this delay.
		if not initial and forced<0 and not _view_changed and not first.has(i) and prior<=1 and dist>cfg.standard+12 and (i+tick)%4 and pop.combat[i]<=pop.now:
			_lod_counts[prior] += 1
			continue
		var visible_now: bool = cam and cam.is_position_in_frustum(p+Vector3.UP)
		var tier := Pop.Detail.ABSTRACT
		if dist<full+(full_margin if prior==3 else 0) or (pop.combat[i]>pop.now and (dist<80 or prior>0)) or encounters.active.has(i) or encounters.grips.has(i):
			tier = Pop.Detail.FULL
		elif dist<standard+(hysteresis if prior>=2 else 0) or (visible_now and cam.fov<35 and dist<180):
			tier = Pop.Detail.STANDARD
		elif packed and visible_now and ((p+Vector3.UP*1.4).distance_squared_to(camera_eye)<2.25 or (scoped and dist<cfg.standard and _last_forward.dot((p+Vector3.UP-camera_eye).normalized())>.985)):
			# A third-person camera can be closer than the watched player.
			tier = Pop.Detail.STANDARD
		elif dist<cfg.simple+(14 if prior else 0) or (visible_now and (prior or dist<cam.far)):
			# Do not allocate through a mountain. Once in view keep the proxy
			# until it leaves the frustum, even when its importance falls.
			if prior or dist<cfg.simple or ((initial or (i+tick)%12==0) and encounters.clear(cam.global_position,p+Vector3.UP)):
				tier = Pop.Detail.SIMPLE
		if pop.swarm and not initial and forced<0:
			if tier<prior and pop.now<pop.swarm.grace[i]:
				tier = prior
			if first.has(i) and not prior and visible_now and first[i]<0 and not tier and encounters.clear(cam.global_position,p+Vector3.UP):
				tier = Pop.Detail.SIMPLE
		if OS.is_debug_build() and forced>=0:
			tier = forced
		# Keep articulated bodies for fallen, injured and sleeping members.
		var far: bool = tier==1 and not pop.injury[i] and not pop.impacts.has(i) and pop.fallen[i]<=pop.now and pop.groups[pop.group[i]].mode!=Pop.Mode.DORMANT
		var swap: bool = prior>0 and tier>0 and (proxies[i] is Distant)!=far
		if tier!=prior or swap:
			# Cheap incoming proxies can use the normal promotion allowance
			# even when the budget for constructing new skeletons is spent.
			var limit := int(cfg.promotions) if far and not prior and _crowded else change_limit
			if (not prior or not tier or swap) and changes>=limit and not initial and dist>immediate:
				if pop.swarm:
					_priority[i] = dist-(100000.0 if visible_now and not prior else 0.0)
				tier = prior
				backlog += 1
			else:
				if pop.swarm and tier>prior:
					pop.swarm.grace[i] = pop.now+pop.swarm.cfg.grace_s
				pop.lod[i] = tier
				if pop.swarm and initial and tier>0 and pop.vel[i].is_zero_approx() and pop.combat[i]<=pop.now:
					pop.steer_at[i] = pop.now+float(pop.variant[i]%maxi(1,roundi(PERIODS[tier]*60)))/60.0
				else:
					pop.steer_at[i] = minf(pop.steer_at[i],pop.now)
				if prior and (swap or not tier):
					park(proxies[i])
					changes += 1
				if tier and (not prior or swap):
					materialize(i,far)
					changes += 1
				converted += 1
		_lod_counts[tier] += 1
	_max_change = maxi(changes,_max_change)

func _decisions() -> void:
	var list := pop.groups.values()
	if list.is_empty():
		return
	var now := pop.now
	for n in mini(list.size(),maxi(1,ceili(list.size()/float(24 if overloaded else 15)))):
		_decide %= list.size()
		var g: Pop.Horde = list[_decide]
		_decide += 1
		pop.decay(g)
		encounters.see(g)
		if g.mode==Pop.Mode.DORMANT:
			continue
		if g.mode==Pop.Mode.MIGRATE and (not g.goal.is_finite() or g.center.distance_squared_to(g.goal)<16):
			if not _to_lure(g):
				habitat.migrate(g,pop.rng)
		if g.mode==Pop.Mode.SEARCH and g.center.distance_to(g.goal)<3:
			var near := _lure_at(g.center)
			if not near.is_empty():
				g.redirect(_around(near))
			else:
				g.redirect(g.last_seen+Vector3.RIGHT.rotated(Vector3.UP,pop.rng.randf()*TAU)*4)
		while g.cursor<g.route.size() and g.center.distance_squared_to(g.route[g.cursor])<6.25:
			g.cursor += 1
		if g.cursor>=g.route.size():
			g.route.clear()
			g.cursor = 0
		if not habitat.terrain and g.route.is_empty():
			routes.request(g,pop,raid.player.global_position)
		if now>=next_voice.get(-g.id,0.0):
			next_voice[-g.id] = now+pop.rng.randf_range(2.4,5.7)
			_chorus(g)

# ------------------------------------------------------------------ aircraft lures

## Marks a place a helicopter is settling, idling or hovering low. Repeated calls from the same
## spot keep one lure alive; nothing is spawned, only where existing hordes wander changes.
func lure(point: Vector3, seconds: float, radius: float, _loudness := 0.0) -> void:
	var air: Dictionary = cfg.get("aircraft", {})
	var merge := float(air.get("merge_m", 45.0))
	var until := pop.now+seconds if pop else seconds
	for l: Dictionary in lures:
		if (l.pos as Vector3).distance_to(point)<merge:
			l.until = maxf(float(l.until),until)
			return
	lures.append({"pos":point,"until":until,"radius":radius})
	while lures.size()>int(air.get("lures",8)):
		lures.pop_front()

## The live lure nearest `at` within `reach_m` metres, or within three of its own radii when
## no reach is given, or {}.
func _lure_at(at: Vector3, reach_m := -1.0) -> Dictionary:
	var best := {}
	var best_d := INF
	for l: Dictionary in lures:
		if float(l.until)<pop.now:
			continue
		var d := (l.pos as Vector3).distance_to(at)
		if d<(reach_m if reach_m>0.0 else float(l.radius)*3.0) and d<best_d:
			best = l
			best_d = d
	return best

func _around(l: Dictionary) -> Vector3:
	return (l.pos as Vector3)+Vector3.RIGHT.rotated(Vector3.UP,pop.rng.randf()*TAU)*pop.rng.randf_range(4.0,float(l.radius))

## A horde with nothing to chase looks for the nearest recent landing site before wandering on.
func _to_lure(g: Pop.Horde) -> bool:
	lures = lures.filter(func(l): return float(l.until)>=pop.now)
	if lures.is_empty():
		return false
	var air: Dictionary = cfg.get("aircraft",{})
	var near := _lure_at(g.center,float(air.get("lure_pull_m",1400.0)))
	if near.is_empty():
		return false
	if pop.rng.randf()>float(air.get("lure_chance",.8)):
		return false
	g.destination = -1
	g.redirect(_around(near))
	return true

func _physics_process(dt: float) -> void:
	if not _started or not raid.started or raid.finished or not raid.player:
		return
	if frozen and not step:
		return
	step = false
	var start := Time.get_ticks_usec()
	if not _spawns.is_empty():
		_spawn_slice()
	tick += 1
	pop.now += dt
	_mark = start
	encounters.begin_frame()
	pop.spatial_tick(tick,encounters.connected)
	if trace: _lap(0)
	if tick%12==1:
		encounters.checks += 1
	if tick%30==3:
		encounters.abstract_scavs()
	encounters.hear()
	if is_instance_valid(_water) or (tick%60==1 and _find_water()):
		_water_tick(dt)
	_decisions()
	routes.tick(pop,habitat,1 if overloaded else int(cfg.paths))
	if trace: _lap(1)
	_refresh_lod(false)
	if trace: _lap(2)
	var periods := BUSY_PERIODS if overloaded else PERIODS
	var pace: float = float(cfg.walk)*habitat.profile.pace
	var swarm := pop.swarm
	if swarm:
		swarm.due.clear()
		for slot in pop.pos.size():
			if pop.group[slot] and pop.steer_at[slot]<=pop.now:
				swarm.due.append(slot)
		swarm.update(pop,encounters.clear)
	for i in pop.pos.size():
		if not pop.group[i]:
			continue
		var tier := pop.lod[i]
		if tier==0 and pop.steer_at[i]>pop.now:
			continue
		var g: Pop.Horde = pop.groups[pop.group[i]]
		if pop.steer_at[i]<=pop.now:
			if trace: _lap(7)
			motion[tier] += 1
			var period: float = periods[tier]
			if packed and tier==Pop.Detail.SIMPLE and pop.pos[i].distance_squared_to(raid.player.global_position)<100:
				period = .1
			if tier==1 or tier==2:
				# A swept interval must cover a whole number of steps or
				# interpolation ends early and reduces walking speed.
				period = maxf(dt,roundf(period/dt)*dt)
			if swarm and tier==Pop.Detail.ABSTRACT:
				period = 1.0+.001*(pop.variant[i]%280)
			pop.steer_at[i] = pop.now+period-.0001
			var point := routes.waypoint(pop,habitat,g,i,encounters)
			pop.steer(i,point,period,pace,cfg.run)
			if tier==0:
				pop.pos[i] = _sweep(i,period,g)
			elif tier<3:
				# Sweep once per steering interval. Keep the hit zones and
				# visible body together at every intermediate physics step.
				var proxy = proxies[i]
				proxy.destination = _sweep(i,period,g)
				proxy.remaining = period if proxy.destination!=pop.pos[i] else 0.0
			if trace: _lap(3)
		if tier==0:
			continue
		if proxies[i] is Distant:
			proxies[i].refresh(pop,dt)
			if trace: _lap(4)
			continue
		var body: Body = proxies[i]
		if tier==3 or not swarm or body.anim_time+dt>=.08:
			body.awareness = swarm.confidence(i,pop.now) if swarm else g.confidence
			var target_id: int = (swarm.source[i] if body.awareness>0 and swarm.tracking[i]>pop.now else 0) if swarm else g.target
			body.last_known = (swarm.cue[i] if body.awareness>0 else Vector3.INF) if swarm else g.last_seen
			body.target = instance_from_id(target_id) as Node3D if target_id>0 and is_instance_id_valid(target_id) else null
			body.state = Infected.S.REST if g.mode==Pop.Mode.DORMANT and body.awareness<=0 else (Infected.S.CHASE if target_id else (Infected.S.INVESTIGATE if body.awareness>0 else Infected.S.PATROL))
		if pop.stun[i]>pop.now:
			body.state = Infected.S.STAGGER
		if tier==3:
			if encounters.defending or encounters.players.size()>1 or pop.pos[i].distance_squared_to(raid.player.global_position)<25 or encounters.active.has(i) or encounters.grips.has(i) or raid.scavengers.size()>0:
				encounters.fight(i,body)
			if not pop.group[i]:
				continue
			_near_sound(body,i)
		if trace: _lap(7)
		body.walk(pop,dt,tier==3)
		if trace: _lap(5)
		body.pose(pop,dt)
		if trace: _lap(6)
		if OS.is_debug_build() and raid.debug_ai:
			body.debug_label.visible = true
			body.debug_label.text = "#%s / %s [%s] L%d %s\n%.1fm %d clusters %d hp"%[i,g.id,g.members.size(),tier,Infected.STATE_NAMES[body.state],g.extent,g.clusters.size(),int(pop.hp[i])]
		elif body.debug_label.visible:
			body.debug_label.hide()
	encounters.finish_frame()
	_corpses()
	if trace:
		_lap(7)
		traced_start = start
		traced_end = _mark
	var cost := float(Time.get_ticks_usec()-start)
	if durations.size()<2048:
		durations.append(cost)
	else:
		durations[tick%2048] = cost
	mean += (cost-mean)/tick
	high = maxf(high,cost)
	smoothed = lerpf(smoothed,cost,.06)
	overloaded = smoothed>float(cfg.budget_us)*(.82 if overloaded else 1.0)

func _lap(phase: int) -> void:
	var now := Time.get_ticks_usec()
	phases[phase] += now-_mark
	_mark = now

func _find_water() -> bool:
	_water = get_tree().get_first_node_in_group(WaterBody.GROUP)
	return _water!=null

## Stagger water sampling across half a second. Use the same breath and
## drowning constants as the survivor without running a player condition.
func _water_tick(dt: float) -> void:
	var step_s := 30*dt
	for i in range(tick%30,pop.pos.size(),30):
		if not pop.group[i]:
			continue
		var height := .39 if pop.injury[i]&12 or pop.fallen[i]>pop.now else 1.59
		var air: float = oxygen.get(i,100.0)
		if WaterBody.submersion(get_tree(),pop.pos[i])<height:
			if air<100:
				oxygen[i] = minf(100,air+PlayerCondition.OXYGEN_RECOVER*step_s)
			continue
		oxygen[i] = maxf(0,air-100.0/PlayerCondition.BREATH_S*step_s)
		if oxygen[i]<=0:
			var harm := DamageInfo.new()
			harm.kind = DamageInfo.Kind.ENVIRONMENT
			harm.amount = PlayerCondition.DROWN_DPS*step_s
			harm.zone = "head"
			hurt(i,harm)

func _sweep(i: int, dt: float, g: Pop.Horde) -> Vector3:
	var old := pop.pos[i]
	if pop.vel[i].length_squared()<.001:
		return old
	if pop.swarm and dt*pop.vel[i].length()>.65:
		# A remote burst must not step over gaps or climb a full floor.
		var parts := ceili(dt*pop.vel[i].length()/.65)
		var result := old
		for part in parts:
			pop.pos[i] = result
			var next := _sweep_segment(i,dt/parts,g)
			if next==result:
				break
			result = next
		pop.pos[i] = old
		return result
	return _sweep_segment(i,dt,g)

func _sweep_segment(i: int, dt: float, g: Pop.Horde) -> Vector3:
	var old := pop.pos[i]
	movement_sweeps += 1
	var candidate := old+pop.vel[i]*dt
	var lift := Vector3.UP*.78
	if not encounters.clear(old+lift,candidate+lift+pop.vel[i].normalized()*.27):
		if pop.swarm:
			pop.swarm.obstacle(i,old)
			routes.invalidate(g)
		pop.vel[i] = pop.vel[i].rotated(Vector3.UP,1.3 if i%2 else -1.3)*.45
		if not g.route.is_empty() and pop.now>g.retry:
			g.route.clear()
			g.generation += 1
			g.retry = pop.now+.35
		return old
	if habitat.terrain:
		candidate = habitat.snap(candidate)
		if pop.swarm and candidate.is_finite() and (habitat.terrain.slope_at(candidate.x,candidate.z)>.7 or habitat.terrain.feature_at(candidate.x,candidate.z).y>.6):
			pop.swarm.obstacle(i,old)
			return old
	else:
		_ground_query.from = candidate+Vector3.UP*.54
		_ground_query.to = candidate-Vector3.UP*.85
		var ground := raid.get_world_3d().direct_space_state.intersect_ray(_ground_query)
		if ground.is_empty() or ground.normal.y<.66:
			if pop.swarm:
				pop.swarm.obstacle(i,old)
			pop.vel[i] = Vector3.ZERO
			return old
		candidate.y = ground.position.y
	if candidate.is_finite() and absf(candidate.y-old.y)<(.54 if pop.swarm else maxf(.54,dt)):
		if pop.swarm:
			if not habitat.terrain and (routes.indexed or dt>.3 or pop.swarm.stuck[i] or absf(candidate.y-old.y)>.15):
				var valid: bool
				if routes.indexed:
					valid = pop.native_grid.walkable(candidate,.35)
				else:
					var snapped := habitat.snap(candidate)
					valid = snapped.is_finite() and snapped.distance_squared_to(candidate)<=.12
				if not valid:
					pop.swarm.obstacle(i,old)
					return old
			pop.swarm.traversed(pop,i,old)
		return candidate
	if pop.swarm:
		pop.swarm.obstacle(i,old)
	return old

func interrupt(i: int, force: float) -> void:
	encounters.cancel(i)
	pop.combat[i] = pop.now+4
	pop.stun[i] = pop.now+.38
	pop.vel[i] = Vector3.ZERO
	if proxies.has(i):
		proxies[i].remaining = 0.0
	if force>=cfg.fall:
		pop.fallen[i] = pop.now+2.7
		pop.stun[i] = pop.now+.9

func hurt(i: int, info: DamageInfo, multiplier := 1.0, limb := 0) -> bool:
	if not pop.group[i]:
		return false
	var damage := info.amount*multiplier
	if info.kind!=DamageInfo.Kind.ENVIRONMENT:
		damage = PlayerCondition.absorb_vest(pop.armor.get(i),info,damage)
	pop.hp[i] -= damage
	if info.source==raid.player:
		raid.stats.damage_dealt += damage
	if limb and damage>=cfg.disable:
		pop.injury[i] |= limb
		if damage>=cfg.sever:
			pop.severed[i] |= limb
	if proxies.get(i) is Distant:
		park(proxies[i])
		pop.lod[i] = Pop.Detail.STANDARD
		materialize(i)
	var body: Body = proxies.get(i)
	if body:
		body.hp = pop.hp[i]
		body.update_injury(pop)
		body._flinch_from(info,info.zone,damage)
	if pop.hp[i]<=0:
		casualty(i,info)
		return true
	pop.combat[i] = pop.now+4
	if damage>=cfg.disable:
		interrupt(i,damage)
	if info.source is Node3D and raid.is_valid_combatant(info.source) and not info.source is Infected:
		var horde: Pop.Horde = pop.groups[pop.group[i]]
		if not info.source.is_in_group("wildlife"):
			pop.signal_at(horde,info.source.global_position,1.0,info.source.get_instance_id(),i)
		elif not horde.target:
			pop.signal_at(horde,info.source.global_position,.5,0,i)
	return false

func casualty(i: int, info: DamageInfo) -> void:
	if not pop.kill(i,cfg.corpse):
		return
	encounters.cancel(i)
	if proxies.get(i) is Distant:
		park(proxies[i])
	var body: Body = proxies.get(i)
	if not body and info.source!=raid.player and raid.field_distance(pop.pos[i])>cfg.simple:
		encounters.emit_at(pop.pos[i],16,"corpse",null)
		return
	_present_death(i,info,body)
	if info.source==raid.player or (pop.swarm and info.source is Player and info.source in raid.squad()):
		raid.on_infected_killed(proxies[i],info)
	sound("infected_death",pop.pos[i],-3,35)
	encounters.emit_at(pop.pos[i],16,"corpse",null)

func _present_death(i: int, info: DamageInfo, body: Body, historical := false) -> void:
	if not body:
		body = materialize(i)
	var choices: Array = loot[pop.outfit[i]]
	var item := String(choices[pop.variant[i]%choices.size()]) if pop.variant[i]%5<=1 else ""
	body.fall(info,not historical and ragdolls<cfg.ragdolls and pop.lod[i]==3,item,historical)
	if body.ragdoll:
		ragdolls += 1

func _corpses() -> void:
	for i in pop.corpses.keys():
		var body = proxies.get(i)
		if not is_instance_valid(body):
			proxies.erase(i)
			if pop.now>=pop.corpses[i]:
				pop.corpses.erase(i)
			elif raid.field_distance(pop.pos[i])<=cfg.simple:
				_present_death(i,null,null,true)
			continue
		if not body.settled and pop.now>=body.settle_at:
			if body.ragdoll:
				ragdolls -= 1
			body.settle()
		if pop.now>=pop.corpses[i]:
			park(body)
			pop.corpses.erase(i)

func sound(cue: String, point: Vector3, db: float, radius: float) -> void:
	var ear := raid.player.global_position+Vector3.UP
	if ear.distance_to(point)>radius*Sfx.hearing:
		return
	for voice in voices:
		if voice.playing:
			continue
		voice.stream = Sfx.stream(cue)
		if not voice.stream:
			return
		voice.global_position = point
		voice.pitch_scale = randf_range(.76,1.04)
		voice.volume_db = db+Sfx.gain_db(cue)-(0 if encounters.clear(ear,point) else 11)
		voice.max_distance = radius*Sfx.hearing
		voice.unit_size = 5.0*Sfx.hearing
		voice.play()
		return

func vocal(i: int, alert: bool) -> void:
	if is_instance_valid(proxies.get(i)):
		proxies[i]._last_vocal = Time.get_ticks_msec()*.001
	sound("runner_shriek" if alert else "runner_breath",pop.pos[i]+Vector3.UP*1.4,4 if alert else -7,70 if alert else 26)

func _near_sound(body: Body, i: int) -> void:
	if body.state==Infected.S.REST:
		return
	if pop.now>=next_voice.get(i,0.0):
		next_voice[i] = pop.now+randf_range(3,8)
		vocal(i,false)
	if pop.vel[i].length_squared()>.3 and pop.now>=next_step.get(i,0.0):
		next_step[i] = pop.now+randf_range(.55,.8)/maxf(1,pop.vel[i].length()*.68)
		sound("step_grass" if habitat.terrain else "step_concrete",pop.pos[i],-11,20)

func _chorus(g: Pop.Horde) -> void:
	if g.members.size()<5 or g.mode==Pop.Mode.DORMANT:
		return
	var radius := minf(220,34+sqrt(g.members.size())*15)
	var volume := minf(3,-14+log(g.members.size())*3)
	for sub: Array in g.clusters.values():
		var point := pop.pos[sub[0]]
		if sub.size()>=3 and raid.player.global_position.distance_to(point)>15:
			sound("runner_breath",point+Vector3.UP,volume,radius)
			sound("step_grass",point,volume-3,radius*.75)

func metrics() -> Dictionary:
	var times := durations.duplicate()
	times.sort()
	var p95 := 0.0 if times.is_empty() else times[floori((times.size()-1)*.95)]
	return {
		"ehis": pop.swarm!=null,
		"neighbor_scans": pop.swarm.scans if pop.swarm else 0,
		"peak_per_slot": pop.swarm.peak_scan if pop.swarm else 0,
		"relay_count": pop.swarm.relays if pop.swarm else 0,
		"blocked": pop.swarm.blocked if pop.swarm else 0,
		"social_skipped": pop.swarm.budget_hits if pop.swarm else 0,
		"event_depth": encounters.events.size(),
		"event_expired": encounters.expired,
		"event_dropped": encounters.dropped,
		"paths_cached": routes.hits,
		"worker_us": routes.worker_us,
		"surface_us": routes.surface_us,
		"surface_index": routes.indexed,
		"pose_hits": pose_hits,
		"p95_us": p95,
		"steers": Array(motion),
		"rejected_regions": habitat.rejected,
		"requested": habitat.requested,
		"rare": habitat.rare,
		"initial": pop.id.size(),
		"dead": pop.dead,
		"groups": pop.groups.size(),
		"lures": lures.filter(func(l): return float(l.until)>=pop.now).size(),
		"lod": _lod_counts,
		"bodies": proxies.size(),
		"pool": pool.size()+far_pool.size(),
		"misses": misses,
		"paths": routes.done,
		"pending": routes.pending.size()+routes.active.size(),
		"latency": routes.delay/maxi(1,routes.done),
		"stale": routes.stale,
		"voices": voices.filter(func(v):return v.playing).size(),
		"ragdolls": ragdolls,
		"grid": pop.grid_size,
		"native_grid": pop.native_grid!=null,
		"sweeps": movement_sweeps,
		"rays": encounters.rays,
		"tick": tick,
		"mean_us": mean,
		"max_us": high,
		"recent_us": smoothed,
		"budget": cfg.budget_us,
		"backlog": backlog,
		"changes": converted,
		"peak_changes": _max_change,
		"merges": pop.merges,
		"splits": pop.splits,
		"conserved": pop.conserved(),
	}

extends Node3D
## Owns encounter identities for exactly one Raid. Distant sites have no
## bodies or listeners. A kill stays in the record even after remains expire.
const Habitat := preload("res://scripts/wildlife/habitat.gd")
const Animal := preload("res://scripts/wildlife/animal.gd")
var raid: Raid
var groups: Array
var animals: Array[Animal] = []
var remains: Array[Animal] = []
var leaders := {}
var active := {}
var seen := {}
var seen_groups := {}
var voices := []
var limits: Dictionary
var survey_at := 0.
var routes_left := 0
var decisions := 0
var paths := 0
var rejected := 0
var tick_us := 0
var peak_us := 0
var cursor := 0
var water := []
var _shape := PhysicsShapeQueryParameters3D.new()
var _spatial := {}
var _refresh := 0.
var _models := {}

func begin(owner_raid: Raid) -> void:
	name = "Wildlife"
	raid = owner_raid
	limits = Habitat.cfg.limits
	groups = Habitat.plan(raid)
	# Resolve the few skins actually rolled for this deployment while the
	# insertion screen is still up. Keep them resident across retirement.
	if DisplayServer.get_name() != "headless":
		for pack in groups:
			var key: String = pack.members[0].species
			if not _models.has(key):
				_models[key] = load("res://assets/wildlife/%s.glb" % Habitat.cfg.species[key].model)
	water = get_tree().get_nodes_in_group(WaterBody.GROUP)
	var clearance := CapsuleShape3D.new()
	clearance.radius = .46
	clearance.height = 1.6
	_shape.shape = clearance
	_shape.collision_mask = 71

func _physics_process(dt: float) -> void:
	if not raid or raid.finished or not is_instance_valid(raid.player):
		return
	var start := Time.get_ticks_usec()
	var crowded: bool = raid.drifters != null and raid.drifters.overloaded
	routes_left = 1 if crowded else 2
	survey_at -= dt
	if survey_at<=0:
		survey_at = .36
		_survey()
	if not animals.is_empty():
		_simulate(dt,crowded)
	for body in remains.duplicate():
		if body.remaining < -limits.remains_s or (remains.size()>limits.corpses and body.distance>12.):
			remains.erase(body)
			body.queue_free()
		elif body.remaining> -1.5:
			body.step(dt,0.)
		else:
			body.remaining -= dt
	tick_us = Time.get_ticks_usec()-start
	peak_us = maxi(peak_us,tick_us)

func _survey() -> void:
	var eye := raid.player.global_position
	leaders.clear()
	for body in remains:
		body.distance = eye.distance_to(body.global_position)
	for a in animals.duplicate():
		a.distance = eye.distance_to(a.global_position)
		a.set_in_range(a.distance < limits.show_m)
		if a.dead:
			animals.erase(a)
			active.erase(a.record.id)
			remains.append(a)
		elif a.distance>limits.sleep_m:
			a.record.position = a.global_position
			a.record.yaw = a.rotation.y
			a.record.signalled = a.signalled
			a.record.sleep_at = raid.elapsed
			animals.erase(a)
			active.erase(a.record.id)
			a.queue_free()
		elif not leaders.has(a.record.group):
			leaders[a.record.group] = a
	# Find one nearby group per poll. Skip occupied, invalid and tombstoned
	# slots. View-distance fade completes before the retirement boundary.
	var probes := 4
	for pack in groups:
		var delta: Vector3 = pack.center-eye
		delta.y = 0
		if delta.length()>limits.wake_m+45. or animals.size()>=limits.awake:
			continue
		var added := false
		for rec in pack.members:
			if rec.get("dead",false) or active.has(rec.id) or rec.get("retry_at",0.)>raid.elapsed:
				continue
			var center: Vector3 = rec.get("position",pack.center)
			var offset := center-eye
			offset.y = 0
			if offset.length()>limits.wake_m or offset.length()<limits.safe_m:
				continue
			if probes<=0:
				return
			probes -= 1
			var p := _place(rec,center)
			if not p.is_finite():
				rec.retry_at = raid.elapsed+6.
				rejected += 1
				continue
			# Test the final position, including any saved on retirement. Delay
			# entry into the camera's field until the observer looks away.
			var camera := get_viewport().get_camera_3d()
			if raid.elapsed>1. and camera and eye.distance_to(p)<limits.show_m and camera.is_position_in_frustum(p+Vector3.UP*.7):
				rec.retry_at = raid.elapsed+1.
				continue
			_spawn(rec,p)
			added = true
			if animals.size()>=limits.awake:
				break
		if added:
			break

func _spawn(rec: Dictionary, p: Vector3) -> Animal:
	var a := Animal.new()
	add_child(a)
	a.setup(raid,rec,p)
	a.distance = raid.field_distance(p)
	a.set_in_range(a.distance < limits.show_m)
	var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.45,p-Vector3.UP*.45,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.normal.y>.8:
		a.floor_up = a.basis.inverse()*hit.normal
		if a.pelt:
			a.pelt.quaternion = Quaternion(Vector3.UP,a.floor_up)
	animals.append(a)
	active[rec.id] = a
	if not leaders.has(rec.group):
		leaders[rec.group] = a
	return a

func _valid(p: Vector3, placement := false) -> bool:
	var xz := Vector2(p.x,p.z)
	if not raid.zone.bounds.grow(-3.).has_point(xz):
		return false
	if raid.zone.play_limit and not Geometry2D.is_point_in_polygon(xz,raid.zone.play_limit.edge):
		return false
	if raid.zone is ZoneEverglades and p.y<ZoneEverglades.WATER_LEVEL+.05:
		return false
	for w: WaterBody in water:
		if w.level_at(p)>p.y+.08:
			return false
	if raid.routes.terrain:
		var cover := raid.routes.terrain.feature_at(p.x,p.z)
		if cover.y>.45 or (placement and (cover.x>.4 or raid.routes.terrain.plot_at(xz))):
			return false
	if placement:
		if raid.thermal.innermost(p+Vector3.UP) != null:
			return false
		for ins in raid.zone.insertions:
			if p.distance_to(ins.pos)<limits.safe_m:
				return false
		for exit in raid.zone.extractions:
			if p.distance_to(exit.zone_pos())<24.:
				return false
		for lot in raid.zone.map_data.buildings:
			if lot.rect.grow(2.).has_point(xz):
				return false
	return true

func _ground(point: Vector3, placement: bool) -> Vector3:
	var vertical := 1. if not placement else 2.5
	if placement:
		if raid.zone is ZoneWoodlands or raid.conditions.zone=="whiteout":
			point.y = raid.zone.terrain.height_at(point.x,point.z)
		elif raid.conditions.zone=="badlands":
			vertical = 175.
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*vertical,point-Vector3.UP*vertical,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y<.84:
		return Vector3.INF
	var p: Vector3 = hit.position
	if placement:
		if raid.conditions.zone=="everglades" and p.y>.85:
			return Vector3.INF
		if (raid.zone is ZoneWoodlands or raid.conditions.zone=="whiteout") and absf(p.y-point.y)>.45:
			return Vector3.INF
	return p if _valid(p,placement) else Vector3.INF

func _place(rec: Dictionary, center: Vector3) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rec.id)
	var returning := rec.has("position")
	for attempt in (1 if returning else 7):
		var candidate := center
		if not returning:
			candidate += Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(1.,9.)
		var p := _ground(candidate,true)
		if not p.is_finite() or raid.field_distance(p)<limits.safe_m:
			continue
		if animals.any(func(a): return a.global_position.distance_to(p)<2.):
			continue
		_shape.transform = Transform3D(Basis(),p+Vector3.UP*1.0)
		if not get_world_3d().direct_space_state.intersect_shape(_shape,1).is_empty():
			continue
		if not raid.routes.terrain:
			var snap := raid.routes.closest(get_world_3d().navigation_map,p)
			if snap.distance_to(p)>.95:
				continue
		return p+Vector3.UP*.003
	return Vector3.INF

func can_route() -> bool:
	if routes_left<=0:
		return false
	routes_left -= 1
	return true

func path(a: Animal, destination: Vector3) -> PackedVector3Array:
	var goal := a.home+(destination-a.home).limit_length(a.profile.territory)
	var from := a.global_position
	paths += 1
	var points := raid.routes.path(get_world_3d().navigation_map,from,goal)
	var result := PackedVector3Array()
	# Probe the next short segment only. Don't let a partial route or
	# disconnected island send a rush across a flooded channel.
	for point in points:
		if from.distance_to(point)<.52:
			continue
		var next := from+(point-from).limit_length(4.)
		if not _valid(next) or absf(next.y-from.y)>2.4:
			break
		result.append(next)
		from = next
		if result.size()>=4 or next.distance_to(point)>.01:
			break
	return result

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/45.),floori(p.z/45.))

func _index() -> void:
	_spatial.clear()
	var area := AABB(animals[0].global_position,Vector3.ZERO)
	for a in animals:
		area = area.expand(a.global_position)
	# A 3x3 cell query can only touch points within two cell widths.
	area = area.grow(90.)
	for list in [raid.field_squad(),raid.scavengers,raid.infected,animals]:
		for actor in list:
			if not is_instance_valid(actor) or not actor.is_inside_tree():
				continue
			var point: Vector3 = actor.global_position
			if not area.has_point(point):
				continue
			var cell := _cell(point)
			if not _spatial.has(cell):
				_spatial[cell] = []
			_spatial[cell].append(actor)

func _neighbors(a: Animal) -> Array:
	var near := []
	var cell := _cell(a.global_position)
	for x in range(-1,2):
		for y in range(-1,2):
			near.append_array(_spatial.get(cell+Vector2i(x,y),[]))
	return near

func _simulate(dt: float, crowded: bool) -> void:
	var weather := raid.thermal.state
	var wet := maxf(weather.rain,weather.snow)
	var dim := weather.hour<6. or weather.hour>19.
	var sight := (1.-wet*.35)*(.74 if raid.conditions.weather=="fog" else 1.)*(.78 if dim else 1.)
	var hearing := clampf(1.-wet*.25-weather.wind*.018,.52,1.)
	_refresh -= dt
	var quota := 1 if crowded else 2
	for i in animals.size():
		var a := animals[(i+cursor)%animals.size()]
		a.next_check -= dt
		if a.next_check<=0. and not a.dead and quota>0:
			quota -= 1
			decisions += 1
			a.next_check = .13 if a.distance<35 else .33 if a.distance<70 else .85
			if a.can_think():
				if _refresh<=0:
					_refresh = .32
					_index()
				a.think(_neighbors(a),sight,hearing,leaders.get(a.record.group))
			if a.distance<limits.encounter_m and not seen.has(a.record.id) and a._clear(a.eye_pos(),raid.player.eye_pos()):
				seen[a.record.id] = a.stage
				seen_groups[a.record.group] = maxi(a.stage,seen_groups.get(a.record.group,0))
		a.step(dt,wet)
	cursor = (cursor+1)%animals.size()

func footfall(a: Animal) -> void:
	var env := DPMEnv.new(a,null)
	var cue := "step_"+str(DPMSurfaceLibrary.shared().lookup(env.surface_id(a.global_position)).sound)
	if raid.conditions.zone=="whiteout":
		cue = "wo_step_dry"
	vocal(a,cue,18.,-17.)
	if a.next_voice<=0 and a.action in ["flee","rush","circle"]:
		vocal(a,a.profile.call+"_breath",16.,-1.)
		a.next_voice = 2.6

func vocal(a: Animal, cue: String, reach: float, gain: float) -> void:
	if a.distance>reach*Sfx.hearing or not Sfx.has_cue(cue):
		return
	voices = voices.filter(is_instance_valid)
	if voices.size()>=limits.voices:
		if gain<0.:
			return
		voices.pop_front().queue_free()
	var blocked := not a._clear(a.eye_pos(),raid.player.eye_pos())
	var volume := gain - (10. if blocked else 0.) - raid.thermal.state.wind*.18
	var voice := Sfx.play_at(cue,a.eye_pos(),volume,reach,.035)
	if voice:
		voice.pitch_scale *= a.variant.pitch
		voices.append(voice)

func metrics() -> Dictionary:
	var ordinary := 0
	for a in animals:
		if a.stage==0:
			ordinary += 1
	return {"active":animals.size(),"ordinary":ordinary,"remains":remains.size(),"rejected":rejected,
		"encounters":seen.size(),"groups":seen_groups.size(),"seen_ordinary":seen.values().count(0),
		"ordinary_groups":seen_groups.values().count(0),"checks":decisions,"paths":paths,"last_us":tick_us,"peak_us":peak_us}

extends RefCounted
## Single path owner. Ordinary routes include walkable shared links. The
## one-way hoist gate requires an explicit commitment and clear landing.
var path := PackedVector3Array()
var index := 0
var goal := Vector3.INF
var shelter := Vector3.INF
var building: Node3D
var failures := 0
var queries := 0
var query_usec := 0
var dropping := false
var climbing := false
var vault := false
var _climb_goal := Vector3.INF
var _climb_retry := .0
var _climb_t := .0
var landing := 0.0
var _retry := 0.0
var _stall := 0.0
var _progress := Vector3.INF
var _drop_time := 0.0
var _drop_to := Vector3.INF
var _from_gate := false
var _drop_retry := 0.0
var _skip := {}
var _indoors := 0.0
var _screen := .0
var _limits := DPMConfig.new()
var _env: DPMEnv

func _path(u: Scavenger, to: Vector3) -> PackedVector3Array:
	queries += 1
	var t := Time.get_ticks_usec()
	var points := u.raid_ref.routes.path(u.get_world_3d().navigation_map,u.global_position,to)
	query_usec += Time.get_ticks_usec()-t
	return points

func _usable(points: PackedVector3Array, at: Vector3) -> bool:
	return not points.is_empty() and points[-1].distance_to(at)<.94

func seek_shelter(u: Scavenger) -> void:
	if shelter!=Vector3.INF or _retry>0:
		return
	var best := INF
	var block: Node3D
	var raid := u.raid_ref
	var zone = raid.zone
	for site in zone.survey.catalogue.values():
		if site.level!="" or site.decks[0].rooms.is_empty() or _skip.get(site.code,0)>raid.elapsed:
			continue
		var d := u.global_position.distance_squared_to(site.global_position)
		if d<best:
			block = site
			best = d
	if not block:
		_retry = .8
		return
	# Shared floor programmes leave a central through-hall between the
	# two external portals. Only accept a nav point inside the shell.
	var map := u.get_world_3d().navigation_map
	var inside: Rect2 = block.footprint.grow(-1.25)
	for z in [0.0,-.23,.23]:
		var point := raid.routes.closest(map,block.to_global(Vector3(0,0,z*inside.size.y)))
		var local := block.to_local(point)
		if absf(local.y)>.5 or not inside.has_point(Vector2(local.x,local.z)):
			continue
		var points := _path(u,point)
		if _usable(points,point):
			shelter = point
			building = block
			_indoors = 0
			# Already computed a complete ordinary path. Keep it unless
			# the gate supplies a valid shortcut.
			if not _gate(u,point):
				reset()
				goal = point
				path = points
				index = 1 if path.size()>1 else 0
			return
	_skip[block.code] = raid.elapsed+20
	_retry = .3

func abandon(u: Scavenger, failed := false) -> void:
	if building and failed:
		_skip[building.code] = u.raid_ref.elapsed+25
	building = null
	shelter = Vector3.INF
	_indoors = 0
	reset()

func hidden(u, dt: float) -> bool:
	if not building or not u.is_on_floor() or u.global_position.distance_to(shelter)>1.25:
		_indoors = 0
		return false
	var p: Vector3 = building.to_local(u.global_position)
	if absf(p.y)>.45 or not building.footprint.grow(-1.0).has_point(Vector2(p.x,p.z)):
		_indoors = 0
		return false
	_screen -= dt
	if _screen<=0 or _indoors+dt>=1.5:
		_screen = .18
		if u.senses.observed(u):
			_indoors = 0
			return false
	_indoors += dt
	return _indoors>=1.5

func reset() -> void:
	goal = Vector3.INF
	path.clear()
	index = 0
	_stall = 0
	_progress = Vector3.INF
	_from_gate = false
	failures = 0

func tick(dt: float) -> void:
	_climb_retry = maxf(0,_climb_retry-dt)
	_retry = maxf(0,_retry-dt)
	_drop_retry = maxf(0,_drop_retry-dt)
	landing = maxf(0,landing-dt)

func _gate(u, destination: Vector3) -> bool:
	if _drop_retry>0 or u.frame.mobility<.4 or u.frame.power<.3:
		return false
	var link: NavigationLink3D = u.raid_ref.zone.observatory.drop
	var from := link.get_global_start_position()
	if not link.enabled or absf(u.global_position.y-from.y)>.5 or u.global_position.distance_to(from)>7:
		return false
	_drop_to = link.get_global_end_position()
	if _drop_to.distance_to(destination)+.75>=from.distance_to(destination):
		return false
	var check := PhysicsRayQueryParameters3D.create(_drop_to+Vector3.UP*2,_drop_to-Vector3.UP,65)
	var hit: Dictionary = u.get_world_3d().direct_space_state.intersect_ray(check)
	if hit.is_empty() or hit.normal.y < .75 or hit.position.distance_to(_drop_to)>.48:
		return false
	return u.line_of_sight(from+Vector3.UP*1.1,Vector3(_drop_to.x,from.y+1.1,_drop_to.z))

func move(u, destination: Vector3, dt: float, speed: float) -> bool:
	if destination==Vector3.INF or _retry>0:
		return false
	if destination.distance_to(u.global_position)<.72:
		reset()
		return true
	if goal.distance_to(destination)>.8:
		reset()
		goal = destination
	if u._door_pause>0:
		u._door_pause -= dt
		return false
	if path.is_empty():
		_from_gate = _gate(u,destination)
		var end: Vector3 = u.raid_ref.zone.observatory.drop.get_global_start_position() if _from_gate else destination
		path = _path(u,end)
		index = 1 if path.size()>1 else 0
		if not _usable(path,end):
			_failed(u)
			return false
		if _from_gate and not _usable(_path_from_gate(u,destination),destination):
			_from_gate = false
			_drop_retry = 8
			path.clear()
			return false
	while index<path.size() and path[index].distance_to(u.global_position)<.55:
		index += 1
	if index>=path.size():
		if _from_gate and u.is_on_floor() and _gate(u,destination):
			dropping = true
			_drop_time = 0
			_drop_retry = 12
			reset()
		elif u.global_position.distance_to(destination)<1.05:
			reset()
			return true
		else:
			_failed(u)
		return false
	if _progress.distance_to(u.global_position)>.36:
		_progress = u.global_position
		_stall = 0
	_stall += dt
	if _stall>1.7:
		_failed(u)
		return false
	var dir: Vector3 = path[index]-u.global_position
	dir.y = 0
	u._facing = atan2(-dir.x,-dir.z)
	dir = dir.normalized()*speed
	u.velocity.x = dir.x
	u.velocity.z = dir.z
	u._handle_doors(dt)
	return false

func _path_from_gate(u: Scavenger, end: Vector3) -> PackedVector3Array:
	var t := Time.get_ticks_usec()
	var result := u.raid_ref.routes.path(u.get_world_3d().navigation_map,_drop_to,end)
	query_usec += Time.get_ticks_usec()-t
	queries += 1
	return result

func _failed(u) -> void:
	_stall = 0
	_retry = .55
	path.clear()
	failures += 1
	if _from_gate:
		_drop_retry = 8
	if failures>=2:
		var missed := goal
		reset()
		u.alternate(missed)

# Reuse DPM's ledge, top clearance and far-side capsule probes for a
# blocked route. A clear nav point must exist beyond a narrow obstacle.
func _ledge(u, dir: Vector3) -> void:
	if _climb_retry>0 or _stall<.32 or u.frame.power<.35 or u.frame.arms<.3:
		return
	_climb_retry = 4
	var reach: float = lerpf(.7,_limits.mantle_max,u.frame.mobility*u.frame.power)
	if not _env.find_ledge(u.global_position,dir,reach):
		return
	var land := _env.ledge_land
	var nav: Vector3 = u.raid_ref.routes.closest(u.get_world_3d().navigation_map,land)
	if Vector2(land.x-nav.x,land.z-nav.z).length()>.52 or absf(nav.y-land.y)>reach:
		return
	if nav.distance_to(goal)>=u.global_position.distance_to(goal):
		return
	climbing = true
	vault = _env.ledge_vault
	_climb_t = 0
	_climb_goal = land

func _climb(u, dt: float) -> void:
	_climb_t += dt
	u.velocity = Vector3.ZERO
	var delta: Vector3 = _climb_goal-u.global_position
	var rising := delta.y>.01
	var motion := Vector3.UP*delta.y if rising else Vector3(delta.x,0,delta.z)
	var speed := _limits.rise_speed if rising else _limits.cross_speed
	if motion.length()<.012 or _climb_t>1.7:
		climbing = false
		landing = .22
		path.clear()
		return
	var hit: KinematicCollision3D = u.move_and_collide(motion.limit_length(dt*speed))
	if hit and hit.get_travel().length()<.002:
		climbing = false
		_failed(u)

func integrate(u, dt: float) -> void:
	if climbing:
		_climb(u,dt)
		return
	if dropping:
		_drop_time += dt
		var dir: Vector3 = _drop_to-u.global_position
		dir.y = 0
		var speed := minf(dir.length()*5.0,3.8)
		u.velocity.x = dir.normalized().x*speed
		u.velocity.z = dir.normalized().z*speed
		u._facing = atan2(-dir.x,-dir.z)
		if _drop_time<=dt:
			u.velocity.y = 2.65
		if _drop_time>1.6 or u.is_on_wall():
			dropping = false
	var airborne: bool = not u.is_on_floor()
	if airborne:
		u.velocity.y -= 9.8*dt
	elif not dropping:
		u.velocity.y = -.5
	var impact: float = -u.velocity.y
	var motion := Vector3(u.velocity.x,0,u.velocity.z)
	u.move_and_slide()
	if not dropping and not airborne and u.is_on_wall() and motion.length_squared()>.1:
		if not _env:
			_limits.capsule_radius = u._capsule.radius
			_env = DPMEnv.new(u,_limits)
		var step := _env.step_up(u.global_transform,motion.normalized(),_limits.step_reach)
		if step.is_finite():
			u.move_and_collide(Vector3.UP*(step.y-u.global_position.y))
			u.move_and_collide(motion.normalized()*_limits.step_reach)
		elif goal.is_finite():
			_ledge(u,motion.normalized())
	if airborne and u.is_on_floor():
		var safe: bool = dropping and u.global_position.distance_to(_drop_to)<1.15
		dropping = false
		if safe:
			landing = .34
		elif impact>_limits.injury_speed:
			var fall := DamageInfo.new()
			fall.kind = DamageInfo.Kind.ENVIRONMENT
			fall.amount = (impact-_limits.injury_speed)*_limits.injury_per_speed
			u.apply_damage(fall)

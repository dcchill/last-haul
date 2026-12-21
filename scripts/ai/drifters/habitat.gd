extends RefCounted
## MapSpawn is the editor tool. The same authored data drives initial distribution
## and migration. Native scav region links provide coarse connectivity where present.
const Pop := preload("res://scripts/ai/drifters/population.gd")
var raid: Raid
var profile: Dictionary
var outdoors := PackedVector3Array()
var shelters := PackedVector3Array()
var destinations := PackedVector3Array()
var weights := PackedFloat32Array()
var network := AStar3D.new()
var map: RID
var terrain: DemTerrain
var rejected := 0
var requested := 0
var rare := false
var _check := PhysicsShapeQueryParameters3D.new()
var _used := {}
var _floor_ray := PhysicsRayQueryParameters3D.new()

func _init(owner: Raid, settings: Dictionary) -> void:
	raid = owner
	profile = settings
	map = owner.get_world_3d().navigation_map
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.64
	capsule.radius = .3
	_check.shape = capsule
	_check.collision_mask = 65
	_floor_ray.collision_mask = 1
	var zone := raid.zone
	if zone is ZoneWoodlands:
		terrain = zone.terrain
	for pair in profile.get("yards",[]):
		var point := Vector3(pair[0],0,pair[1])
		if not terrain and zone.get("terrain") != null:
			point = zone.terrain.ground(Vector2(point.x,point.z))
		_region(point,false,true)
	for key in profile.centers:
		if zone.landmarks.has(key):
			_region(zone.landmarks[key],false,true)
	for sp in zone.enemy_spawns:
		if "drifter" in sp.kinds or "runner" in sp.kinds:
			_region(sp.pos,sp.rest,false)
			for p in sp.patrol:
				_region(p,false,false)
	# A working garrison shares the scav graph with the ruins. Its buildings,
	# runways and return stations must not become automatic horde destinations.
	if profile.get("authored_only",false):
		if shelters.is_empty():
			shelters = outdoors.duplicate()
		return
	for exit in zone.extractions:
		_region(exit.zone_pos(),false,true,true)
	if raid.scav_director:
		var graph := raid.scav_director.graph
		for node in graph.regions:
			network.add_point(node.id,node.center)
			if node.insertion:
				continue
			if node.indoor:
				if node.shelter:
					_region(node.center,true,true)
			else:
				_region(node.center,false,node.authored or node.kind=="poi")
		for link in graph.links:
			network.connect_points(link[0],link[1])
	if outdoors.is_empty():
		outdoors = shelters.duplicate()
	if shelters.is_empty():
		shelters = outdoors.duplicate()

func snap(p: Vector3) -> Vector3:
	if terrain:
		if not raid.zone.bounds.has_point(Vector2(p.x,p.z)):
			return Vector3.INF
		p.y = terrain.height_at(p.x,p.z)
		return p
	return raid.routes.closest(map,p)

func _region(p: Vector3, indoors: bool, center: bool, only_visit := false) -> void:
	var q := snap(p)
	if not q.is_finite() or (not terrain and p.distance_to(q)>3.0):
		rejected += 1
		return
	destinations.append(q)
	weights.append(float(profile.gather) if center or indoors else 1.0)
	if only_visit or q.distance_to(raid.player.global_position)<32:
		return
	if indoors:
		shelters.append(q)
	else:
		outdoors.append(q)

func clear(p: Vector3) -> bool:
	_check.transform = Transform3D(Basis(),p+Vector3.UP*.92)
	return raid.get_world_3d().direct_space_state.intersect_shape(_check,1).is_empty()

func populate(pop: Pop, scale_factor: float, override_count: int = 0) -> void:
	var rng := pop.rng
	requested = override_count if override_count>0 else roundi(scale_factor*rng.randi_range(profile.range[0],profile.range[1]))
	rare = rng.randf() < profile.rare
	var jobs := PackedFloat32Array(profile.jobs)
	var attempts := 0
	while pop.pos.size() < requested and attempts < requested*8 and not outdoors.is_empty():
		attempts += 1
		var first := pop.pos.is_empty()
		var dormant: bool = not first and rng.randf()>profile.outdoor
		var sites := shelters if dormant else outdoors
		var anchor := sites[rng.randi_range(0,sites.size()-1)]
		var size := int(profile.sizes[rng.randi_range(0,profile.sizes.size()-1)])
		if first:
			size = int(requested*.55) if rare else int(profile.sizes[-1])
		if dormant:
			size = mini(3,size)
		var g: Pop.Horde
		for n in mini(size,requested-pop.pos.size()):
			var q := _place(rng,anchor,2.0 if dormant else float(profile.radius))
			if not q.is_finite():
				continue
			if not g:
				g = pop.new_group(dormant)
			var i := pop.add(g,q,rng.rand_weighted(jobs))
			if pop.outfit[i]==3 and pop.variant[i]%3==0:
				pop.armor[i] = ItemStack.create("armor_leather")
	pop.finish()
	if pop.id.size()!=requested:
		push_error("Drifter habitat placed %d/%d (%d invalid regions)"%[pop.id.size(),requested,rejected])

## A live debug spawn can use the same ground and navigation coverage
## tests as a movement sweep. Retain the normal snap for edges and gaps.
func _spawn_ground(p: Vector3, surface: RefCounted) -> Vector3:
	_floor_ray.from = p+Vector3.UP*1.4
	_floor_ray.to = p-Vector3.UP*1.4
	var hit := raid.get_world_3d().direct_space_state.intersect_ray(_floor_ray)
	if not hit.is_empty() and hit.normal.y>=.66 and surface.walkable(hit.position,.35):
		return hit.position
	return snap(p)

func _place(rng: RandomNumberGenerator, center: Vector3, radius: float, attempts := 6, surface: RefCounted = null) -> Vector3:
	for attempt in attempts:
		var p := center + Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*sqrt(rng.randf())*radius
		var q := _spawn_ground(p,surface) if surface else snap(p)
		if not q.is_finite() or (not terrain and (q.distance_squared_to(p)>3.24 or absf(q.y-center.y)>1.4)):
			continue
		if terrain and terrain.slope_at(q.x,q.z)>.72:
			continue
		if q.distance_squared_to(raid.player.global_position)<22*22 or not clear(q):
			continue
		var key := Vector3i(q.round())
		if _used.has(key):
			continue
		var nearby := false
		for x in range(-1,2):
			for z in range(-1,2):
				var other := key+Vector3i(x,0,z)
				if _used.has(other) and q.distance_squared_to(_used[other])<.83:
					nearby = true
		if not nearby:
			_used[key] = q
			return q
	return Vector3.INF

func migrate(g: Pop.Horde, rng: RandomNumberGenerator) -> void:
	if destinations.is_empty():
		return
	var pick := rng.rand_weighted(weights)
	for attempt in 4:
		if pick!=g.destination and g.center.distance_to(destinations[pick])>8:
			break
		pick = rng.rand_weighted(weights)
	g.destination = pick
	g.redirect(destinations[pick])

func hop(start: Vector3, goal: Vector3) -> Vector3:
	if network.get_point_count()==0 or start.distance_squared_to(goal)<50*50:
		return goal
	var path := network.get_point_path(network.get_closest_point(start),network.get_closest_point(goal))
	if path.size()>2:
		return path[1]
	return goal

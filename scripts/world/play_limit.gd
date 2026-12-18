extends Node
## One optional operating polygon shared by the raid, aircraft and FIELD OS.
## Physical walls stop normal motion. The last valid pose also guards movement
## that bypasses collision (vaults, recovery and authoritative position changes).
var edge: PackedVector2Array
var zone: Zone
var saved := {}
var warnings := {}

func setup(host: Zone, ring: PackedVector2Array) -> void:
	name = "OperatingArea"
	zone = host
	edge = ring
	process_physics_priority = 100

func sample(at: Vector3) -> Vector3:
	var pos := Vector2(at.x,at.z)
	var nearest := Vector2.INF
	for i in edge.size()-1:
		var candidate := Geometry2D.get_closest_point_to_segment(pos,edge[i],edge[i+1])
		if candidate.distance_squared_to(pos)<nearest.distance_squared_to(pos):
			nearest = candidate
	var inside := Geometry2D.is_point_in_polygon(pos,edge)
	var inward := (pos-nearest) if inside else (nearest-pos)
	return Vector3(inward.normalized().x,inward.length() if inside else -inward.length(),inward.normalized().y)

func distance(at: Vector3) -> float:
	return sample(at).y

func restrict(body: Node3D, mode: String) -> String:
	var id := body.get_instance_id()
	var d := distance(body.global_position)
	var inset := 9.0 if mode=="air" else (3.0 if mode=="drive" else 1.0)
	if d>inset:
		saved[id] = body.global_transform
	if d<0:
		body.global_transform = saved.get(id,zone.player_spawn)
		if body is RigidBody3D:
			body.linear_velocity = Vector3.ZERO
			body.angular_velocity = Vector3.ZERO
		elif body is CharacterBody3D:
			body.velocity = Vector3.ZERO
		return "Quarantine line crossed. Returned to last clear position."
	if mode=="air":
		return "Restricted airspace. Turn inland or complete fly-out." if d<200 else ""
	if mode=="drive":
		return "Road closed at quarantine cordon. Turn back." if d<100 else ""
	if d<18:
		return "FIELD OS  /  Cordon lockout. Move inland to restore signal."
	return "Quarantine line ahead. Stay inside the markers." if d<55 else ""

func _physics_process(_dt: float) -> void:
	var raid := zone.get_parent() as Raid
	if not raid or not raid.started or raid.finished:
		return
	for p: Player in raid.field_squad():
		if p.remote and not Coop.authority():
			continue
		var warning := ""
		if is_instance_valid(p.aircraft):
			warning = restrict(p.aircraft,"air")
		elif is_instance_valid(p.vehicle):
			warning = restrict(p.vehicle,"drive")
		else:
			warning = restrict(p,"foot")
		if not p.remote and warning!="" and warnings.get(p.get_instance_id(),"")!=warning:
			raid.notify(warning,"danger")
		warnings[p.get_instance_id()] = warning

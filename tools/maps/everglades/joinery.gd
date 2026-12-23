extends Node
## Keep all shipped dimensions on the same room schedules that cut the walls.
## Rebuild after editing openings. Run with -- check to compare without writing.
const Camp := preload("res://tools/maps/everglades/camp.gd")
const Eden := preload("res://tools/maps/eden/build.gd")
const Plan := preload("res://tools/maps/eden/plan.gd")
const OUT := "res://data/terrain/blackwater_joinery.json"

func _ready() -> void:
	var plans := {}
	for key in Camp.PROGRAMS:
		var source := Camp.new()
		source.spec = Camp.Specs.BUILDINGS[key]
		var limits := {}
		for room in source.spec.rooms:
			var data: Array = source.spec.rooms[room]
			source.rooms[room] = {"rect":Rect2(data[0],data[1],data[2]-data[0],data[3]-data[1])}
			limits[room] = [data[4],data[5].get("h",source.spec.h)]
		source.name_ = key
		source._find_edges()
		source._place_openings()
		assert(source.warnings.is_empty())
		var gaps := {}
		for i in source.edges.size():
			gaps[i] = []
			for op in source.openings:
				if op.edge == source.edges[i]:
					gaps[i].append([op.lo,op.hi,op.kind])
		plans[key] = [_storey(source,limits,gaps,Camp.FLOOR)]
	var eden := Eden.new()
	plans.headquarters = [_wing(eden,Plan.HQ_GROUND,Plan.HQ_DOORS_GROUND,4.,Plan.GROUND,Plan.UPPER-.3),
			_wing(eden,Plan.HQ_UPPER,Plan.HQ_DOORS_UPPER,3.6,Plan.UPPER,Plan.ROOF)]
	plans.visitor_center = [_wing(eden,Plan.VC_ROOMS,Plan.VC_DOORS,3.4,Plan.GROUND,Plan.UPPER)]
	# Open wrought-iron glass house, no framed interior walls.
	plans.conservatory = []
	eden.free()
	var data := _write(plans)
	if OS.get_cmdline_user_args().has("check"):
		if data!=FileAccess.get_file_as_string(OUT):
			push_error("Refresh Blackwater wall, opening and finish schedule")
			get_tree().quit(1)
			return
	else:
		FileAccess.open(OUT,FileAccess.WRITE).store_string(data)
	print("JOINERY ",plans.size()," properties")
	if OS.get_cmdline_user_args().has("live"):
		call_deferred("_live")
	else:
		get_tree().quit()

func _wing(eden: Node, rooms: Dictionary, doors: Array, pitch: float, floor_y: float, ceiling: float) -> Dictionary:
	var finder = eden._edges(rooms)
	var openings: Dictionary = eden._openings(finder,doors,rooms,pitch)
	var limits := {}
	for room in rooms:
		var data: Array = rooms[room]
		if not data[5].get("void",false):
			limits[room] = [room,Plan.ATRIUM_ROOF if room=="atrium" else data[5].get("top",ceiling)]
	return _storey(finder,limits,openings,floor_y)

func _storey(finder: RefCounted, rooms: Dictionary, gaps: Dictionary, floor_y: float) -> Dictionary:
	var walls := []
	for i in finder.edges.size():
		var edge: Dictionary = finder.edges[i]
		gaps[i].sort_custom(func(a,b):return a[0]<b[0])
		walls.append([edge.axis,edge.at,edge.lo,edge.hi,edge.low,edge.high,gaps[i]])
	return {"floor":floor_y,"rooms":rooms,"walls":walls}


# One wall per line keeps changes to a cut or room visible in review.
func _write(plans: Dictionary) -> String:
	var entries := PackedStringArray()
	var keys := plans.keys()
	keys.sort()
	for key: String in keys:
		var levels := PackedStringArray()
		for level: Dictionary in plans[key]:
			var lines := PackedStringArray()
			for wall: Array in level.walls:
				lines.append(JSON.stringify(wall))
			levels.append('{"floor":%s,"rooms":%s,"walls":[\n    %s\n  ]}' % [
					level.floor,JSON.stringify(level.rooms),",\n    ".join(lines)])
		entries.append('"%s":[%s]' % [key,",\n  ".join(levels)])
	return "{\n  "+",\n  ".join(entries)+"\n}\n"

# With -- check live, compare deployed leaves and lock state to editor
# anchors. Exercise the actual door tween on an unlocked cabin leaf.
func _live() -> void:
	Profile.save_path = "user://blackwater_joinery_test.json"
	Profile.new_profile()
	var conditions := Raid.roll_conditions(1,[],"everglades")
	conditions.time = "day"
	conditions.weather = "clear"
	conditions.climate.start_hour = 9.7
	var rng := RandomNumberGenerator.new()
	rng.seed = conditions.seed
	var zone := Raid.make_zone("everglades")
	add_child(zone)
	var authored := {}
	for b: MapBuilding in zone.find_children("*","MapBuilding",true,false):
		authored[b] = []
		for d: MapDoor in b.find_children("*","MapDoor",true,false):
			authored[b].append([d.host_xform(zone).orthonormalized(),d.width,d.height,d.material,d.open and d.key_id=="",d.key_id,d.kit_leaf!=""])
	zone.build(rng,conditions)
	await get_tree().physics_frame
	var leaves := 0
	var kits := 0
	var locks := 0
	var errors := 0
	var test: Door
	for b: MapBuilding in authored:
		for d: Door in b.find_children("*","Door",true,false):
			var idx: int = authored[b].find_custom(func(v):return v[0].is_equal_approx(d.transform))
			if idx<0:
				push_error("No hinge anchor "+str(d.get_path()))
				errors += 1
				continue
			var ref: Array = authored[b].pop_at(idx)
			var current := [d.width,d.height,d.material,d.is_open,d.key_id,d.panel.has_node("KitLeaf")]
			var colliders := d.panel.find_children("*","CollisionShape3D",false,false)
			if ref.slice(1)!=current or d.locked!=(d.key_id!="") or colliders.size()!=1:
				push_error("State or collider changed on "+str(d.get_path()))
				errors += 1
			else:
				var box: BoxShape3D = colliders[0].shape
				if not box.size.is_equal_approx(Vector3(d.width-.04,d.height-.04,.06)):
					push_error("Door body dimensions changed on "+str(d.get_path()))
					errors += 1
			if d.locked:
				locks += 1
			if ref[6]:
				kits += 1
			else:
				leaves += 1
				var skin := d.panel.find_children("*","MeshInstance3D",false,false)
				if skin.size()!=1 or skin[0].mesh.surface_find_by_name("iron")<0:
					push_error("Missing moving hardware "+str(d.get_path()))
					errors += 1
				if b.scene_file_path.ends_with("/family_cabin.tscn") and not d.locked and not d.is_open:
					test = d
		if not authored[b].is_empty():
			push_error("Missing live doors "+str(b.get_path()))
			errors += 1
	if test:
		test.toggle(test.to_global(Vector3.BACK),false)
		await test._tween.finished
		if not is_equal_approx(test.panel.rotation.y,deg_to_rad(95.)):
			errors += 1
		test.toggle(test.to_global(Vector3.BACK),false)
		await test._tween.finished
		if not is_zero_approx(test.panel.rotation.y) or test.is_open:
			errors += 1
	else:
		errors += 1
	print("HINGES ",leaves," replacement leaves, ",kits," kit doors, ",locks," locks, ",errors," errors")
	zone.free()
	get_tree().quit(1 if errors else 0)

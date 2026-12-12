extends RefCounted
## Game-side furnishing pass. Catalog fronts face +Z. All planning is in XZ
## metres, using the actual mesh and collision bounds, before scene packing.
const Recipes := preload("../../core/furnishing_recipes.gd")
const RECIPES := Recipes.RECIPES
const ALIASES := Recipes.ALIASES
var errors: Array = []
var model: RefCounted
var rng := RandomNumberGenerator.new()

func populate(geometry: RefCounted, result: Dictionary) -> Array:
	errors.clear()
	model = geometry.model
	var records := []
	var obstacles := {}
	var parent := Node3D.new()
	parent.name = "Furnishings"
	result.node.add_child(parent)
	for room: Dictionary in model.document.rooms:
		var purpose: String = str(room.get("purpose","")).strip_edges().to_lower().replace(" ","_").replace("-","_")
		var recipe: Array = RECIPES.get(ALIASES.get(purpose,purpose),[])
		var manual: Array = model.document.furniture.filter(func(f): return f.get("room_id","")==room.id)
		if room.get("intentionally_inaccessible",false) or room.get("overrides",{}).get("disable_auto_furniture",false): recipe = []
		if recipe.is_empty() and manual.is_empty(): continue
		var variation = room.get("overrides",{}).get("furnishing_variation",0)
		var seed_key := str(model.document.seed)+":"+str(room.id)
		if (variation is float or variation is int) and variation != 0: seed_key += ":"+str(int(variation))
		rng.seed = hash(seed_key)
		var polygon: PackedVector2Array = model.polygon(room)
		var level: Dictionary = model.item(room.level_id)
		if not obstacles.has(level.id):
			var openings := []
			var solids := _obstacles(level,result,geometry,openings)
			obstacles[level.id] = {"openings":openings,"solids":solids}
		var reserved: Array = obstacles[level.id].openings.duplicate()
		var blocked: Array = obstacles[level.id].solids.duplicate()
		var bounds := Rect2(polygon[0],Vector2.ZERO)
		for point in polygon: bounds = bounds.expand(point)
		var centre := bounds.get_center()
		# Index zero is the flexible centre aisle. Only placements supplying
		# their own aisle (bedside or island) may replace it.
		reserved.push_front(_box(centre,Vector2.RIGHT,1.35,1.35))
		for source: Dictionary in manual:
			_manual(source,level,polygon,blocked,reserved,parent,records)
		if recipe.is_empty(): continue
		_ceiling_fixture(room,level,centre,polygon,blocked,geometry,parent,records)
		var previous := {}
		for kind: String in recipe:
			var entry := Props.entry(kind)
			var size := _bounds(entry)
			if size.size.y+0.05 > level.height: continue
			var mounted := kind in ["wall_clock","electrical_box"]
			var lift := 0.0
			if mounted:
				lift = (1.95 if kind=="wall_clock" else 1.45)-size.size.y/2
				if lift+size.size.y > level.height-0.1: continue
			var choice := {}
			if kind=="store_shelf":
				choice = _island(centre,size.size,polygon,blocked,reserved)
			if kind=="bed_single":
				# Fit the long side against a wall and keep a full aisle beside it.
				var sideways := Vector3(size.size.z,size.size.y,size.size.x)
				choice = _choose(room,polygon,blocked,reserved,sideways,previous,false,true)
				if not choice.is_empty(): choice.front = choice.front.orthogonal()
			if choice.is_empty():
				choice = _choose(room,polygon,blocked,reserved,size.size,previous,mounted)
			if choice.is_empty(): continue
			var front: Vector2 = choice.front
			var yaw := atan2(front.x,front.y)
			var offset := Basis(Vector3.UP,yaw)*size.get_center()
			var position := Vector3(choice.point.x,level.elevation+lift+size.size.y/2,choice.point.y)-offset
			var prop := Props.place(parent,kind,position,rad_to_deg(yaw),not mounted)
			prop.name = room.id+"_"+kind+"_"+str(records.size())
			prop.set_meta("room_id",room.id)
			prop.set_meta("level_id",room.level_id)
			if not entry.has("textured"): PbrRemat.apply(prop,"aged")
			records.append({"room_id":room.id,"kind":kind,"wall_id":choice.wall,
				"position":[position.x,position.y,position.z],"yaw":rad_to_deg(yaw)})
			reserved.append(choice.clearance)
			blocked.append(choice.footprint)
			previous = choice
	for source: Dictionary in model.document.furniture:
		if not source.has("room_id"):
			errors.append({"path":source.id,"message":"Assign a room to this prop."})
	return records

func _manual(source: Dictionary, level: Dictionary, polygon: PackedVector2Array, blocked: Array,
		reserved: Array, parent: Node3D, records: Array) -> void:
	var kind: String = source.asset_id
	var rotation: Array = source.transform.rotation_degrees
	var pos: Array = source.transform.position
	if kind not in Recipes.floor_props() or source.level_id != level.id or rotation[0] != 0 or rotation[2] != 0 or not is_equal_approx(pos[1],level.elevation):
		errors.append({"path":source.id,"message":"Use a supported floor prop on its room level with yaw only."})
		return
	var entry := Props.entry(kind)
	var bounds := _bounds(entry)
	var basis := Basis(Vector3.UP,deg_to_rad(rotation[1]))
	var axis := Vector2(basis.x.x,basis.x.z)
	var point := Vector2(pos[0],pos[2])
	var footprint := _box(point,axis,bounds.size.x+0.06,bounds.size.z+0.06)
	if bounds.size.y+0.05>level.height or not Geometry2D.clip_polygons(footprint,polygon).is_empty() or _intersects(footprint,blocked) or _intersects(footprint,reserved,1):
		errors.append({"path":source.id,"message":"Prop crosses a boundary, obstacle, opening or circulation clearance."})
		return
	var origin := Vector3(point.x,level.elevation+bounds.size.y/2,point.y)-basis*bounds.get_center()
	var prop := Props.place(parent,kind,origin,rotation[1],true)
	prop.name = "Manual_"+source.id
	prop.set_meta("room_id",source.room_id)
	prop.set_meta("level_id",level.id)
	prop.set_meta("element_id",source.id)
	if not entry.has("textured"): PbrRemat.apply(prop,"aged")
	records.append({"id":source.id,"room_id":source.room_id,"kind":kind,"locked":source.locked,
		"position":[origin.x,origin.y,origin.z],"yaw":rotation[1]})
	blocked.append(footprint)

func _ceiling_fixture(room: Dictionary, level: Dictionary, centre: Vector2,
		polygon: PackedVector2Array, blocked: Array, geometry: RefCounted, parent: Node3D, records: Array) -> void:
	if level.height < 2.4: return
	for ceiling: Dictionary in model.document.ceilings:
		if ceiling.get("room_id","") != room.id: continue
		var kind := "light_ceiling_off"
		var bounds := _bounds(Props.entry(kind))
		var footprint := _box(centre,Vector2.RIGHT,bounds.size.x+0.2,bounds.size.z+0.2)
		if _intersects(footprint,blocked) or not Geometry2D.clip_polygons(footprint,polygon).is_empty(): return
		if not Geometry2D.clip_polygons(footprint,geometry.poly(ceiling.polygon)).is_empty(): return
		for hole: Array in ceiling.get("holes",[]):
			if not Geometry2D.intersect_polygons(footprint,geometry.poly(hole)).is_empty(): return
		var position := Vector3(centre.x,level.elevation+level.height,centre.y)-bounds.get_center()
		position.y -= bounds.size.y/2
		var fixture := Props.place(parent,kind,position,0.0,false)
		fixture.name = room.id+"_fixture"
		fixture.set_meta("room_id",room.id)
		fixture.set_meta("level_id",level.id)
		fixture.set_meta("ceiling_mounted",true)
		records.append({"room_id":room.id,"kind":kind,"wall_id":"",
			"position":[position.x,position.y,position.z],"yaw":0.0})
		return

func _bounds(entry: Dictionary) -> AABB:
	var bounds: AABB = entry.mesh.get_aabb()
	for box: Array in entry.cols:
		var basis := Basis.IDENTITY
		if box.size()>2: basis = Basis.from_euler(box[2]*PI/180.0)
		bounds = bounds.merge(Transform3D(basis,box[0])*AABB(-box[1]/2,box[1]))
	return bounds

func _box(mid: Vector2, axis: Vector2, width: float, depth: float) -> PackedVector2Array:
	var u := axis*width/2
	var v := axis.orthogonal()*depth/2
	return PackedVector2Array([mid-u-v,mid+u-v,mid+u+v,mid-u+v])

func _obstacles(level: Dictionary, result: Dictionary, geometry: RefCounted, reserved: Array) -> Array:
	var blocked := []
	for wall: Dictionary in model.document.walls:
		if wall.level_id != level.id: continue
		var a: Vector2 = model.point(wall.a)
		var b: Vector2 = model.point(wall.b)
		var along := (b-a).normalized()
		blocked.append(_box((a+b)/2,along,a.distance_to(b)+0.06,wall.thickness+0.08))
		for opening: Dictionary in model.document.openings:
			if opening.wall_id != wall.id: continue
			var centre: Vector2 = a+along*(opening.offset+opening.width/2)
			# Reserve both swing directions and leave windows unobstructed.
			var depth: float = wall.thickness+0.48 if opening.kind=="window" else 2*maxf(1.4,opening.width+0.1)
			reserved.append(_box(centre,along,opening.width+0.36,depth))
	for slab: Dictionary in model.document.slabs:
		if slab.level_id == level.id:
			for hole: Array in slab.get("holes",[]): blocked.append(geometry.poly(hole))
	for cut: Dictionary in result.circulation_cuts:
		var low: float = model.item(cut.element.from_level_id).elevation
		var high: float = model.item(cut.element.to_level_id).elevation
		if level.elevation >= low and level.elevation <= high:
			blocked.append_array(Geometry2D.offset_polygon(cut.p,0.25))
	for link: Dictionary in result.circulation_links:
		for point: Vector3 in [link.start,link.end]:
			if is_equal_approx(point.y,level.elevation):
				blocked.append(_box(Vector2(point.x,point.z),Vector2.RIGHT,link.width+0.6,link.width+0.6))
	for child in result.node.get_children():
		if child is MeshInstance3D and model.document.structures.any(func(s): return s.id == child.get_meta("element_id","")):
			var bounds: AABB = child.get_aabb()
			if bounds.end.y > level.elevation and bounds.position.y < level.elevation+level.height:
				blocked.append(_box(Vector2(bounds.get_center().x,bounds.get_center().z),Vector2.RIGHT,bounds.size.x+0.12,bounds.size.z+0.12))
	return blocked

func _choose(room: Dictionary, polygon: PackedVector2Array, blocked: Array, reserved: Array, size: Vector3,
		previous: Dictionary, mounted: bool, bedside := false) -> Dictionary:
	var best := {}
	var high := -INF
	for edge: Dictionary in room.boundary:
		var wall: Dictionary = model.item(edge.wall_id)
		var a: Vector2 = model.point(wall.a)
		var b: Vector2 = model.point(wall.b)
		var along := (b-a).normalized()
		var front := along.orthogonal()
		if not Geometry2D.is_point_in_polygon((a+b)/2+front*0.01,polygon): front = -front
		var setback := 0.002 if mounted else 0.085
		var span := a.distance_to(b)-size.x-0.52
		if span < 0: continue
		var steps := maxi(1,ceili(span/0.22))
		for i in steps+1:
			var point: Vector2 = a.lerp(b,0.5)+along*span*(float(i)/steps-0.5)+front*(wall.thickness/2+setback+size.z/2)
			var footprint := _box(point,along,size.x+0.10,size.z+0.06)
			if not Geometry2D.clip_polygons(footprint,polygon).is_empty(): continue
			if _intersects(footprint,reserved,1 if bedside else 0): continue
			# Keep an accessible strip at the front. It can share the centre aisle.
			var reach := 1.30 if bedside else 0.68
			var clearance := _box(point+front*reach/2,along,size.x+0.10,size.z+reach+0.06)
			if mounted:
				# Check forward of the mounting wall, including other wall returns.
				clearance = _box(point+front*0.14,along,size.x+0.10,size.z+0.14)
			if _intersects(clearance,blocked): continue
			var score := rng.randf()
			if not previous.is_empty() and previous.wall == wall.id:
				score += 2.0/(1.0+point.distance_to(previous.point))
			if score > high:
				high = score
				best = {"wall":wall.id,"point":point,"front":front,"clearance":clearance,"footprint":footprint}
	return best

func _intersects(area: PackedVector2Array, blocked: Array, start := 0) -> bool:
	for index in range(start,blocked.size()):
		var obstacle: PackedVector2Array = blocked[index]
		if not Geometry2D.intersect_polygons(area,obstacle).is_empty(): return true
	return false

# A two-sided gondola can occupy the centre when there is a continuous aisle
# on all four sides. Entry swings and other furniture still take precedence.
func _island(centre: Vector2, size: Vector3, polygon: PackedVector2Array, blocked: Array, reserved: Array) -> Dictionary:
	for along: Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
		var front := along.orthogonal()
		for shift in [0.0,0.35,-0.35,0.7,-0.7]:
			var point: Vector2 = centre+front*shift
			var footprint := _box(point,along,size.x+0.1,size.z+0.1)
			if _intersects(footprint,reserved,1): continue
			var aisle := _box(point,along,size.x+2.8,size.z+2.8)
			if not Geometry2D.clip_polygons(aisle,polygon).is_empty() or _intersects(aisle,blocked): continue
			return {"wall":"","point":point,"front":front,"clearance":aisle,"footprint":footprint}
	return {}

extends SceneTree
## Spec JSON -> Studio blueprint, through the Studio's own editor core so shared walls,
## junctions and validation behave exactly as in the GUI.
## Run in the Studio project: --path tools/building_studio --script <this> -- spec.json out.json

# Loaded at runtime: res:// here is the Studio project, not the game that holds this file.
var Model: GDScript
var Geometry: GDScript

var model: RefCounted
var spec: Dictionary
var level_ids: Array = []


func _initialize() -> void:
	Model = load("res://core/editor_model.gd")
	Geometry = load("res://core/geometry.gd")
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		_finish("Expected: <spec.json> <blueprint output.json>")
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not parsed is Dictionary:
		_finish("Spec is not a JSON object: " + args[0])
		return
	spec = parsed
	model = Model.new()
	var problem := _author()
	if problem.is_empty():
		var built: Dictionary = Geometry.new().build(model.document)
		if built.ok:
			built.node.free()
			var saved: Dictionary = model.store.save_file(args[1], model.document)
			if not saved.ok:
				problem = JSON.stringify(saved.errors)
		else:
			problem = JSON.stringify(built.errors)
	_finish(problem)


func _finish(problem: String) -> void:
	var out := {"ok": problem.is_empty(), "error": problem}
	if problem.is_empty():
		var d: Dictionary = model.document
		out.merge({"id": d.id, "levels": d.levels.size(), "rooms": d.rooms.size(),
			"walls": d.walls.size(), "openings": d.openings.size()})
	print("BUILDING_AUTHOR ", JSON.stringify(out))
	quit(0 if problem.is_empty() else 1)


func _vec(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


func _points(source: Dictionary) -> Array:
	if source.has("polygon"):
		return source.polygon.map(_vec)
	var r: Array = source.rect # [x0, z0, x1, z1]
	return [Vector2(r[0], r[1]), Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])]


func _arrays(points: Array) -> Array:
	return points.map(func(p): return [p.x, p.y])


func _use(index: int) -> void:
	model.level_id = level_ids[index]


func _author() -> String:
	if not spec.get("levels") is Array or spec.levels.is_empty():
		return "Spec needs a non-empty 'levels' array."
	var document := {"schema_version": 2, "units": "meters", "coordinates": "x_east_y_up_negative_z_north",
		"id": spec.get("id", ""), "name": spec.get("name", spec.get("id", "")), "seed": spec.get("seed", 1),
		"metadata": {"generator": "last-haul-buildings"}}
	for group in ["levels", "vertices", "walls", "rooms", "openings", "slabs", "ceilings", "foundations",
			"circulation", "roofs", "structures", "material_profiles", "conditions", "furniture", "locks", "anchors"]:
		document[group] = []
	var elevation := 0.0
	for i in spec.levels.size():
		var level: Dictionary = spec.levels[i]
		var height: float = level.get("height", 3.0)
		elevation = level.get("elevation", elevation)
		level_ids.append("level_%d" % i)
		document.levels.append({"id": "level_%d" % i, "name": level.get("name", "Level %d" % i),
			"elevation": elevation, "height": height})
		elevation += height + 0.25 # ceiling plate + next floor slab
	model.reset(document)
	var problem := _rooms()
	if problem.is_empty(): problem = _walls()
	if problem.is_empty(): problem = _openings()
	if problem.is_empty(): problem = _envelope()
	if problem.is_empty(): problem = _circulation()
	if problem.is_empty(): problem = _structures()
	if problem.is_empty() and spec.has("conditions"):
		var next: Dictionary = model.document.duplicate(true)
		next.conditions = spec.conditions
		if not model.commit(next): problem = model.error
	return problem


func _rooms() -> String:
	var rooms: Array = [] # [room id, spec]
	for i in spec.levels.size():
		_use(i)
		for room: Dictionary in spec.levels[i].get("rooms", []):
			if not model.draw_polygon(_points(room), true):
				return "Room '%s': %s" % [room.get("purpose", "?"), model.error]
			var id: String = model.document.rooms[-1].id
			if not model.update(id, {"purpose": room.get("purpose", "unassigned")}):
				return model.error
			rooms.append([id, room])
		for pair: Array in spec.levels[i].get("partitions", []):
			if not model.draw_polygon([_vec(pair[0]), _vec(pair[1])], false):
				return "Partition %s: %s" % [pair, model.error]
	# Plates come last so later wall splits cannot leave them stale.
	for entry: Array in rooms:
		var room: Dictionary = entry[1]
		for ceiling: bool in [false, true]:
			var name := "ceiling" if ceiling else "floor"
			if not room.get(name, true):
				continue
			if not model.add_plate(entry[0], ceiling):
				return model.error
			var material: Variant = room.get(name + "_material", spec.get("materials", {}).get(name))
			if material != null:
				var plate: Dictionary = model.document["ceilings" if ceiling else "slabs"][-1]
				if not model.update(plate.id, {"material_id": material}):
					return model.error
	return ""


func _upper(index: int) -> int:
	var best := -1
	var here: float = model.document.levels[index].elevation
	for i in model.document.levels.size():
		var e: float = model.document.levels[i].elevation
		if e > here and (best < 0 or e < model.document.levels[best].elevation):
			best = i
	return best


func _walls() -> String:
	var next: Dictionary = model.document.duplicate(true)
	var roles: Dictionary = Geometry.ROLES.duplicate()
	roles.merge(spec.get("materials", {}), true)
	next.material_profiles.append({"id": "building", "name": "Building", "roles": roles,
		"parameters": {"approval": "pending_developer_review"}})
	var owners := {}
	for room: Dictionary in next.rooms:
		for edge: Dictionary in room.boundary:
			owners[edge.wall_id] = owners.get(edge.wall_id, 0) + 1
	for wall: Dictionary in next.walls:
		wall["profile_id"] = "building" # dot assignment would add a StringName key
		var index := level_ids.find(wall.level_id)
		wall.thickness = spec.levels[index].get("wall_thickness", 0.3)
		# An outside wall under another storey runs up to its floor, or a slot shows between them.
		var above := _upper(index)
		if above < 0 or owners.get(wall.id, 0) != 1:
			continue
		var middle: Vector2 = (model.point(wall.a) + model.point(wall.b)) / 2
		for room: Dictionary in next.rooms:
			if room.level_id != level_ids[above]:
				continue
			var polygon: PackedVector2Array = model.polygon(room, next)
			for i in polygon.size():
				var near := Geometry2D.get_closest_point_to_segment(middle, polygon[i], polygon[(i + 1) % polygon.size()])
				if near.distance_to(middle) < 0.01:
					wall.height = next.levels[above].elevation - next.levels[index].elevation
	return "" if model.commit(next) else model.error


func _openings() -> String:
	var count := 0
	for i in spec.levels.size():
		for kind: String in ["door", "window", "custom"]:
			for o: Dictionary in spec.levels[i].get({"door": "doors", "window": "windows", "custom": "gaps"}[kind], []):
				count += 1
				var at := _vec(o.at)
				var width: float = o.get("width", 1.4 if kind != "window" else 1.5)
				var found: Dictionary = {}
				for wall: Dictionary in model.document.walls:
					if wall.level_id == level_ids[i] and Geometry2D.get_closest_point_to_segment(
							at, model.point(wall.a), model.point(wall.b)).distance_to(at) < 0.05:
						found = wall
						break
				if found.is_empty():
					return "Level %d: no wall passes through %s at %s." % [i, kind, o.at]
				var a: Vector2 = model.point(found.a)
				var b: Vector2 = model.point(found.b)
				var offset := (at - a).dot((b - a).normalized()) - width / 2
				if offset < 0.0 or offset + width > a.distance_to(b):
					return "Level %d: %s at %s (width %.2f) does not fit its %.2f m wall span from %s to %s." % [
						i, kind, o.at, width, a.distance_to(b), a, b]
				var next: Dictionary = model.document.duplicate(true)
				next.openings.append({"id": "%s_%d" % [kind, count], "wall_id": found.id, "kind": kind,
					"offset": offset, "width": width, "height": o.get("height", 1.2 if kind == "window" else 2.04),
					"sill": o.get("sill", 0.95 if kind == "window" else 0.0)})
				if not model.commit(next):
					return model.error
	return ""


func _corners(points: Array) -> Array:
	var out: Array = []
	for i in points.size():
		var a := _vec(points[i - 1])
		var b := _vec(points[i])
		var c := _vec(points[(i + 1) % points.size()])
		if absf((b - a).cross(c - b)) > 0.0001:
			out.append(points[i])
	return out


## A shed roof rises from its first edge toward the opposite one, so turn the outline to suit.
func _facing(points: Array, side: String) -> Array:
	var wanted: Variant = {"north": Vector2.UP, "south": Vector2.DOWN, "east": Vector2.RIGHT, "west": Vector2.LEFT}.get(side)
	if wanted == null or points.size() != 4:
		return points
	for i in 4:
		var turned := points.slice(i) + points.slice(0, i)
		if (_vec(turned[3]) - _vec(turned[0])).normalized().dot(wanted) > 0.9:
			return turned
	return points


func _envelope() -> String:
	var ground := 0
	var top := 0
	for i in model.document.levels.size():
		var e: float = model.document.levels[i].elevation
		if absf(e) < absf(model.document.levels[ground].elevation): ground = i
		if e > model.document.levels[top].elevation: top = i
	var lowest := ground
	for i in model.document.levels.size():
		if model.document.levels[i].elevation < model.document.levels[lowest].elevation: lowest = i
	for kind: String in ["foundations", "roofs"]:
		var defaults: Array = [{}]
		for entry: Dictionary in spec.get(kind, defaults):
			var is_roof := kind == "roofs"
			var index: int = entry.get("level", top if is_roof else lowest)
			_use(index)
			var family: String = entry.get("kind", "gable" if is_roof else ("basement" if index != ground else "slab"))
			var parameters := entry.duplicate()
			for key in ["level", "kind", "rect", "polygon", "high_side"]:
				parameters.erase(key)
			if entry.has("rect") or entry.has("polygon"):
				var next: Dictionary = model.document.duplicate(true)
				var outline := _arrays(_points(entry))
				if is_roof:
					outline = _facing(outline, entry.get("high_side", ""))
				var record := {"id": "%s_%d" % [kind.trim_suffix("s"), next[kind].size() + 1], "level_id": model.level_id,
					"kind": family, "polygon": outline, "parameters": parameters}
				next[kind].append(record)
				if not model.commit(next):
					return model.error
			else:
				if not model.add_envelope(family if is_roof else "foundation"):
					return "%s: %s Give each one an explicit 'rect'." % [kind, model.error]
				var record: Dictionary = model.document[kind][-1]
				var merged: Dictionary = record.parameters.duplicate()
				merged.merge(parameters, true)
				var fields := {"kind": family, "parameters": merged}
				if is_roof:
					fields.polygon = _facing(_corners(record.polygon), entry.get("high_side", ""))
				if not model.update(record.id, fields):
					return model.error
	return ""


func _circulation() -> String:
	var count := 0
	for c: Dictionary in spec.get("circulation", []):
		count += 1
		var kind: String = c.get("kind", "u_stair")
		var parameters := {}
		for key in ["width", "tread", "riser", "depth", "rails"]:
			if c.has(key): parameters[key] = c[key]
		var slabs: Array = []
		if kind != "elevator_shaft":
			for slab: Dictionary in model.document.slabs:
				if slab.level_id == level_ids[c.to]: slabs.append(slab.id)
		var next: Dictionary = model.document.duplicate(true)
		next.circulation.append({"id": "%s_%d" % [kind, count], "kind": kind,
			"from_level_id": level_ids[c.from], "to_level_id": level_ids[c.to], "slab_ids": slabs,
			"transform": {"position": [c.at[0], next.levels[c.from].elevation, c.at[1]],
				"rotation_degrees": [0, c.get("yaw", 0), 0]}, "parameters": parameters})
		if not model.commit(next):
			return model.error
	return _collisions()


## The Studio accepts a stair that runs through a wall, so reject it here. Steps are checked
## against walls of the level they start on, openings in the floor against walls above.
func _collisions() -> String:
	var planned: Dictionary = load("res://core/circulation.gd").new().build(model.document)
	if not planned.ok:
		return JSON.stringify(planned.errors)
	var cuts: Array = planned.cuts.filter(func(c): return not c.has("shaft_span"))
	for pair: Array in [[planned.cells, "from_level_id"], [cuts, "to_level_id"]]:
		for part: Dictionary in pair[0]:
			var id: String = part.element.id
			var record: Dictionary = model.item(id)
			for wall: Dictionary in model.document.walls:
				if wall.level_id != record[pair[1]]:
					continue
				var a: Vector2 = model.point(wall.a)
				var b: Vector2 = model.point(wall.b)
				var n: Vector2 = (b - a).normalized().orthogonal() * (wall.thickness / 2.0 - 0.01)
				if not Geometry2D.intersect_polygons(part.p, PackedVector2Array([a - n, b - n, b + n, a + n])).is_empty():
					return "%s runs into the wall from %s to %s on %s. Move or turn it, or enlarge the room." % [
						id, a, b, model.item(wall.level_id).name]
	return ""


func _structures() -> String:
	var next: Dictionary = model.document.duplicate(true)
	for s: Dictionary in spec.get("structures", []):
		var parameters := s.duplicate()
		for key in ["level", "kind", "at", "y", "yaw", "pitch", "roll"]:
			parameters.erase(key)
		var index: int = s.get("level", 0)
		next.structures.append({"id": "structure_%d" % (next.structures.size() + 1), "level_id": level_ids[index],
			"kind": s.kind, "transform": {
				"position": [s.at[0], next.levels[index].elevation + s.get("y", 0.0), s.at[1]],
				"rotation_degrees": [s.get("pitch", 0), s.get("yaw", 0), s.get("roll", 0)]},
			"parameters": parameters})
	return "" if model.commit(next) else model.error

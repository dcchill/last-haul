extends RefCounted
## Transactional source-graph edits; views never own document state.
signal changed
signal selection_changed

const Blueprint := preload("blueprint.gd")
const EPS := 0.00001
const DOOR_WIDTH := 1.4 # Leaves clearance after frame and current game nav voxel erosion.
var store := Blueprint.new()
var document: Dictionary = {}
var selection: Array = []
var level_id := ""
var grid := 0.25
var snap_enabled := true
var error := ""
var undo_stack: Array = []
var redo_stack: Array = []
var saved := ""

func signature(value: Dictionary) -> String:
	return JSON.stringify(value, "", true, true)

func dirty() -> bool:
	return signature(document) != saved

func reset(value: Dictionary) -> void:
	document = value.duplicate(true)
	level_id = document.levels[0].id
	selection.clear()
	undo_stack.clear()
	redo_stack.clear()
	saved = signature(document)
	changed.emit()

func select(ids: Array) -> void:
	selection = ids.duplicate()
	selection_changed.emit()

func item(id: String, source: Dictionary = document) -> Dictionary:
	for group in Blueprint.COLLECTIONS:
		for element: Dictionary in source[group]:
			if element.id == id:
				return element
	return {}

func point(id: String, source: Dictionary = document) -> Vector2:
	var p: Array = item(id, source).point
	return Vector2(p[0], p[1])

func snap(p: Vector2) -> Vector2:
	return p.snapped(Vector2.ONE * grid) if snap_enabled else p

func uid(source: Dictionary, prefix: String) -> String:
	var n := 1
	while not item(prefix + str(n), source).is_empty() or source.id == prefix + str(n):
		n += 1
	return prefix + str(n)

func vertex(source: Dictionary, p: Vector2) -> String:
	for v: Dictionary in source.vertices:
		if v.level_id == level_id and point(v.id, source).distance_to(p) < EPS:
			return v.id
	var id := uid(source, "vertex_")
	source.vertices.append({"id": id, "level_id": level_id, "point": [p.x, p.y]})
	return id

func polygon(room: Dictionary, source: Dictionary = document) -> PackedVector2Array:
	var result := PackedVector2Array()
	for ref: Dictionary in room.boundary:
		var wall := item(ref.wall_id, source)
		result.append(point(wall.b if ref.reversed else wall.a, source))
	return result

func add_wall(a: Vector2, b: Vector2) -> bool:
	return draw_polygon([snap(a), snap(b)], false)

func add_room(a: Vector2, b: Vector2) -> bool:
	a = snap(a)
	b = snap(b)
	return draw_polygon([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)], true)

func draw_polygon(points: Array, closed: bool) -> bool:
	var next := document.duplicate(true)
	var boundary: Array = []
	for i in (points.size() if closed else points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		if a.distance_to(b) < EPS:
			return fail("Draw a nonzero wall or room.")
		var id := uid(next, "wall_")
		next.walls.append({"id": id, "level_id": level_id, "a": vertex(next, a), "b": vertex(next, b),
			"height": item(level_id).height, "thickness": 0.3})
		boundary.append({"wall_id": id, "reversed": false})
	if closed:
		var id := uid(next, "room_")
		next.rooms.append({"id": id, "level_id": level_id, "purpose": "unassigned", "boundary": boundary})
	return commit(next)

func fail(message: String) -> bool:
	error = message
	return false

func commit(next: Dictionary) -> bool:
	error = ""
	var input_issues := store.validate(next).filter(func(issue): return issue.code != "duplicate_wall")
	if not input_issues.is_empty():
		return fail(JSON.stringify(input_issues))
	if not normalize(next):
		return false
	for group in ["slabs", "ceilings"]:
		for plate: Dictionary in next[group]:
			if plate.has("room_id"):
				plate.polygon = []
				for p in polygon(item(plate.room_id,next),next): plate.polygon.append([p.x,p.y])
	var issues := store.validate(next)
	if not issues.is_empty():
		return fail(JSON.stringify(issues))
	for prop: Dictionary in document.furniture:
		if prop.locked:
			var unlocked := prop.duplicate(true)
			unlocked.locked = false
			if item(prop.id,next) not in [prop,unlocked]:
				return fail("Unlock "+prop.id+" before editing or deleting it.")
	for lock: Dictionary in document.locks:
		var original := item(lock.element_id)
		if item(lock.element_id, next) != original:
			return fail("Locked element " + lock.element_id + " cannot be edited.")
		if original.has("a"):
			if point(original.a) != point(original.a, next) or point(original.b) != point(original.b, next):
				return fail("Locked wall " + original.id + " cannot move.")
		if original.has("boundary") and polygon(original) != polygon(item(original.id, next), next):
			return fail("Locked room " + original.id + " cannot move.")
	if signature(next) == signature(document):
		return true
	undo_stack.append(document.duplicate(true))
	if undo_stack.size() > 100:
		undo_stack.pop_front()
	redo_stack.clear()
	document = next
	_clean_selection()
	changed.emit()
	return true

func _clean_selection() -> void:
	if item(level_id).is_empty(): level_id = document.levels[0].id
	selection = selection.filter(func(id): return not item(id).is_empty())

func add_level(label: String, elevation: float, height: float) -> bool:
	if label.strip_edges().is_empty() or not is_finite(elevation) or not is_finite(height) or height<=0:
		return fail("Level needs a name, finite elevation and positive height.")
	var next := document.duplicate(true)
	var id := uid(next,"level_")
	next.levels.append({"id":id,"name":label,"elevation":elevation,"height":height})
	return commit(next)

func set_level_properties(id: String, label: String, elevation: float, height: float) -> bool:
	var old := item(id)
	if old.is_empty() or not old.has("elevation") or label.strip_edges().is_empty() or not is_finite(elevation) or not is_finite(height) or height<=0:
		return fail("Level needs a valid ID, name, finite elevation and positive height.")
	if not document.furniture.is_empty() or not document.anchors.is_empty() or not document.conditions.is_empty():
		return fail("Level movement with furniture, anchors or condition layers needs their attachment workflow; source is retained.")
	var next := document.duplicate(true)
	item(id,next).merge({"name":label,"elevation":elevation,"height":height},true)
	var delta: float = elevation-old.elevation
	for wall: Dictionary in next.walls:
		if wall.level_id==id and is_equal_approx(wall.height,old.height): wall.height=height
	for structure: Dictionary in next.structures:
		if structure.level_id==id: structure.transform.position[1]+=delta
	for circulation: Dictionary in next.circulation:
		if circulation.from_level_id==id: circulation.transform.position[1]+=delta
	for roof: Dictionary in next.roofs:
		if roof.level_id==id and not roof.get("overrides",{}).is_empty():
			if not roof.overrides.get("vertices") is Array: return fail("Repair manual roof vertices before moving its level.")
			for point_value: Variant in roof.overrides.vertices:
				if not point_value is Array or point_value.size()!=3 or not (point_value[1] is int or point_value[1] is float):
					return fail("Repair manual roof vertices before moving its level.")
				point_value[1]+=delta+height-old.height
	return commit(next)

func add_stair(kind: String, destination: String, position: Vector2, yaw: float, slab_ids: Array) -> bool:
	return _add_circulation(kind, destination, position, yaw, slab_ids, {"width":1.4,"tread":0.3,"riser":0.18}, "stair_")

func add_shaft(destination: String, position: Vector2, yaw: float) -> bool:
	return _add_circulation("elevator_shaft", destination, position, yaw, [], {"width":2.0,"depth":2.0}, "shaft_")

func _add_circulation(kind: String, destination: String, position: Vector2, yaw: float, slab_ids: Array, parameters: Dictionary, prefix: String) -> bool:
	var next := document.duplicate(true)
	var id := uid(next,prefix)
	next.circulation.append({"id":id,"kind":kind,"from_level_id":level_id,"to_level_id":destination,
		"slab_ids":slab_ids.duplicate(),"transform":{"position":[position.x,item(level_id).elevation,position.y],"rotation_degrees":[0,yaw,0]},
		"parameters":parameters})
	if not commit(next): return false
	select([id])
	return true

func add_structure(kind: String, position: Vector3, dimensions: Vector3, yaw: float) -> bool:
	var next := document.duplicate(true)
	var id := uid(next,"structure_")
	next.structures.append({"id":id,"level_id":level_id,"kind":kind,"transform":{"position":[position.x,position.y,position.z],"rotation_degrees":[0,yaw,0]},
		"parameters":{"length":dimensions.x,"height":dimensions.y,"width":dimensions.z,"member":0.08,"spacing":0.18}})
	if not commit(next): return false
	select([id])
	return true

func undo() -> bool:
	if undo_stack.is_empty():
		return false
	redo_stack.append(document)
	document = undo_stack.pop_back()
	_clean_selection()
	changed.emit()
	return true

func redo() -> bool:
	if redo_stack.is_empty():
		return false
	undo_stack.append(document)
	document = redo_stack.pop_back()
	_clean_selection()
	changed.emit()
	return true

func update(id: String, fields: Dictionary) -> bool:
	var next := document.duplicate(true)
	item(id, next).merge(fields, true)
	return commit(next)

func selected_vertices(source: Dictionary = document) -> Array:
	var ids: Array = []
	for id: String in selection:
		var element := item(id, source)
		if element.has("point"):
			ids.append(id)
		elif element.has("boundary"):
			for ref: Dictionary in element.boundary:
				var wall := item(ref.wall_id, source)
				ids.append_array([wall.a, wall.b])
		elif element.has("a"):
			ids.append_array([element.a, element.b])
	var unique: Array = []
	for id in ids:
		if id not in unique:
			unique.append(id)
	return unique

func transform_selection(delta: Vector2, angle := 0.0) -> bool:
	var ids := selected_vertices()
	if ids.is_empty():
		return fail("Select a room, wall or vertex first.")
	var center := Vector2.ZERO
	for id: String in ids:
		center += point(id)
	center /= ids.size()
	var next := document.duplicate(true)
	for id: String in ids:
		var p := center + (point(id) - center).rotated(angle) + delta
		item(id, next).point = [p.x, p.y]
	return commit(next)

func add_prop(room: Dictionary, asset: String, at: Vector2) -> bool:
	var next := document.duplicate(true)
	var id := uid(next,"prop_")
	next.furniture.append({"id":id,"asset_id":asset,"room_id":room.id,"level_id":room.level_id,
		"locked":false,"parameters":{},"transform":{"position":[at.x,item(room.level_id).elevation,at.y],
		"rotation_degrees":[0,0,0]}})
	if not commit(next): return false
	select([id])
	return true

func duplicate_selection() -> bool:
	if selection.size()==1 and item(selection[0]).has("asset_id"):
		var prop := item(selection[0]).duplicate(true)
		var copy := document.duplicate(true)
		prop.id = uid(copy,"prop_")
		prop.locked = false
		prop.transform.position[0] += 1
		copy.furniture.append(prop)
		if not commit(copy): return false
		select([prop.id])
		return true
	var next := document.duplicate(true)
	var vertices := {}
	var walls := {}
	var selected_walls: Array = []
	for id: String in selection:
		var element := item(id)
		if element.has("a"):
			selected_walls.append(id)
		elif element.has("boundary"):
			for ref: Dictionary in element.boundary:
				if ref.wall_id not in selected_walls:
					selected_walls.append(ref.wall_id)
	if selected_walls.is_empty():
		return fail("Select rooms or walls to duplicate.")
	for id: String in selected_walls:
		var wall := item(id).duplicate(true)
		for end in ["a", "b"]:
			var old: String = wall[end]
			if not vertices.has(old):
				var v := item(old).duplicate(true)
				v.id = uid(next, "vertex_")
				var p := point(old) + Vector2(1, 1)
				v.point = [p.x, p.y]
				next.vertices.append(v)
				vertices[old] = v.id
			wall[end] = vertices[old]
		wall.id = uid(next, "wall_")
		next.walls.append(wall)
		walls[id] = wall.id
	for room: Dictionary in document.rooms:
		if room.id in selection:
			var copy := room.duplicate(true)
			copy.id = uid(next, "room_")
			for ref: Dictionary in copy.boundary:
				ref.wall_id = walls[ref.wall_id]
			next.rooms.append(copy)
	for opening: Dictionary in document.openings:
		if walls.has(opening.wall_id):
			var copy := opening.duplicate(true)
			copy.id = uid(next, "opening_")
			copy.wall_id = walls[opening.wall_id]
			next.openings.append(copy)
	return commit(next)

func add_opening(wall_id: String, offset: float, kind: String) -> bool:
	var next := document.duplicate(true)
	var id := uid(next,"opening_")
	next.openings.append({"id":id,"wall_id":wall_id,"kind":kind,"offset":offset,
		"width":DOOR_WIDTH if kind=="door" else 1.5,"height":2.04 if kind=="door" else 1.2,
		"sill":0 if kind=="door" else 0.95})
	if not commit(next): return false
	select([id])
	return true

func add_plate(room_id: String, ceiling: bool) -> bool:
	var room := item(room_id)
	if not room.has("boundary"): return fail("Select a room for its floor or ceiling.")
	var next := document.duplicate(true)
	var group := "ceilings" if ceiling else "slabs"
	for e: Dictionary in next[group]:
		if e.get("room_id","")==room_id: return fail("Room already has a " + group + " surface.")
	var points: Array = []
	for p in polygon(room): points.append([p.x,p.y])
	next[group].append({"id":uid(next,"ceiling_" if ceiling else "floor_"),"level_id":room.level_id,
		"room_id":room_id,"polygon":points,"holes":[],"thickness":0.1 if ceiling else 0.15})
	return commit(next)

func add_plate_hole(id: String, a: Vector2, b: Vector2) -> bool:
	var plate := item(id)
	if not plate.has("holes") or plate.level_id != level_id:
		return fail("Select a floor or ceiling on the current level.")
	a = snap(a)
	b = snap(b)
	var rect := Rect2(a,b-a).abs()
	if rect.size.x < EPS or rect.size.y < EPS: return fail("Draw a nonzero opening.")
	var h := PackedVector2Array([rect.position,rect.position+Vector2(rect.size.x,0),rect.end,rect.position+Vector2(0,rect.size.y)])
	var outline := PackedVector2Array()
	for p: Array in plate.polygon: outline.append(Vector2(p[0],p[1]))
	if not Geometry2D.clip_polygons(h,outline).is_empty(): return fail("Opening must lie within the selected plate.")
	var next := document.duplicate(true)
	var points: Array = []
	for p: Vector2 in h: points.append([p.x,p.y])
	item(id,next).holes.append(points)
	return commit(next)

func remove_last_plate_hole(id: String) -> bool:
	var next := document.duplicate(true)
	var plate := item(id,next)
	if not plate.has("holes") or plate.holes.is_empty(): return fail("Selected plate has no manual openings.")
	plate.holes.pop_back()
	return commit(next)

func add_envelope(kind: String) -> bool:
	var outlines: Array = []
	for room: Dictionary in document.rooms:
		if room.level_id != level_id: continue
		var p := polygon(room)
		if outlines.is_empty(): outlines.append(p)
		else:
			var merged := Geometry2D.merge_polygons(outlines[0],p)
			if merged.size()!=1: return fail("Basic envelope needs one connected footprint without courtyard holes.")
			outlines = merged
	if outlines.is_empty(): return fail("Draw rooms before adding an envelope.")
	var next := document.duplicate(true)
	var points: Array = []
	for p: Vector2 in outlines[0]: points.append([p.x,p.y])
	if kind=="foundation":
		var margin := 0.0
		for wall: Dictionary in next.walls:
			if wall.level_id==level_id: margin = maxf(margin,wall.thickness/2)
		var grown := Geometry2D.offset_polygon(outlines[0],margin,Geometry2D.JOIN_MITER)
		if grown.size()!=1: return fail("Foundation offset could not be resolved.")
		points.clear()
		for p: Vector2 in grown[0]: points.append([p.x,p.y])
		next.foundations.append({"id":uid(next,"foundation_"),"level_id":level_id,"kind":"slab","polygon":points,"parameters":{"depth":0.3}})
	else:
		next.roofs.append({"id":uid(next,"roof_"),"level_id":level_id,"kind":kind,"polygon":points,"parameters":{"pitch":18,"overhang":0.35}})
	return commit(next)

func delete_selection() -> bool:
	var next := document.duplicate(true)
	# References are validated at commit; deleting a used wall is refused, never cascaded silently.
	for group in ["slabs","ceilings"]:
		next[group] = next[group].filter(func(e): return e.get("room_id","") not in selection)
	for group in ["rooms", "walls", "vertices", "openings", "slabs", "ceilings", "roofs", "foundations", "circulation", "structures", "furniture"]:
		next[group] = next[group].filter(func(e): return e.id not in selection)
	return commit(next)

func normalize(source: Dictionary) -> bool:
	# Merge coincident vertices before splitting crossings and collinear overlaps.
	var aliases := {}
	for v: Dictionary in source.vertices:
		for other: Dictionary in source.vertices:
			if other.id == v.id:
				break
			if other.level_id == v.level_id and point(v.id, source).distance_to(point(other.id, source)) < EPS:
				aliases[v.id] = aliases.get(other.id, other.id)
				break
	for wall: Dictionary in source.walls:
		wall.a = aliases.get(wall.a, wall.a)
		wall.b = aliases.get(wall.b, wall.b)
	# Preserve externally referenced vertex IDs rather than silently rebind unknown semantics.
	for group in ["conditions", "locks", "anchors"]:
		for e: Dictionary in source[group]:
			if aliases.has(e.get("element_id", "")):
				return fail("Cannot merge referenced vertex " + e.element_id)
	source.vertices = source.vertices.filter(func(v): return not aliases.has(v.id))
	var original: Array = source.walls.duplicate(true)
	for wall: Dictionary in original:
		var a := point(wall.a, source)
		var b := point(wall.b, source)
		if a.distance_to(b) < EPS:
			return fail("Edit collapses wall " + wall.id)
		for other: Dictionary in original:
			if other.level_id != wall.level_id or other.id == wall.id:
				continue
			var hit: Variant = Geometry2D.segment_intersects_segment(a, b, point(other.a, source), point(other.b, source))
			if hit != null:
				var previous_level := level_id
				level_id = wall.level_id
				vertex(source, hit)
				level_id = previous_level
	var replacements := {}
	var segments: Array = []
	for wall: Dictionary in original:
		var a := point(wall.a, source)
		var b := point(wall.b, source)
		var cuts: Array = []
		for v: Dictionary in source.vertices:
			if v.level_id == wall.level_id:
				var p := point(v.id, source)
				if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < EPS:
					cuts.append({"id": v.id, "t": (p - a).dot(b - a) / a.distance_squared_to(b)})
		cuts.sort_custom(func(x, y): return x.t < y.t)
		if cuts.size() > 2:
			if not wall.get("overrides", {}).is_empty() or not wall.get("parameters", {}).is_empty():
				return fail("Cannot split wall with manual parameters/overrides: " + wall.id)
			for group in ["conditions", "locks", "anchors"]:
				for e: Dictionary in source[group]:
					if e.get("element_id", "") == wall.id:
						return fail("Cannot split referenced wall " + wall.id)
		var refs: Array = []
		for i in cuts.size() - 1:
			var segment := wall.duplicate(true)
			segment.id = wall.id if i == 0 else uid(source, "wall_")
			segment.a = cuts[i].id
			segment.b = cuts[i + 1].id
			if i > 0:
				source.walls.append(segment)
			segments.append(segment)
			refs.append({"wall_id": segment.id, "reversed": false})
			for opening: Dictionary in source.openings:
				if opening.wall_id != wall.id:
					continue
				var start: float = cuts[i].t * a.distance_to(b)
				var end: float = cuts[i + 1].t * a.distance_to(b)
				if opening.offset < end - EPS and opening.offset + opening.width > end + EPS:
					return fail("Junction crosses opening " + opening.id)
				if opening.offset >= start - EPS and opening.offset + opening.width <= end + EPS:
					opening.wall_id = segment.id
					opening.offset -= start
		replacements[wall.id] = refs
	# Deduplicate spans, preserving the first authored edge and its orientation.
	var unique: Array = []
	var duplicates := {}
	for segment: Dictionary in segments:
		var found := false
		for prior: Dictionary in unique:
			if prior.level_id == segment.level_id and ((prior.a == segment.a and prior.b == segment.b) or (prior.a == segment.b and prior.b == segment.a)):
				var left := prior.duplicate(true)
				var right := segment.duplicate(true)
				for key in ["id", "a", "b"]:
					left.erase(key)
					right.erase(key)
				if left != right:
					return fail("Overlapping walls have incompatible properties: " + prior.id + ", " + segment.id)
				duplicates[segment.id] = {"wall_id": prior.id, "reversed": prior.a != segment.a}
				found = true
				break
		if not found:
			unique.append(segment)
	for room: Dictionary in source.rooms:
		var boundary: Array = []
		for ref: Dictionary in room.boundary:
			var parts: Array = replacements.get(ref.wall_id, [ref]).duplicate(true)
			if ref.reversed:
				parts.reverse()
			for part: Dictionary in parts:
				var mapped: Dictionary = duplicates.get(part.wall_id, part).duplicate(true)
				mapped.reversed = bool(mapped.reversed) != bool(ref.reversed)
				boundary.append(mapped)
		room.boundary = boundary
	for opening: Dictionary in source.openings:
		if duplicates.has(opening.wall_id):
			var mapping: Dictionary = duplicates[opening.wall_id]
			if mapping.reversed:
				var wall: Dictionary = unique.filter(func(w): return w.id == mapping.wall_id)[0]
				opening.offset = point(wall.a, source).distance_to(point(wall.b, source)) - opening.offset - opening.width
			opening.wall_id = mapping.wall_id
	for group in ["conditions", "locks", "anchors"]:
		for e: Dictionary in source[group]:
			if duplicates.has(e.get("element_id", "")):
				return fail("Cannot merge referenced wall " + e.element_id)
	source.walls = unique
	for opening: Dictionary in source.openings:
		var wall := item(opening.wall_id, source)
		if wall.is_empty():
			continue # Schema validator reports dangling references.
		if opening.offset < 0 or opening.offset + opening.width > point(wall.a, source).distance_to(point(wall.b, source)) + EPS or opening.sill + opening.height > wall.height + EPS:
			return fail("Opening exceeds wall: " + opening.id)
	for room: Dictionary in source.rooms:
		# Invalid references are handled by schema validation before polygon derivation.
		for ref: Dictionary in room.boundary:
			if item(ref.wall_id, source).is_empty():
				return fail("Room references missing wall: " + room.id)
		var poly := polygon(room, source)
		for i in poly.size():
			for j in range(i + 1, poly.size()):
				if j == i + 1 or (i == 0 and j == poly.size() - 1):
					continue
				if Geometry2D.segment_intersects_segment(poly[i], poly[(i + 1) % poly.size()], poly[j], poly[(j + 1) % poly.size()]) != null:
					return fail("Room boundary crosses itself: " + room.id)
		if Geometry2D.triangulate_polygon(poly).is_empty():
			return fail("Room polygon is degenerate or self-intersecting: " + room.id)
	return true

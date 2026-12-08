extends RefCounted
## Source checks complement, and never replace, actual controller/navigation acceptance.
const Model := preload("editor_model.gd")
var model := Model.new()

func check(document: Dictionary, radius: float, height: float, navigation_width := 0.0) -> Array:
	var errors := model.store.validate(document)
	if not errors.is_empty(): return errors
	model.reset(document)
	var adjacent := {}
	var reachable: Array = []
	for room: Dictionary in document.rooms:
		adjacent[room.id] = []
		var remaining: Array = [model.polygon(room)]
		for slab: Dictionary in document.slabs:
			if slab.level_id!=room.level_id: continue
			var outline := PackedVector2Array()
			for p in slab.polygon: outline.append(Vector2(p[0],p[1]))
			var next: Array = []
			for p: PackedVector2Array in remaining: next.append_array(Geometry2D.clip_polygons(p,outline))
			remaining = next
		if not remaining.is_empty(): errors.append({"path":room.id,"code":"missing_floor","message":"Room footprint is not fully supported by source floor slabs."})
	for opening: Dictionary in document.openings:
		if opening.kind!="door" and opening.kind!="custom": continue
		if opening.width<navigation_width:
			errors.append({"path":opening.id,"code":"navigation_clearance","message":"Passage width is below current game nav voxel erosion plus frame allowance (%.2f m)." % navigation_width})
		if opening.sill>0.001 or opening.width-0.05<2*radius+0.05 or opening.height-0.025<height+0.05:
			errors.append({"path":opening.id,"code":"clearance","message":"Passage does not meet the target controller's standing clearance including frame."})
			continue
		var rooms: Array = []
		for room: Dictionary in document.rooms:
			for edge: Dictionary in room.boundary:
				if edge.wall_id==opening.wall_id: rooms.append(room.id)
		for id: String in rooms:
			if rooms.size()==1 and id not in reachable: reachable.append(id)
			for other: String in rooms:
				if other!=id and other not in adjacent[id]: adjacent[id].append(other)
	var stairs := preload("circulation.gd").new().build(document)
	if not stairs.ok: errors.append_array(stairs.errors)
	else:
		for link: Dictionary in stairs.links:
			var stair := model.item(link.id)
			if link.width<maxf(2*radius+0.05,navigation_width):
				errors.append({"path":link.id,"code":"circulation_clearance","message":"Stair width is below controller/navigation clearance."})
			var owners: Array = []
			for room: Dictionary in document.rooms:
				var p: Vector3 = link.start if room.level_id==stair.from_level_id else link.end
				if room.level_id in [stair.from_level_id,stair.to_level_id] and Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),model.polygon(room)):
					owners.append(room.id)
			for id: String in owners:
				for other: String in owners:
					if other!=id and other not in adjacent[id]: adjacent[id].append(other)
	var cursor := 0
	while cursor<reachable.size():
		for id: String in adjacent[reachable[cursor]]:
			if id not in reachable: reachable.append(id)
		cursor += 1
	for room: Dictionary in document.rooms:
		if room.id not in reachable: errors.append({"path":room.id,"code":"unreachable_room","message":"No source door/opening route from an exterior entrance."})
	return errors

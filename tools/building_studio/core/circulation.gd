extends RefCounted
## Circulation plans share one source for geometry, plate cuts and navigation anchors.
const Model := preload("editor_model.gd")
var model := Model.new()
var errors: Array = []
var cells: Array = []
var cuts: Array = []
var links: Array = []

func build(document: Dictionary) -> Dictionary:
	errors = model.store.validate(document)
	cells.clear()
	cuts.clear()
	links.clear()
	if not errors.is_empty(): return {"ok":false,"errors":errors}
	model.reset(document)
	for element: Dictionary in document.circulation:
		if element.kind == "elevator_shaft":
			_shaft(element)
		else:
			_stair(element)
	return {"ok":errors.is_empty(),"errors":errors,"cells":cells,"cuts":cuts,"links":links}

func fail(id: String, text: String) -> void:
	errors.append({"path":id,"code":"circulation","message":text})

func _point(e: Dictionary, p: Vector2) -> Vector2:
	var position: Array = e.transform.position
	return Vector2(position[0],position[2])+p.rotated(-deg_to_rad(e.transform.rotation_degrees[1]))

func _rectangle(e: Dictionary, start: Vector2, direction: Vector2, length: float, width: float) -> PackedVector2Array:
	var n := Vector2(-direction.y,direction.x)*width/2
	return PackedVector2Array([_point(e,start-n),_point(e,start+direction*length-n),_point(e,start+direction*length+n),_point(e,start+n)])

func _cell(e: Dictionary, polygon: PackedVector2Array, low: float, high: float) -> void:
	var source := {"id":e.id,"level_id":e.from_level_id}
	cells.append({"element":source,"p":polygon,"y0":low,"y1":high,"role":"structure"})

func _shaft(e: Dictionary) -> void:
	var lower: float = model.item(e.from_level_id).elevation
	var upper: float = model.item(e.to_level_id).elevation
	if upper <= lower or not is_equal_approx(e.transform.position[1], lower):
		fail(e.id, "Shaft needs ascending levels and a base at the lower level elevation.")
		return
	if e.transform.rotation_degrees[0] != 0 or e.transform.rotation_degrees[2] != 0 or not e.get("overrides", {}).is_empty():
		fail(e.id, "Shaft needs yaw-only rotation and generated geometry.")
		return
	if not e.slab_ids.is_empty():
		fail(e.id, "Leave shaft slab IDs empty. The shaft cuts every plate it crosses.")
		return
	for key in ["width", "depth"]:
		var size: Variant = e.parameters.get(key, 2.0)
		if not (size is int or size is float) or not is_finite(float(size)) or size < 0.1:
			fail(e.id, "Shaft %s must be a finite number of at least 0.1 m." % key)
			return
	var width: float = e.parameters.get("width", 2.0)
	var depth: float = e.parameters.get("depth", 2.0)
	var footprint := _rectangle(e, Vector2(-width / 2, 0), Vector2.RIGHT, width, depth)
	if Geometry2D.triangulate_polygon(footprint).is_empty():
		fail(e.id, "Shaft footprint is degenerate.")
		return
	for plate: Dictionary in model.document.slabs:
		if plate.level_id != e.to_level_id: continue
		var outline := PackedVector2Array()
		for p: Array in plate.polygon: outline.append(Vector2(p[0], p[1]))
		if not Geometry2D.intersect_polygons(footprint, outline).is_empty():
			cuts.append({"element":e, "p":footprint, "shaft_span":[lower, upper]})
			return
	fail(e.id, "Shaft footprint must cross a destination floor slab.")

func _stair(e: Dictionary) -> void:
	if e.kind=="ladder":
		_ladder(e)
		return
	if e.kind not in ["straight_stair","l_stair","u_stair"]:
		fail(e.id,"This circulation kind has not been implemented yet: "+e.kind)
		return
	if not e.get("overrides",{}).is_empty():
		fail(e.id,"Manual circulation overrides are not supported by the stair planner.")
		return
	var params: Dictionary = e.parameters
	for key in ["width","tread","riser"]:
		var value: Variant = params.get(key,{"width":1.4,"tread":0.3,"riser":0.18}[key])
		if not (value is int or value is float) or not is_finite(float(value)) or value<=0:
			fail(e.id,key+" must be a finite positive number.")
			return
	var width: float = params.get("width",1.4)
	var tread: float = params.get("tread",0.3)
	var max_riser: float = params.get("riser",0.18)
	var from := model.item(e.from_level_id)
	var to := model.item(e.to_level_id)
	var rise: float = to.elevation-from.elevation
	if rise<=0 or width<0.8 or tread<0.24 or max_riser>0.22 or e.transform.rotation_degrees[0]!=0 or e.transform.rotation_degrees[2]!=0:
		fail(e.id,"Stairs need ascending levels, width >= 0.8 m, tread >= 0.24 m, riser <= 0.22 m and yaw-only rotation.")
		return
	if absf(e.transform.position[1]-from.elevation)>0.001:
		fail(e.id,"Stair base must match its source level elevation.")
		return
	var count := ceili(rise/max_riser)
	if count>512 or count<2:
		fail(e.id,"Stair rise needs 2-512 treads; link closer levels.")
		return
	if e.slab_ids.is_empty():
		fail(e.id,"Link at least one destination slab to the stair opening.")
		return
	for id: String in e.slab_ids:
		if model.item(id).level_id!=e.to_level_id:
			fail(e.id,"Linked slabs must belong to the destination level.")
			return
	var first: int = count if e.kind=="straight_stair" else floori(count/2.0)
	var flights: Array = [{"start":Vector2.ZERO,"direction":Vector2.RIGHT,"steps":int(first)}]
	var r1 := float(first)*tread
	if e.kind in ["l_stair","u_stair"]:
		var landing := _rectangle(e,Vector2(r1,0),Vector2.RIGHT,width,width)
		_cell(e,landing,from.elevation,from.elevation+rise*float(first)/count)
		cuts.append({"element":e,"p":landing})
		if e.kind=="l_stair":
			flights.append({"start":Vector2(r1+width/2,width/2),"direction":Vector2.DOWN,"steps":count-int(first)})
		else:
			var second_landing := _rectangle(e,Vector2(r1,width),Vector2.RIGHT,width,width)
			_cell(e,second_landing,from.elevation,from.elevation+rise*float(first)/count)
			cuts.append({"element":e,"p":second_landing})
			flights.append({"start":Vector2(r1,width),"direction":Vector2.LEFT,"steps":count-int(first)})
	var n := 0
	for flight: Dictionary in flights:
		var footprint := _rectangle(e,flight.start,flight.direction,flight.steps*tread,width)
		cuts.append({"element":e,"p":footprint})
		for i in int(flight.steps):
			n += 1
			var p := _rectangle(e,flight.start+flight.direction*tread*i,flight.direction,tread,width)
			_cell(e,p,from.elevation,from.elevation+rise*n/count)
	var last: Dictionary = flights[-1]
	var end: Vector2 = last.start+last.direction*last.steps*tread
	var top_landing := _rectangle(e,end,last.direction,width,width)
	_cell(e,top_landing,to.elevation-0.15,to.elevation)
	_rails(e,[top_landing])
	var start_world := _point(e,Vector2(-0.5,0))
	var end_world := _point(e,end+last.direction*width*0.5)
	var start_position := Vector3(start_world.x,from.elevation,start_world.y)
	var end_position := Vector3(end_world.x,to.elevation,end_world.y)
	var walk_points: Array[Vector3] = [start_position]
	if e.kind in ["l_stair", "u_stair"]:
		var landing_y: float = from.elevation + rise * float(first) / count
		var corner := _point(e, Vector2(r1 + width / 2.0, 0))
		walk_points.append(Vector3(corner.x, landing_y, corner.y))
		if e.kind == "u_stair":
			var turn := _point(e, Vector2(r1 + width / 2.0, width))
			walk_points.append(Vector3(turn.x, landing_y, turn.y))
	walk_points.append(end_position)
	links.append({"id":e.id,"start":start_position,"end":end_position,"steps":count,"riser":rise/count,"width":width,"walk_points":walk_points})

func _ladder(e: Dictionary) -> void:
	var lower := model.item(e.from_level_id)
	var upper := model.item(e.to_level_id)
	var rise: float = upper.elevation-lower.elevation
	var width: Variant = e.parameters.get("width",1.4)
	if not (width is int or width is float) or not is_finite(float(width)) or width<1.2 or width>4 or rise<=0 or rise>15:
		fail(e.id,"Ladder needs ascending levels at most 15 m apart and a finite width of 1.2-4 m."); return
	if e.transform.rotation_degrees[0]!=0 or e.transform.rotation_degrees[2]!=0 or absf(e.transform.position[1]-lower.elevation)>0.001 or not e.get("overrides",{}).is_empty():
		fail(e.id,"Ladder needs yaw-only rotation, base at its lower elevation and no unsupported overrides."); return
	if e.slab_ids.is_empty(): fail(e.id,"Ladder needs linked destination slabs."); return
	for id: String in e.slab_ids:
		if model.item(id).level_id!=upper.id: fail(e.id,"Ladder slabs must belong to its upper level."); return
	var source := {"id":e.id,"level_id":lower.id,"material_id":"pbr_metal_painted_grey"}
	for x: float in [-float(width)/2,float(width)/2]:
		cells.append({"element":source,"p":_rectangle(e,Vector2(x-0.04,0),Vector2.RIGHT,0.08,0.08),"y0":lower.elevation,"y1":upper.elevation+1,"role":"structure"})
	var count := ceili(rise/0.28)
	for i in range(1,count+1):
		var top: float = lower.elevation+rise*i/count-0.12
		cells.append({"element":source,"p":_rectangle(e,Vector2(-float(width)/2,0),Vector2.RIGHT,width,0.06),"y0":top-0.04,"y1":top,"role":"structure"})
	cuts.append({"element":e,"p":_rectangle(e,Vector2(-float(width)/2,0),Vector2.RIGHT,width,2.4)})
	# The opening is centred on the ladder; the climber steps off over its near edge.
	_rails(e,[_rectangle(e,Vector2(-float(width)/2,-1.4),Vector2.RIGHT,width,0.4)])
	var start := _point(e,Vector2(0,0.6))
	var end := _point(e,Vector2(0,-1.8))
	links.append({"id":e.id,"start":Vector3(start.x,lower.elevation,start.y),"end":Vector3(end.x,upper.elevation,end.y),"width":width,"kind":"ladder"})

## Guard rails on the destination floor around this element's opening. They stay off the exits and
## wherever a wall already closes the edge. parameters.rails = false leaves them out.
func _rails(e: Dictionary, exits: Array) -> void:
	if not e.parameters.get("rails", true): return
	var upper := model.item(e.to_level_id)
	var source := {"id":e.id,"level_id":e.to_level_id}
	var holes: Array = []
	for cut: Dictionary in cuts:
		if cut.element.id != e.id: continue
		var p: PackedVector2Array = cut.p.duplicate()
		var area := 0.0
		for i in p.size(): area += p[i].cross(p[(i+1)%p.size()])
		if area < 0: p.reverse()
		holes.append(p)
	var walls: Array = []
	for wall: Dictionary in model.document.walls:
		if wall.level_id != e.to_level_id: continue
		var a := model.point(wall.a)
		var b := model.point(wall.b)
		var along := (b-a).normalized()
		var n: Vector2 = along.orthogonal() * (wall.thickness/2.0 + 0.15)
		walls.append(PackedVector2Array([a-along*0.15-n, b+along*0.15-n, b+along*0.15+n, a-along*0.15+n]))
	var drawn := {}
	for hole: PackedVector2Array in holes:
		for i in hole.size():
			var a := hole[i]
			var b := hole[(i+1)%hole.size()]
			var length := a.distance_to(b)
			var along := (b-a)/length
			var outward := Vector2(along.y,-along.x)
			var marks: Array = [0.0,length]
			for other: PackedVector2Array in holes + exits + walls:
				for k in other.size():
					var hit: Variant = Geometry2D.segment_intersects_segment(a,b,other[k],other[(k+1)%other.size()])
					if hit != null: marks.append((hit-a).dot(along))
					if Geometry2D.get_closest_point_to_segment(other[k],a,b).distance_to(other[k]) < 0.01:
						marks.append((other[k]-a).dot(along))
			marks.sort()
			var from := -1.0
			var to := -1.0
			for k in marks.size()-1:
				if marks[k+1]-marks[k] < 0.001: continue
				var mid: Vector2 = a+along*(marks[k]+marks[k+1])*0.5
				var inside := func(zone, p: Vector2): return Geometry2D.is_point_in_polygon(p,zone)
				var open: bool = (holes + exits).any(inside.bind(mid+outward*0.01)) or walls.any(inside.bind(mid))
				if open:
					_rail(source,a,along,outward,from,to,upper.elevation,drawn)
					from = -1.0
					continue
				if from < 0: from = marks[k]
				to = marks[k+1]
			_rail(source,a,along,outward,from,to,upper.elevation,drawn)

func _rail(source: Dictionary, a: Vector2, along: Vector2, outward: Vector2, from: float, to: float, floor_y: float, drawn: Dictionary) -> void:
	if from < 0 or to-from < 0.15: return
	var start := a+along*from+outward*0.035
	var end := a+along*to+outward*0.035
	# Two flights side by side can share an edge.
	var key := str(((start+end)*0.5).snapped(Vector2.ONE*0.05))
	if drawn.has(key): return
	drawn[key] = true
	var n := outward*0.03
	var bar := PackedVector2Array([start-n,end-n,end+n,start+n])
	for band: Array in [[0.46,0.52],[0.94,1.0]]:
		cells.append({"element":source,"p":bar,"y0":floor_y+band[0],"y1":floor_y+band[1],"role":"trim","rail":true})
	var posts := maxi(1,ceili(start.distance_to(end)/1.2))
	for i in posts+1:
		var c := start.lerp(end,float(i)/posts)
		var h := along*0.03
		cells.append({"element":source,"p":PackedVector2Array([c-h-n,c+h-n,c+h+n,c-h+n]),"y0":floor_y,"y1":floor_y+1.0,"role":"trim","rail":true})

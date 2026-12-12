extends RefCounted
## Pure geometry shared by the standalone preview and the target-project exporter.
const Model := preload("editor_model.gd")
const Circulation := preload("circulation.gd")
const EPS := 0.00001
const ROLES := {"interior":"pbr_drywall_cream", "exterior":"pbr_drywall_white", "edge":"pbr_drywall_white",
	"trim":"pbr_planks_white", "floor":"pbr_tile_cream", "ceiling":"pbr_drywall_white",
	"roof":"pbr_metal_painted_grey", "structure":"pbr_concrete_grey"}
const FINISHES := {"maintained":"clean","worn":"aged","abandoned":"abandoned"}
var finishes := {}
var model := Model.new()
var cells: Array = []
var cell_bounds: Array[Rect2] = []
var room_polygons := {}
var buffers := {}
var errors: Array = []

func issue(id: String, message: String) -> void:
	errors.append({"path":id, "code":"geometry", "message":message})

func key(element: Dictionary, role: String) -> String:
	var profile := model.item(element.get("profile_id", ""))
	# Roofs, stairs and structures carry no profile of their own: they take the building's first.
	if not element.has("profile_id") and not model.document.material_profiles.is_empty():
		profile = model.document.material_profiles[0]
	var roles: Dictionary = profile.get("roles", ROLES)
	var base: String = element.get("material_id", element.get("materials", {}).get(role, roles.get(role, ROLES[role])))
	if finishes.has(element.id): return base.get_slice("@",0)+"@"+finishes[element.id]
	return base

func poly(value: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p: Array in value: result.append(Vector2(p[0],p[1]))
	return result

func area(p: PackedVector2Array) -> float:
	var sum := 0.0
	for i in p.size(): sum += p[i].cross(p[(i+1)%p.size()])
	return sum * 0.5

func build(document: Dictionary, material: Callable = Callable()) -> Dictionary:
	errors = model.store.validate(document)
	cells.clear()
	cell_bounds.clear()
	room_polygons.clear()
	buffers.clear()
	if not errors.is_empty(): return {"ok":false, "errors":errors}
	model.reset(document)
	for room: Dictionary in document.rooms:
		if not room_polygons.has(room.level_id): room_polygons[room.level_id] = []
		room_polygons[room.level_id].append(model.polygon(room))
	var normalized := document.duplicate(true)
	if not model.normalize(normalized):
		issue(document.id, model.error)
		return {"ok":false, "errors":errors}
	if normalized != document:
		issue(document.id, "Graph must be normalized by the editor before generation.")
	var circulation := Circulation.new().build(document)
	if not circulation.ok: errors.append_array(circulation.errors)
	else: cells.append_array(circulation.cells)
	var foundations := preload("foundations.gd").new().build(document)
	if not foundations.ok: errors.append_array(foundations.errors)
	else: cells.append_array(foundations.cells)
	# Furniture is placed against finished architecture by the game catalog planner.
	finishes.clear()
	var missing := {}
	for layer: Dictionary in document.conditions:
		var id: String = layer.element_id
		var target := model.item(id)
		if finishes.has(id) or missing.has(id):
			issue(id,"Only one condition per element is supported.")
		elif not layer.parameters.is_empty() or not layer.get("overrides",{}).is_empty():
			issue(id,"Unsupported custom condition parameters.")
		elif layer.state=="structurally_damaged":
			if target in document.structures or target in document.roofs: missing[id] = true
			else: issue(id,"Structural removal requires a roof section or structural member.")
		elif target in document.walls or target in document.slabs or target in document.ceilings or target in document.roofs or target in document.structures:
			finishes[id] = FINISHES[layer.state]
		else: issue(id,"This element does not support a surface condition.")
	for wall: Dictionary in document.walls:
		if wall.thickness<=EPS or wall.height<=EPS:
			issue(wall.id,"Wall dimensions are below geometry tolerance.")
			continue
		if not wall.get("overrides", {}).is_empty() or not wall.get("parameters", {}).is_empty():
			issue(wall.id, "Manual wall geometry requires the advanced architecture phase.")
		_wall(wall)
		_frames(wall)
	for group in ["slabs", "ceilings"]:
		for plate: Dictionary in document[group]:
			if not plate.get("overrides", {}).is_empty():
				issue(plate.id, "Manual plate overrides are not supported yet.")
				continue
			var p := poly(plate.polygon)
			var indices := Geometry2D.triangulate_polygon(p)
			if indices.is_empty():
				issue(plate.id, "Invalid plate polygon.")
				continue
			var level := model.item(plate.level_id)
			var thickness: float = plate.thickness
			var top: float = level.elevation
			var role := "floor"
			if group == "ceilings":
				top += level.height + thickness
				role = "ceiling"
			if not is_finite(thickness) or thickness <= 0:
				issue(plate.id, "Thickness must be finite and positive.")
				continue
			var masks: Array = []
			for hole: Array in plate.get("holes",[]):
				var h := poly(hole)
				var hi := Geometry2D.triangulate_polygon(h)
				if hi.is_empty(): issue(plate.id,"Invalid hole polygon."); continue
				var outside := Geometry2D.clip_polygons(h,p)
				if not outside.is_empty(): issue(plate.id,"Manual holes must lie within their plate."); continue
				for j in range(0,hi.size(),3):
					masks.append(PackedVector2Array([h[hi[j]],h[hi[j+1]],h[hi[j+2]]]))
			if circulation.ok:
				for cut: Dictionary in circulation.cuts:
					if cut.has("shaft_span"):
						var span: Array = cut.shaft_span
						if minf(top, span[1]) - maxf(top - thickness, span[0]) > EPS:
							masks.append(cut.p)
					elif (group=="slabs" and plate.id in cut.element.slab_ids) or (group=="ceilings" and plate.level_id==cut.element.from_level_id):
						masks.append(cut.p)
			for i in range(0, indices.size(), 3):
				for part: PackedVector2Array in _subtract(PackedVector2Array([p[indices[i]],p[indices[i+1]],p[indices[i+2]]]),masks,plate.id):
					_add_cell(plate,part,top-thickness,top,role)
	for c: Dictionary in cells:
		var p: PackedVector2Array = c.p
		var bounds := Rect2(p[0], Vector2.ZERO)
		for point in p: bounds = bounds.expand(point)
		cell_bounds.append(bounds)
	_check_plate_conflicts()
	var building := Node3D.new()
	building.name = document.id
	if foundations.ok:
		for i in foundations.anchors.size():
			var anchor: Dictionary = foundations.anchors[i]
			var marker := Marker3D.new()
			marker.name = "TerrainSupport_%s_%d" % [anchor.element_id, i + 1]
			marker.position=anchor.position
			marker.set_meta("element_id",anchor.element_id)
			marker.set_meta("terrain_support",true)
			marker.set_meta("excavation_required",anchor.excavation_required)
			building.add_child(marker)
	_structures(document.structures.filter(func(e): return not missing.has(e.id)),building)
	for i in cells.size(): _cell_faces(i)
	var roof_plans: Array = []
	for roof: Dictionary in document.roofs:
		if missing.has(roof.id): continue
		var level := model.item(roof.level_id)
		var planned := preload("roofs.gd").new().build(roof,level.elevation+level.height)
		if not planned.ok: errors.append_array(planned.errors)
		else: roof_plans.append({"roof":roof,"facets":planned.facets})
	for i in roof_plans.size(): _roof(roof_plans,i,building)
	if not errors.is_empty():
		building.free()
		return {"ok":false, "errors":errors}
	for name: String in buffers:
		var mesh := ArrayMesh.new()
		for mat_key: String in buffers[name]:
			var tool: SurfaceTool = buffers[name][mat_key]
			tool.generate_tangents()
			tool.commit(mesh)
			var index := mesh.get_surface_count()-1
			mesh.surface_set_name(index, mat_key)
			if material.is_valid(): mesh.surface_set_material(index, material.call(mat_key))
		var instance := MeshInstance3D.new()
		instance.name = name
		instance.mesh = mesh
		instance.set_meta("element_id", name.get_slice("__",1))
		building.add_child(instance)
	for c: Dictionary in cells:
		var body := StaticBody3D.new()
		body.name = "Collision_" + c.element.id
		body.collision_layer = 1
		body.collision_mask = 0
		body.set_meta("element_id", c.element.id)
		var mat_key := key(c.element,c.role)
		var physical := "glass" if "glass" in mat_key else ("wood" if "wood" in mat_key or "planks" in mat_key else ("metal" if "metal" in mat_key or "steel" in mat_key else "concrete"))
		body.set_meta("surface", physical)
		body.set_meta("pen_resist", 4.0 if physical=="glass" else (28.0 if physical=="metal" else 14.0))
		body.set_meta("thickness", c.element.get("thickness", c.y1-c.y0))
		var shape := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for p: Vector2 in c.p:
			points.append(Vector3(p.x,c.y0,p.y))
			points.append(Vector3(p.x,c.y1,p.y))
		shape.points = points
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		building.add_child(body)
	return {"ok":true, "node":building, "errors":[], "cells":cells.size(), "circulation_links":circulation.links,
		"circulation_cuts":circulation.cuts}

func _check_plate_conflicts() -> void:
	var reported := {}
	for i in cells.size():
		var floor_cell: Dictionary = cells[i]
		if floor_cell.role != "floor": continue
		for j in cells.size():
			var ceiling_cell: Dictionary = cells[j]
			if ceiling_cell.role != "ceiling": continue
			if minf(floor_cell.y1,ceiling_cell.y1)-maxf(floor_cell.y0,ceiling_cell.y0)<=EPS: continue
			if not cell_bounds[i].intersects(cell_bounds[j]): continue
			var pair: String = floor_cell.element.id + ":" + ceiling_cell.element.id
			if reported.has(pair): continue
			for overlap: PackedVector2Array in Geometry2D.intersect_polygons(floor_cell.p,ceiling_cell.p):
				if absf(area(overlap))>EPS:
					issue(floor_cell.element.id,"Floor overlaps ceiling " + ceiling_cell.element.id + "; adjust level heights or plate thicknesses.")
					reported[pair] = true
					break

func _add_cell(e: Dictionary, p: PackedVector2Array, low: float, high: float, role: String) -> void:
	if area(p) < 0: p.reverse()
	cells.append({"element":e, "p":p, "y0":low, "y1":high, "role":role})

func _wall(w: Dictionary) -> void:
	var a := model.point(w.a)
	var b := model.point(w.b)
	var length := a.distance_to(b)
	var d := (b-a).normalized()
	var footprint := _footprint(w)
	var xs: Array = [0.0,length]
	var ys: Array = [0.0,w.height]
	var holes: Array = model.document.openings.filter(func(o): return o.wall_id == w.id)
	for o: Dictionary in holes:
		xs.append_array([o.offset,o.offset+o.width])
		ys.append_array([o.sill,o.sill+o.height])
	for i in holes.size():
		for j in range(i+1,holes.size()):
			var x: Dictionary = holes[i]
			var y: Dictionary = holes[j]
			if Rect2(x.offset,x.sill,x.width,x.height).intersection(Rect2(y.offset,y.sill,y.width,y.height)).has_area():
				issue(w.id, "Openings overlap: " + x.id + ", " + y.id)
	xs.sort()
	ys.sort()
	var base: float = model.item(w.level_id).elevation
	for i in xs.size()-1:
		for j in ys.size()-1:
			if xs[i+1]-xs[i] < EPS or ys[j+1]-ys[j] < EPS: continue
			var center := Vector2((xs[i]+xs[i+1])/2, (ys[j]+ys[j+1])/2)
			var cut := false
			for o: Dictionary in holes:
				if Rect2(o.offset,o.sill,o.width,o.height).has_point(center): cut = true
			if cut: continue
			# The end cells keep whatever the corner join added past the vertex.
			var part := footprint
			var across := Vector2(d.y,-d.x)
			if i > 0: part = _halfplane(part, a+d*xs[i], a+d*xs[i]+across, true)
			if i < xs.size()-2: part = _halfplane(part, a+d*xs[i+1], a+d*xs[i+1]+across, false)
			part = _distinct(part)
			if part.size() >= 3 and absf(area(part)) > EPS:
				_add_cell(w, part, base+ys[j],base+ys[j+1],"interior")

## A wall's convex plan outline, joined to its neighbours: corners are mitred, a branch stops at
## the face of the wall it meets, and a wall running straight on (or ending free) stays square.
func _footprint(w: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	for vertex: String in [w.a, w.b]:
		points.append_array(_wall_end(w, vertex))
	var hull := Geometry2D.convex_hull(points)
	hull.remove_at(hull.size()-1)
	return _distinct(hull)

func _direction(wall: Dictionary, vertex: String) -> Vector2:
	return (model.point(wall.b if wall.a == vertex else wall.a) - model.point(vertex)).normalized()

func _wall_end(w: Dictionary, vertex: String) -> PackedVector2Array:
	var v := model.point(vertex)
	var u := _direction(w, vertex)
	var half: float = w.thickness / 2.0
	var side := Vector2(-u.y,u.x)
	var joined: Array = model.document.walls.filter(func(o): return o.a == vertex or o.b == vertex)
	var square := PackedVector2Array([v+side*half, v-side*half])
	if joined.size() < 2: return square
	# The wall running straight through the junction, if any: the heaviest collinear pair.
	var through: Array = []
	var weight := 0.0
	for i in joined.size():
		for j in range(i+1, joined.size()):
			if _direction(joined[i], vertex).dot(_direction(joined[j], vertex)) > -0.999: continue
			var heavy: float = joined[i].thickness*joined[i].height + joined[j].thickness*joined[j].height
			if heavy > weight + EPS:
				weight = heavy
				through = [joined[i], joined[j]]
	if not through.is_empty():
		if through[0].id == w.id or through[1].id == w.id: return square
		var along := _direction(through[0], vertex)
		var face := Vector2(-along.y,along.x)
		if face.dot(u) < 0: face = -face
		if face.dot(u) < 0.2: return square
		var depth: float = maxf(through[0].thickness, through[1].thickness) / 2.0
		var trimmed := PackedVector2Array()
		for p: Vector2 in square:
			trimmed.append(p + u*((depth - (p-v).dot(face)) / u.dot(face)))
		return trimmed
	var out := PackedVector2Array()
	for turn: float in [1.0, -1.0]:
		var nearest: Dictionary = {}
		var smallest := TAU
		for other: Dictionary in joined:
			if other.id == w.id: continue
			var angle := fposmod(u.angle_to(_direction(other, vertex)) * turn, TAU)
			if angle < smallest:
				smallest = angle
				nearest = other
		var corner: Vector2 = v + side*half*turn
		if not nearest.is_empty():
			var q := _direction(nearest, vertex)
			var facing: Vector2 = v - Vector2(-q.y,q.x)*(nearest.thickness/2.0)*turn
			var hit: Variant = Geometry2D.line_intersects_line(corner, u, facing, q)
			# Very sharp corners would grow a long spike, so those stay square.
			if hit != null and v.distance_to(hit) <= 3.0*maxf(w.thickness, nearest.thickness): corner = hit
		out.append(corner)
	if joined.size() > 2: out.append(v)
	return out

func _distinct(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Vector2 in p:
		if out.is_empty() or out[-1].distance_to(q) > EPS: out.append(q)
	if out.size() > 1 and out[0].distance_to(out[-1]) <= EPS: out.remove_at(out.size()-1)
	return out

# Decorative joinery shares the wall's mesh and material batches. Keep the
# original collision envelope so the clear width of passages stays unchanged.
func _moulding(wall: Dictionary, origin: Vector2, along: Vector2, mid: float, y: float,
		width: float, height: float, depth: float, inset := 0.0) -> void:
	if width < 0.005: return
	var x := Vector3(along.x,0,along.y)
	var z := x.cross(Vector3.UP)
	var centre := Vector3(origin.x,y,origin.y) + x*mid + z*inset
	var axes := [x*width/2, Vector3.UP*height/2, z*depth/2]
	var group: String = wall.level_id+"__"+wall.id
	for i in 3:
		var u: Vector3 = axes[(i+1)%3]
		var v: Vector3 = axes[(i+2)%3]
		for side in [-1,1]:
			var offset: Vector3 = axes[i]*side
			var p := centre+offset
			_quad(group,key(wall,"trim"),p-u-v,p+u-v,p+u+v,p-u+v,offset.normalized())

func _frames(wall: Dictionary) -> void:
	var a := model.point(wall.a)
	var direction := (model.point(wall.b)-a).normalized()
	var normal := Vector2(-direction.y,direction.x)
	var base: float = model.item(wall.level_id).elevation
	var runs := [Vector2(0.0,a.distance_to(model.point(wall.b)))]
	var headroom: float = wall.height
	for o: Dictionary in model.document.openings:
		if o.wall_id!=wall.id: continue
		if o.width<=0.05 or o.height<=0.05:
			issue(o.id,"Opening is too small for its frame.")
			continue
		var e := {"id":o.id,"level_id":wall.level_id,"material_id":key(wall,"trim"),"thickness":wall.thickness+0.04}
		var border := 0.025
		var mid: float = o.offset+o.width/2
		var top: float = o.sill+o.height
		headroom = minf(headroom,wall.height-top)
		if top+0.105 < wall.height:
			_moulding(wall,a,direction,mid,base+top+0.061,o.width+0.16,0.076,wall.thickness+0.083)
		if o.sill < 0.16:
			var remaining := []
			for run: Vector2 in runs:
				if run.x < o.offset: remaining.append(Vector2(run.x,minf(run.y,o.offset-0.03)))
				if run.y > o.offset+o.width: remaining.append(Vector2(maxf(run.x,o.offset+o.width+0.03),run.y))
			runs = remaining
		if o.kind=="window":
			if o.sill >= 0.12:
				_moulding(wall,a,direction,mid,base+o.sill-0.053,o.width+0.19,0.06,wall.thickness+0.18)
			if o.width >= 1.1:
				_moulding(wall,a,direction,mid,base+o.sill+o.height/2,0.038,o.height,0.067)
			if o.height >= 1.0:
				_moulding(wall,a,direction,mid,base+o.sill+o.height*0.68,o.width,0.032,0.054)
		var rectangles: Array = [Rect2(o.offset-border,o.sill,border*2,o.height),Rect2(o.offset+o.width-border,o.sill,border*2,o.height),Rect2(o.offset-border,o.sill+o.height-border,o.width+border*2,border*2)]
		if o.kind=="window": rectangles.append(Rect2(o.offset-border,o.sill-border,o.width+border*2,border*2))
		for rect: Rect2 in rectangles:
			var start := a+direction*rect.position.x
			var end := a+direction*rect.end.x
			var n: Vector2 = normal*float(e.thickness)/2
			_add_cell(e,PackedVector2Array([start-n,end-n,end+n,start+n]),base+rect.position.y,base+rect.end.y,"trim")
		if o.kind=="window":
			var start: Vector2 = a+direction*(o.offset+border)
			var end: Vector2 = a+direction*(o.offset+o.width-border)
			var n := normal*0.009
			var glass := {"id":o.id,"level_id":wall.level_id,"material_id":"pbr_glass_clear","thickness":0.018}
			_add_cell(glass,PackedVector2Array([start-n,end-n,end+n,start+n]),base+o.sill+border,base+o.sill+o.height-border,"trim")
	var inside := []
	for side in [-1,1]:
		var sample: Vector2 = a.lerp(model.point(wall.b),0.5)+normal*side*0.01
		for room: PackedVector2Array in room_polygons.get(wall.level_id,[]):
			if not Geometry2D.is_point_in_polygon(sample,room): continue
			inside.append(side)
			for run: Vector2 in runs:
				var face: float = side*(wall.thickness/2+0.011)
				_moulding(wall,a,direction,(run.x+run.y)/2,base+0.058,run.y-run.x,0.112,0.026,face)
				_moulding(wall,a,direction,(run.x+run.y)/2,base+0.123,run.y-run.x,0.018,0.032,face)
			break
	# Two stepped boards above the facade, facing away from the room.
	if inside.size()==1 and headroom>0.30 and base>=0:
		var length := a.distance_to(model.point(wall.b))
		var outward: float = -inside[0]
		var ends := [0.0,length]
		for i in 2:
			var vertex: String = wall.a if i==0 else wall.b
			var side := -1.0 if i==0 else 1.0
			var joined: Array = model.document.walls.filter(func(w): return w.a==vertex or w.b==vertex)
			if joined.size()!=2: continue
			var other: Dictionary = joined[1] if joined[0].id==wall.id else joined[0]
			if _direction(other,vertex).dot(normal)*outward > -0.9999: continue
			# At a square outside corner, wrap a vertical casing around the
			# exposed wall ends. Stop the horizontal boards against its edge.
			var edge: float = ends[i]+side*other.thickness/2
			ends[i] = edge-side*0.105
			var lip := 0.065 if wall.id < other.id else 0.0
			_moulding(wall,a,direction,edge+side*(lip-0.105)/2,base+wall.height/2,
				0.105+lip,wall.height,0.067,outward*(wall.thickness/2+0.0315))
		var mid: float = (ends[0]+ends[1])/2
		var span: float = ends[1]-ends[0]
		_moulding(wall,a,direction,mid,base+wall.height-0.080,span,0.15,0.06,outward*(wall.thickness/2+0.028))
		_moulding(wall,a,direction,mid,base+wall.height-0.173,span,0.036,0.034,outward*(wall.thickness/2+0.015))

func _contains(p: Vector2, c: Dictionary, y: float) -> bool:
	return y > c.y0-EPS and y < c.y1+EPS and Geometry2D.is_point_in_polygon(p,c.p)

func _subtract(p: PackedVector2Array, masks: Array, id: String) -> Array:
	var parts: Array = [p]
	for mask: PackedVector2Array in masks:
		mask = mask.duplicate()
		if area(mask)<0: mask.reverse()
		var next: Array = []
		for part: PackedVector2Array in parts:
			# Cells and masks are convex; peel their outside half-planes without hole triangulation.
			var remaining := part
			for i in mask.size():
				if remaining.size()<3: break
				var outside := _halfplane(remaining,mask[i],mask[(i+1)%mask.size()],false)
				if outside.size()>=3 and absf(area(outside))>EPS: next.append(outside)
				remaining = _halfplane(remaining,mask[i],mask[(i+1)%mask.size()],true)
		parts = next
	return parts

func _halfplane(p: PackedVector2Array, a: Vector2, b: Vector2, inside: bool) -> PackedVector2Array:
	var result := PackedVector2Array()
	var sign_value := 1.0 if inside else -1.0
	for i in p.size():
		var start := p[i]
		var end := p[(i+1)%p.size()]
		var ds := (b-a).cross(start-a)*sign_value
		var de := (b-a).cross(end-a)*sign_value
		if ds>=0: result.append(start)
		# A vertex already on the boundary is emitted by its own iteration.
		if (ds < 0.0 and de > 0.0) or (ds > 0.0 and de < 0.0):
			result.append(start.lerp(end,ds/(ds-de)))
	return result

func _cell_faces(index: int) -> void:
	var c: Dictionary = cells[index]
	var p: PackedVector2Array = c.p
	var name: String = c.element.level_id + "__" + c.element.id
	# Keep the source cell order for ownership of coincident faces.
	var neighbours: Array[int] = []
	var bounds := cell_bounds[index].grow(EPS * 4)
	for k in cells.size():
		if k != index and bounds.intersects(cell_bounds[k], true):
			neighbours.append(k)
	var is_wall: bool = c.element.has("a")
	var direction := (model.point(c.element.b) - model.point(c.element.a)).normalized() if is_wall else Vector2.ZERO
	var rooms: Array = room_polygons.get(c.element.level_id, []) if is_wall else []
	for top in [false,true]:
		var y: float = c.y1 if top else c.y0
		var outside_y := y + (EPS*4 if top else -EPS*4)
		var masks: Array = []
		for k in neighbours:
			var other: Dictionary = cells[k]
			if (outside_y > other.y0 and outside_y < other.y1) or (k < index and absf((other.y1 if top else other.y0)-y)<EPS):
				masks.append(other.p)
		for part: PackedVector2Array in _subtract(p,masks,c.element.id):
			var indices := Geometry2D.triangulate_polygon(part)
			for i in range(0,indices.size(),3):
				_tri(name,key(c.element,"edge" if is_wall else c.role), Vector3(part[indices[i]].x,y,part[indices[i]].y), Vector3(part[indices[i+1]].x,y,part[indices[i+1]].y), Vector3(part[indices[i+2]].x,y,part[indices[i+2]].y), Vector3.UP if top else Vector3.DOWN)
	for i in p.size():
		var a := p[i]
		var b := p[(i+1)%p.size()]
		var outward := Vector2((b-a).y,-(b-a).x).normalized()
		var edge_bounds := Rect2(a, Vector2.ZERO).expand(b).grow(EPS * 4)
		var adjacent: Array[int] = []
		var xs: Array = [0.0,1.0]
		var ys: Array = [c.y0,c.y1]
		for k in neighbours:
			var other: Dictionary = cells[k]
			if other.y1 < c.y0 - EPS or other.y0 > c.y1 + EPS: continue
			if not edge_bounds.intersects(cell_bounds[k], true): continue
			adjacent.append(k)
			ys.append_array([clampf(other.y0,c.y0,c.y1),clampf(other.y1,c.y0,c.y1)])
			for j in other.p.size():
				var hit: Variant = Geometry2D.segment_intersects_segment(a,b,other.p[j],other.p[(j+1)%other.p.size()])
				if hit != null: xs.append(clampf((hit-a).dot(b-a)/(b-a).length_squared(),0,1))
				for q: Vector2 in [other.p[j],other.p[(j+1)%other.p.size()]]:
					if Geometry2D.get_closest_point_to_segment(q,a,b).distance_to(q)<EPS:
						xs.append(clampf((q-a).dot(b-a)/(b-a).length_squared(),0,1))
		xs.sort()
		ys.sort()
		for x in xs.size()-1:
			if xs[x+1]-xs[x]<EPS: continue
			for y in ys.size()-1:
				if ys[y+1]-ys[y]<EPS: continue
				var mid := a.lerp(b,(xs[x]+xs[x+1])/2)
				var height: float = (ys[y]+ys[y+1])/2
				var hidden := false
				for k in adjacent:
					if _contains(mid+outward*EPS*4,cells[k],height) or (k<index and _contains(mid-outward*EPS*4,cells[k],height)):
						hidden = true
						break
				if hidden: continue
				var role: String = c.role
				if is_wall:
					role = "edge"
					if absf(direction.dot(outward))<0.01:
						role = "exterior"
						for polygon: PackedVector2Array in rooms:
							if Geometry2D.is_point_in_polygon(mid+outward*0.01, polygon):
								role = "interior"
								break
				var start := a.lerp(b,xs[x])
				var end := a.lerp(b,xs[x+1])
				_quad(name,key(c.element,role),Vector3(start.x,ys[y],start.y),Vector3(end.x,ys[y],end.y),Vector3(end.x,ys[y+1],end.y),Vector3(start.x,ys[y+1],start.y),Vector3(outward.x,0,outward.y))

func _tri(group: String, material: String, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	if (b-a).cross(c-a).length_squared() < EPS*EPS: return
	if (b-a).cross(c-a).dot(normal)>0:
		var temp := b
		b = c
		c = temp
	if not buffers.has(group): buffers[group] = {}
	if not buffers[group].has(material):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		buffers[group][material] = tool
	var tool: SurfaceTool = buffers[group][material]
	var tangent := Vector3.RIGHT if absf(normal.x)<0.9 else Vector3.BACK
	var bitangent := normal.cross(tangent).normalized()
	tangent = bitangent.cross(normal).normalized()
	for p in [a,b,c]:
		tool.set_normal(normal)
		tool.set_uv(Vector2(p.dot(tangent),p.dot(bitangent)))
		tool.add_vertex(p)

func _quad(group: String, material: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_tri(group,material,a,b,c,n)
	_tri(group,material,a,c,d,n)

func _roof(plans: Array, index: int, root: Node3D) -> void:
	var roof: Dictionary = plans[index].roof
	var level := model.item(roof.level_id)
	var edges := {}
	for polygon: PackedVector3Array in plans[index].facets:
		var projected := PackedVector2Array()
		for point in polygon: projected.append(Vector2(point.x,point.z))
		var masks: Array = []
		for j in plans.size():
			if j==index or plans[j].roof.level_id!=roof.level_id: continue
			for other: PackedVector3Array in plans[j].facets:
				var mask := _roof_above(other,polygon,j<index)
				var indices := Geometry2D.triangulate_polygon(mask)
				for k in range(0,indices.size(),3): masks.append(PackedVector2Array([mask[indices[k]],mask[indices[k+1]],mask[indices[k+2]]]))
		var triangles := Geometry2D.triangulate_polygon(projected)
		for k in range(0,triangles.size(),3):
			for part: PackedVector2Array in _subtract(PackedVector2Array([projected[triangles[k]],projected[triangles[k+1]],projected[triangles[k+2]]]),masks,roof.id):
				var visible := PackedVector3Array()
				for q in part: visible.append(Vector3(q.x,_roof_height(polygon,q),q.y))
				_roof_facet(roof,visible,root)
		for i in polygon.size():
			var a := polygon[i]
			var b := polygon[(i+1)%polygon.size()]
			var ids: Array = [str(a.snapped(Vector3.ONE*0.00001)),str(b.snapped(Vector3.ONE*0.00001))]
			ids.sort()
			var edge := str(ids)
			if edges.has(edge): edges.erase(edge)
			else: edges[edge]=[a,b]
	if not roof.get("overrides",{}).is_empty():
		var name: String = roof.level_id+"__"+roof.id
		for pair: Array in edges.values():
			var a: Vector3 = pair[0]
			var b: Vector3 = pair[1]
			_quad(name,key(roof,"trim"),a,b,b+Vector3.DOWN*0.12,a+Vector3.DOWN*0.12,(b-a).cross(Vector3.DOWN).normalized())
		return
	var group: String = roof.level_id+"__"+roof.id
	for pair: Array in edges.values():
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var normal := (b-a).cross(Vector3.DOWN).normalized()
		var cuts: Array = [0.0,1.0]
		var others: Array = []
		var pa := Vector2(a.x,a.z)
		var pb := Vector2(b.x,b.z)
		for j in plans.size():
			if j==index or plans[j].roof.level_id!=roof.level_id: continue
			for facet: PackedVector3Array in plans[j].facets:
				var outline := PackedVector2Array()
				for point in facet: outline.append(Vector2(point.x,point.z))
				others.append({"facet":facet,"p":outline,"index":j})
				for k in outline.size():
					var hit: Variant = Geometry2D.segment_intersects_segment(pa,pb,outline[k],outline[(k+1)%outline.size()])
					if hit!=null: cuts.append(clampf((hit-pa).dot(pb-pa)/(pb-pa).length_squared(),0,1))
				var da := a.y-_roof_height(facet,pa)
				var db := b.y-_roof_height(facet,pb)
				if da*db<0: cuts.append(da/(da-db))
		cuts.sort()
		for k in cuts.size()-1:
			if cuts[k+1]-cuts[k]<EPS: continue
			var start := a.lerp(b,cuts[k])
			var end := a.lerp(b,cuts[k+1])
			var mid := pa.lerp(pb,(cuts[k]+cuts[k+1])*0.5)
			var covered := false
			for other: Dictionary in others:
				if not Geometry2D.is_point_in_polygon(mid,other.p): continue
				var difference := _roof_height(other.facet,mid)-start.lerp(end,0.5).y
				var beyond := mid+Vector2(normal.x,normal.z)*EPS*10
				if not Geometry2D.is_point_in_polygon(beyond,other.p) and (difference < -EPS or (absf(difference)<=EPS and other.index>index)): continue
				if difference >= -EPS: covered = true
			if not covered: _quad(group,key(roof,"trim"),start,end,end+Vector3.DOWN*0.12,start+Vector3.DOWN*0.12,normal)
	_gables(roof,plans[index].facets,root)

## Closes the space between the wall tops and the roof (gable ends, eave bands) in the plane of
## the walls. Footprint edges with no wall under them, such as a porch roof's, stay open.
func _gables(roof: Dictionary, facets: Array, root: Node3D) -> void:
	var level := model.item(roof.level_id)
	var low: float = level.elevation+level.height
	var p := poly(roof.polygon)
	if area(p) < 0: p.reverse()
	var walls: Array = model.document.walls.filter(func(w): return w.level_id==roof.level_id)
	var half := 0.0
	for w: Dictionary in walls: half = maxf(half, w.thickness/2.0)
	var group: String = roof.level_id+"__"+roof.id
	var normals: Array = []
	for i in p.size():
		var edge := (p[(i+1)%p.size()]-p[i]).normalized()
		normals.append(Vector2(edge.y,-edge.x))
	for i in p.size():
		var j := (i+1)%p.size()
		var a := p[i]
		var b := p[j]
		var normal: Vector2 = normals[i]
		var along := (b-a).normalized()
		var length := a.distance_to(b)
		var cuts: Array = [0.0,1.0]
		var spans: Array = []
		for w: Dictionary in walls:
			var from := model.point(w.a)
			var to := model.point(w.b)
			if absf((from-a).dot(normal))>0.01 or absf((to-a).dot(normal))>0.01: continue
			var x := clampf((from-a).dot(along)/length,0,1)
			var y := clampf((to-a).dot(along)/length,0,1)
			spans.append([minf(x,y),maxf(x,y)])
			cuts.append_array([x,y])
		for facet: PackedVector3Array in facets:
			for k in facet.size():
				var hit: Variant = Geometry2D.segment_intersects_segment(a,b,Vector2(facet[k].x,facet[k].z),Vector2(facet[(k+1)%facet.size()].x,facet[(k+1)%facet.size()].z))
				if hit!=null: cuts.append(clampf((hit-a).dot(along)/length,0,1))
		cuts.sort()
		# Mitred ends, so neighbouring edges meet without overlapping.
		var outer_a: Vector2 = a+(normals[i-1]+normal)*half
		var outer_b: Vector2 = b+(normal+normals[j])*half
		var inner_a: Vector2 = a-(normals[i-1]+normal)*half
		var inner_b: Vector2 = b-(normal+normals[j])*half
		for k in cuts.size()-1:
			var s: float = cuts[k]
			var e: float = cuts[k+1]
			if e-s<0.001 or not spans.any(func(span): return span[0] < (s+e)*0.5 and span[1] > (s+e)*0.5): continue
			var probe := a.lerp(b,(s+e)*0.5)-normal*0.002
			var found := PackedVector3Array()
			for facet: PackedVector3Array in facets:
				var outline := PackedVector2Array()
				for point in facet: outline.append(Vector2(point.x,point.z))
				if Geometry2D.is_point_in_polygon(probe,outline): found = facet
			if found.is_empty(): continue
			var q: Array = [outer_a.lerp(outer_b,s),outer_a.lerp(outer_b,e),inner_a.lerp(inner_b,s),inner_a.lerp(inner_b,e)]
			var hull := PackedVector3Array()
			var tops: Array = []
			for point: Vector2 in q:
				tops.append(Vector3(point.x,maxf(low,_roof_height(found,point)-0.12),point.y))
				hull.append(Vector3(point.x,low,point.y))
			if not tops.any(func(t): return t.y>low+0.001): continue
			hull.append_array(PackedVector3Array(tops))
			var outward := Vector3(normal.x,0,normal.y)
			_quad(group,key(roof,"exterior"),hull[0],hull[1],tops[1],tops[0],outward)
			_quad(group,key(roof,"interior"),hull[2],hull[3],tops[3],tops[2],-outward)
			_roof_collision(roof,hull,root)

func _roof_height(facet: PackedVector3Array, p: Vector2) -> float:
	var n := (facet[1]-facet[0]).cross(facet[2]-facet[0])
	return facet[0].y-(n.x*(p.x-facet[0].x)+n.z*(p.y-facet[0].z))/n.y

func _roof_above(other: PackedVector3Array, own: PackedVector3Array, remove_equal: bool) -> PackedVector2Array:
	var result := PackedVector2Array()
	var tolerance := -EPS if remove_equal else EPS
	for i in other.size():
		var a := Vector2(other[i].x,other[i].z)
		var b := Vector2(other[(i+1)%other.size()].x,other[(i+1)%other.size()].z)
		var da := _roof_height(other,a)-_roof_height(own,a)-tolerance
		var db := _roof_height(other,b)-_roof_height(own,b)-tolerance
		if da>=0: result.append(a)
		if (da>=0)!=(db>=0): result.append(a.lerp(b,da/(da-db)))
	return result

func _roof_facet(roof: Dictionary, polygon: PackedVector3Array, root: Node3D) -> void:
	var projected := PackedVector2Array()
	for p in polygon: projected.append(Vector2(p.x,p.z))
	var indices := Geometry2D.triangulate_polygon(projected)
	if indices.is_empty():
		issue(roof.id,"Clipped roof facet is degenerate; adjust its intersection.")
		return
	var normal := (polygon[indices[1]]-polygon[indices[0]]).cross(polygon[indices[2]]-polygon[indices[0]]).normalized()
	if normal.y<0: normal=-normal
	var group: String = roof.level_id+"__"+roof.id
	var down := Vector3.DOWN*0.12
	for i in range(0,indices.size(),3):
		var a := polygon[indices[i]]
		var b := polygon[indices[i+1]]
		var c := polygon[indices[i+2]]
		_tri(group,key(roof,"roof"),a,b,c,normal)
		_tri(group,key(roof,"ceiling"),a+down,b+down,c+down,-normal)
		_roof_collision(roof,PackedVector3Array([a,b,c,a+down,b+down,c+down]),root)

func _roof_collision(roof: Dictionary, points: PackedVector3Array, root: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name="Roof_"+roof.id
	body.collision_layer=1
	body.collision_mask=0
	body.set_meta("element_id",roof.id)
	body.set_meta("surface","metal")
	body.set_meta("pen_resist",28.0)
	body.set_meta("thickness",0.12)
	var shape := ConvexPolygonShape3D.new()
	shape.points=points
	var collision := CollisionShape3D.new()
	collision.shape=shape
	body.add_child(collision)
	root.add_child(body)

func _structures(elements: Array, root: Node3D) -> void:
	var planned := preload("structures.gd").new().build(elements)
	if not planned.ok:
		errors.append_array(planned.errors)
		return
	for part: Dictionary in planned.parts:
		var primitive: PrimitiveMesh
		var shape: Shape3D
		if part.shape=="cylinder":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius=part.size.x/2
			cylinder.bottom_radius=part.size.x/2
			cylinder.height=part.size.y
			cylinder.radial_segments=12
			primitive=cylinder
			var collision := CylinderShape3D.new()
			collision.radius=part.size.x/2
			collision.height=part.size.y
			shape=collision
		else:
			var box := BoxMesh.new()
			box.size=part.size
			primitive=box
			var collision := BoxShape3D.new()
			collision.size=part.size
			shape=collision
		var arrays := primitive.get_mesh_arrays()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var group: String = part.element.level_id+"__"+part.element.id
		for i in range(0,indices.size(),3):
			_tri(group,key(part.element,part.role),part.transform*points[indices[i]],part.transform*points[indices[i+1]],part.transform*points[indices[i+2]],part.transform.basis*normals[indices[i]])
		var body := StaticBody3D.new()
		body.name="Structure_"+part.element.id
		body.transform=part.transform
		body.collision_layer=1
		body.collision_mask=0
		body.set_meta("element_id",part.element.id)
		body.set_meta("surface","concrete")
		body.set_meta("pen_resist",14.0)
		body.set_meta("thickness",minf(part.size.x,part.size.z))
		var collision := CollisionShape3D.new()
		collision.shape=shape
		body.add_child(collision)
		root.add_child(body)

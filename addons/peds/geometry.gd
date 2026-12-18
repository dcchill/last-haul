@tool
extends RefCounted
## All measurements are in building space, Y up. Weld matching positions across
## slots before finding creases. Retain source vertex attributes on the visual copy.
var triangles := []
var edges := {}
var grid := {}
var rooms := []
var openings := []
var windows := []
var handles := []
var drainage := []
var vegetation := []
var ground := {}
var occluders := []
var protected := []
var masks := []
var stats := {"convex":0,"concave":0,"connected":0,"interior":0,"sheltered":0,"exposed":0,"rejected":0}
var grade := 0.0
const FAMILY := ["concrete","brick","metal","wood","plaster","marking"]
const Profiles = preload("profiles.gd")

static func family(key: String) -> int:
	key = key.to_lower()
	if key in ["marking","paint_orange","warning_yellow","road_line","paint_white","paint_red"]:
		return 5
	for s in ["glass","window","light","sign","rubber","fabric","paper","soil","grass","water","label","asphalt"]:
		if s in key:
			return -1
	for i in 5:
		for s in [["concrete","cement","stone","basalt","precast"],
				["brick","masonry"],["metal","iron","steel","rust","zinc","galv","tin","oxide","paint_"],
				["wood","plank","board","timber","oak","ply","bark"],["plaster","drywall","stucco","tile","siding","paint"]][i]:
			if s in key:
				return i
	if "floor" in key or "wall" in key:
		return 0
	return -1

func ground_at(p: Vector3) -> float:
	var cell := cell_at(p)
	var uv := Vector2(p.x,p.z)/2.0-Vector2(cell)
	var a: float = ground.get(cell,grade)
	var b: float = ground.get(cell+Vector2i.RIGHT,a)
	var c: float = ground.get(cell+Vector2i.DOWN,a)
	var d: float = ground.get(cell+Vector2i.ONE,a)
	return lerpf(lerpf(a,b,uv.x),lerpf(c,d,uv.x),uv.y)

static func key(a: Vector3, b: Vector3) -> Array:
	var x := Vector3i((a*1000).round())
	var y := Vector3i((b*1000).round())
	return [x,y] if x<y else [y,x]

func scan(slot: Dictionary) -> void:
	var arr: Array = slot.arrays
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	var points: PackedVector3Array = slot.xf * arr[Mesh.ARRAY_VERTEX]
	var count := idx.size() if idx.size() else points.size()
	slot.start = triangles.size()
	for j in range(0,count,3):
		var ids := [j,j+1,j+2] if idx.is_empty() else [idx[j],idx[j+1],idx[j+2]]
		var p := [points[ids[0]],points[ids[1]],points[ids[2]]]
		var n: Vector3 = (p[2]-p[0]).cross(p[1]-p[0]).normalized()
		if arr[Mesh.ARRAY_NORMAL]!=null and n.dot(slot.xf.basis*arr[Mesh.ARRAY_NORMAL][ids[0]])<0:
			n = -n
		var bounds := AABB(p[0],Vector3.ZERO).expand(p[1]).expand(p[2])
		var t := {"ids":ids,"p":p,"n":n,"box":bounds,"mat":slot.mat,"creases":[],"flat":[]}
		for k in 3:
			var edge := key(p[k],p[(k+1)%3])
			if not edges.has(edge):
				edges[edge] = []
			edges[edge].append([triangles.size(),k])
		for x in range(floori(bounds.position.x/2),floori(bounds.end.x/2)+1):
			for z in range(floori(bounds.position.z/2),floori(bounds.end.z/2)+1):
				var cell := Vector2i(x,z)
				if not grid.has(cell):
					grid[cell] = []
				grid[cell].append(triangles.size())
		triangles.append(t)
	slot.end = triangles.size()

func classify() -> void:
	for edge in edges.values():
		for pair in edge:
			var t: Dictionary = triangles[pair[0]]
			var k: int = pair[1]
			var a: Vector3 = t.p[k]
			var dir: Vector3 = (t.p[(k+1)%3]-a).normalized()
			var inward: Vector3 = (t.p[(k+2)%3]-a).slide(dir).normalized()
			var sign_ := 1.0
			var boundary: bool = edge.size()==1
			var joined := false
			for other in edge:
				if other[0]==pair[0]:
					continue
				var u: Dictionary = triangles[other[0]]
				var cosine: float = t.n.dot(u.n)
				if cosine>.995:
					joined = true
					t.flat.append(other[0])
					stats.connected += 1
				elif absf(cosine)<.87:
					boundary = true
					sign_ = -1.0 if inward.dot(u.n)>0 else 1.0
			if boundary and not joined and inward.length_squared()>.9 and a.distance_squared_to(t.p[(k+1)%3])>.0001:
				t.creases.append([a,inward,sign_])
				stats["convex" if sign_>0 else "concave"] += 1
	for t in triangles:
		var c: Vector3 = (t.p[0]+t.p[1]+t.p[2])/3.0
		var probe: Vector3 = c+t.n*.09
		var floor_y := ground_at(probe)
		var inside := false
		t.room = -1
		t.room_id = ""
		for room in rooms:
			if room.box.has_point(probe):
				floor_y = room.box.position.y
				inside = true
				t.room = Profiles.USAGE.keys().find(room.get("usage",Profiles.infer(room.recipe)))
				t.room_id = room.get("id",room.recipe)
				break
		var roof := INF
		for index in grid.get(cell_at(probe),[]):
			var hit: Dictionary = triangles[index]
			if absf(hit.n.y)<.25 or hit.box.end.y<floor_y-.01:
				continue
			var pt = Geometry3D.ray_intersects_triangle(probe,Vector3.UP,hit.p[0],hit.p[1],hit.p[2])
			if pt!=null:
				roof = minf(roof,pt.y)
			if hit.n.y>.7:
				pt = Geometry3D.ray_intersects_triangle(probe,Vector3.DOWN,hit.p[0],hit.p[1],hit.p[2])
				if pt!=null:
					floor_y = maxf(floor_y,pt.y)
		# Detect enclosed spaces on imports without MapRoom metadata. A canopy
		# alone does not make a room. Three lateral blockers allow one opening.
		var occlusion := 0.0
		if roof<INF and not inside and rooms.is_empty() and roof-probe.y>.3:
			var walls := 0
			for direction in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
				if blocked(probe,direction,12.0):
					walls += 1
			inside = walls>=3
		if roof<INF:
			occlusion = clampf(.34/(.3+roof-probe.y),.07,.75)
		t.ao = occlusion
		t.inside = inside
		t.floor = floor_y
		t.shelter = roof
		t.exposure = .035 if inside else (.33 if roof<INF else 1.0)
		stats["interior" if inside else ("sheltered" if roof<INF else "exposed")] += 1

func blocked(p: Vector3, direction: Vector3, reach: float) -> bool:
	var end := p+direction*reach
	for i in range(ceili(reach/2.)+1):
		for j in grid.get(cell_at(p+direction*i*2.0),[]):
			var face: Dictionary = triangles[j]
			if face.box.grow(.001).intersects_segment(p,end)!=null and Geometry3D.segment_intersects_triangle(p,end,face.p[0],face.p[1],face.p[2])!=null:
				return true
	return false

func runoff(p: Vector3) -> float:
	var flow := 0.
	for box: AABB in drainage:
		var dy := box.position.y-p.y
		if dy<-.02 or dy>3.6:
			continue
		var q := p.clamp(box.position,box.end)
		q.y = p.y
		flow = maxf(flow,(1.-smoothstep(.04,.38,p.distance_to(q)))*(1.-smoothstep(.2,3.6,dy)))
	return flow

static func cell_at(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/2),floori(p.z/2))

func weight(p: Vector3) -> float:
	var amount := 1.0
	for m in masks:
		if m.box.has_point(p):
			match m.kind:
				0: amount = m.value
				1: return 0.0
				7: amount += m.value
				8: amount = maxf(0.,amount-m.value)
	return amount

func contact(p: Vector3) -> float:
	var nearest := 10.0
	for box: AABB in handles:
		nearest = minf(nearest,p.distance_to(p.clamp(box.position,box.end)))
	return 1.0-smoothstep(.08,.95,nearest)

func clear(p: Vector3, n: Vector3, radius: float, height: float) -> bool:
	# Test a swept footprint against adjacent triangles and the protected volumes.
	for box: AABB in protected:
		if box.grow(radius+height).has_point(p):
			return false
	for box: AABB in occluders:
		if box.grow(radius).has_point(p+n*height):
			return false
	if weight(p)<=0:
		return false
	var side := n.cross(Vector3.UP if absf(n.y)<.9 else Vector3.RIGHT).normalized()
	for i in 9:
		var offset := Vector3.ZERO if i==8 else side.rotated(n,i*TAU/8)*radius
		var q := p+offset
		var found := false
		for j in grid.get(cell_at(q),[]):
			var t: Dictionary = triangles[j]
			if not t.box.grow(.003+height).has_point(q):
				continue
			var hit = Geometry3D.segment_intersects_triangle(q+n*(height+.003),q-n*.003,t.p[0],t.p[1],t.p[2])
			if hit==null:
				continue
			if hit.distance_to(q)>.002 or t.n.dot(n)<.985:
				return false
			found = true
		if not found:
			return false
	return true

func append(out: ArrayMesh, slot: Dictionary) -> void:
	var arr: Array = slot.arrays
	var dst := []
	dst.resize(Mesh.ARRAY_MAX)
	for ch in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		if arr[ch]!=null:
			dst[ch] = arr[ch].slice(0,0)
	var dist := PackedFloat32Array()
	var context := PackedFloat32Array()
	var local := PackedFloat32Array()
	var sources := PackedFloat32Array()
	for index in range(slot.start,slot.end):
		var t: Dictionary = triangles[index]
		var creases: Array = t.creases.duplicate()
		# Both triangles of a panel evaluate its four supporting lines.
		for j in t.flat:
			for e in triangles[j].creases:
				if creases.size()<4 and t.p.all(func(p): return (p-e[0]).dot(e[1])>-.001):
					creases.append(e)
		for k in 3:
			var id: int = t.ids[k]
			for ch in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
				if dst[ch]!=null:
					dst[ch].append(arr[ch][id])
			if dst[Mesh.ARRAY_TANGENT]!=null:
				for l in 4:
					dst[Mesh.ARRAY_TANGENT].append(arr[Mesh.ARRAY_TANGENT][4*id+l])
			var p: Vector3 = t.p[k]
			for l in 4:
				if l>=creases.size():
					dist.append(100)
				else:
					var e: Array = creases[l]
					dist.append(e[2]*maxf(.00001,(p-e[0]).dot(e[1])))
			var y: float = p.y-(t.floor if t.inside else ground_at(p))
			context.append_array(PackedFloat32Array([y,t.exposure,contact(p),t.ao]))
			local.append_array(PackedFloat32Array([p.x,p.y,p.z,t.room]))
			sources.append_array(PackedFloat32Array([runoff(p),float(hash(t.room_id)%997)/997.0,float(hash(slot.key)%991)/991.0,1. if t.inside else 0.]))
	dst[Mesh.ARRAY_CUSTOM0] = dist
	dst[Mesh.ARRAY_CUSTOM1] = context
	dst[Mesh.ARRAY_CUSTOM2] = local
	dst[Mesh.ARRAY_CUSTOM3] = sources
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	fmt |= (Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,dst,[],{},fmt)
	out.surface_set_name(out.get_surface_count()-1,slot.key)

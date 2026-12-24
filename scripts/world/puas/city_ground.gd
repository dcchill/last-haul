extends RefCounted
## Bake a section at each playable floor. Extract only up-facing wearing
## surfaces, never a full rectangle over a stairwell or a fire escape.
const BAKED := "res://assets/puas/downtown/baked/contacts/"
const PPM := 32
const FINISHES := ["wood","checkers","tile","paving"]
const GROUPS := ["Interiors","Deck","Shell","Grade"]
const MATERIAL := preload("city_ground.gdshader")
const MARKS := preload("res://assets/materials/shared/wear_mask.jpg")
const REV := "section_3"
var levels := {}
var span := Vector2i.ZERO
var extent := Vector2i.ZERO
var finish := PackedVector3Array()
var tex := PackedVector2Array()
var feet := {}
var area := {}
var broad: Image
var traffic: Image
var sharp: Image


func _uv(v: Vector3, level: int) -> Vector2:
	return Vector2(.5*span.x + v.x*PPM, level*span.y + 6 - v.z*PPM)


# Subtract each higher finish from the underlying polygon. Keeping the
# outside fragment at each edge makes every piece convex, including when
# an entire tiled washroom fits inside a larger plank rectangle.
func _without(poly: PackedVector2Array, cover: PackedVector2Array) -> Array:
	var outside := []
	var rest := poly
	for i in 3:
		var tip := cover[i]
		var edge := cover[(i+1)%3]-tip
		var removed := PackedVector2Array()
		var keep := PackedVector2Array()
		var a := rest[-1]
		var da := edge.cross(a-tip)
		for b in rest:
			var db := edge.cross(b-tip)
			if (da<0.)!=(db<0.):
				var hit := a.lerp(b,da/(da-db))
				removed.append(hit)
				keep.append(hit)
			if db<0.:
				removed.append(b)
			else:
				keep.append(b)
			a=b
			da=db
		if keep.size()<3:
			return [poly]
		if removed.size()>=3:
			outside.append(removed)
		rest=keep
	return outside


func _section(floor_id: String, faces: Array) -> void:
	faces.sort_custom(func(a,b): return a.y>b.y)
	var slot: int = levels[floor_id].slot
	var occupied := []
	for face: Dictionary in faces:
		var pieces := [face.tri]
		for cover: PackedVector2Array in occupied:
			var reduced := []
			for poly: PackedVector2Array in pieces:
				reduced.append_array(_without(poly,cover))
			pieces=reduced
		occupied.append(face.tri)
		for poly: PackedVector2Array in pieces:
			var a := poly[0]
			for i in range(1,poly.size()-1):
				var b := poly[i]
				var c := poly[i+1]
				var signed_area := (b-a).cross(c-a)*.5
				if signed_area<.00001:
					continue
				area[floor_id]+=signed_area
				for point: Vector2 in [a,b,c]:
					var p := Vector3(point.x,face.y,point.y)
					finish.append(p)
					tex.append(_uv(p,slot)/Vector2(extent))


func _floors(host: Node3D) -> void:
	var faces := {}
	for floor_id in levels:
		faces[floor_id]=[]
	for part: MeshInstance3D in host.find_children("*","MeshInstance3D",true,false):
		if str(part.name) not in GROUPS or part.get_parent().name == &"Fittings":
			continue
		var mesh := part.mesh
		var basis := host.global_transform.affine_inverse()*part.global_transform
		for i in mesh.get_surface_count():
			if mesh.surface_get_material(i).resource_name not in FINISHES:
				continue
			var arrays := mesh.surface_get_arrays(i)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var count := indices.size() if indices else points.size()
			for j in range(0,count,3):
				var a := basis*points[indices[j] if indices else j]
				var b := basis*points[indices[j+1] if indices else j+1]
				var c := basis*points[indices[j+2] if indices else j+2]
				var normal := (c-a).cross(b-a)
				if normal.y < .005 or normal.normalized().y < .99999:
					continue
				for floor_id: String in levels:
					# Some thresholds include 12 mm of tile above the structural datum.
					if absf(a.y-levels[floor_id].y) > .015:
						continue
					var triangle := PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)])
					faces[floor_id].append({"y":a.y,"tri":triangle})
	for floor_id: String in faces:
		_section(floor_id,faces[floor_id])


func _foot_points(mesh: Mesh, xf: Transform3D) -> void:
	# Collapse coincident seams and bevels before filtering. High and wall
	# fixtures leave no imprint. Each mesh retains its actual installation.
	var bounds := xf*mesh.get_aabb()
	for floor_id: String in levels:
		var h: float = levels[floor_id].y
		if bounds.position.y>h+.095 or bounds.end.y<h+.126:
			continue
		for i in mesh.get_surface_count():
			var vs: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for p in vs:
				var v := xf*p
				if v.y >= h-.037 and v.y <= h+.091:
					var q := Vector2i(_uv(v,levels[floor_id].slot).round())
					if q.x>=2 and q.y>=2 and q.x<extent.x-2 and q.y<extent.y-2:
						feet[q] = true


func _geometry(host: Node3D) -> void:
	var origin := host.global_transform.affine_inverse()
	for part: MeshInstance3D in host.find_children("*","MeshInstance3D",true,false):
		if str(part.name) in GROUPS:
			continue
		if host.get_node("Fittings").is_ancestor_of(part) or part.name in [&"HallJoinery",&"Register",
				&"Cashiers",&"Winding",&"Dispatch",&"Proofing",&"Racks",&"Privacy",&"Hall",
				&"Porcelain",&"Tackle",&"RoastBar",&"Stalls",&"Porters",&"Mail",&"Concierge"]:
			_foot_points(part.mesh,origin*part.global_transform)
	for part: MultiMeshInstance3D in host.get_node("Fittings").find_children("*","MultiMeshInstance3D",true,false):
		var batch := part.multimesh
		var base := origin*part.global_transform
		for i in batch.instance_count:
			_foot_points(batch.mesh,base*batch.get_instance_transform(i))
	for q: Vector2i in feet:
		sharp.fill_rect(Rect2i(q-Vector2i.ONE,Vector2i(3,3)),Color.WHITE)
		broad.fill_rect(Rect2i(q-Vector2i(2,2),Vector2i(5,5)),Color.WHITE)


func _stamp(origin: Vector3, w: float, d: float, yaw: float, level: int, strength: float, image: Image) -> void:
	var u := Vector2(cos(yaw),sin(yaw))
	var v := u.orthogonal()
	var center := _uv(origin,level)
	for x in range(-ceili(w*PPM*.5),ceili(w*PPM*.5)+1):
		for z in range(-ceili(d*PPM*.5),ceili(d*PPM*.5)+1):
			var pixel := Vector2i((center+u*x+v*z).round())
			if pixel.x<0 or pixel.x>=extent.x or pixel.y<0 or pixel.y>=extent.y:
				continue
			if image.get_pixelv(pixel).r<strength:
				image.set_pixelv(pixel,Color(strength,0,0))


func _mask(p: Dictionary) -> void:
	var rooms := {}
	for room: Dictionary in p.rooms:
		if room.reachable:
			rooms[room.id] = room.floor
	for f: Dictionary in p.fixtures:
		if not f.has("size") or f.room not in rooms:
			continue
		var level: Dictionary = levels[rooms[f.room]]
		if absf(f.at[1]+f.center[1]-f.size[1]*.5-level.y)>.14:
			continue
		var yaw := deg_to_rad(f.yaw)
		var pivot := Vector3(f.at[0],0,f.at[2])+Basis(Vector3.UP,yaw)*Vector3(f.center[0],0,f.center[2])
		var open := false
		for key in ["chair","table","bench","seat","stool","racking","ladder","trestle","shelf","desk"]:
			if key in f.asset:
				open = true
				break
		_stamp(pivot,f.size[0]*.94,f.size[2]*.92,yaw,level.slot,.46 if open else .96,broad)
	for w: Dictionary in p.walls:
		if w.floor not in levels:
			continue
		var yaw := PI*.5 if w.face in ["east","west"] else 0.
		var p0 := Vector3(w.x,0,w.z)
		var direction := {"front":Vector3.BACK,"rear":Vector3.FORWARD,"west":Vector3.LEFT,"east":Vector3.RIGHT}
		p0 -= direction[w.face]*(w.thickness*.5)
		_stamp(p0,w.span,w.thickness+.053,yaw,levels[w.floor].slot,.86,broad)
	for o: Dictionary in p.openings:
		if o.floor not in levels or o.state=="sealed" or o.kind not in ["passage","door"]:
			continue
		var position := Vector3(o.at[0],0,o.at[2])
		var yaw := PI*.5 if o.wall in ["east","west"] else 0.
		var level: int = levels[o.floor].slot
		# Cut clear walking strips out of the wall occlusion.
		for x in range(-int(o.width*PPM*.42),int(o.width*PPM*.42)+1):
			for z in range(-8,9):
				var q := Vector2i((_uv(position,level)+Vector2(x,z).rotated(yaw)).round())
				if q.x>=0 and q.x<extent.x and q.y>=0 and q.y<extent.y:
					broad.set_pixelv(q,Color.BLACK)
		_stamp(position,o.width*.8,3.321 if o.a=="exterior" else 1.46,yaw,level,
			.95 if o.a=="exterior" else .46,traffic)


func _blur(image: Image, factor: int) -> void:
	image.resize(extent.x/factor,extent.y/factor,Image.INTERPOLATE_LANCZOS)
	image.resize(extent.x,extent.y,Image.INTERPOLATE_BILINEAR)


func bake(host: Node3D,p: Dictionary) -> bool:
	for floor_spec: Dictionary in p.floors:
		if p.rooms.any(func(r): return r.reachable and r.floor==floor_spec.id):
			levels[floor_spec.id] = {"slot":levels.size(),"y":floor_spec.y}
			area[floor_spec.id] = 0.
	if not levels or DirAccess.make_dir_recursive_absolute(BAKED)!=OK:
		return false
	span = Vector2i(ceili(p.width*PPM)+14,ceili(p.depth*PPM)+14)
	extent = Vector2i(span.x,span.y*levels.size())
	sharp = Image.create_empty(extent.x,extent.y,false,Image.FORMAT_R8)
	broad = Image.create_empty(extent.x,extent.y,false,Image.FORMAT_R8)
	traffic = Image.create_empty(extent.x,extent.y,false,Image.FORMAT_R8)
	_floors(host)
	_mask(p)
	_geometry(host)
	for floor_id: String in area:
		if area[floor_id]<1. or area[floor_id]>p.width*p.depth*1.005:
			push_error("Missing or overlapping floor finish at "+p.id+"/"+floor_id)
			return false
	_blur(sharp,3)
	_blur(broad,9)
	_blur(traffic,17)
	var bytes := PackedByteArray()
	bytes.resize(extent.x*extent.y*3)
	for channel in 3:
		var image: Image = [sharp,broad,traffic][channel]
		var data := image.get_data()
		for i in data.size():
			bytes[i*3+channel]=data[i]
	var map := Image.create_from_data(extent.x,extent.y,false,Image.FORMAT_RGB8,bytes)
	map.generate_mipmaps()
	var mat := ShaderMaterial.new()
	mat.shader = MATERIAL
	mat.set_shader_parameter("wear",MARKS)
	mat.set_shader_parameter("floor_contacts",ImageTexture.create_from_image(map))
	var layer := ArrayMesh.new()
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = finish
	surface[Mesh.ARRAY_TEX_UV] = tex
	layer.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	layer.surface_set_material(0,mat)
	layer.set_meta("plan",JSON.stringify(p).sha256_text())
	layer.set_meta("version",REV)
	layer.set_meta("stations",feet.size())
	print("CITY section ",p.id," ",area," ",feet.size()," floor contacts")
	return ResourceSaver.save(layer,BAKED+p.id+".res",ResourceSaver.FLAG_COMPRESS)==OK


static func install(host: Node3D,p: Dictionary) -> bool:
	var layer := load(BAKED+p.id+".res") as ArrayMesh
	if not layer or layer.get_meta("plan","")!=JSON.stringify(p).sha256_text() or layer.get_meta("version","")!=REV:
		return false
	var shade := MeshInstance3D.new()
	shade.name = "Contact"
	shade.mesh = layer
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.visibility_range_end = 48.
	host.add_child(shade)
	return true

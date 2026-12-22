extends Node3D
## The only colliders live in the innermost grid. All rings sample the same
## projected USGS mosaic. See tools/maps/whiteout/build.py for the band edges.

const PLAN := "res://data/terrain/whiteout.json"
const HEIGHTS := "res://data/terrain/whiteout_height.gz"
const GROUND := preload("res://shaders/whiteout_ground.gdshader")
const AREA := Rect2(-600, -600, 1200, 1200)
const N := 601
const MASK_OFFSET := 2 * (N * N * 2 + 501 * 501)
const TILE := 60
var plan: Dictionary
var pits: Array[Rect2] = []
var _raw: PackedByteArray
var _indices := {}
var _material: ShaderMaterial
var _distant: ShaderMaterial
var _rime: Array[ShaderMaterial] = []
var _glass := {}
var ledge: ShaderMaterial

func build() -> void:
	plan = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	_raw = FileAccess.get_file_as_bytes(HEIGHTS).decompress_dynamic(MASK_OFFSET + N * N * 3, FileAccess.COMPRESSION_GZIP)
	assert(_raw.size() == MASK_OFFSET + N * N * 3, "Whiteout height bands do not match the survey")
	var visual := DisplayServer.get_name() != "headless"
	if visual:
		var mask := Image.create_from_data(N, N, false, Image.FORMAT_RGB8, _raw.slice(MASK_OFFSET))
		mask.generate_mipmaps()
		_material = ShaderMaterial.new()
		_material.shader = GROUND
		_material.set_shader_parameter("features", ImageTexture.create_from_image(mask))
		_material.set_shader_parameter("stone", load("res://assets/materials/gravel/gravel_albedo.jpg"))
		_material.set_shader_parameter("asphalt", load("res://assets/materials/asphalt/asphalt_albedo.jpg"))
		_material.set_shader_parameter("grain", load("res://assets/terrain/whiteout/snow_02_nor_gl_1k.jpg"))
		_material.set_shader_parameter("snowfield", load("res://assets/terrain/whiteout/snow_02_diff_1k.jpg"))
		_material.set_shader_parameter("shadow", load("res://assets/terrain/whiteout/snow_02_ao_1k.jpg"))
		_distant = _material.duplicate()
		_distant.set_shader_parameter("backdrop", true)
		ledge = ShaderMaterial.new()
		ledge.shader = preload("res://shaders/whiteout_ledge.gdshader")
		ledge.set_shader_parameter("grain",Mats.texture("concrete"))
		frost_surface(ledge)
	_band(N, 2, 0, Vector2(-600,-600), 0, visual)
	if visual:
		_band(N, 10, N*N*2, Vector2(-3000,-3000), 600, true)
		_band(501, 40, N*N*4, Vector2(plan.far_origin[0],plan.far_origin[1]), 3000, true)
	_indices.clear()

var accumulation := .28
var _last_load := -.1

# Derive the shading field from the exact noise used by Snow.contact.
# Texel centres match the 2 m grid. The physics code keeps sampling continuously.
func bind_drift(drift: FastNoiseLite) -> void:
	if not _material:
		return
	var field := PackedByteArray()
	field.resize(N*N)
	for j in N:
		for i in N:
			field[j*N+i] = clampi(roundi(127.5+127.5*drift.get_noise_2d(i*2-600,j*2-600)),0,255)
	var map := Image.create_from_data(N,N,false,Image.FORMAT_R8,field)
	map.generate_mipmaps()
	_material.set_shader_parameter("drifts",ImageTexture.create_from_image(map))

func frost_surface(mat: ShaderMaterial) -> void:
	_rime.append(mat)
	mat.set_shader_parameter("snow_load",.265+accumulation*.56)

func glazing(mode: int) -> ShaderMaterial:
	if not _glass.has(mode):
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://shaders/whiteout_glazing.gdshader")
		glass.set_shader_parameter("ice",Mats.texture("concrete_stained"))
		glass.set_shader_parameter("spill",[Color.BLACK,Color(.855,.598,.314),Color(.367,.5,.606)][mode])
		frost_surface(glass)
		_glass[mode] = glass
	return _glass[mode]

func accumulate(dt: float, snow: float) -> void:
	accumulation = clampf(accumulation+dt*(snow-.18)/660.0,.08,1.0)
	if _material and absf(accumulation-_last_load)>.009:
		_last_load = accumulation
		for mat in _rime:
			mat.set_shader_parameter("snow_load",.265+accumulation*.56)
		_material.set_shader_parameter("accumulation",accumulation)
		_distant.set_shader_parameter("accumulation",accumulation)

func _height(i: int, j: int) -> float:
	return _raw.decode_s16(2 * (j*N + i)) * 0.01

func height_at(x: float, z: float) -> float:
	# Match the diagonal of Jolt's HeightMapShape3D, including the outer edges.
	var u := clampf((x+600.0)*0.5, 0.0, N-1)
	var v := clampf((z+600.0)*0.5, 0.0, N-1)
	var i := mini(floori(u), N-2)
	var j := mini(floori(v), N-2)
	u -= i
	v -= j
	var b := _height(i+1, j)
	var c := _height(i, j+1)
	if u+v <= 1.0:
		return (1.0-u-v)*_height(i,j) + b*u + c*v
	return (u+v-1.0)*_height(i+1,j+1) + b*(1.0-v) + c*(1.0-u)

func ground(xz: Vector2) -> Vector3:
	return Vector3(xz.x, height_at(xz.x, xz.y), xz.y)

func features_at(xz: Vector2) -> Vector3:
	var i := clampi(roundi((xz.x+600.0)*0.5), 0, N-1)
	var j := clampi(roundi((xz.y+600.0)*0.5), 0, N-1)
	var k := MASK_OFFSET + 3*(j*N+i)
	return Vector3(_raw[k], _raw[k+1], _raw[k+2]) / 255.0

func _horizon(field: PackedFloat32Array) -> void:
	# Occlude the far side of the ridges, including the distant survey.
	# Each 20 m square is aligned to the coarsest terrain LOD. Use the
	# lowest sample on either side of a vertex so every triangle stays
	# below all possible render surfaces. Leave the shafts entirely clear.
	const SIDE := 60
	const ROW := SIDE+1
	var floor_y := PackedFloat32Array()
	floor_y.resize(ROW*ROW)
	floor_y.fill(INF)
	var indices := PackedInt32Array()
	for z in SIDE:
		for x in SIDE:
			var rect := Rect2(x*20-600,z*20-600,20,20)
			var clear := true
			for pit in pits:
				if rect.intersects(pit):
					clear = false
			if not clear:
				continue
			var low := INF
			for j in 11:
				var base := (z*10+j)*N+x*10
				for i in 11:
					low = minf(field[base+i],low)
			var a := z*ROW+x
			for k: int in [a,a+1,a+ROW,a+ROW+1]:
				floor_y[k] = minf(floor_y[k],low)
			indices.append_array(PackedInt32Array([a,a+1,a+ROW, a+ROW,a+1,a+ROW+1]))
	var verts := PackedVector3Array()
	for z in ROW:
		for x in ROW:
			var y := floor_y[z*ROW+x]
			verts.append(Vector3(x*20-600,y-.4 if is_finite(y) else 0.0,z*20-600))
	var screen := OccluderInstance3D.new()
	var shape := ArrayOccluder3D.new()
	shape.set_arrays(verts,indices)
	screen.occluder = shape
	add_child(screen)

func _band(n: int, stride: int, offset: int, origin: Vector2, hole: int, visual: bool) -> void:
	var field := PackedFloat32Array()
	field.resize(n*n)
	var unit := 0.01 if hole == 0 else 0.04
	for i in n*n:
		field[i] = _raw.decode_s16(offset+i*2)*unit
	if visual and hole == 0:
		_horizon(field)
	var xcuts := _cuts(n, origin.x, stride, hole)
	var zcuts := _cuts(n, origin.y, stride, hole)
	for j in zcuts.size()-1:
		for i in xcuts.size()-1:
			var u := xcuts[i]
			var v := zcuts[j]
			var w := xcuts[i+1]-u
			var d := zcuts[j+1]-v
			var x := origin.x + u*stride
			var z := origin.y + v*stride
			if hole > 0 and x >= -hole and z >= -hole and x < hole and z < hole:
				continue
			var corner := Vector3(x, 0, z)
			var openings: Array[Rect2] = []
			if hole == 0:
				var area := Rect2(x,z,w*stride,d*stride)
				for pit in pits:
					if area.intersects(pit):
						openings.append(Rect2(pit.position-area.position,pit.size))
				if openings.is_empty():
					_solid(field, u, v, corner)
			if visual or not openings.is_empty():
				_surface(field, n, u, v, w, d, stride, corner, hole == 0,openings,visual)

func _cuts(n: int, origin: float, stride: int, hole: int) -> PackedInt32Array:
	var cuts := PackedInt32Array([0])
	var ends := [n-1]
	if hole > 0:
		ends = [roundi((-hole-origin)/stride), roundi((hole-origin)/stride), n-1]
	for end: int in ends:
		while cuts[-1] < end:
			cuts.append(mini(end, cuts[-1]+TILE))
	return cuts

func _solid(field: PackedFloat32Array, u: int, v: int, corner: Vector3) -> void:
	var values := PackedFloat32Array()
	values.resize((TILE+1)*(TILE+1))
	for j in TILE+1:
		for i in TILE+1:
			values[j*(TILE+1)+i] = field[(v+j)*N+u+i]*0.5
	var shape := HeightMapShape3D.new()
	shape.map_width = TILE+1
	shape.map_depth = TILE+1
	shape.map_data = values
	var col := CollisionShape3D.new()
	col.shape = shape
	col.scale = Vector3.ONE*2.0
	col.position = Vector3(TILE,0,TILE)
	var body := StaticBody3D.new()
	body.position = corner
	body.set_meta("surface", "snow")
	body.add_child(col)
	add_child(body)

func _surface(field: PackedFloat32Array, n: int, u: int, v: int, w: int, d: int, stride: int, corner: Vector3, near: bool, openings: Array[Rect2], visual: bool) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	points.resize((w+1)*(d+1))
	normals.resize(points.size())
	for j in d+1:
		var row := (v+j)*n
		for i in w+1:
			var k := row + u + i
			var idx := j*(w+1) + i
			points[idx] = Vector3(i*stride, field[k], j*stride)
			var dx := field[maxi(row,k-1)]-field[mini(row+n-1,k+1)]
			var dz := field[maxi(u+i,k-n)]-field[mini(n*(n-1)+u+i,k+n)]
			normals[idx] = Vector3(dx, 2*stride, dz).normalized()
	var indices := _grid(w,d,1)
	if not openings.is_empty():
		indices = _excavate(points,normals,indices,openings,w,d,corner)
		if not visual:
			return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_INDEX] = indices
	var lods := {}
	if w == TILE and d == TILE and openings.is_empty():
		lods[0.27*stride] = _grid(w,d,2)
		lods[0.65*stride] = _grid(w,d,4)
		lods[1.6*stride] = _grid(w,d,10)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _material if near else _distant
	mi.position = corner
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if not near:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _excavate(points: PackedVector3Array, normals: PackedVector3Array, src: PackedInt32Array, openings: Array[Rect2], w: int, d: int, corner: Vector3) -> PackedInt32Array:
	# A height field cannot represent vertical penetrations. Only the tiles
	# crossing a shaft use explicit triangles. Split each affected *flat*
	# survey cell on the four sides of the opening, preserving the apron.
	var indices := PackedInt32Array()
	for z in d:
		for x in w:
			var cell := Rect2(x*2,z*2,2,2)
			var removed := false
			for pit in openings:
				var cut := pit.intersection(cell)
				if not cut.has_area():
					continue
				var a := cell.position
				var b := cell.end
				var c := cut.position
				var e := cut.end
				var y := points[z*(w+1)+x].y
				for rect in [Rect2(a.x,a.y,c.x-a.x,2),Rect2(e.x,a.y,b.x-e.x,2),
						Rect2(c.x,a.y,e.x-c.x,c.y-a.y),Rect2(c.x,e.y,e.x-c.x,b.y-e.y)]:
					if minf(rect.size.x,rect.size.y)<.001:
						continue
					var v := points.size()
					for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
						var p: Vector2 = rect.position+rect.size*uv
						points.append(Vector3(p.x,y,p.y))
						normals.append(Vector3.UP)
					indices.append_array([v,v+1,v+2,v+1,v+3,v+2])
				removed = true
				break
			if not removed:
				var start := (z*w+x)*6
				indices.append_array(src.slice(start,start+6))
	var faces := PackedVector3Array()
	faces.resize(indices.size())
	for i in indices.size():
		faces[i] = points[indices[i]]
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var col := CollisionShape3D.new()
	col.shape = shape
	var body := StaticBody3D.new()
	body.set_meta("surface","snow")
	body.position = corner
	body.add_child(col)
	add_child(body)
	return indices

func _grid(w: int, d: int, step: int) -> PackedInt32Array:
	var key := Vector3i(w,d,step)
	if _indices.has(key):
		return _indices[key]
	var idx := PackedInt32Array()
	var pitch := w+1
	for z in range(0,d,step):
		for x in range(0,w,step):
			var a := z*pitch+x
			var b := a+step
			var c := a+step*pitch
			var f := c+step
			if step == 1 or (x>0 and z>0 and x+step<w and z+step<d):
				idx.append_array([a,b,c,b,f,c])
				continue
			# Tiled LODs retain every perimeter sample, even at a 10:1 change.
			var center := a + (step >> 1)*(pitch+1)
			for edge in [[a,1,z==0],[b,pitch,x+step==w],[f,-1,z+step==d],[c,-pitch,x==0]]:
				var inc := 1 if edge[2] else step
				for i in range(0,step,inc):
					idx.append_array([center,edge[0]+edge[1]*i,edge[0]+edge[1]*(i+inc)])
	_indices[key] = idx
	return idx

extends Node3D
## Both scanned and sculpted cliffs use the survey's metre frame.
const ROCK := preload("res://scripts/world/badlands/sandstone.gdshader")
const WATER := preload("res://scripts/world/badlands/colorado.gdshader")
const PLANTS := preload("res://scripts/world/badlands/vegetation.gd")
const LIBRARY := "res://assets/third_party/polyhaven/"
const SCANS := ["namaqualand_cliff_01","namaqualand_cliff_02","namaqualand_boulder_02","namaqualand_boulder_05","rock_face_02"]
const SETS := {"bed":"cliff_side", "split":"rock_boulder_cracked", "earth":"red_mud_stones", "bar":"damp_sand"}
const Parking := preload("res://scripts/world/badlands/parking.gd")
var parking := Parking.new()
var strip: MeshInstance3D
var ground: MeshInstance3D
var highway: MeshInstance3D
var plants := PLANTS.new()
var stone := ShaderMaterial.new()
var scans: Array[Mesh] = []
var shelves: Array[MeshInstance3D] = []
var blocks: Array[MultiMeshInstance3D] = []
var bounds: Dictionary[Node3D,AABB] = {}
var poses: Dictionary[Node3D,Array] = {}
var hits: Dictionary[Mesh,ConcavePolygonShape3D] = {}
var active: Dictionary[Node3D,StaticBody3D] = {}
var last_focus := PackedVector3Array()
var pool: MeshInstance3D
var stream: WaterBody

# Network deliveries are byte-identical to the editor stream. Only the
# current compressed part and the current mesh array need to be resident.
class Delivery:
	var buffer := StreamPeerBuffer.new()
	var part := 0
	var count: int
	var offset := 0

	func _init(total: int) -> void:
		count = total

	func get_buffer(amount: int) -> PackedByteArray:
		var data := PackedByteArray()
		while amount>0:
			if buffer.get_available_bytes()==0:
				assert(part<count)
				var source := "res://data/terrain/river_bend_%d.gz"%part
				var bytes := FileAccess.get_file_as_bytes(source).decompress_dynamic(75497472,FileAccess.COMPRESSION_GZIP)
				assert(not bytes.is_empty())
				buffer.data_array = bytes
				buffer.seek(0)
				part += 1
			var n := mini(amount,buffer.get_available_bytes())
			data.append_array(buffer.get_data(n)[1])
			amount -= n
			offset += n
		return data

	func get_32() -> int:
		return get_buffer(4).decode_u32(0)

	func get_8() -> int:
		return get_buffer(1)[0]

	func get_position() -> int:
		return offset

	func get_length() -> int:
		return offset+buffer.get_available_bytes()+count-part

static func read_mesh(f: Object, paving: Parking = null, routes := {}) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(f.get_32()).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(f.get_32()).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(f.get_32()).to_vector2_array()
	arrays[Mesh.ARRAY_INDEX] = f.get_buffer(f.get_32()).to_int32_array()
	if paving and routes.is_empty():
		Parking.shoulder(arrays[Mesh.ARRAY_VERTEX])
	elif paving and routes.has("blocks"):
		Parking.grade(arrays[Mesh.ARRAY_VERTEX])
		paving.survey(routes,arrays[Mesh.ARRAY_VERTEX])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func build(f: Object, clearing := Rect2(), routes := {}, wash_clearance := {}) -> void:
	stone.shader = ROCK
	stone.set_shader_parameter("cloud_field",ZoneOutdoor._clouds())
	stone.set_shader_parameter("grit",preload("res://assets/materials/badlands/dry_ground_rocks_albedo.jpg"))
	stone.set_shader_parameter("grit_n",preload("res://assets/materials/badlands/dry_ground_rocks_normal.jpg"))
	for key: String in SETS:
		var prefix: String = LIBRARY+SETS[key]+"/"+SETS[key]
		stone.set_shader_parameter(key,load(prefix+"_albedo.jpg"))
		stone.set_shader_parameter(key+"_n",load(prefix+"_normal.jpg"))
		stone.set_shader_parameter(key+"_orm",load(prefix+"_orm.jpg"))
	var soil := stone.duplicate() as ShaderMaterial
	stone.set_shader_parameter("outcrop", true)
	var paving := parking if routes.has("blocks") else null
	ground = _instance(read_mesh(f,paving,routes), soil)
	var water := ShaderMaterial.new()
	water.shader = WATER
	water.set_shader_parameter("ripple",stone.get_shader_parameter("bar_n"))
	pool = _instance(read_mesh(f),water)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tar := ShaderMaterial.new()
	tar.shader = preload("res://scripts/world/badlands/bend_road.gdshader")
	tar.set_shader_parameter("cloud_field",ZoneOutdoor._clouds())
	tar.set_shader_parameter("pavement",preload("res://assets/materials/asphalt/asphalt_albedo.jpg"))
	tar.set_shader_parameter("cracks",preload("res://assets/materials/asphalt/asphalt_normal.jpg"))
	tar.set_shader_parameter("grit",preload("res://assets/materials/badlands/gravelly_sand_albedo.jpg"))
	tar.set_shader_parameter("pebbles",preload("res://assets/materials/badlands/gravelly_sand_normal.jpg"))
	highway = _instance(read_mesh(f,paving),tar)
	for i in f.get_32():
		var shelf := _instance(read_mesh(f),stone)
		shelves.append(shelf)
		bounds[shelf] = shelf.mesh.get_aabb()
	add_child(plants)
	plants.prepare()
	for id in SCANS:
		var scene := (load(LIBRARY+id+"/ledge.glb") as PackedScene).instantiate()
		var view := scene.find_child("*",true,false) as MeshInstance3D
		if not view:
			view = scene as MeshInstance3D
		assert(view and view.mesh.get_surface_count() == 1)
		scans.append(view.mesh)
		scene.free()
	var group_id := 0
	while true:
		var k: int = f.get_8()-1
		if k < 0:
			break
		var transforms: PackedFloat32Array = f.get_buffer(f.get_32()).to_float32_array()
		group_id += 1
		if wash_clearance.has(str(group_id)):
			var retained := PackedFloat32Array()
			var start := 0
			for spec: Array in wash_clearance[str(group_id)]:
				var j := int(spec[0])*12
				if j+11>=transforms.size() or absf(transforms[j+3]-spec[1])>.001 or absf(transforms[j+11]-spec[2])>.001:
					push_error("River Bend vegetation changed. Rebuild washes.py against the delivered terrain.")
					continue
				retained.append_array(transforms.slice(start,j))
				start = j+12
			retained.append_array(transforms.slice(start))
			transforms = retained
			if transforms.is_empty():
				continue
		if clearing.has_area() and not transforms.is_empty():
			var first := Vector2(transforms[3],transforms[11])
			if clearing.grow(550. if k==0 else 185.).has_point(first):
				var kept := PackedFloat32Array()
				for j in range(0,transforms.size(),12):
					if not clearing.has_point(Vector2(transforms[j+3],transforms[j+11])):
						kept.append_array(transforms.slice(j,j+12))
				transforms = kept
			if transforms.is_empty():
				continue
		if k>0 and k<6 and not parking.drives.is_empty():
			transforms = parking.clear_plants(transforms)
			if transforms.is_empty():
				continue
		if k < 6:
			plants.populate(k, transforms)
		else:
			_scree(k-6, transforms)
	if f.get_position()<f.get_length():
		var apron := ShaderMaterial.new()
		apron.shader = preload("res://scripts/world/badlands/ellis_strip.gdshader")
		apron.set_shader_parameter("pavement",tar.get_shader_parameter("pavement"))
		apron.set_shader_parameter("cracks",tar.get_shader_parameter("cracks"))
		strip = _instance(read_mesh(f),apron)
		var plan: Dictionary = routes
		if plan.is_empty():
			plan = JSON.parse_string(FileAccess.get_file_as_string("res://Documentation/Badlands/redrock/districts.json"))
		for key in ["Freight bridge","Custody bridge"]:
			var crossing := preload("res://scripts/world/badlands/bend_bridges.gd").new()
			add_child(crossing)
			crossing.build(key,plan.roads[key])
	assert(f.get_position()==f.get_length())

func _instance(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	add_child(view)
	return view

func _scree(k: int, transforms: PackedFloat32Array) -> void:
	var pack := MultiMesh.new()
	pack.transform_format = MultiMesh.TRANSFORM_3D
	pack.mesh = scans[k]
	pack.instance_count = transforms.size()/12
	pack.buffer = transforms
	var view := MultiMeshInstance3D.new()
	view.multimesh = pack
	view.material_override = stone
	view.visibility_range_end = [660.,900.,230.,175.,320.][k]
	view.visibility_range_end_margin = 25.
	add_child(view)
	blocks.append(view)
	# The headless renderer cannot return MultiMesh transforms or bounds.
	# Keep the exact CPU transforms used for placement and shared collision.
	var cell := AABB()
	var local := pack.mesh.get_aabb()
	var transforms_3d: Array[Transform3D] = []
	var t := transforms
	for i in range(0,t.size(),12):
		var pose := Transform3D(Vector3(t[i],t[i+4],t[i+8]),Vector3(t[i+1],t[i+5],t[i+9]),
			Vector3(t[i+2],t[i+6],t[i+10]),Vector3(t[i+3],t[i+7],t[i+11]))
		transforms_3d.append(pose)
		cell = pose*local if i==0 else cell.merge(pose*local)
	poses[view] = transforms_3d
	bounds[view] = cell
	pack.custom_aabb = cell

func _body(view: Node3D, surface: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta("surface",surface)
	view.add_child(body)
	return body

func _shape(body: StaticBody3D, shape: Shape3D, pose := Transform3D.IDENTITY) -> void:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = pose
	body.add_child(collider)

func enable_collision() -> void:
	if stream:
		return
	stream = preload("res://scripts/world/badlands/bend_water.gd").new()
	stream.fit(pool.mesh)
	add_child(stream)
	# Only vertices inside the high-resolution core are needed for movement.
	# Retain the exact diagonal of the visible surface on the steep scarps.
	var mesh := ground.mesh
	var faces := mesh.get_faces()
	var core := PackedVector3Array()
	for i in range(0,faces.size(),3):
		if absf(faces[i].x)<2700. and absf(faces[i].z)<2700.:
			core.append(faces[i])
			core.append(faces[i+1])
			core.append(faces[i+2])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(core)
	_shape(_body(ground,"gravel"),shape)
	_shape(_body(highway,"concrete"),highway.mesh.create_trimesh_shape())
	if strip:
		_shape(_body(strip,"concrete"),strip.mesh.create_trimesh_shape())
	for scan in scans:
		var rock := scan.create_trimesh_shape() as ConcavePolygonShape3D
		rock.backface_collision = true
		hits[scan] = rock

func focus(pos: Vector3) -> void:
	focus_group(PackedVector3Array([pos]))

func _near_any(cell: AABB,eyes: PackedVector3Array) -> bool:
	for eye in eyes:
		if cell.has_point(eye):
			return true
	return false

func focus_group(eyes: PackedVector3Array) -> void:
	# Activate whole cells well ahead of the observer and keep an outer
	# buffer to avoid rebuilding collision when travelling along a seam.
	if hits.is_empty():
		return
	if eyes.size()==last_focus.size():
		var changed := false
		for i in eyes.size():
			if eyes[i].distance_squared_to(last_focus[i])>=32.*32.:
				changed = true
				break
		if not changed:
			return
	last_focus = eyes.duplicate()
	for view: Node3D in active.keys():
		if not _near_any(bounds[view].grow(280.),eyes):
			active[view].queue_free()
			active.erase(view)
	for shelf in shelves:
		if not active.has(shelf) and _near_any(bounds[shelf].grow(192.),eyes):
			var b := _body(shelf,"gravel")
			_shape(b,shelf.mesh.create_trimesh_shape())
			active[shelf] = b
	for view in blocks:
		if not active.has(view) and _near_any(bounds[view].grow(160.),eyes):
			var b := _body(view,"gravel")
			var mm := view.multimesh
			for pose: Transform3D in poses[view]:
				_shape(b,hits[mm.mesh],pose)
			active[view] = b

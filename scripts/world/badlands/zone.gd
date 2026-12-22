extends ZoneOutdoor
## Local coordinates are in metres. The playable edge and horizon are two
## separate polygons. Only the inner triangles get collision and vegetation.

const Manifest := preload("res://scripts/world/badlands/manifest.gd")
const Habitat := preload("res://scripts/world/badlands/vegetation.gd")
const TERRAIN := preload("res://scripts/world/badlands/ground.gdshader")
const SURFACES := {
	"sand": "badlands/gravelly_sand",
	"hardpan": "badlands/dry_ground_rocks",
	"cliff": "badlands/rock_face_03",
	"paving": "asphalt/asphalt",
}
const DATA := "res://data/terrain/badlands"
var boundary := PackedVector2Array()
var survey: Dictionary
var plan: Dictionary
var _bytes := StreamPeerBuffer.new()
var shades: Array[StandardMaterial3D] = []
var window_lights: Array[OmniLight3D] = []
var roadside_gear: Array[Node3D] = []

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	display_name = Manifest.TITLE
	survey = JSON.parse_string(FileAccess.get_file_as_string(DATA + ".json"))
	plan = JSON.parse_string(FileAccess.get_file_as_string(DATA + "_plan.json"))
	var b: Array = survey.bounds
	bounds = Rect2(b[0], b[1], b[2]-b[0], b[3]-b[1])
	for p in survey.edge:
		boundary.append(Vector2(p[0],p[1]))
	for i in survey.spawns.size():
		var row: Array = survey.spawns[i]
		var id: String = Manifest.INSERTIONS.keys()[i]
		insertions.append({"id":id, "name":Manifest.INSERTIONS[id], "pos":Vector3(row[0],row[1],row[2]), "yaw":row[3]})
	build_outdoor(rng_, conditions_, insertions[0].id)
	# Preserve the outdoor fog-to-clear ratio at basin visibility distances.
	grade.base_density = .001365 if conditions.get("weather") == "fog" else .00039
	_env.tonemap_exposure = 1.09
	_env.adjustment_saturation = 1.08
	_env.adjustment_contrast = 1.035
	_env.glow_intensity = .17
	_env.glow_bloom = .012
	# Warm light reflected by desert ground and walls. Keep the sky cubemap
	# for reflections and moonlight, independently of the diffuse share.
	_env.ambient_light_color = Color("b6a692")
	_env.ambient_light_sky_contribution = .29
	_env.ssao_radius = .86
	_env.ssao_intensity = 2.45
	_env.ssao_light_affect = .34
	_env.volumetric_fog_length = 28.0
	_env.volumetric_fog_ambient_inject = .25
	_sun.directional_shadow_blend_splits = true
	_sun.light_volumetric_fog_energy = .38
	map_data.backdrop = load("res://data/field_maps/badlands_relief.res")
	_bytes.data_array = FileAccess.get_file_as_bytes(DATA + ".gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	_ground()
	_greyboxes()
	_foliage()
	assert(_bytes.get_available_bytes() == 0)
	_bytes.clear()
	_boundary_collision()
	play_limit = preload("res://scripts/world/play_limit.gd").new()
	play_limit.setup(self,boundary)
	add_child(play_limit)
	# Cloth roller shades diffuse the desert sun. Their tint and the local
	# fill behind them track the raid clock, including overcast and night.
	for sector in 12:
		var cloth := StandardMaterial3D.new()
		cloth.albedo_texture = preload("res://assets/materials/fabric/fabric_albedo.jpg")
		cloth.albedo_color = Color("948772")
		cloth.normal_enabled = true
		cloth.normal_texture = preload("res://assets/materials/fabric/fabric_normal.jpg")
		cloth.roughness_texture = preload("res://assets/materials/fabric/fabric_orm.jpg")
		cloth.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		cloth.uv1_triplanar = true
		cloth.emission_enabled = true
		cloth.emission_texture = cloth.albedo_texture
		shades.append(cloth)
	preload("res://scripts/world/badlands/districts.gd").new().place(self,plan)
	_window_light(conditions.get("climate",{}).get("start_hour",9.7))
	finish_build()
	# Leave the approach and the third-person camera clear of the beacon.
	for ins in insertions:
		var side := Vector3.LEFT.rotated(Vector3.UP,deg_to_rad(ins.yaw))
		_station("return_" + ins.id, ins.name, ins.pos + side*10.0, true, -side)
	for row: Array in plan.exits:
		var at := Vector3(row[2], row[3], row[4])
		_station(row[0], row[1], at, row[5], play_limit.sample(at))
	get_tree().physics_frame.connect(_ground_beacons,CONNECT_ONE_SHOT)

func container(parent: Node3D, kind: String, pos: Vector3, rot: float, label: String, table: String) -> LootContainer:
	var box := super.container(parent, kind, pos, rot, label, table)
	# The third-person storage ray ends inside the prop. Its own solid
	# belongs to the same interaction as the search trigger.
	for sibling in box.get_parent().get_children():
		if sibling is StaticBody3D and not sibling.has_meta("interactable"):
			sibling.set_meta("interactable", box)
	return box

func _station(id: String, title: String, at: Vector3, drive: bool, approach: Vector3) -> void:
	var station := extraction(id, title, at, Vector3.ZERO, "", 5.0)
	station.vehicle_ok = drive
	preload("res://scripts/world/badlands/call_post.gd").fit(self, station, extractions.size(), approach)

func _ground_beacons() -> void:
	var space := get_world_3d().direct_space_state
	for gear in roadside_gear:
		preload("res://scripts/world/badlands/districts.gd")._seat_gear(gear)
	roadside_gear.clear()
	for station: ExtractionPoint in extractions:
		var p := station.global_position
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.0,p-Vector3.UP*3.0,1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			continue
		station.global_position = hit.position
		# Keep the radio upright while its ground marking follows the slope.
		var ring := station.get_node("ZoneMark") as Node3D
		ring.basis = Basis(Quaternion(Vector3.UP,hit.normal))

func adjust_look(look: Dictionary, late: float) -> void:
	var day := 1.0-late
	look.sun_color = (look.sun_color as Color).lerp(Color(1.0,.91,.78),day*.73)
	look.sun_energy *= 2.25+day*.36
	look.ambient *= 2.25
	look.ambient_gain *= 1.36
	# The shared shader interpolates *from* the fog to the sky by cloud_strength.
	look.cloud_strength = 1.0
	look.veil_start = .015
	look.veil_end = .49
	look.cloud_color = (look.cloud_color as Color).lerp(Color(.34,.61,.91),day)
	look.belly_color = (look.belly_color as Color).lerp(Color(.21,.47,.78),day)
	look.gap_color = (look.gap_color as Color).lerp(Color(.95,.91,.83),day)
	look.glow_color = Color(1.0,.8,.61)
	look.band_strength *= 2.4
	look.sun_disc_radius = .56
	look.sun_disc_strength *= 4.1
	look.shadow_blur *= .54
	look.sun_scatter *= .67

func light_for_hour(hour: float) -> void:
	super.light_for_hour(hour)
	if not atmosphere:
		_window_light(hour)

func _window_light(hour: float) -> void:
	var day := (1.0-DayCycle.darkness(hour))*clampf(_sun.light_energy/2.5,0,1)
	_env.ambient_light_sky_contribution = lerpf(.22,.69,DayCycle.darkness(hour))
	var direction := DayCycle.light_direction(hour,sun_height())
	for i in shades.size():
		var dot := maxf(0,Vector3.BACK.rotated(Vector3.UP,i*PI/6).dot(direction))
		shades[i].emission = _sun.light_color * Color("ffeac5")
		shades[i].emission_energy_multiplier = (.18+.55*dot)*day
	for lamp: OmniLight3D in window_lights:
		var normal: Vector3 = lamp.get_meta("facing")
		var exposure := maxf(0,normal.dot(direction))
		lamp.light_color = Color("ffe7c5").lerp(_sun.light_color,.49)
		lamp.light_energy = (2.15+3.8*exposure)*day*float(lamp.get_meta("gain",1.0))

func _block() -> PackedByteArray:
	return _bytes.get_data(_bytes.get_u32())[1]

func _group(label: String) -> Node3D:
	var root := Node3D.new()
	root.name = label
	add_child(root)
	return root

func _surface() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TERRAIN
	for key in SURFACES:
		var path := "res://assets/materials/" + String(SURFACES[key])
		material.set_shader_parameter(key,load(path + "_albedo.jpg"))
		material.set_shader_parameter(key + "_n",load(path + "_normal.jpg"))
		material.set_shader_parameter(key + "_orm",load(path + "_orm.jpg"))
	var a: Array = survey.strips[0]
	material.set_shader_parameter("strip_a",Vector4(a[0],a[1],a[2],a[3]))
	material.set_shader_parameter("half_width",float(a[4])*.5)
	var court: Array = plan.sites[0]
	var quarry: Array = plan.sites[8]
	material.set_shader_parameter("command_site", Vector2(court[1], court[3]))
	material.set_shader_parameter("quarry_site", Vector2(quarry[1], quarry[3]))
	var blank := Image.create_empty(1,1,false,Image.FORMAT_RGBA8)
	blank.fill(Color(0,0,0,0))
	material.set_shader_parameter("coverage",ImageTexture.create_from_image(blank))
	return material

func _ground() -> void:
	var land := _group("Terrain")
	var horizon := _group("Backdrop")
	var desert := _surface()
	while true:
		var flag := _bytes.get_u8()
		if flag == 0:
			break
		var full := flag == 1
		var origin := Vector2(_bytes.get_32(),_bytes.get_32())
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _block().to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = _block().to_vector3_array()
		arrays[Mesh.ARRAY_COLOR] = _block().to_color_array()
		arrays[Mesh.ARRAY_INDEX] = _block().to_int32_array()
		var mask := _block()
		var mat := desert
		if not mask.is_empty():
			var image := Image.new()
			var err := image.load_png_from_buffer(mask)
			assert(err == OK)
			image.generate_mipmaps()
			mat = desert.duplicate()
			mat.set_shader_parameter("coverage",ImageTexture.create_from_image(image))
			var pad := 16.0 if full else 80.0
			mat.set_shader_parameter("region",Vector3(origin.x-pad,origin.y-pad,1.0/(512+pad*2)))
		_tile(land if full else horizon,arrays,mat,full)

func _greyboxes() -> void:
	var solid := _group("Greyboxes")
	var distant := _group("Skyline")
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color("999893")
	grey.roughness = .9
	while true:
		var flag := _bytes.get_u8()
		if flag == 0:
			break
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _block().to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = _block().to_vector3_array()
		_tile(solid if flag==1 else distant,arrays,Mats.get_mat("pbr_concrete_light@aged") if flag==1 else grey,flag==1)
		if flag==2:
			_silhouette(distant.get_child(-1),arrays[Mesh.ARRAY_VERTEX],grey)
		else:
			# The solid shell triangles already omit the open doorways. Use
			# those same faces to hide other interiors behind opaque walls.
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var occ := ArrayOccluder3D.new()
			occ.set_arrays(vertices,PackedInt32Array(range(vertices.size())))
			var screen := OccluderInstance3D.new()
			screen.occluder = occ
			solid.get_child(-1).add_child(screen)

# The skyline bake writes four side quads and one roof per mass. At
# distance combine adjacent lots, retaining the tallest roof in each pair.
func _silhouette(near: MeshInstance3D, vertices: PackedVector3Array, grey: Material) -> void:
	var blocks := MultiMesh.new()
	blocks.transform_format = MultiMesh.TRANSFORM_3D
	blocks.mesh = BoxMesh.new()
	blocks.instance_count = ceili(vertices.size()/60.0)
	for j in blocks.instance_count:
		var bb := AABB(vertices[60*j],Vector3.ZERO)
		for i in range(j*60,mini((j+1)*60,vertices.size())):
			bb = bb.expand(vertices[i])
		blocks.set_instance_transform(j,Transform3D(Basis.from_scale(bb.size),bb.get_center()))
	var far := MultiMeshInstance3D.new()
	far.multimesh = blocks
	far.material_override = grey
	far.visibility_range_begin = 2650.0
	far.visibility_range_begin_margin = 120.0
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	near.get_parent().add_child(far)
	near.visibility_parent = near.get_path_to(far)

func _tile(parent: Node3D, arrays: Array, mat: Material, solid: bool) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	parent.add_child(view)
	if not solid:
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var body := StaticBody3D.new()
	body.set_meta("surface","gravel" if parent.name == &"Terrain" else "concrete")
	var collider := CollisionShape3D.new()
	collider.shape = mesh.create_trimesh_shape()
	body.add_child(collider)
	view.add_child(body)

func _foliage() -> void:
	var patch := Habitat.new()
	patch.name = "BasinScrub"
	add_child(patch)
	patch.prepare()
	while true:
		var kind := _bytes.get_u8()
		if kind == 0:
			break
		patch.populate(kind-1,_block().to_float32_array())
	var loader := preload("res://scripts/world/badlands/stream.gd").new()
	loader.name = "Understorey"
	loader.habitat = patch
	loader.index = survey.cells
	add_child(loader)
	loader.focus(player_spawn.origin)

func road_navigation() -> NavigationMesh:
	_bytes.data_array = FileAccess.get_file_as_bytes(DATA+"_nav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var nav := NavigationMesh.new()
	nav.vertices = _block().to_vector3_array()
	var triangles := _block().to_int32_array()
	for i in range(0,triangles.size(),3):
		nav.add_polygon(triangles.slice(i,i+3))
	_bytes.clear()
	return nav

func _boundary_collision() -> void:
	var wall := StaticBody3D.new()
	wall.name = "PlayableLimit"
	add_child(wall)
	for i in boundary.size()-1:
		var a := boundary[i]
		var b := boundary[i+1]
		var box := BoxShape3D.new()
		box.size = Vector3(a.distance_to(b)+2,2200.0,1.2)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.rotation.y = -(b-a).angle()
		shape.position = Vector3((a.x+b.x)*.5,400.0,(a.y+b.y)*.5)
		wall.add_child(shape)

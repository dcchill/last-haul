extends Node3D
## Seasonal water is fixed per raid. River Bend has no active rain front.
## Read shared raid conditions without advancing the allocation RNG.
const Pool := preload("res://scripts/world/badlands/wash_pool.gd")
const Flora := preload("res://scripts/world/badlands/wash_flora.gd")
const Tap := preload("res://scripts/world/badlands/wash_line.gd")
const DATA := "res://data/terrain/river_bend_washes.gz"
var survey: Dictionary
var stage := 0.0
var daylight: Array[OmniLight3D] = []

class WashBuffer extends StreamPeerBuffer:
	func get_buffer(length: int) -> PackedByteArray:
		return get_data(length)[1]

static func stage_for(conditions: Dictionary) -> float:
	var history := posmod(int(conditions.get("seed",0)),7)
	# Fog here is a dust front. Retain less standing water in drying wind.
	if conditions.get("weather")=="fog":
		return .12 if history==3 else 0.
	if history==3:
		return .30
	return .155 if history in [1,2] else 0.

func read_survey() -> WashBuffer:
	var data := WashBuffer.new()
	data.data_array = FileAccess.get_file_as_bytes(DATA).decompress_dynamic(24*1024*1024,FileAccess.COMPRESSION_GZIP)
	survey = JSON.parse_string(data.get_data(data.get_32())[1].get_string_from_utf8())
	return data

func install(land: Node3D, zone: Zone, data: WashBuffer) -> void:
	stage = stage_for(zone.conditions)
	var atlas := Image.create_from_data(1024,1024,false,Image.FORMAT_R8,data.get_data(data.get_32())[1])
	atlas.generate_mipmaps()
	var ground: ShaderMaterial = land.ground.material_override
	ground.set_shader_parameter("footpaths",ImageTexture.create_from_image(atlas))
	ground.set_shader_parameter("runoff",stage/.3)
	ground.set_shader_parameter("has_washes",true)
	var water := ShaderMaterial.new()
	water.shader = preload("res://scripts/world/badlands/wash_pool.gdshader")
	water.set_shader_parameter("ripple",land.stone.get_shader_parameter("bar_n"))
	var centers := PackedVector2Array()
	var bed_heights := PackedFloat32Array()
	for info: Dictionary in survey.pans:
		centers.append(Vector2(info.at[0],info.at[1]))
		bed_heights.append(info.bed[24])
		if stage>0.:
			var pool := Pool.new()
			pool.fill(info,stage,water)
			add_child(pool)
	ground.set_shader_parameter("low_points",centers)
	ground.set_shader_parameter("bed_heights",bed_heights)
	for key in ["window","cut"]:
		var path := PackedVector2Array()
		for p: Array in survey.paths[key]:
			path.append(Vector2(p[0],p[2]))
		zone.map_data.shapes.append({"points":path,"width":1.45,"road":true,"filled":false,"color":Color("ac9472")})
		var mesh: ArrayMesh = land.read_mesh(data)
		var ledge: MeshInstance3D = land._instance(mesh,land.stone)
		ledge.name = key
		ledge.visibility_range_end = 1500.
		land.shelves.append(ledge)
		land.bounds[ledge] = mesh.get_aabb()
	Tap.install(self,survey.feeder)
	if DisplayServer.get_name()!="headless":
		var plants := Flora.new()
		add_child(plants)
		plants.populate(data,land.plants)
		assert(data.get_position()==data.get_size())
		# Approximate the warm light returned by the two open mouths.
		# The two small bounce lights are disabled after sunset.
		for p: Vector3 in [Vector3(1231.7,44.2,1298.),Vector3(1232.4,44.3,1310.)]:
			var bounce := OmniLight3D.new()
			bounce.position = p
			bounce.light_color = Color("f0c096")
			bounce.omni_range = 10.5
			bounce.omni_attenuation = .61
			bounce.distance_fade_enabled = true
			bounce.distance_fade_begin = 58.
			daylight.append(bounce)
			add_child(bounce)

func update_daylight(sun: float) -> void:
	for bounce in daylight:
		bounce.light_energy = sun*.48

func ambience(at: Vector3, previous: String, hour: float) -> String:
	# Use the raid's existing crossfade and audio volume. Keep the wind bed
	# across exposed ground, including dry washes.
	if stage>0. and at.distance_squared_to(Vector3(1232,42,1304))<pow(12 if previous=="water_drips" else 9,2):
		return "water_drips"
	var reach := 34. if previous in ["birds","crickets"] else 24.
	if at.distance_squared_to(Vector3(-1319,8,-912))<reach*reach or (
			stage>0. and at.distance_squared_to(Vector3(656,11,-1624))<reach*reach):
		return "birds" if DayCycle.is_day(hour) else "crickets"
	return ""

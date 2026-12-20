extends SceneTree
## Terrain-only visual review. Keep autoloads, weather and raid geometry out of the survey.
const WORK := "res://tools/geo/cache/redrock/"
const REPORT := "res://Documentation/Badlands/redrock/"
var camera := Camera3D.new()
var light := DirectionalLight3D.new()
var sky := ProceduralSkyMaterial.new()
var environment := Environment.new()
var land := MeshInstance3D.new()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	root.position = Vector2i(-5000, -5000)
	root.get_node("Game").settings.merge({"show_fps":false, "post_fx":false}, true)
	root.get_node("ScreenFx").apply()
	root.add_child(camera)
	root.add_child(light)
	root.add_child(land)
	camera.far = 15500.0
	camera.near = 0.15
	camera.fov = 56.0
	camera.current = true
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = sky
	sky.sky_top_color = Color("164679")
	sky.sky_horizon_color = Color("bad6e9")
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("98b2d8")
	sky.sky_curve = 0.44
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("a9bfdd")
	environment.ambient_light_energy = 0.44
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.fog_enabled = true
	environment.fog_density = 0.000070
	environment.fog_light_color = Color("98b2d8")
	environment.fog_sky_affect = 0.0
	camera.environment = environment
	light.light_color = Color("fff1db")
	light.light_energy = 1.1
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 3600
	light.directional_shadow_blend_splits = true
	light.look_at(Vector3(0.86, -0.72, -0.38))
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = """
shader_type spatial;
varying float slope;
void vertex() {
	slope = 1.0 - NORMAL.y;
}
void fragment() {
	float rock = smoothstep(.013,.16,slope);
	vec3 adobe = mix(vec3(.35,.195,.112), vec3(.28,.085,.036), rock);
	ALBEDO = adobe * clamp(1.0-UV.x*.068,.45,1.15);
	ROUGHNESS = .9;
}
"""
	land.material_override = material
	var survey: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REPORT+"survey.json"))
	for key: String in survey.windows:
		var row: Dictionary = survey.windows[key]
		var name := key.replace(" ", "_")
		land.mesh = _mesh(name)
		var s: Array = row.ground
		var pos := Vector3(s[0], 0, s[1])
		var az := deg_to_rad(s[2])
		for p: Vector3 in land.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.x == pos.x and p.z == pos.z:
				pos.y = p.y + 1.68
				break
		assert(pos.y > 500)
		await _capture(name+"_ground", pos, Vector3(sin(az), .045, -cos(az)))
		var high := Vector3(-1300, row.central_range_m[1]+520, 1800)
		await _capture(name+"_air", high, Vector3(0, row.central_range_m[0], 0)-high)
	quit()

func _mesh(name: String) -> ArrayMesh:
	var f := FileAccess.open(WORK+name+".bin", FileAccess.READ)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(f.get_32()).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(f.get_32()).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(f.get_32()).to_vector2_array()
	arrays[Mesh.ARRAY_INDEX] = f.get_buffer(f.get_32()).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _capture(name: String, pos: Vector3, dir: Vector3) -> void:
	camera.position = pos
	camera.look_at(pos+dir)
	for frame in 10:
		await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_jpg(REPORT+name+".jpg", .94)
	print(name, " ", pos, " saved ", result)

extends Node
func _ready() -> void:
	get_window().size = Vector2i(960,540)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var result := doc.append_from_file("res://.godot/ceiling/market.glb",state)
	if result != OK:
		get_tree().quit(1)
		return
	var slots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/ceiling/slots.json"))
	var root := doc.generate_scene(state)
	add_child(root)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(.18,.18,.18).linear_to_srgb()
	grey.roughness = .7
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color.TRANSPARENT
	var excluded := 0
	for node: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		for i in node.mesh.get_surface_count():
			var mat := node.get_active_material(i)
			var shader: String = slots[mat.resource_name].get("shader","")
			if shader.get_file() in ["cove_glazing_fidelity.gdshader","city_ground.gdshader","cove_residue.gdshader"]:
				node.set_surface_override_material(i,clear)
				excluded += 1
			else: node.set_surface_override_material(i,grey)
	print("EXCLUDED ",excluded)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var host := Transform3D(Basis(Vector3(-.008055,0,-.999968),Vector3.UP,Vector3(.999968,0,-.008055)),Vector3(-2344.681,226.52,115.7528))
	cam.transform = host.affine_inverse()*Transform3D(Basis(Vector3(-.114992,0,-.993366),Vector3(-.111074,.993729,.012858),Vector3(.987137,.111815,-.114271)),Vector3(-2345.301,228.13,114.5778))
	cam.fov = 80.
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at(host.basis.inverse()*-Vector3(.466082,.609293,.641506))
	sun.light_energy = 3.03
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 35.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(.65,.78,1).linear_to_srgb()
	env.background_energy_multiplier = 3.03
	env.ambient_light_source = Environment.AMBIENT_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.27
	env.ssao_enabled = true
	env.ssao_radius = .71
	env.ssao_intensity = 2.06
	env.ssao_light_affect = .42
	cam.environment = env
	for i in 30: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.godot/ceiling/g1.png")
	get_tree().quit()

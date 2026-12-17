extends Node3D
## Play the same source frames side by side. Apply baked local transforms on the
## production skin without gameplay aim, IK or camera layers.
const BODY := preload("res://assets/survivor/buzzcut.glb")
const LIB := preload("res://assets/survivor/anim/travel.res")
const DIR := "res://.animation-local/third-person-bake/"

func _ready() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR+"reference.json"))
	var motion := LIB.get_animation("search_low")
	var rigs: Array[Skeleton3D] = []
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("737b80")
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("d2d9e4")
	sky.environment.ambient_light_energy = .9
	add_child(sky)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-47,-32,0)
	light.shadow_enabled = true
	light.light_energy = 1.75
	add_child(light)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12,12)
	floor_mesh.mesh = plane
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color("838682")
	floor_mesh.material_override = ground
	add_child(floor_mesh)
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,1.45,4.0)
	camera.look_at(Vector3(0,.68,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.78
	for side in 2:
		var model := BODY.instantiate() as Node3D
		add_child(model)
		model.position.x = -.83 if side == 0 else .73
		model.rotation.y = .98
		rigs.append(model.find_children("*","Skeleton3D",true,false)[0])
		var title := Label.new()
		title.text = "01    SOURCE RETARGET" if side == 0 else "02    ADAPTED SEARCH"
		title.position = Vector2(84+side*630,42)
		title.add_theme_font_size_override("font_size",22)
		add_child(title)
	var bone := {}
	for name in raw.rotation:
		bone[name] = rigs[0].find_bone(name)
		assert(bone[name] >= 0)
	for i in 87:
		var index := i*2
		var time := index / 60.0
		for name in raw.rotation:
			var q: Array = raw.rotation[name][index]
			rigs[0].set_bone_pose_rotation(bone[name],Quaternion(q[0],q[1],q[2],q[3]).normalized())
		var v: Array = raw.hips[index]
		rigs[0].set_bone_pose_position(bone.Hips, Vector3(v[0],v[1],v[2]))
		rigs[1].set_bone_pose_position(bone.Hips, motion.position_track_interpolate(0,time))
		for tr in range(1,motion.get_track_count()):
			var name := motion.track_get_path(tr).get_subname(0)
			rigs[1].set_bone_pose_rotation(bone[name],motion.rotation_track_interpolate(tr,time))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(DIR+"pair-%03d.jpg" % i,.96)
	print("COMPARED search_low 87 pairs")
	get_tree().quit()

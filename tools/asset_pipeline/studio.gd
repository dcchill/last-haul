extends Node3D
## Run against live read-only imports. Only the staged textures and this viewport change.

const Bindings = preload("res://tools/asset_pipeline/runtime/bindings.gd")

var folder: String
var asset: Dictionary
var maps := {}
var model: Node3D

var camera := Camera3D.new()
var light := DirectionalLight3D.new()
var env := Environment.new()
var box: AABB
var report := {}
var rid: RID

func signature() -> Array:
	var data := []
	for node in model.find_children("*","",true,false):
		if node is Node3D:
			data.append([model.get_path_to(node),node.transform,node.get_instance_id()])
		if node is MeshInstance3D and node.mesh:
			data.append([node.mesh.get_instance_id(),node.mesh.get_surface_count(),node.get_aabb(),node.skin,node.skeleton])
	return data

func _ready() -> void:

	folder = OS.get_cmdline_user_args()[0].replace("\\","/")+"/"
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder+"job.json"))
	asset = job.asset
	rid = get_viewport().get_viewport_rid()
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_2X
	RenderingServer.viewport_set_measure_render_time(rid,true)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#44494b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#eff5ff")
	env.ambient_light_energy = .52
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = .005
	add_child(camera)
	add_child(light)
	model = load_model()
	add_child(model)
	for mi: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mi.mesh and mi.is_visible_in_tree():
			var bounds := mi.global_transform * mi.get_aabb()
			box = box.merge(bounds) if box.has_surface() else bounds
	var initial := signature()
	report = {"renderer":RenderingServer.get_current_rendering_method(),
		"device":RenderingServer.get_video_adapter_name(),"bounds":str(box),"resolution":str(get_viewport().size)}
	await shoot("before")
	report.before = await measure()
	for key in job.runtime:
		maps[key] = load_texture(key)
	report.bindings = bind()
	report.geometry_equal = initial==signature()
	await shoot("after")
	report.after = await measure()
	if asset.condition:
		await test_condition()
	FileAccess.open(folder+"performance.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("PBR ",JSON.stringify(report))
	get_tree().quit()

func frame(view: String) -> void:
	var size := box.size.length()
	var center := box.get_center()
	var eye := Vector3(.55,.38,1.0)
	if asset.id=="ak47_finish":
		eye = Vector3(1,.19,.28) if box.size.z > box.size.x else Vector3(.28,.19,1)
		size *= 1.04
	if asset.id in ["kestrel","glazing"]:
		eye = Vector3(1,.035,.51)
		size *= .54
		if view!="approach":
			var cabin := model.find_child("Cabin",true,false) as MeshInstance3D
			size = 3.95
			center = cabin.global_transform * cabin.get_aabb().get_center()
			if asset.id=="glazing":
				center += Vector3(0,.21,-1.12)
				eye = Vector3(1,.11,-.58)
				size = 2.55
	if asset.id=="rig_hunter":
		eye = Vector3(.25,1,.34)
		size *= 1.19
	if asset.id=="lamp":
		eye = Vector3(.65,.39,1)
	camera.position = center+eye.normalized()*(size*2.0+1)
	camera.look_at(center)
	camera.size = size*(1.36 if view=="approach" else .79)
	light.light_energy = 1.2
	light.light_color = Color.WHITE
	light.rotation_degrees = Vector3(-38,-34,0)
	if asset.id in ["glazing","kestrel"]:
		light.rotation_degrees = Vector3(-38,36,0)
	env.ambient_light_energy = .54
	if view=="rake":
		light.rotation_degrees = Vector3(-12,-12 if asset.id in ["glazing","kestrel"] else 92,0)
		light.light_energy = 2.0
		env.ambient_light_energy = .29
	elif view=="approach":
		light.rotation_degrees = Vector3(-56,20,0)
		light.light_color = Color("#ffe1ba")
		env.ambient_light_energy = .46

func capture(name_: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.save_png(folder+name_+".png")!=OK:
		push_error("Capture failed")

func shoot(prefix: String) -> void:
	for view in ["approach","rake","neutral"]:
		frame(view)
		await capture(prefix+"_"+view)

func measure() -> Dictionary:
	for i in 12:
		await RenderingServer.frame_post_draw
	var cpu := 0.0
	var gpu := 0.0
	var intervals := []
	var last := Time.get_ticks_usec()
	for i in 100:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append((now-last)*.001)
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	intervals.sort()
	return {"frames":100,"cpu_ms":cpu/100,"gpu_ms":gpu/100,"p95":intervals[94],"p99":intervals[98],
		"worst":intervals[-1],"fps_median":1000.0/maxf(.001,intervals[49]),
		"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"texture_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
		"video_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
		"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC)}

func load_model() -> Node3D:
	return load("res://model.glb").instantiate()

func load_texture(key: String) -> Texture2D:
	return load("res://"+key+".png")

func bind() -> int:
	return Bindings.apply(model,asset,maps)

func test_condition() -> void:
	push_error("Condition jobs require the game scene")


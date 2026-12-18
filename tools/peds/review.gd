extends Node
## Matched in-raid views in building coordinates. Arguments: map, output, optional bundle.
const CASES := {
	"everglades": ["Family Cabin", [-11,1.7,-14,-4,2,-5], [-7,1.65,-7.6,-6.5,1.42,-5.75]],
	"woodlands": ["Meadow Cabin", [6,1.68,12,0,1.7,3], [.9,1.65,4.8,0,1.4,3], [0,1.62,2.45,2.8,1.24,-1.4]],
	"whiteout": ["B04", [8,1.7,14,0,2,4], [4,1.6,7,3,1.35,5]],
	"terminal": ["WarehouseA", [55,1.68,30,47,3,16], [54,1.6,18,53,1.35,16]]
}
var results := {}
var folder: String
var raid: Raid
var host: Node3D
var cam: Camera3D

func gameplay() -> Array:
	var state := [raid.nav_polygon_count(),raid.zone.containers.size(),raid.zone.extractions.size(),raid.zone.vehicle_sites.size()]
	for node in host.find_children("*","Node3D",true,false):
		if node is CollisionObject3D or node is CollisionShape3D or node is NavigationLink3D or node is Door:
			state.append([node.get_instance_id(),node.transform])
		if node is CollisionShape3D:
			state.append([node.shape.get_rid(),node.disabled])
	return state

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[0]
	folder = args[1]+"/"+id
	DirAccess.make_dir_recursive_absolute(folder)
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	get_window().position = Vector2i(-5000,-5000)
	get_window().size = Vector2i(1920,1080)
	await get_tree().process_frame
	Profile.save_path = "user://peds_review.json"
	Profile.new_profile()
	Game.settings.merge(Graphics.PRESETS.High,true)
	Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0,"dither":0.0},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	raid = Raid.new()
	raid.headless_test = true
	var conditions := Raid.roll_conditions(1, [], id)
	conditions.merge({"time":"day","weather":"clear","climate":{},"population":"none"},true)
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var route: Array = CASES.get(id,[])
	var bundle: Resource = load(args[2]) if args.size()>2 else null
	if bundle:
		var items: Dictionary = bundle.get_meta("items")
		var path: String = items.keys()[0]
		host = raid.zone.get_node_or_null(NodePath(path))
		if host and (route.is_empty() or path.get_file()!=route[0]):
			var bounds: AABB = items[path].surfaces[0].bounds
			var x := bounds.get_center().x
			var z := bounds.end.z
			route = [host.name,[x+3.,1.7,z+9.,x,1.9,z],[x+.4,1.65,z+1.7,x,1.4,z]]
		route = bundle.get_meta("config").get("route",route)
	elif route:
		host = raid.zone.find_child(route[0],true,false)
	if not host:
		printerr("Missing review host on ",id)
		get_tree().quit(1)
		return
	if raid.zone.has_node("DayCycle"):
		raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(10.0)
	cam = Camera3D.new()
	cam.fov = 63
	host.add_child(cam)
	cam.make_current()
	var original := gameplay()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	for m in host.get_children():
		if m is MeshInstance3D and m.mesh is ArrayMesh:
			print("SHELL ",m.name," ",m.get_aabb()," ",range(m.mesh.get_surface_count()).map(func(i): return m.mesh.surface_get_name(i)))
	for tier in range(3 if args.size()>2 else 1):
		var label: String = ["before","low","high"][tier]
		var active
		if tier:
			active = load("res://addons/peds/runtime.gd").new()
			raid.zone.add_child(active)
			var installed: bool = active.install(raid.zone,bundle,tier,raid.thermal)
			print("PEDS install ",installed," changes ",active.changes.size()," materials ",active.materials.size()," warnings ",active.warnings)
			if not installed or active.materials.is_empty():
				get_tree().quit(2)
				return
		for pos in range(1,route.size()):
			var v: Array = route[pos]
			cam.position = Vector3(v[0],v[1],v[2])
			cam.look_at(host.to_global(Vector3(v[3],v[4],v[5])))
			await measure(label+["","_approach","_near","_interior"][pos])
		if active:
			if gameplay()!=original:
				printerr("PEDS changed protected gameplay state")
				get_tree().quit(3)
				return
			active.rollback()
			active.free()
			if gameplay()!=original:
				get_tree().quit(4)
				return
			print("PEDS unchanged gameplay state ",original.slice(0,4))
	results["device"] = {"gpu":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),
		"cpu":OS.get_processor_name(),"engine":Engine.get_version_info().string,"viewport":str(get_viewport().size),
		"bundle":FileAccess.get_sha256(args[2]) if bundle else "","gameplay":original.slice(0,4)}
	var file := FileAccess.open(folder+"/timing.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(results,"  "))
	file.close()
	get_tree().quit()

func measure(label: String) -> void:
	for i in 90:
		await RenderingServer.frame_post_draw
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	var times := []
	var cpu := 0.0
	var gpu := 0.0
	var gpu_count := 0
	var last := Time.get_ticks_usec()
	for i in 150:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-last)*0.001)
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		# A wrapped GPU timestamp can report 2^64 nanoseconds on some
		# drivers. Keep the wall sample and disclose missing device samples.
		var sample := RenderingServer.viewport_get_measured_render_time_gpu(rid)
		if sample>0. and sample<10000. and is_finite(sample):
			gpu += sample
			gpu_count += 1
	times.sort()
	var total := 0.0
	for t in times:
		total += t
	results[label] = {"mean":total/150,"p95":times[142],"p99":times[148],"max":times.back(),
		"missed":times.filter(func(t): return t>16.67).size(),"cpu":cpu/150,"gpu":gpu/maxi(gpu_count,1),"gpu_samples":gpu_count,
		"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"video_mb":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576,
		"texture_mb":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576,
		"camera":str(cam.global_transform),"scale":vp.scaling_3d_scale}
	print(label," ",results[label])
	vp.get_texture().get_image().save_jpg(folder+"/"+label+".jpg",0.95)

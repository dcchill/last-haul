extends Node
## Render a real raid with a temporary profile. Pass an absolute output folder after --.
const VIEWS := {
	"road": [-218.0,-2247.0,1.68,-202.0,-2242.0,375.3],
	"verge": [-209.0,-2250.0,1.55,-202.0,-2238.0,375.55],
	"breach": [-207.25,-2241.4,1.25,-205.4,-2239.6,374.88],
	"office": [-203.85,-2237.15,1.62,-201.5,-2239.0,375.4],
	"forest": [-2908.0,-2068.0,1.65,-2888.0,-2059.0,425.2],
	"understory": [-2906.0,-2067.0,0.64,-2897.0,-2064.0,425.0],
	"valley": [-2300.0,400.0,2.1,-1300.0,1000.0,276.0],
	"ridge": [1708.0,-2700.0,6.0,0.0,0.0,465.0],
}

func _ready() -> void:
	call_deferred("review")

func review() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var size := args[1].split("x")
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	get_window().size = Vector2i(int(size[0]),int(size[1]))
	get_window().position = Vector2i(-5000,-5000)
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://woodland_review.json"
	Profile.new_profile()
	Game.settings.merge(Graphics.PRESETS.High,true)
	Game.settings.merge({"post_fx":true,"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0,"dither":0.0,"scanlines":0.0,"sharpen":0.0},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var start := Time.get_ticks_msec()
	var raid := Raid.new()
	raid.headless_test = not args.has("live")
	var conditions := Raid.roll_conditions(1, [], "woodlands")
	conditions.merge({"insertion":"woodlands_northwest","time":"day","weather":"clear","climate":{}},true)
	if args.has("live"):
		conditions.climate = Climate.roll(1,"day")
		conditions.climate.start_hour = 9.5
		conditions.climate.precip = ""
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	print("LOAD ms ",Time.get_ticks_msec()-start)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(9.5)
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	print("OUTPUT ",vp.get_visible_rect().size," scale ",vp.scaling_3d_scale)
	await settle(70)
	print("SPAWN ",raid.player.position," floor ",raid.player.is_on_floor()," enemies ",raid.infected.size())
	if not args.has("quick"):
		save(folder,"deployment")
	if args.has("live"):
		await measure("deployment")
		get_tree().quit()
		return
	raid.player.set_physics_process(false)
	raid.player.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 65.0
	cam.current = true
	var terrain: DemTerrain = raid.zone.terrain
	for key in VIEWS:
		var v: Array = VIEWS[key]
		cam.position = Vector3(v[0],terrain.height_at(v[0],v[1])+v[2],v[1])
		cam.look_at(Vector3(v[3],v[5],v[4]))
		raid.zone.grade.snap()
		await settle(190 if key in ["road","forest","valley","ridge"] else 20)
		if key in ["road","forest"]:
			await measure(key)
		save(folder,key)
		if args.has("quick") and key == "office":
			break
	get_tree().quit()

func settle(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func measure(label: String) -> void:
	var times: Array[float] = []
	var rid := get_viewport().get_viewport_rid()
	var cpu := 0.0
	var gpu := 0.0
	var last := Time.get_ticks_usec()
	for i in 150:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-last)*0.001)
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	var total := 0.0
	for t in times:
		total += t
	times.sort()
	print("BENCH ",label," fps %.1f mean %.2f p95 %.2f p99 %.2f cpu %.2f gpu %.2f calls %d prim %d video %d tex %d" % [
		150000.0/total,total/150,times[142],times[148],cpu/150,gpu/150,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576])

func save(folder: String,label: String) -> void:
	var img := get_viewport().get_texture().get_image()
	print("SHOT ",label," ",img.get_size()," ",img.save_jpg(folder.path_join(label+".jpg"),0.95))

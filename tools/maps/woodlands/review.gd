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
	"water": [4098.0,-392.4,1.15,4114.0,-385.4,281.1],
	"distance": [-1970.0,380.0,48.0,1000.0,150.0,276.0],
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
	Game.settings.merge(Graphics.PRESETS.Low if args.has("low") else Graphics.PRESETS.High,true)
	if args.has("gi"):
		Game.settings.sdfgi = 1
	if args.has("short_shadows"):
		Game.settings.shadows = 0
	Game.settings.merge({"post_fx":not args.has("no_fx"),"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0,"dither":0.0,"scanlines":0.0,"sharpen":0.0},true)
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
	if args.has("rain"):
		conditions.climate = {"precip":"rain","precip_rate":0.75}
	if args.has("east"):
		conditions.insertion = "woodlands_southeast"
	if args.has("west"):
		conditions.insertion = "woodlands_southwest"
	if args.has("north"):
		conditions.insertion = "woodlands_northeast"
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	print("LOAD ms ",Time.get_ticks_msec()-start)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(22.0 if args.has("night") else (18.0 if args.has("dusk") else 9.5))
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	print("OUTPUT ",get_window().size," scale ",vp.scaling_3d_scale)
	await settle(70)
	print("SPAWN ",raid.player.position," floor ",raid.player.is_on_floor()," enemies ",raid.infected.size())
	if not args.has("quick") or args.has("dusk") or args.has("night"):
		save(folder,"deployment")
	if args.has("live"):
		await measure("deployment")
		if args.has("settlement"):
			await settlement_walk(raid,folder)
		else:
			await traverse(raid,folder)
		get_tree().quit()
		return
	raid.player.set_physics_process(false)
	raid.player.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 65.0
	cam.current = true
	var terrain: DemTerrain = raid.zone.terrain
	var views := VIEWS.duplicate()
	if args.has("settlement"):
		views = {
			"street":[-2142,248,1.65,-2144,298,224.1],
			"shop":[-2140,266,1.6,-2153,265,223.8],
			"farm":[-357,-257,1.68,-322,-268,232.7],
			"barn":[-338,-280,1.6,-318,-279,232],
			"cabin":[-2693,640,1.64,-2696,628,224.7],
			"store":[-2153,265,1.75,-2160,262,223.4],
			"loft":[-322,-279,2,-314,-276,233],
			"kitchen":[-334,-250,2,-327,-254,230.7],
			"hearth":[-2696,630,1.78,-2699,625,224.3],
			"hotel":[-2143,331,1.65,-2153,315,226],
			"chapel":[-2144,305,1.63,-2127,316,226.9],
			"ruin":[1755,806,1.62,1752,820,259.4],
			"diner":[-2154,288,1.78,-2158,293,222.9],
			"pharmacy":[-2133,284,1.8,-2127,286,223],
			"stairs":[-333,-248,2.12,-329,-245,231.5],
			"bedroom":[-328,-247,5.14,-328,-253,233.8],
			"tractor":[-340,-267,1.67,-335,-271,230.5]}
		if args.has("sample"):
			views = {"street":views.street,"farm":views.farm,"store":views.store,"loft":views.loft}
	if args.has("station"):
		views = {"road": VIEWS.road, "verge": VIEWS.verge, "office": VIEWS.office,
			"desk": [-202.05,-2238.9,1.56,-200.64,-2238.64,375.39],
			"lockers": [-203.48,-2239.38,1.6,-201.99,-2236.86,375.31],
			"door": [-203.89,-2241.62,1.5,-202.91,-2237.6,375.55],
			"forest": VIEWS.forest}
	if args.has("torch"):
		var lamp := raid.player.flashlight.duplicate() as SpotLight3D
		cam.add_child(lamp)
		lamp.visible = true
		for node in raid.zone.get_node("Station07").find_children("*","OmniLight3D",true,false):
			node.visible = false
		for node in raid.zone.get_node("Settlements").find_children("*","OmniLight3D",true,false):
			node.visible = false
		var finishes: Dictionary = raid.zone.get_node("Settlements").get_child(0).materials
		finishes.bulb.emission_enabled = false
	if args.has("fog"):
		raid.zone.grade.base_density = 0.018
	for key in views:
		var v: Array = views[key]
		cam.position = Vector3(v[0],terrain.height_at(v[0],v[1])+v[2],v[1])
		cam.look_at(Vector3(v[3],v[5],v[4]))
		raid.zone.grade.snap()
		await settle(20 if not args.has("station") and key in ["verge","breach","office","understory"] else 190)
		if key in ["road","forest","street","farm","store"] or (key == "office" and args.has("station")):
			await measure(key)
		save(folder,key)
		if key == "road" and args.has("motion"):
			await measure("moving",cam,terrain)
			break
		if args.has("quick") and key == "office":
			break
	get_tree().quit()

func settle(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func measure(label: String, cam: Camera3D = null, terrain: DemTerrain = null) -> void:
	var times: Array[float] = []
	var rid := get_viewport().get_viewport_rid()
	var cpu := 0.0
	var gpu := 0.0
	var last := Time.get_ticks_usec()
	for i in 150:
		if cam:
			var x := -218.0+i*0.52
			var z := -2247.0-0.004*maxf(0,x+199.0)*maxf(0,x+199.0)
			cam.position = Vector3(x,terrain.height_at(x,z)+1.69,z)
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
	print("MAX ms ",times.back()," over16.67 ",times.filter(func(t): return t>16.67).size())
	print("BENCH ",label," fps %.1f mean %.2f p95 %.2f p99 %.2f cpu %.2f gpu %.2f calls %d prim %d video %d tex %d" % [
		150000.0/total,total/150,times[142],times[148],cpu/150,gpu/150,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576])

func settlement_walk(raid: Raid, folder: String) -> void:
	var player := raid.player
	var terrain: DemTerrain = raid.zone.terrain
	player.intent_override = DPMIntent.new()
	for title in ["General Store","Hay Barn","Farmhouse","Meadow Cabin"]:
		var lot := raid.zone.get_node("Settlements/"+title) as Node3D
		var start := lot.to_global(Vector3(0,0,lot.get("d")+6.0))
		start.y = terrain.height_at(start.x,start.z)+0.28
		terrain._ensure_solid(start,1,100)
		player.global_position = start
		player.velocity = Vector3.ZERO
		player._yaw = lot.rotation.y
		await settle(220)
		var key: String = title.to_snake_case()
		save(folder,key+"_approach")
		player.intent_override.move = Vector2(0,-1)
		for i in 230:
			await get_tree().physics_frame
			if lot.to_local(player.position).z < lot.get("d")-1.7:
				break
		player.intent_override.move = Vector2.ZERO
		await settle(80)
		print("WALK ",key," position ",lot.to_local(player.position)," on floor ",player.is_on_floor())
		save(folder,key+"_inside")

func traverse(raid: Raid, folder: String) -> void:
	var player := raid.player
	var terrain: DemTerrain = raid.zone.terrain
	var door := Vector3(-203.89,374.42,-2243.3)
	terrain._ensure_solid(door,1,100)
	player.global_position = door
	player._yaw = PI
	player.intent_override = DPMIntent.new()
	await settle(220)
	print("APPROACH ",player.position," on floor ",player.is_on_floor())
	save(folder,"approach")
	player.intent_override.move = Vector2(0,-1)
	for i in 130:
		await get_tree().physics_frame
		if player.position.z > -2238.4:
			break
	player.intent_override.move = Vector2.ZERO
	player._yaw = -PI*0.40
	await settle(35)
	print("WALK ",player.position," inside ",player.position.z > -2240.1," on floor ",player.is_on_floor())
	save(folder,"entered")
	print("RAID spawn definitions ",raid.zone.enemy_spawns.size()," containers ",raid.zone.containers.size()," extractions ",raid.zone.extractions.size())

func save(folder: String,label: String) -> void:
	var img := get_viewport().get_texture().get_image()
	print("SHOT ",label," ",img.get_size()," ",img.save_jpg(folder.path_join(label+".jpg"),0.95))

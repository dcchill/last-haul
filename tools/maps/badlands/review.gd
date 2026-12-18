extends Node
## F6 walks Ellis with an isolated test profile. Ctrl+1 to Ctrl+4 jump
## between survey stations. Feed an output directory after -- for captures.
var raid: Raid
var interactive := false
const DISTRICTS := {
	"checkdesk":[-1493.63,-1535,1.66,-1486.5,-1538.6,-.14,74],
	"filter":[695.9,252.9,1.64,690.45,249,-.116,64.368],
	"power":[567.6,-1776,1.65,556,-1781,-.12,70.728],
	"quarry":[715,1477,1.64,707.4,1461,-.048,83.17699999999999],
	"parts":[-889,630,1.65,-899,645,.049],
	"dispatchdesk":[-2357.6,-526.97,1.59,-2358.35,-528.3,-.37,68.1],
	"linen":[-2522.98,-631.72,1.66,-2523.8,-635.12,-.163,68.2],
	"stairs":[-1978.67,121.22,1.58,-1982.98,119.85,.11,61.9],
	"stores":[-2362.7,-519.9,1.6,-2364.5,-521.32,-.24,67.97],
	"stockroom":[-1517.22,-1533.2,1.6,-1518.63,-1534.92,-.46,73.9],
	"coldcase":[-2466.45,-508.19,1.6,-2467.92,-509.68,-.26,67.9],
	"reception":[2259.76,255.41,1.64,2263.44,258,-.103,141.95],
	"breach":[2176.33,203.47,1.63,2172.4,204.2,-.106,141.95],
	"duplex":[-3280.2,-610.55,1.63,-3276.64,-608.32,-.14,72.4],
	"shelterhome":[-3146.3,-511.67,1.63,-3146.75,-508.55,-.15,72.4],
	"trailer":[-3272.57,-468.92,1.63,-3274.93,-473.20,-.17,72.4],
	"desk":[-3351.5,1009.92,1.63,-3352.9,1008,-.2,59.9],
	"register":[-3252.25,1017.18,1.63,-3251.85,1015.45,-.32,59.9],
	"failure":[2174.94,203.8,1.63,2173.15,204.23,-.23,141.95],
	"roadside":[99,-1467,1.67,95,-1474,-.139],
	"doorstep":[-3286.8,-555,1.65,-3285.9,-557,-.17],
	"meter":[-3293,-553.9,1.61,-3293.75,-556.3,-.239],
	"storefront":[-3108,414,1.67,-3120,402,.065],
	"tub":[-3283.8,-568.65,1.63,-3281.96,-566.1,-.17,72.4],
	"washroom":[-3280.18,-565.63,1.63,-3279.3,-569.15,-.17,72.4],
	"lounge":[-3283.88,-558.25,1.63,-3280.4,-562.26,-.14,72.4],
	"hood":[2192.85,199.6,1.63,2192.2,197.67,-.24,141.95],
	"sample":[2189.5,202.5,1.63,2195.5,197.67,-.065,141.95],
	"checkin":[-3256.2,1021.8,1.63,-3252.8,1016,-.10,59.9],
	"exam":[-3355.5,1002,1.63,-3361,1002.1,-.09,59.9],
	"treatment":[-2461.2,-516,1.63,-2466.2,-517.8,-.1,68.2],
	"arrival":[2238,242,1.63,2257,250,.154],
	"muster":[-2527,-605,1.67,-2519,-627,.08],
	"curb":[-3301,-545,1.67,-3275,-558,-.035],
	"counter":[-3121,399.8,1.63,-3124.5,392.2,-.049,64.8],
	"baydoor":[-1948,136,1.67,-1980,109,.14],
	"porch":[-3283,-552,1.67,-3288,-558,-.08],
	"bath":[-3284.5,-566.65,1.67,-3281,-570.4,-.24,72.4],
	"galley":[-3287.3,-561.1,1.67,-3292,-565,-.15,72.4],
	"roster":[-2357.5,-525.2,1.67,-2361,-533.1,-.035,68.2],
	"bunks":[-2521,-628.1,1.67,-2526,-634.8,-.12,68.2],
	"records":[-2399,-527,1.67,-2404,-523.8,-.105,68.2],
	"flightline":[-1971.64,122.84,1.67,-1988.53,119.36,.048,61.9],
	"market":[-3120,399,1.67,-3126,393,-.12,64.8],
	"cafe":[-3076,394,1.67,-3084,388,-.10,64.8],
	"queue":[-3256,1019,1.67,-3260,1009,-.1,59.9],
	"intake":[2261,250,1.67,2275,241,-.08,141.95],
	"lab":[2189,209.2,1.67,2177,204,-.075,141.95],
	"storehouse":[-1505,-1531,1.67,-1516,-1554,-.08,74],
	"shop":[-2225,-515,1.67,-2242,-527,-.05,68.2],
	"utility":[-3299,-553,1.67,-3294,-562,.04],
	"column":[890,-1716,1.67,894,-1714,-.19],
	"command":[-2350,-448,1.68,-2350,-529,.079],
	"hq":[-2351,-502,1.68,-2351,-536,.17],
	"tower":[-1698,-65,1.68,-1780,-178,.12],
	"sentinel":[-2495,435,450,-1840,-280,-.56],
	"single":[-2181,764,1.68,-1600,20,-.015],
	"mercy":[-3275,-539,1.68,-3286,-564,.019],
	"haven":[-3312,1050,1.68,-3348,1002,.019],
	"trials":[699,-975,1.68,733,-1036,.01],
	"cottage":[-3286,-558.6,1.67,-3291.5,-562.8,-.115,72.7],
	"living":[-3284.8,-559.1,1.67,-3278.3,-562.4,-.11,72.7],
	"bedroom":[-3287.9,-566.94,1.67,-3291,-569.4,-.21,72.7],
	"watch":[-2352,-524.8,1.67,-2358,-528,-.10,68.3],
	"ward":[-3349,1009,1.67,-3356,1001,-.10,60.1],
	"hold":[-2454,-507,1.67,-2467,-518,-.04,68.3],
	"quarters":[-2520,-622,1.67,-2532,-634,-.05,68.3],
	"bay":[-1978,109,1.67,-1998,129,.09,62.0],
	"aid":[94,-1469,1.67,97,-1474,-.19],
	"service":[891,-1710,1.67,893,-1713,-.23],
	"exchange":[-3157,421,1.68,-3115,400,.017],
	"freight":[-1394,-1502,1.68,-1437,-1557,.026],
	"bones":[-883,626,1.68,-812,724,.02],
	"sunfield":[514,-1830,1.68,644,-1933,.02],
	"water":[877,241,1.68,662,235,.009],
	"fuel":[-281,-493,1.68,-348,-544,.024],
	"blackrock":[545,1645,74,855,1890,-.35],
	"crusher":[781,1515,1.68,706,1465,.106],
	"interior":[-2350,-520,1.67,-2364,-524,-.07,69.0],
	"site09":[2220,250,1.68,2280,249,.10],
	"relay":[2959,-656,1.68,3005,-648,.16],
	"processing":[1436,-889,1.68,1492,-944,.04],
}
const VIEWS := {
	"apron":[-2152,-440,1.68,-2295,-328,-.02],
	"hangars":[-2192,-399,1.68,-2185,-530,-.018],
	"street":[-2616,-8,1.68,-2668,66,-.02],
	"runway":[-2491,902,1.68,-1500,-260,-.045],
	"fan":[720,880,1.68,2250,1240,.055],
	"bench":[2064,1296,1.68,-1600,-535,-.17],
	"yucca":[1147.6,1101.4,1.48,1152,1101,-.13],
	"wash":[2083,2366,1.68,2096,2361,.046],
	"basins":[-3648,568,1.68,-3575,553,-.04],
	"relief":[-2930,640,345,-1380,-780,-.29],
	"overview":[-2890,-980,830,-1150,-200,-.55],
}

func _ready() -> void:
	call_deferred("_review")

func _review() -> void:
	var args := OS.get_cmdline_user_args()
	interactive = args.is_empty()
	Profile.save_path = "user://badlands_review.json"
	Profile.new_profile()
	if not interactive:
		get_window().mode = Window.MODE_WINDOWED
		get_window().position = Vector2i(-5000,-5000)
		get_window().size = Vector2i(1280,720)
		Game.settings.merge(Graphics.PRESETS.Low if args.has("low") else Graphics.PRESETS.High,true)
		Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0,"dither":0.0,"scanlines":0.0},true)
		Graphics.apply(get_tree())
		ScreenFx.apply()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	var t0 := Time.get_ticks_msec()
	raid = Raid.new()
	raid.headless_test = not interactive and not args.has("live")
	var cond := Raid.roll_conditions(1,[],"badlands")
	cond.insertion = "ellis_apron"
	cond.time = "day"
	cond.weather = "clear"
	cond.climate.start_hour = 9.7
	raid.setup(cond)
	add_child(raid)
	while not raid.started and Time.get_ticks_msec()-t0<180000:
		await get_tree().process_frame
	if not raid.started:
		get_tree().quit(2)
		return
	print("BADLANDS load_ms ",Time.get_ticks_msec()-t0)
	if interactive:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		while not raid.finished:
			await get_tree().process_frame
		get_tree().quit()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DirAccess.make_dir_recursive_absolute(args[0])
	raid.zone.get_node("DayCycle").set_process(false)
	await _settle(25)
	print("SPAWN ",raid.player.position," floor ",raid.player.is_on_floor())
	if args.has("live"):
		for i in raid.zone.insertions.size():
			_station(i)
			if get_tree().paused:
				raid.hud._toggle_pause()
			for frame in 14:
				await get_tree().physics_frame
			await _settle(24)
			var key: String = raid.zone.insertions[i].id
			print("PLAYER ",key," ",raid.player.position," floor ",raid.player.is_on_floor())
			get_viewport().get_texture().get_image().save_jpg(args[0].path_join(key+".jpg"),.95)
		get_tree().quit()
		return
	raid.player.set_physics_process(false)
	raid.player.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 16000.0
	cam.fov = 65.0
	cam.current = true
	var views := DISTRICTS if args.has("districts") else VIEWS
	for key in DISTRICTS:
		if args.has(key):
			views = DISTRICTS
			break
	if args.has("peds"):
		var weather := preload("res://addons/peds/runtime.gd").new()
		raid.zone.add_child(weather)
		var installed := weather.install(raid.zone,load("res://addons/peds/published/badlands.res"),2)
		print("WEATHER ",installed," targets ",weather.receivers.size()," warnings ",weather.warnings)
		if not installed or not weather.warnings.is_empty():
			get_tree().quit(4)
			return
	if args.has("walk"):
		views = _walk(raid.zone.plan)
	if args.has("evening"):
		raid.zone.light_for_hour(17.4)
	elif args.has("night"):
		raid.zone.light_for_hour(23.0)
	for key in views:
		if args.size()>1 and not args.has(key) and not args.has("low") and not args.has("districts") and not args.has("walk"):
			continue
		var v: Array = views[key]
		var ray := PhysicsRayQueryParameters3D.create(Vector3(v[0],v[6] if v.size()>6 else 900.0,v[1]),Vector3(v[0],-30,v[1]),1)
		ray.exclude = [raid.player.get_rid()]
		var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			push_error("No ground under " + key)
			get_tree().quit(3)
			return
		cam.position = hit.position+Vector3.UP*v[2]
		var dir := Vector3(v[3]-v[0],0,v[4]-v[1]).normalized()
		cam.look_at(cam.position+dir+Vector3.UP*v[5])
		raid.zone.grade.snap()
		await _settle(5 if args.has("walk") else 12)
		var begin := Time.get_ticks_usec()
		var frames := 3 if args.has("walk") else 24
		await _settle(frames)
		print("VIEW ",key," ",cam.position," ms %.2f calls %d triangles %d" % [
			(Time.get_ticks_usec()-begin)/(frames*1000.0),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		get_viewport().get_texture().get_image().save_jpg(args[0].path_join(key+".jpg"),.95)
		if key=="fan":
			raid.zone.light_for_hour(17.4)
			raid.zone.grade.snap()
			await _settle(22)
			get_viewport().get_texture().get_image().save_jpg(args[0].path_join("dusk.jpg"),.95)
			raid.zone.light_for_hour(9.7)
	get_tree().quit()

func _settle(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func _input(event: InputEvent) -> void:
	if not interactive or not raid or not raid.started or not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.ctrl_pressed and event.keycode>=KEY_1 and event.keycode<=KEY_4:
		get_viewport().set_input_as_handled()
		_station(event.keycode-KEY_1)

func _station(index: int) -> void:
	var ins: Dictionary = raid.zone.insertions[index]
	raid.player.position = ins.pos+Vector3.UP*.15
	raid.player._yaw = deg_to_rad(ins.yaw)
	raid.player.rotation.y = raid.player._yaw
	raid.player.dpm.state.body_yaw = raid.player._yaw
	raid.player._pitch = 0.0
	raid.player.velocity = Vector3.ZERO
	raid.player.reset_physics_interpolation()


# Repeatable checks from the centre of the unobstructed entry route. These
# cover the range of each kit and complement the hand-placed close views.
func _walk(plan: Dictionary) -> Dictionary:
	var shots := {}
	for i in plan.units.size():
		var u: Array = plan.units[i]
		var xf := Transform3D(Basis(Vector3.UP,-deg_to_rad(u[8])),Vector3(u[2],u[3],u[4]))
		var at := xf * Vector3(0,0,u[6]*.5-1.72)
		var aim := xf * Vector3(-u[5]*.235,0,-u[6]*.054)
		shots["B%03d" % i] = [at.x,at.z,1.64,aim.x,aim.z,-.078,at.y+.65]
		at = xf * Vector3(minf(5.1,u[5]*.21),0,u[6]*.5+clampf(u[5]*.56,11,26))
		shots["E%03d" % i] = [at.x,at.z,1.64,xf.origin.x,xf.origin.z,.105,at.y+1.45]
	for i in plan.stops.size():
		var row: Array = plan.stops[i]
		shots["R%02d" % i] = [row[1]+1.86,row[3]+5.28,1.63,row[1],row[3]-.48,-.136]
	return shots

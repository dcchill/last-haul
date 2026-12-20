extends Node3D
## Pre-construction landscape cameras. Altitudes are above surveyed vertices.
const LAND := preload("res://scripts/world/badlands/river_bend.gd")
const VIEWS := {
	"river":[384,-1024,1.68,280,-1570,.16],
	"bank":[520,-1600,1.68,400,-1850,.27],
	"gap":[552,-1512,1.68,550,-1549,.07],
	"approach":[552,-1472,1.68,548,-1510,.05],
	"formation":[112,520,1.68,641,-480,.14],
	"terrace":[1056,1472,1.68,130,308,.03],
	"airstrip":[-1072,160,1.68,28,-263,.04],
	# Place the observer on the exposed cap above the DEM.
	"rim":[228,-600,1.68,0,-1220,-.205],
	"curve":[592,-1424,1.95,594,-1232,.02],
	"highway":[496,-1208,1.955,530,-1300,.045],
	"narrows":[-656,-904,1.98,-440,-868,.10],
	"flight":[-1200,280,590,280,-1190,-.36],
}
# The network clearances shift some of the detached stacks on this bend.
const BUILT_RIM := [220,-629,1.68,0,-1220,-.21]
var sun := DirectionalLight3D.new()
var camera := Camera3D.new()
var env := Environment.new()
var sky := ShaderMaterial.new()
var land := LAND.new()
var pilot: CharacterBody3D
var flying := true
var hour_index := 0
var positions := {}
var station := 0
var stops := VIEWS.duplicate()
var porch := Vector3.INF
var torch: SpotLight3D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args else "res://Documentation/Badlands/redrock/natural"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280,720)
	if not args.has("explore"):
		get_window().position = Vector2i(-5000,-5000)
	Game.settings.merge(Graphics.PRESETS.High, true)
	Game.settings.merge({"show_fps":false,"post_fx":false}, true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var file := "network.bin" if args.has("network") else "landscape.bin"
	var f := FileAccess.open("res://tools/geo/cache/redrock/"+file, FileAccess.READ)
	if not f:
		push_error("Generate "+file+" with engineering.py (network) or bend.py (landscape) first.")
		get_tree().quit(1)
		return
	add_child(land)
	var started := Time.get_ticks_msec()
	var plan := {}
	var clearing := Rect2()
	if args.has("house") or args.has("settled"):
		plan = JSON.parse_string(FileAccess.get_file_as_string("res://Documentation/Badlands/redrock/cottage.json"))
		clearing = Rect2(plan.anchor[0]-3.,plan.anchor[1]-4.,21.,20.)
	land.build(f,clearing)
	print("Terrain load ms ", Time.get_ticks_msec()-started)
	add_child(sun)
	add_child(camera)
	camera.current = true
	camera.near = .13
	camera.far = 14500
	camera.fov = 55.
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	sky.shader = preload("res://scripts/world/badlands/bend_sky.gdshader")
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_sky_affect = .0
	env.fog_density = .000079
	env.fog_light_color = Color("7a9ad1")
	env.ssao_enabled = true
	env.ssao_radius = 1.45
	env.ssao_intensity = 2.7
	env.ssao_light_affect = .42
	camera.environment = env
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 1800
	sun.directional_shadow_split_1 = .016
	sun.directional_shadow_split_2 = .065
	sun.directional_shadow_split_3 = .29
	sun.shadow_normal_bias = 1.15
	sun.shadow_bias = .031
	get_viewport().msaa_3d = Viewport.MSAA_4X
	sun.directional_shadow_blend_splits = true
	var verts: PackedVector3Array = land.ground.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for key in VIEWS:
		var row: Array = VIEWS[key]
		if key=="rim":
			if land.strip:
				row = BUILT_RIM
				stops[key] = BUILT_RIM
			var summit := Vector3(row[0],0.,row[1])
			summit.y = _cap_height(summit)+1.68
			positions[key] = summit
			continue
		for p in verts:
			if p.x==row[0] and p.z==row[1]:
				positions[key] = p+Vector3.UP*row[2]
				break
		assert(positions.has(key))
	_lighting("day")
	if args.has("settled"):
		var home := preload("res://scripts/world/badlands/mercy_driver.gd").new()
		add_child(home)
		home.position = Vector3(plan.anchor[0],plan.floor_y,plan.anchor[1])
		home.build(plan)
		_repair()
		for id: String in BUILDINGS:
			_building(id)
		preload("res://scripts/world/badlands/work_yard.gd").populate(self)
		await _infrastructure(dir,args,SETTING)
		return
	for id: String in BUILDINGS:
		if args.has(id):
			var section := _building(id)
			await _interior_review(section,BUILDINGS[id][1],dir,args,section.layout)
			return
	if args.has("repair"):
		var hall = _repair()
		await _interior_review(hall,REPAIR_VIEWS,dir,args,hall.layout)
		return
	if args.has("network") and not args.has("explore") and not args.has("house"):
		await _infrastructure(dir,args)
		return
	if args.has("house"):
		await _house(dir,args,plan)
		return
	if args.has("physics") or args.has("explore"):
		land.enable_collision()
		print("Ground collision ready ms ",Time.get_ticks_msec()-started)
		if args.has("physics"):
			await _verify()
		else:
			await _explore()
		return
	if args.has("scans"):
		await _scans(dir)
		return
	land.highway.visible = not args.has("bare")
	if args.has("ground_only"):
		for node in land.get_children():
			if node!=land.ground:
				node.hide()
	for hour in ["day","sunrise","sunset"]:
		if args.has("day") and hour!="day":
			continue
		_lighting(hour)
		for key in VIEWS:
			if args.size()>1 and not args.has("all") and not args.has(key):
				continue
			var v: Array = VIEWS[key]
			camera.position = positions[key]
			var d := Vector3(v[3]-v[0],0,v[4]-v[1]).normalized()
			camera.look_at(camera.position+d+Vector3.UP*v[5])
			await _capture(dir, key+"_"+hour, args.has("profile"))
	get_tree().quit()

func _cap_height(pos: Vector3) -> float:
	var y := pos.y-1.68
	for shelf in land.shelves:
		var box := shelf.mesh.get_aabb()
		if box.position.x>pos.x or box.position.z>pos.z or box.end.x<pos.x or box.end.z<pos.z:
			continue
		var faces := shelf.mesh.get_faces()
		for i in range(0,faces.size(),3):
			var hit = Geometry3D.ray_intersects_triangle(Vector3(pos.x,500.,pos.z),Vector3.DOWN,
				faces[i],faces[i+1],faces[i+2])
			if hit!=null:
				y = maxf(y,hit.y)
	return y

func _lighting(hour: String) -> void:
	var day := hour=="day"
	sky.set_shader_parameter("midday",day)
	env.ambient_light_color = Color("acbfe2")
	env.ambient_light_energy = .385 if day else .51
	sun.light_color = Color("fff2dc") if day else Color("ffb174")
	sun.light_energy = 1.68 if day else 1.61
	sun.look_at(Vector3(-.74,-1.,-.45) if day else Vector3(-1.,-.26,.10) if hour=="sunrise" else Vector3(1.,-.24,-.32))
	sky.set_shader_parameter("sunlight",sun.basis.z)

func _capture(dir: String, key: String, profile: bool) -> void:
	for frame in 16:
		await RenderingServer.frame_post_draw
	var times: Array[float] = []
	var prev := Time.get_ticks_usec()
	for frame in (120 if profile else 4):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-prev)*.001)
		prev = now
	times.sort()
	print("%s %s mean %.2f p95 %.2f p99 %.2f max %.2f calls %d primitives %d vram %d" % [
		key,camera.position,times.reduce(func(a,b): return a+b)/times.size(),times[ceili(.95*times.size())-1],
		times[ceili(.99*times.size())-1],times.back(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)])
	var err := get_viewport().get_texture().get_image().save_jpg(dir.path_join(key+".jpg"),.95)
	assert(err==OK)

const HOME_VIEWS := {
	"approach":[-1.,1.25,23., 7.,1.42,6.],
	"front":[7.3,1.24,23.1, 7.3,1.82,7.],
	"side":[21.,1.26,17., 8.,1.56,6.],
	"rear":[16.,1.5,-10., 7.,1.3,4.],
	"roof":[-9.,16.9,15., 7.,1.,5.],
	"porch":[5.78,1.64,13.12, 6.77,1.42,8.2],
	"entry":[6.75,1.65,8.49, 3.55,1.28,4.21],
	"lounge":[5.49,1.64,5.04, 1.72,1.21,7.84],
	"kitchen":[1.34,1.66,5.31, 3.12,1.17,.91],
	"laundry":[4.65,1.66,1.77, 7.43,1.13,1.56],
	"hall":[6.49,1.66,4.69, 12.43,1.36,4.81],
	"driver":[10.46,1.65,3.56, 12.35,.96,1.27],
	"case":[12.91,1.53,2.98, 13.34,.70,1.32],
	"bath":[9.52,1.62,5.48, 9.45,1.24,8.63],
	"child":[11.88,1.64,6.16, 12.83,1.01,8.86],
	"stove":[3.34,1.6,1.88, 3.84,1.21,.42],
}

const COMMAND_VIEWS := {
	"approach":[-11.67,1.11,44., 1.,2.04,10.],
	"front":[0.,1.16,35., 0.,2.03,9.],
	"side":[23.55,1.17,30., 0.,1.91,8.],
	"rear":[-23.58,1.16,-26.7, -3.15,1.94,-7.9],
	"roof":[18.4,18.,-29., 0.,2.7,0.],
	"entrance":[-1.01,1.21,19.24, .73,2.32,12.],
	"portico":[2.88,1.68,14.03, 0.,1.61,11.52],
	"duty":[.02,1.68,10.52, .22,1.58,3.82],
	"counter":[-.65,1.66,5.86, .92,1.32,3.79],
	"hall":[-15.33,1.68,.17, -8.,1.55,0.],
	"movement":[-11.42,1.68,2.48, -14.19,1.22,5.77],
	"courier":[-7.47,1.57,4.08, -6.45,1.64,1.63],
	"reader":[-13.56,1.58,4.37, -14.447,1.071,5.23],
	"notice":[2.61,1.51,5.36, 4.84,1.75,4.63],
	"watch":[-14.16,1.68,-2.12, -9.87,1.39,-5.41],
	"radio":[-10.74,1.54,-7.8, -12.16,1.17,-6.37],
	"wash":[-3.22,1.68,-1.27, -3.5,1.11,-4.43],
	"comms":[-1.18,1.68,-6.89, -4.1,1.28,-7.12],
	"staff":[0.,1.68,-8.26, 0.,1.37,-2.4],
	"archive":[3.3,1.68,-2.25, 5.04,1.29,-7.24],
	"orders":[8.37,1.68,-2.7, 12.51,1.43,-5.63],
	"aide":[5.64,1.68,6.72, 7.49,1.2,3.58],
	"command":[11.08,1.68,6.84, 13.79,1.23,4.58],
	"harlow":[13.89,1.68,2.38, 12.32,1.41,4.25],
	"flight":[-57.,43.,64., 0.,2.94,0.]
}
const TOWER_VIEWS := {
	"approach":[31.,1.61,42., -2.,6.43,4.],
	"front":[-1.,1.61,47.3, -2.,7.61,5.],
	"side":[-38.14,1.63,27., -8.,9.63,4.27],
	"rear":[20.87,1.62,-29., -1.55,5.34,-2.],
	"roof":[-29.,28.,-18., -6.31,10.,5.59],
	"entrance":[11.52,1.61,15.32, 10.84,1.58,8.72],
	"hall":[12.41,1.68,1.14, 4.6,1.51,1.42],
	"line":[11.32,1.68,8.69, 7.61,1.32,5.43],
	"dispatch":[-2.71,1.68,4.08, .84,1.36,7.22],
	"brief":[-13.73,1.68,-1.55, -7.36,1.51,-4.11],
	"lounge":[.92,1.68,-1.12, -2.19,1.22,-4.53],
	"bunk":[-1.05,1.68,-3.65, 1.55,1.18,-5.31],
	"change":[4.58,1.68,-1.16, 3.51,1.11,-4.81],
	"wc":[7.29,1.68,-1.05, 7.31,1.11,-5.15],
	"equipment":[10.32,1.68,-1.39, 11.81,1.34,-5.29],
	"panel":[-14.05,1.51,5.06,-12.83,1.45,6.71],
	"stair":[-11.25,1.68,4.13, -10.94,2.56,7.34],
	"landing":[-8.86,10.08,9.57, -9.11,10.62,6.2],
	"cab":[-13.78,18.48,5.02, -9.23,18.11,10.61],
	"desk":[-11.97,18.46,10.98, -11.26,17.92,12.38],
	"north":[-12.33,18.05,11.439, -843.,8.,310.],
	"south":[-8.184,18.05,11.49, 1131.,8.,310.],
	"overlook":[-6.31,18.48,10.67, -21.,14.46,92.89],
	"air":[-59.,46.,58., 0.,6.25,0.]
}
const SIX_VIEWS := {
	"approach":[-17.1,1.357,33., 1.,1.941,6.],
	"front":[0.,1.36,23.78, 0.,1.966,5.32],
	"side":[22.,1.361,17., 3.,1.927,6.25],
	"rear":[-15.13,1.358,-21., 0.,1.848,-6.81],
	"roof":[13.15,13.42,-13.7, 0.,1.,.2],
	"entrance":[.32,1.36,11.27, -.09,1.63,5.8],
	"porch":[-3.961,1.67,7.811, .87,1.56,4.53],
	"dayroom":[.26,1.68,3.84, -2.99,1.32,2.418],
	"hall":[11.34,1.68,.171, 1.94,1.42,0.],
	"kitchen":[-.96,1.66,-1.51, -3.03,1.27,-4.663],
	"laundry":[3.57,1.67,-1.14, 4.16,1.14,-5.53],
	"watch":[-9.318,1.68,-1.19, -9.814,1.26,-5.68],
	"lead":[-8.11,1.68,1.528, -10.48,1.24,6.38],
	"relief":[8.166,1.68,2.24, 8.92,1.13,6.46],
	"showers":[7.29,1.68,-1.604, 7.63,1.26,-5.98],
	"wc":[11.17,1.68,-1.161, 11.93,1.23,-5.21],
	"reading":[-10.584,1.53,-4.011, -11.77,.784,-6.121],
	"roster":[-10.253,1.68,.496,-10.574,1.633,-.8],
	"basin":[7.382,1.68,-3.542,5.638,1.343,-2.833],
	"chest":[-7.343,1.45,-3.362, -6.042,.751,-4.697],
	"lead_desk":[-8.887,1.59,5.683, -7.851,.927,7.262]
}
const EXCHANGE_VIEWS := {
	"approach":[-18.,1.54,25., -1.,2.,4.],
	"front":[0.,1.53,21., 0.,2.24,5.8],
	"side":[17.,1.538,13., 3.,2.05,3.01],
	"rear":[-13.4,1.54,-14., -1.12,1.847,-4.81],
	"roof":[-10.94,13.94,12., 0.,.59,-1.],
	"entrance":[3.41,1.52,11.36, 2.87,1.738,5.94],
	"arcade":[-7.61,1.66,7.61, 1.18,1.311,6.636],
	"lobby":[2.962,1.67,5.213, 1.56,1.24,2.043],
	"aisle":[-5.71,1.67,4.827, -5.51,1.07,.08],
	"till":[1.931,1.576,3.794, .931,.906,2.57],
	"counter":[4.636,1.67,.457, 7.389,1.09,4.71],
	"fruit":[5.555,1.566,3.276, 6.963,.817,4.765],
	"stock":[-3.38,1.66,-3.782, -8.174,1.054,-3.11],
	"prep":[-1.903,1.68,-3.633, .731,1.23,-4.711],
	"wc":[4.277,1.67,-1.21, 4.126,.977,-5.324],
	"office":[7.18,1.66,-1.41, 7.238,1.17,-5.238],
	"orders":[8.12,1.521,-3.718, 5.752,1.448,-3.044],
	"loading":[-6.83,1.539,-9.17, -4.173,1.327,-5.715]
}

const INTAKE_VIEWS := {
	"approach":[-17.414,1.393,31., 1.,2.316,3.],
	"front":[-1.08,1.392,22.56, .1,2.996,5.82],
	"side":[22.62,1.361,14.873, 2.56,2.631,4.049],
	"rear":[-14.126,1.393,-21.01, -.06,2.319,-3.],
	"roof":[16.,16.,-13.799, 0.,1.291,0.],
	"entrance":[6.16,1.39,13.613, 8.269,1.59,7.68],
	"threshold":[-5.719,1.492,8.373, -5.31,2.03,.025],
	"hall":[-11.513,1.677,3.217, -.421,2.254,-2.664],
	"pump":[-5.017,1.68,1.224, -8.871,1.613,-1.564],
	"flange":[-7.025,1.314,.639, -8.658,.788,-.672],
	"hoist":[-.887,1.641,3.539, -7.429,4.43,-1.571],
	"transfer":[-5.782,1.655,-4.267, -9.315,1.081,-5.293],
	"weld":[-8.417,1.622,2.519, -9.482,1.082,5.458],
	"meter":[7.93,1.68,7.164, 9.204,1.279,2.641],
	"counter":[7.72,1.68,4.549, 10.527,1.172,7.451],
	"book":[9.113,1.566,5.859, 10.315,.911,7.342],
	"filters":[7.526,1.681,1.464, 9.43,1.281,-2.881],
	"filter_bench":[8.162,1.561,-.652, 10.261,1.145,1.367],
	"controls":[4.39,1.68,4.961, 3.211,1.361,.317],
	"breakers":[4.982,1.68,-.23, 2.371,1.241,-1.962],
	"reading":[9.716,1.674,4.173, 11.646,1.512,3.284],
	"yard":[13.713,1.39,-8.493, 6.078,1.777,-4.611]
}

const CUSTODY_VIEWS := {
	"approach":[-14.165,1.532,28., 1.02,2.06,6.],
	"front":[.395,1.358,26.742, 0.,2.171,7.927],
	"side":[22.196,1.36,17.152, 7.,2.482,4.407],
	"rear":[-17.388,1.377,-23.352, -.971,2.136,-6.126],
	"roof":[15.167,17.89,17.624, 0.,1.01,0.],
	"entrance":[2.34,1.372,15.13, -.295,2.134,7.104],
	"portal":[-3.29,1.675,8.48, 1.548,1.543,5.478],
	"identity":[-.622,1.687,5.004, 2.396,1.327,3.451],
	"counter":[-5.722,1.68,6.648, -8.251,1.381,3.488],
	"cart":[-10.616,1.686,5.314, -12.746,1.168,2.733],
	"gallery":[12.134,1.68,-.167, -4.671,1.761,.076],
	"watch":[6.317,1.68,1.61, 6.594,1.461,7.116],
	"archive":[11.431,1.658,2.698, 9.826,1.431,5.614],
	"reader":[12.202,1.588,3.275, 12.319,.911,1.684],
	"freight":[10.432,1.681,-7.387, 11.455,1.207,-2.039],
	"backup":[5.186,1.684,-1.821, 4.341,1.323,-5.883],
	"wash":[-2.525,1.673,-1.713, -2.761,1.166,-5.824],
	"wc":[1.11,1.684,-1.733, 1.519,1.199,-5.11],
	"inspection":[-11.668,1.679,-1.927, -8.588,1.306,-6.12],
	"bench":[-8.717,1.651,-5.577, -9.079,1.12,-7.173],
	"breach":[-10.461,1.615,-5.261, -12.41,1.071,-7.231],
	"cargo":[12.265,1.617,-4.947, 12.593,.823,-2.363],
	"service":[7.768,1.39,-12.777, 10.365,1.422,-7.081]
}

const SHADE_VIEWS := {
	"approach":[-26.36,1.68,40., 0.,3.113,2.147],
	"front":[0.,1.68,31.3, 0.,4.173,6.],
	"side":[23.26,1.69,12.51, 2.217,3.774,0.],
	"rear":[-15.89,1.669,-25.111, .3,3.731,-5.39],
	"roof":[17.14,14.36,-16.767, 0.,2.23,-.892],
	"entrance":[-.423,1.682,14.027, .127,3.155,5.],
	"tow":[4.281,1.68,10.116, .86,1.174,3.194],
	"propulsion":[-8.423,1.68,4.677, -2.432,2.988,1.763],
	"cart":[6.334,1.561,6.297,4.887,1.125,4.373],
	"underwing":[8.756,1.68,-4.986, -4.224,1.537,.768],
	"wheel":[9.988,1.344,7.674, 11.742,.473,9.414],
	"truss":[-8.78,1.61,4.73, -5.727,7.738,3.138]
}

const MOTOR_VIEWS := {
	"approach":[-22.776,1.528,42.427, -1.,2.756,7.],
	"front":[0.,1.68,33.7, 0.,3.437,7.4],
	"side":[28.,1.53,21.331, 2.38,2.94,6.1],
	"rear":[-13.783,1.52,-29.173, -1.,2.918,-6.54],
	"roof":[-17.819,22.834,-16.031, 0.,1.515,0.],
	"entrance":[13.68,1.68,15.525, 15.724,1.719,8.792],
	"through":[7.395,1.658,11.147, 5.437,1.71,.836],
	"truck":[8.718,1.679,-6.643, -.534,1.962,2.782],
	"lift":[-2.827,1.679,6.639, -1.218,1.46,1.04],
	"press":[2.335,1.681,-3.082, -2.063,1.363,-7.759],
	"hydraulic":[-4.602,1.411,2.924, -3.091,1.116,1.233],
	"receive":[-12.341,1.662,8.661, -11.632,1.668,-4.689],
	"pallet":[-8.566,1.681,.336, -8.054,1.34,-6.555],
	"office":[16.528,1.68,4.536, 13.183,1.27,7.897],
	"keys":[13.59,1.634,3.448, 14.468,1.78,1.66],
	"dispatch":[12.927,1.566,6.509, 13.849,.922,8.351],
	"electric":[16.335,1.68,-.496, 13.584,1.221,-3.146],
	"counter":[-5.172,1.681,-5.164, -3.806,1.252,-8.271]
}

const HAVEN_VIEWS := {
	"approach":[-31.,1.55,31., -1.,2.38,6.61],
	"front":[0.,1.54,38., 0.,2.33,7.26],
	"side":[26.44,1.54,13.2, 14.,2.439,.38],
	"rear":[9.,1.54,-29., 2.,2.437,-5.15],
	"roof":[-24.,27.,35., 0.,1.19,2.54],
	"entrance":[-.72,1.58,17., 0.,2.528,9.03],
	"ambulance":[-23.72,1.55,2.11, -15.1,1.723,1.3],
	"arrival":[-.37,1.68,9.621, -.765,1.438,4.188],
	"luggage":[-2.091,1.68,7.11, -3.47,1.084,8.77],
	"counter":[-1.144,1.68,4.385, -3.492,1.024,4.651],
	"crossing":[-14.26,1.68,.342, 13.,1.438,.32],
	"ward":[-7.331,1.68,1.247, -12.513,1.351,4.481],
	"transfer":[-11.021,1.68,2.431, -10.182,1.016,4.952],
	"exam":[-9.872,1.68,-1.884, -12.733,1.267,-4.936],
	"wash":[-4.893,1.68,-1.64, -4.878,1.084,-5.434],
	"register":[.274,1.68,-1.583, -.397,1.315,-5.561],
	"receipt":[-1.003,1.68,-3.709, -1.341,1.032,-5.316],
	"roll":[.515,1.68,-3.582, 2.396,1.02,-5.285],
	"linen":[5.067,1.68,-2.391, 7.641,1.421,-3.939],
	"isolation":[11.93,1.68,-1.699, 12.866,1.114,-4.383],
	"cots":[13.449,1.68,1.754, 9.857,1.04,4.064],
	"rest":[10.259,1.68,3.072, 8.623,.659,4.411],
	"east":[12.52,1.68,1.754, 15.,1.565,.031]
}

const WEAVER_VIEWS := {
	"front":[2.54,1.55,21.77, 0.,1.743,4.36],
	"approach":[-17.,1.55,17., -.24,2.04,5.03],
	"rear":[16.,1.55,-13., 0.,2.154,-2.],
	"roof":[7.17,17.,29., -4.,1.31,5.],
	"street":[-15.,13.,39., -15.,1.241,2.],
	"cistern":[8.3,1.55,-9.227, 4.9,1.585,-4.78],
	"garden":[9.01,1.55,9.471, 6.2,1.273,3.544],
	"screen":[2.739,1.55,9.476, 4.035,1.41,6.458],
	"porch":[2.229,1.68,6.479, .067,1.536,3.761],
	"trade":[.67,1.68,4.57, -3.,1.428,5.85],
	"machine":[-2.827,1.68,5.238, -3.711,1.077,6.215],
	"canvas":[-3.531,1.68,4.965, -4.623,1.11,3.63],
	"inside":[1.456,1.68,1.826, 4.489,1.085,1.021],
	"kitchen":[1.961,1.68,.977, 3.465,1.151,-3.03],
	"living":[2.019,1.68,-2.17, 3.623,1.178,2.017],
	"passage":[-.14,1.68,1.82, -5.384,1.49,1.862],
	"bed":[-2.886,1.68,.475, -4.016,.888,-2.58],
	"wash":[-.366,1.68,.474, -.64,1.169,-2.734]
}

const BUILDINGS := {
	"weaver":[preload("res://scripts/world/badlands/south_window.gd"),WEAVER_VIEWS,Vector3(.79,1.68,6.23),.061],
	"haven":[preload("res://scripts/world/badlands/haven_ward.gd"),HAVEN_VIEWS,Vector3(0.,1.68,12.235),.061],
	"motor":[preload("res://scripts/world/badlands/motor_pool.gd"),MOTOR_VIEWS,Vector3(1.96,1.68,21.52),.061],
	"shade":[preload("res://scripts/world/badlands/dispatch_shade.gd"),SHADE_VIEWS,Vector3(1.19,1.68,16.28),.061],
	"custody":[preload("res://scripts/world/badlands/site_nine.gd"),CUSTODY_VIEWS,Vector3(0.,1.36,15.78),.061],
	"intake":[preload("res://scripts/world/badlands/lift_two.gd"),INTAKE_VIEWS,Vector3(7.93,1.39,14.25),.061],
	"exchange":[preload("res://scripts/world/badlands/orchard.gd"),EXCHANGE_VIEWS,Vector3(2.99,1.54,12.2),.061],
	"quarters":[preload("res://scripts/world/badlands/block_six.gd"),SIX_VIEWS,Vector3(.216,1.38,14.3),.056],
	"ops":[preload("res://scripts/world/badlands/flight_ops.gd"),TOWER_VIEWS,Vector3(1.6,1.61,35.),.19],
	"command":[preload("res://scripts/world/badlands/command_court.gd"),COMMAND_VIEWS,Vector3(0.,1.25,19.72),.083]
}

func _building(key: String) -> MapBuilding:
	var resource: Script = BUILDINGS[key][0]
	var place: MapBuilding = resource.new()
	var source := "flight" if key=="ops" else key
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Documentation/Badlands/redrock/"+source+".json"))
	add_child(place)
	place.position = Vector3(p.anchor[0],p.floor_y,p.anchor[1])
	place.rotation_degrees.y = p.yaw
	place.build(p)
	return place

const REPAIR_VIEWS := {
	"approach":[-38.,1.65,54., -2.,5.1,8.],
	"front":[0.,1.65,43., 0.,6.98,12.],
	"side":[42.,1.65,25., 9.,4.46,0.],
	"rear":[-16.27,1.65,-46., 0.,4.2,-14.5],
	"roof":[24.,32.,-41., 0.,7.,-3.],
	"entrance":[22.31,1.65,13.76, 17.05,1.56,12.28],
	"threshold":[-.3,1.68,16.78, 0.,3.7,0.],
	"crew":[-16.21,1.68,12.29, -3.,1.55,10.68],
	"bay":[9.45,1.68,9.51, 0.,2.24,.1],
	"crane":[-10.32,1.68,-9.83, 0.,6.2,.36],
	"lathe":[-9.98,1.68,-15.84, -10.72,1.25,-19.25],
	"shop":[-6.36,1.68,-19.65, -5.68,1.37,-17.15],
	"desk":[.15,1.57,-17.52, 1.16,1.04,-16.27],
	"cutoff":[19.22,1.52,11.11, 18.1,1.49,11.58],
	"release":[-2.46,1.68,-19.59, 1.1,1.4,-16.14],
	"parts":[6.91,1.55,-13.68,7.11,1.24,-15.77],
	"issue":[9.59,1.68,-19.01, 6.48,1.38,-15.28],
	"service":[-8.18,1.68,1.11, -13.97,1.47,-2.91],
	"gear":[-4.46,1.68,2.78, -3.22,1.42,-1.4],
	"arches":[-12.04,1.68,-6.7, 3.11,11.76,1.7],
	"flight":[-72.,47.,75., -6.,4.,13.]
}

func _repair():
	var building := preload("res://scripts/world/badlands/repair18.gd").new()
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Documentation/Badlands/redrock/hangar.json"))
	add_child(building)
	building.position = Vector3(p.anchor[0],p.floor_y,p.anchor[1])
	building.rotation_degrees.y = p.yaw
	building.build(p)
	return building

func _approaches(home: Node3D,world: PhysicsDirectSpaceState3D,query: PhysicsShapeQueryParameters3D,paths: Array) -> int:
	var failures := 0
	for path: Array in paths:
		var start: Vector2 = path[0]
		var end: Vector2 = path[1]
		var n := ceili(start.distance_to(end)*25.)
		var previous := INF
		var high_step := 0.
		var contacts := 0
		for i in n+1:
			var at := start.lerp(end,float(i)/n)
			var p := home.to_global(Vector3(at.x,.81,at.y))
			var floor_hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*2.))
			if floor_hit.is_empty():
				print("Missing approach surface ",at)
				failures += 1
				continue
			var surface: Vector3 = floor_hit.position
			var rise := absf(previous-surface.y) if is_finite(previous) else 0.
			high_step = maxf(rise,high_step)
			previous = surface.y
			# Check the entire capsule envelope through step-up clearance.
			query.transform = Transform3D(Basis.IDENTITY,surface+Vector3.UP*1.108)
			if rise>.19 or not world.intersect_shape(query).is_empty():
				if contacts<3:
					print("Approach contact ",home.to_local(surface)," rise ",rise)
				contacts += 1
		print("Approach ",start," to ",end," tests ",n+1," high step ",snappedf(high_step,.001)," contacts ",contacts)
		failures += contacts
	return failures

func _tower_walk(home: Node3D,world: PhysicsDirectSpaceState3D,query: PhysicsShapeQueryParameters3D,tower: Dictionary) -> int:
	var errors := 0
	var count := 0
	var steps: Array = tower.stair_path
	var way: Array[Vector3] = []
	var xz := Vector3(tower.centre[0],0,tower.centre[1])
	for j in steps.size():
		var row: Array = steps[j]
		var y: float = floorf((j+1)*.5)*tower.rise*tower.treads
		if j%2:
			var last := way.back() as Vector3
			way.append(Vector3(last.x,last.y,signf(last.z)*1.6))
			way.append(Vector3(row[0],y,signf(row[1])*1.6))
		way.append(Vector3(row[0],y,row[1]))
	for row: Array in tower.route:
		way.append(Vector3(row[0],tower.level,row[1]))
	for i in range(1,way.size()):
		var n := ceili(way[i-1].distance_to(way[i])/.04)
		for k in n+1:
			var p := xz+way[i-1].lerp(way[i],float(k)/maxi(n,1))
			var start := home.to_global(p+Vector3.UP*.64)
			var surface := world.intersect_ray(PhysicsRayQueryParameters3D.create(start,start+Vector3.DOWN*.9))
			query.transform = Transform3D(Basis.IDENTITY,home.to_global(p+Vector3.UP*.982))
			var hits := world.intersect_shape(query)
			if surface.is_empty() or absf(surface.position.y-home.position.y-p.y)>.045 or hits:
				if errors<7:
					print("Tower conflict ",p," ",hits[0].collider.name if hits else "floor")
				errors += 1
			count += 1
	print("Tower and cab samples ",count," conflicts ",errors)
	return errors

func _house_walk(home: Node3D,plan: Dictionary) -> void:
	land.enable_collision()
	land.focus(home.position)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var world := get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.83
	capsule.radius = .34
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	var errors := 0
	var count := 0
	var support := 0
	for path: Array in plan.paths:
		for k in range(1,path.size()):
			var a := Vector3(path[k-1][0],.963,path[k-1][1])
			var b := Vector3(path[k][0],.963,path[k][1])
			var n := ceili(a.distance_to(b)/.05)
			for j in n+1:
				var p := home.to_global(a.lerp(b,float(j)/n))
				query.transform = Transform3D(Basis.IDENTITY,p)
				var hit := world.intersect_shape(query)
				if not hit.is_empty():
					if errors<8:
						print("Route contact ",home.to_local(p)," ",hit[0].collider.name," ",hit[0].shape)
					errors += 1
				var floor_hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*1.1))
				if not floor_hit or absf(floor_hit.position.y-home.position.y)>.04:
					if support<15:
						print("Floor offset ",home.to_local(p)," ",floor_hit.get("position",Vector3.ZERO).y-home.position.y)
					support += 1
				count += 1
	print(plan.name," capsule samples ",count," contacts ",errors," missing or uneven floor ",support)
	if plan.get("id")=="C201":
		errors += _approaches(home,world,query,[
			[Vector2(2.97,23.),Vector2(2.97,3.55)],[Vector2(-6.23,23.),Vector2(-6.23,10.319)],
			[Vector2(8.52,23.),Vector2(8.52,10.319)],[Vector2(12.51,.203),Vector2(8.,.203)],
			[Vector2(-5.11,-12.15),Vector2(-5.11,-5.714)]
		])
	if plan.get("id")=="I602":
		errors += _approaches(home,world,query,[
			[Vector2(7.91,18.),Vector2(7.91,7.614)],[Vector2(-5.,20.),Vector2(-5.,5.631)],
			[Vector2(4.12,-7.34),Vector2(4.12,-2.872)],[Vector2(15.932,-.553),Vector2(11.526,-.553)],
			[Vector2(-15.6,3.24),Vector2(-11.545,3.24)]
		])
	if plan.get("id")=="E097":
		errors += _approaches(home,world,query,[
			[Vector2(0.,25.),Vector2(0.,4.12)],[Vector2(10.572,-15.23),Vector2(10.572,-7.618)],
			[Vector2(-2.569,-12.736),Vector2(-2.569,-7.129)],
			[Vector2(-18.515,-.21),Vector2(-13.146,-.21)],[Vector2(18.633,-.21),Vector2(13.156,-.21)]
		])
	if plan.get("id")=="A024":
		errors += _approaches(home,world,query,[
			[Vector2(0.,34.1),Vector2(0.,7.571)],[Vector2(-7.47,-14.75),Vector2(-7.47,7.17)]
		])
	if plan.get("id")=="M014":
		errors += _approaches(home,world,query,[
			[Vector2(7.,56.818),Vector2(7.,-22.131)],[Vector2(-1.454,56.731),Vector2(-1.454,8.348)],
			[Vector2(-12.019,56.729),Vector2(-12.019,8.67)],[Vector2(16.47,28.218),Vector2(16.47,8.427)],
			[Vector2(-24.767,-.363),Vector2(-17.616,-.363)],[Vector2(-15.808,-12.749),Vector2(-15.808,-8.361)],
			[Vector2(16.471,-8.419),Vector2(16.471,-4.35)]
		])
	if plan.get("id")=="B118":
		errors += _approaches(home,world,query,[
			[Vector2(0.,17.481),Vector2(0.,8.371)],[Vector2(21.233,0.),Vector2(-21.22,0.)],
			[Vector2(5.457,-9.664),Vector2(5.457,-5.254)]
		])
	if plan.get("id")=="M322":
		errors += _approaches(home,world,query,[
			[Vector2(.79,17.),Vector2(.79,2.41)], [Vector2(-15.11,1.891),Vector2(-5.779,1.891)],[Vector2(-5.779,1.891),Vector2(-5.23,1.691)]
		])
	if plan.get("id")=="B009":
		errors += _approaches(home,world,query,[
			[Vector2(.24,100.628),Vector2(.24,3.29)],[Vector2(-16.7,0),Vector2(-12.29,0)],
			[Vector2(16.7,0),Vector2(12.29,0)],[Vector2(3.14,-10.),Vector2(3.14,-6.41)]
		])
	if plan.get("id")=="B002":
		errors += _tower_walk(home,world,query,plan.points.tower)
	if plan.get("id")=="B000":
		errors += _approaches(home,world,query,[
			[Vector2(0,48),Vector2(0,10.1)],[Vector2(14.1,13.76),Vector2(0,13.76)],
			[Vector2(-21,0),Vector2(-15.9,0)],[Vector2(21,0),Vector2(15.9,0)],
			[Vector2(0,-13),Vector2(0,-8.15)]
		])
	elif plan.get("id")=="B018":
		errors += _approaches(home,world,query,[
			[Vector2(0,66),Vector2(0,9)],[Vector2(-21.,12.36),Vector2(-17.,12.36)],
			[Vector2(21.,12.36),Vector2(17.,12.36)],[Vector2(7.7,-27.),Vector2(7.7,-20.1)]
		])
	get_tree().quit(1 if errors or support else 0)

func _house(dir: String,args: PackedStringArray,plan: Dictionary) -> void:
	var home := preload("res://scripts/world/badlands/mercy_driver.gd").new()
	add_child(home)
	home.position = Vector3(plan.anchor[0],plan.floor_y,plan.anchor[1])
	home.build(plan)
	await _interior_review(home,HOME_VIEWS,dir,args,plan)

func _interior_review(home: Node3D,views: Dictionary,dir: String,args: PackedStringArray,plan: Dictionary) -> void:
	if args.has("physics"):
		await _house_walk(home,plan)
		return
	if args.has("explore"):
		land.enable_collision()
		if args.has("network"):
			_repair()
			preload("res://scripts/world/badlands/work_yard.gd").populate(self)
			for id: String in BUILDINGS:
				var unit := _building(id)
				var eye := unit.to_global(BUILDINGS[id][2])
				var station_name := unit.map_title
				positions[station_name] = eye
				stops[station_name] = [eye.x,eye.z,0.,unit.position.x,unit.position.z,BUILDINGS[id][3]]
			positions["Repair 18"] = Vector3(-1136,9.79,660)
			stops["Repair 18"] = [-1136,660,0.,-1113.,660.,.085]
		await _explore()
		porch = home.position+Vector3(6.62,.06,10.41)
		_return_home()
		return
	if args.has("clay"):
		var clay := StandardMaterial3D.new()
		clay.albedo_color = Color("adaca3")
		for view: GeometryInstance3D in home.find_children("*","GeometryInstance3D",true,false):
			if view is MeshInstance3D or view is MultiMeshInstance3D:
				view.material_override = clay
	var light := SpotLight3D.new()
	camera.add_child(light)
	light.spot_angle = 34.
	light.spot_range = 12.
	light.light_energy = 6.
	light.shadow_enabled = true
	light.light_color = Color("ffedd3")
	camera.near = .042
	sun.directional_shadow_max_distance = 150.
	sun.directional_shadow_split_1 = .066
	sun.directional_shadow_split_2 = .18
	sun.directional_shadow_split_3 = .42
	for hour in ["day","dusk","torch"]:
		if args.has("day") and hour!="day":
			continue
		_lighting("day" if hour=="day" else "sunset")
		get_tree().set_group("mercy_daylight","light_energy",.53 if hour=="day" else .18 if hour=="dusk" else 0.)
		light.visible = hour=="torch"
		if light.visible:
			sun.light_energy = .013
			env.ambient_light_energy = .039
			env.background_energy_multiplier = .043
			env.fog_density = .000015
		for key in views:
			if not args.has("all") and not args.has(key):
				continue
			var v: Array = views[key]
			camera.position = home.to_global(Vector3(v[0],v[1],v[2]))
			camera.look_at(home.to_global(Vector3(v[3],v[4],v[5])))
			camera.fov = 56. if key in ["front","side","approach","roof","rear"] else 67.
			await _capture(dir,key+"_"+hour,args.has("profile"))
	get_tree().quit()

const INFRA := {
	"freight":[-1545.5,12.63,-817.,-1544.,12.,-1090.],
	"pier":[-1512.,7.21,-923.,-1544.,8.,-998.],
	"custody":[975.35,13.987,-2103.15,1073.,16.2,-2190.],
	"span":[940.,24.,-2149.,1042.,11.,-2155.],
	"elbow":[-1262.,86.,-672.,-1683.,4.,-1111.],
	"shelf":[496.,11.113,-1208.,530.,18.,-1300.],
	"junction":[-942.89,9.953,-381.11,-994.,10.,-402.],
	"strip":[-1417.,10.654,-400.,-1417.,7.,1090.],
	"apron":[-1177.,9.897,534.,-1416.,10.,1135.],
	"threshold":[-1422.,64.,-797.,-1416.,6.,592.],
	"field":[-1796.,436.,-725.,-930.,0.,526.],
	"switch":[1453.76,34.791,-2110.,1540.,40.,-2128.]
}

const SETTING := {
	"bone":[-987.,9.02,1310.,-1040.,10.73,1290.],
	"broken":[-1035.,9.,1318.,-1031.6,8.5,1322.],
	"recovery":[-1087.,74.,1390.,-1041.,6.29,1300.],
	"strings":[-1687.,39.,517.,-1756.,6.,465.],
	"inverter":[-1705.,10.11,487.,-1725.,9.916,493.],
	"module":[-1735.1,10.279,580.6,-1737.,10.78,576.],
	"freight04":[-1414.,13.205,-1153.,-1366.,14.,-1166.],
	"fork":[-1385.,13.205,-1161.,-1393.,13.,-1168.],
	"transmit":[1740.,60.147,-2146.,1713.,67.,-2179.],
	"standby":[1718.,54.374,-2171.,1713.,54.,-2178.],
	"screening":[667.,12.235,-1918.,696.,12.07,-1934.],
	"ambulance":[692.,12.235,-1911.,699.,11.655,-1909.],
	"last":[-880.,9.744,-298.,-907.,10.,-314.],
	"pump":[-902.68,9.747,-317.5,-905.,9.112,-316.84],
	"hip":[-926.,22.69,-336.,-908.,9.15,-312.],
	"range":[1584.,37.607,2015.,1622.,37.61,2025.],
	"recorder":[1601.3,37.607,2032.6,1604.91,36.969,2031.],
	"crusher":[1268.,31.517,1679.,1297.,33.02,1667.],
	"conveyor":[1302.,31.517,1670.,1309.,33.799,1665.],
	"tool_crib":[1320.,31.517,1684.4,1320.,30.944,1688.],
	"pit":[1357.,55.72,1644.,1294.,30.,1673.],
	"flight_line":[-1277.,10.03,495.,-1113.,17.,604.],
	"numbers":[-1420.,39.,1493.,-1416.,7.,1419.],
	"inset":[-1394.7,9.17,1422.,-1393.55,7.54,1420.],
	"final":[-1482.,117.,-203.,-1221.,3.,697.],
	"circuit":[-927.,123.,925.,-1074.,9.,430.],
	"service":[-850.,9.693,538.8,-815.,9.56,490.],
	"west":[-689.,54.,548.,-805.,10.,553.],
	"apron_edge":[-1186.,10.18,688.,-1112.,13.,661.],
	"mercy":[683.,70.3,1493.,734.,20.,1395.],
	"shops":[358.,16.727,1173.,424.,19.,1204.],
	"pumping":[-1831.,33.17,-1051.,-1771.,10.,-1137.],
	"east":[1439.87,15.034,-1941.6,1440.,13.,-1864.],
	"canyon":[1031.,127.,-2003.,1492.,34.,-1881.],
	"fuel":[-1163.,9.658,873.,-1106.,12.282,829.],
	"meters":[-1121.,9.627,835.,-1106.,10.013,832.],
	"line":[-1154.49,9.873,594.,-1152.,11.35,475.],
	"power":[-876.,9.483,619.,-867.,12.173,602.],
	"roadblock":[-699.,9.308,529.,-733.,9.414,531.],
	"barriers":[-718.,9.393,531.,-722.,9.597,521.],
	"pool":[-972.,9.076,684.,-918.,10.347,676.],
	"watch":[-889.,13.12,409.,-786.,11.,536.]
}

func _infrastructure(dir: String,args: PackedStringArray,views := INFRA) -> void:
	if args.has("physics"):
		await _lanes()
		return
	for hour in ["day","sunset"]:
		if args.has("day") and hour!="day":
			continue
		_lighting(hour)
		get_tree().set_group("mercy_daylight","light_energy",.53 if hour=="day" else .18)
		for key in views:
			if not args.has("all") and not args.has(key):
				continue
			var r: Array = views[key]
			camera.position = Vector3(r[0],r[1],r[2])
			camera.look_at(Vector3(r[3],r[4],r[5]))
			await _capture(dir,key+"_"+hour,args.has("profile"))
	get_tree().quit()

func _water_checks() -> int:
	var data: Array = land.pool.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var faces: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var tested := 0
	var shallow := 0
	var dry := 0
	var errors := 0
	var worst := 0.
	var deep := 0
	for j in range(0,faces.size(),3):
		var a := faces[j]
		var b := faces[j+1]
		var c := faces[j+2]
		var surface := (points[a]+points[b]+points[c])/3.
		if maxf(absf(surface.x),absf(surface.z))>2600:
			continue
		var d := (uv[a].x+uv[b].x+uv[c].x)/3.
		if absf(d)<.002:
			continue
		tested += 1
		var level := land.stream.level_at(surface)
		if d<0.:
			dry += 1
			if not is_nan(level):
				errors += 1
			continue
		if is_nan(level):
			errors += 1
			continue
		if d<=WaterBody.WADE_LIMIT:
			shallow += 1
		else:
			deep += 1
		var foot := surface-Vector3.UP*d
		var immersed := WaterBody.submersion(get_tree(),foot)
		worst = maxf(worst,maxf(absf(d-immersed),absf(level-surface.y)))
		if WaterBody.submersion(get_tree(),surface+Vector3.UP*.02)>0 or not is_nan(land.stream.level_at(foot-Vector3.UP*.51)):
			errors += 1
	if worst>.004 or mini(mini(shallow,dry),deep)==0 or land.stream.cells.count(1)==0:
		errors += 1
	print("River triangles ",tested," dry ",dry," shallows ",shallow," deep ",deep,
		" max level / depth error m ",worst," nav cells ",land.stream.cells.count(1)," errors ",errors)
	return errors

func _lanes() -> void:
	land.enable_collision()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Documentation/Badlands/redrock/districts.json"))
	var world := get_world_3d().direct_space_state
	var errors := _water_checks()
	var crossings := {}
	for key in data.roads:
		var row: Dictionary = data.roads[key]
		var pts: Array = row.centreline_xyz
		var failures := {}
		var count := 0
		var prior := {}
		var max_slope := 0.
		var last := Vector3.INF
		for i in range(1,pts.size()):
			var a := Vector3(pts[i-1][0],pts[i-1][1],pts[i-1][2])
			var b := Vector3(pts[i][0],pts[i][1],pts[i][2])
			var n := ceili(a.distance_to(b)/1.1)
			var right := Vector3.UP.cross(b-a).normalized()
			for j in n:
				var mid := a.lerp(b,(j+.5)/n)
				if last.distance_to(mid)>84.:
					last = mid
					land.focus(mid)
					await get_tree().physics_frame
					await get_tree().physics_frame
				for side in [-.37,0.,.37]:
					var pt: Vector3 = mid+right*side*row.width_m
					var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(pt+Vector3.UP*4.2,pt-Vector3.UP*.68))
					count += 1
					if hit.is_empty() or hit.collider.get_parent()!=land.highway:
						var name_hit: String = "miss" if hit.is_empty() else hit.collider.get_parent().name
						if failures.is_empty():
							print(key," at ",pt," ",name_hit)
						failures[name_hit] = failures.get(name_hit,0)+1
						errors += 1
					else:
						var p: Vector3 = hit.position
						if key.ends_with("bridge") and is_finite(land.stream.level_at(p)):
							crossings[key] = crossings.get(key,0)+1
							if WaterBody.submersion(get_tree(),p)>0 or WaterBody.too_deep(get_world_3d(),get_tree(),p):
								errors += 1
						if prior.has(side):
							var previous: Vector3 = prior[side]
							var run := Vector2(p.x-previous.x,p.z-previous.z).length()
							if run>.32:
								var grade := absf(p.y-previous.y)/run
								if grade>.19 and max_slope<=.19:
									print("Abrupt grade ",key," ",p," to ",previous)
								max_slope = maxf(max_slope,grade)
						prior[side] = p
		if max_slope>.19:
			errors += 1
		print(key," probes ",count," max slope %.3f"%max_slope," conflicts ",failures)
	print("Dry deck samples above the channel ",crossings)
	if crossings.size()!=2:
		errors += 1
	var air_errors := 0
	for z in range(-465,1510,5):
		if (z+465)%80==0:
			land.focus(Vector3(-1416,8,z))
			await get_tree().physics_frame
			await get_tree().physics_frame
		for x in [-1437,-1428,-1416,-1404,-1395]:
			var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,43,z),Vector3(x,0,z)))
			if hit.is_empty() or hit.collider.get_parent()!=land.strip:
				air_errors += 1
	print("Runway 1975 probes, conflicts ",air_errors)
	print("Total network errors ",errors+air_errors)
	get_tree().quit(1 if errors or air_errors else 0)

func _scans(dir: String) -> void:
	land.hide()
	var plane := PlaneMesh.new()
	plane.size = Vector2(420.,420.)
	var slab := MeshInstance3D.new()
	slab.mesh = plane
	slab.material_override = land.ground.material_override
	add_child(slab)
	var view := MeshInstance3D.new()
	view.material_override = land.stone
	add_child(view)
	for i in land.scans.size():
		var id: String = land.SCANS[i]
		view.mesh = land.scans[i]
		var aabb := view.mesh.get_aabb()
		slab.position.y = aabb.size.y*.11
		var p := aabb.get_center()
		camera.position = p + Vector3(.31,.43,1.).normalized()*maxf(aabb.size.y*1.34,aabb.size.length()*.83)
		camera.look_at(p)
		print(id," bounds ",aabb, " indices ", view.mesh.surface_get_array_index_len(0))
		await _capture(dir,id,false)

func _verify() -> void:
	var world := get_world_3d().direct_space_state
	var verts: PackedVector3Array = land.highway.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var errors := _water_checks()
	var count := 0
	var by_surface := {}
	var contacts := {}
	for i in range(4,verts.size(),9):
		var p := verts[i]
		if i == 4 or (i-4)%360 == 0:
			land.focus(p)
			await get_tree().physics_frame
			await get_tree().physics_frame
			for view in land.active:
				if view is MultiMeshInstance3D:
					contacts[view.multimesh.mesh] = true
		for across in [-1,0,1]:
			var point := p.lerp(verts[i+across],.91)
			# Place the first and last probe inside the edge of the open
			# mesh. Floating-point rounding can put it outside the last face.
			if i==4 or i==verts.size()-5:
				var next := 9 if i==4 else -9
				point = point.lerp(verts[i+next].lerp(verts[i+next+across],.91),.1)
			var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*4.2,point+Vector3.DOWN)
			var hit := world.intersect_ray(ray)
			count += 1
			var kind: String = "miss" if hit.is_empty() else hit.collider.get_meta("surface","other")
			by_surface[kind] = by_surface.get(kind,0)+1
			if hit.is_empty() or hit.collider.get_parent()!=land.highway or absf(hit.position.y-point.y)>.02:
				errors += 1
				if errors<9:
					print("Bad lane contact at ",point," ",kind)
	print("Road vertical clearance rays ",count," failed ",errors," surfaces ",by_surface)
	for key in positions:
		if key=="flight":
			continue
		var p: Vector3 = positions[key]
		land.focus(p)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP*4.))
		if hit.is_empty() or absf(p.y-hit.position.y-1.68)>.07:
			print("Blocked station ",key)
			errors += 1
		else:
			print(key," eye height ",p.y-hit.position.y," surface ",hit.collider.get_meta("surface","unknown"))
	print("Scan shapes activated ",contacts.size(),"/",land.scans.size())
	get_tree().quit(1 if errors or contacts.size()!=land.scans.size() else 0)

func _explore() -> void:
	if land.strip:
		# The road cuts, shoulders and outcrops differ from the original survey.
		# Set the walkable viewpoints on the finished collision surface.
		for key in INFRA:
			var row: Array = INFRA[key]
			var eye := Vector3(row[0],row[1],row[2])
			var target := Vector3(row[3],row[4],row[5])
			var horizontal := Vector2(target.x-eye.x,target.z-eye.z).length()
			positions[key] = eye
			stops[key] = [eye.x,eye.z,0.,target.x,target.z,(target.y-eye.y)/horizontal]
		for key in positions:
			if key in ["flight","span","elbow","threshold","field","pier"]:
				continue
			var eye: Vector3 = positions[key]
			land.focus(eye)
			await get_tree().physics_frame
			await get_tree().physics_frame
			var ceiling := 470. if VIEWS.has(key) or INFRA.has(key) else eye.y+.18
			var start := Vector3(eye.x,ceiling,eye.z)
			var hit := get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(start,start+Vector3.DOWN*540.))
			if hit.is_empty():
				push_error("No ground at "+key)
				continue
			positions[key] = hit.position+Vector3.UP*1.68
			print("Station ",key,"  ",positions[key])
	camera.near = .04
	pilot = CharacterBody3D.new()
	pilot.floor_snap_length = .21
	add_child(pilot)
	torch = SpotLight3D.new()
	torch.spot_range = 13.
	torch.spot_angle = 32.
	torch.light_energy = 5.4
	torch.shadow_enabled = true
	torch.light_color = Color("ffedd3")
	torch.visible = false
	camera.add_child(torch)
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.83
	shape.radius = .34
	collider.shape = shape
	collider.position.y = .915
	pilot.add_child(collider)
	camera.reparent(pilot)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_station()

func _return_home() -> void:
	if not porch.is_finite():
		return
	pilot.position = porch
	camera.rotation = Vector3.ZERO
	pilot.velocity = Vector3.ZERO
	flying = false
	land.focus(pilot.position)
	get_window().title = "Mercy Springs   /   WASD move   /   F fly   /   Tab canyon   /   T time   /   L lamp   /   H house   /   Esc exit"

func _station() -> void:
	var key: String = stops.keys()[station]
	var v: Array = stops[key]
	flying = true
	pilot.position = positions[key]-Vector3.UP*1.68
	pilot.velocity = Vector3.ZERO
	camera.position = Vector3.UP*1.68
	camera.look_at(camera.global_position+Vector3(v[3]-v[0],0,v[4]-v[1]).normalized()+Vector3.UP*v[5])
	land.focus(pilot.position)
	get_window().title = "River Bend  /  "+key+"    WASD / Q/E rise / Shift fast / F walk/fly / Tab station / T light / Esc exit"

func _unhandled_input(event: InputEvent) -> void:
	if not pilot:
		return
	if event is InputEventMouseMotion:
		camera.rotation.y -= .002*event.relative.x
		camera.rotation.x = clampf(camera.rotation.x-.002*event.relative.y,-1.52,1.52)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				get_tree().quit()
			KEY_F:
				flying = not flying
				pilot.velocity = Vector3.ZERO
			KEY_H:
				_return_home()
			KEY_L:
				torch.visible = not torch.visible
			KEY_T:
				hour_index = (hour_index+1)%4
				_lighting(["day","sunrise","sunset","night"][hour_index])
				env.background_energy_multiplier = .043 if hour_index==3 else 1.
				env.fog_density = .000015 if hour_index==3 else .000079
				if hour_index==3:
					sun.light_energy = .013
					env.ambient_light_energy = .039
				get_tree().set_group("mercy_daylight","light_energy",[.53,.18,.18,0.][hour_index])
			KEY_TAB:
				station = (station+1)%stops.size()
				_station()

func _physics_process(delta: float) -> void:
	if not pilot:
		return
	var travel := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0.,
		float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	var fast := Input.is_key_pressed(KEY_SHIFT)
	if flying:
		var dir := camera.basis*travel
		dir.y += float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q))
		pilot.position += dir.normalized()*delta*(96. if fast else 13.)
	else:
		var v := travel.normalized().rotated(Vector3.UP,camera.rotation.y)*(6. if fast else 3.3)
		v.y = 4.7 if pilot.is_on_floor() and Input.is_key_pressed(KEY_SPACE) else pilot.velocity.y-delta*14.
		if pilot.is_on_floor() and v.y<0 and travel.length_squared()>0:
			var step := Vector3(v.x,0,v.z)*delta
			var up := Vector3.UP*.19
			var start := pilot.global_transform
			if pilot.test_move(start,step) and not pilot.test_move(start,up) and not pilot.test_move(start.translated(up),step):
				pilot.position += up
		pilot.velocity = v
		pilot.move_and_slide()
		if pilot.position.y < -50. or maxf(absf(pilot.position.x),absf(pilot.position.z))>2600.:
			_station()
	land.focus(pilot.position)

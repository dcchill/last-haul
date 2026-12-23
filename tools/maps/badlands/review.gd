extends Node
## F6 walks Ellis with an isolated test profile. Ctrl+1 to Ctrl+4 jump
## between survey stations. Feed an output directory after -- for captures.
var raid: Raid
var interactive := false
const Survey := preload("res://tools/maps/badlands/bend_review.gd")
const STREET := {
	"intake_overview":[1297,-2024,13.8,1312,-2040,-.45],
	"records_lot":[1297,-2024,2.15,1316,-2047,.06],
	"records_steps":[1296,-2050,1.65,1302,-2058,.12],
	"mercy_drive":[919,1588,1.68,905,1574,-.12],
	"juniper_bays":[713,1237,1.68,728,1245,-.1],
	"juniper":[702,1235,1.64,779,1230,0.036],
	"schoolhouse":[761,1315,1.68,777,1226,0.019],
	"mesa":[1015,1340,1.64,1090,1359,0.029],
	"orchardst":[473,1127,1.64,381,1116,0.017],
	"cottonwood":[-277,1410,1.68,-149,1404,0.029],
	"quartersrow":[-666,713,1.68,-662,596,0.015],
	"officers":[-640,822,1.65,-719,828,0.023],
	"juniperair":[698,1367,67,753,1256,-0.53],
	"orchardloop":[303,1233,89,394,1098,-0.51],
	"cottonair":[-229,1528,65,-199,1372,-0.42],
	"rowair":[-580,920,82,-673,690,-0.41],
	"mesaair":[1200,1414,85,1000,1430,-0.39],
	"toweroffice":[-1138,383,1.67,-1113,379,0.24],
	"barracks":[-811,607,1.66,-817,632,0.069],
	"evidence":[1435,-1886,1.67,1440,-1862,0.032],
	"drygoods":[395,1205,1.67,410,1186,0.048],
	"towerstep":[-1126,374,1.64,-1113,380,0.11],
	"billetstep":[-818,617,1.65,-817,632,0.05],
	"recordstep":[1433,-1876,1.67,1440,-1862,0.002],
	"exchangestep":[403,1193,1.67,410,1186,0.019],
	"courthouse":[-791,496,1.66,-795,481,0.04,10.4],
	"cottageentry":[748,1409,1.67,750,1402,0.016],
	"loomhouse":[773,1417,1.67,774,1410,0.021,23.5],
	"blades":[653,1287,1.66,655,1281,.19],
	"signwalk":[652,1298,1.66,656,1281,.086],
	"court":[-157,1350,1.64,-163,1409,.037],
	"cider":[357,1064,1.65,366,994,.021],
	"porches":[892,1603,1.65,870,1593,.015],
	"rooftops":[882,1620,13,884,1579,-.34],
	"retail":[827,1465,1.65,862,1458,.018],
	"yardline":[-1158,342,1.65,-1124,292,.08],
	"closehill":[-796,1153,1.7,-794,1086,0.11],
	"ridge":[-811,1037,18,-940,760,-0.125],
	"sandface":[-202,920,2,-210,806,0.01],
	"dunecrest":[928,1815,10,1040,1880,-0.14],
	"westroad":[-980,947,2,-984,742,0.03],
	"mercywest":[782,1459,1.68,867,1475,0.035],
	"ward":[-894,492,1.68,-896,406,0.035],
	"mill":[-1644,-1217,1.66,-1522,-1243,0.045],
	"run":[-1206,417,2,-1132,467,0.09],
	"outbound":[-521,786,1.68,-546,625,0.026],
	"civic":[-171,1517,28,-218,1343,-0.195],
	"shoprow":[350,991,1.68,280,997,0.029],
	"bill":[-775,732,1.68,-773,628,0.033],
	"hangarwest":[-1205,752,2,-1121,757,0.08],
	"basecamp":[-532,530,95,-912,533,-0.39],
	"muster":[-704,664,1.68,-730,733,0.04],
	"medrow":[-784,346,1.68,-866,346,0.01],
	"hangars":[-1248,840,30,-1103,873,-0.145],
	"mainstreet":[843,1475,1.68,903,1491,0.01],
	"mercyair":[675,1653,119,834,1446,-0.51],
	"orchardair":[297,1273,77,373,1086,-0.48],
	"havenair":[-47,1632,54,-218,1454,-0.29],
	"freighttown":[-1507,-1070,37,-1430,-1150,-0.34],
	"sands":[-275,842,2,-80,906,0.012],
	"duneflight":[45,967,74,-243,866,-0.32],
	"hills":[330,1580,27,467,1730,-0.15],
	"switchback":[1415,-1951,27,1435,-1951,-0.95],
	"bankend":[1433,-1887,0.36,1440,-1890,0.026],
	"tankend":[-1463,-1253,0.55,-1458,-1250,0.03],
	"commandturn":[-491,506,27,-544,524,-0.51],
	"crossing":[-1530,-745,2.4,-1544,-760,-0.09],
	"westgate":[-996,-397,1.64,-978,-388,0.015],
	"hillside":[-686,1069,2,-622,1000,0.08],
	"washhills":[1150,1792,3,981,1798,0.04],
	"apronroad":[-1048,496,1.68,-1048,535,0.02],
	"salvage":[-958,1346,1.8,-980,1332,0],
	"guide":[738.56,1443.58,1.67,749.83,1450.41,.045],
	"gatefront":[-912.,-364.,1.68,-900.,-352.,.044],
	"command":[-795.,506.,1.68,-795.,484.,.117],
	"settlement":[762.,1441.,15.,759.,1403.,-.317],
	"repairwork":[771.,1420.,1.68,777.,1409.,.022],
	"porchhome":[749.,1416.,1.68,749.,1403.,.065],
	"yard":[1242.,1671.,1.668,1297.,1667.,.039]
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
		Game.settings.merge({"show_fps":false,"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0,"dither":0.0,"scanlines":0.0},true)
		Graphics.apply(get_tree())
		ScreenFx.apply()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	var t0 := Time.get_ticks_msec()
	raid = Raid.new()
	raid.headless_test = not interactive and not args.has("live")
	var cond := Raid.roll_conditions(1,[],"badlands")
	if args.has("dry") or args.has("normal_stage"):
		cond.seed = 4 if args.has("dry") else 1
	cond.insertion = "ellis_apron"
	if raid.headless_test:
		cond.population = "none"
	cond.time = "day"
	cond.weather = "fog" if args.has("fog") else "clear"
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
			get_viewport().get_texture().get_image().save_jpg(args[0].path_join(key+".jpg"),.90)
		get_tree().quit()
		return
	raid.player.set_physics_process(false)
	raid.player.visible = false
	raid.zone.set_physics_process(false)
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 16000.0
	cam.fov = 65.0
	cam.current = true
	var views: Dictionary = Survey.VIEWS.duplicate()
	views.rim = Survey.BUILT_RIM
	views.merge(STREET,true)
	var exact := Survey.SETTING.duplicate()
	exact.merge(Survey.INFRA,true)
	for key: String in raid.zone.plan.blocks:
		var lot: Dictionary = raid.zone.plan.blocks[key]
		var xf := Transform3D(Basis(Vector3.UP,deg_to_rad(lot.yaw)),Vector3(lot.anchor[0],lot.floor_y,lot.anchor[1]))
		var num := key.trim_prefix("block_")
		var wide: bool = lot.family in ["depot","hangar","shed"]
		var back: float = lot.d*.5
		var offset: float = lot.w*.28
		var stand := xf*Vector3(offset,1.62,back+clampf(lot.w*.91,13.,39.))
		views["approach_"+num] = [stand.x,stand.z,1.66,xf.origin.x,xf.origin.z,.075]
		var door := xf*Vector3(-1.11,1.62,back+3.5)
		views["door_"+num] = [door.x,door.z,1.65,xf.origin.x,xf.origin.z,.045,door.y+.12]
		var corner := xf*Vector3(lot.w*.5+2.87,1.65,back+4.2)
		var target := xf*Vector3(lot.w*.37,1.5,back-1.45)
		exact["corner_"+num] = [corner.x,corner.y,corner.z,target.x,target.y,target.z]
		var inside := xf*Vector3(0,1.64,back-.74)
		var look := xf*Vector3(-offset*.79,1.17,back*.34 if not wide else -.8)
		if lot.family=="hall":
			inside = xf*Vector3(0,1.64,back*.51)
			look = xf*Vector3(-offset,1.16,back*.51)
		exact["inside_"+num] = [inside.x,inside.y,inside.z,look.x,look.y,look.z]
		# Local eye-height pairs keep the comparison fixed across refits.
		var angles := []
		match lot.family:
			"house":
				angles = [["sleep",-1.5,-1.23,-lot.w*.32,-back+.87],
					["bath",1.59,-1.25,lot.w*.29,-back+.63],
					["vanity",lot.w*.48-2.96,-back+1.52,lot.w*.5-1.72,-.85],
					["galley",lot.w*.5-1.,back-1.27,lot.w*.5-1.64,-.54],
					["bedside",-lot.w*.36,-2.29,-lot.w*.43,-back+.59],
					["kitchen",.23,.25,lot.w*.35,1.41],
					["lounge",-.38,.26,-lot.w*.34,2.48]]
			"hall":
				angles = [["suite",-2.09,back*.51,-lot.w*.38,back*.51],
					["angle",-lot.w*.35,back*.65,-lot.w*.28,.81],
					["rear",2.09,-back*.51,lot.w*.38,-back*.51]]
			"trade":
				angles = [["counter",-.21,back-.75,3.,.13],["stock",0.,-1.98,-4.,-back+.6]]
			_:
				angles = [["work",.52,1.85,lot.w*.39,-1.84]]
		for shot: Array in angles:
			if not args.has(shot[0]+"_"+num):
				continue
			if shot[0] in ["galley","kitchen","lounge"]:
				for row: Array in lot.furniture:
					if row[0]=="fridge":
						shot[1] *= signf(row[1])
						shot[3] *= signf(row[1])
						break
			var eye := xf*Vector3(shot[1],1.62,shot[2])
			var focus := xf*Vector3(shot[3],1.08,shot[4])
			exact[shot[0]+"_"+num] = [eye.x,eye.y,eye.z,focus.x,focus.y,focus.z]
	# Reuse the approved site cameras in the live raid as well.
	var detail := {}
	if args.has("interiors"):
		for key: String in raid.zone.plan.buildings:
			var lot: Dictionary = raid.zone.plan.buildings[key]
			var xf := Transform3D(Basis(Vector3.UP,deg_to_rad(lot.yaw)),Vector3(lot.anchor[0],lot.floor_y,lot.anchor[1]))
			var local_views: Dictionary
			match key:
				"cottage": local_views = Survey.HOME_VIEWS
				"hangar": local_views = Survey.REPAIR_VIEWS
				"flight": local_views = Survey.TOWER_VIEWS
				_: local_views = Survey.BUILDINGS[key][1]
			for angle: String in local_views:
				var row: Array = local_views[angle]
				var eye := xf*Vector3(row[0],row[1],row[2])
				var aim := xf*Vector3(row[3],row[4],row[5])
				exact[key+"_"+angle] = [eye.x,eye.y,eye.z,aim.x,aim.y,aim.z]
				detail[key+"_"+angle] = exact[key+"_"+angle]
	views.merge(exact,true)
	if args.has("peds"):
		var weather := preload("res://addons/peds/runtime.gd").new()
		raid.zone.add_child(weather)
		var installed := weather.install(raid.zone,load("res://addons/peds/published/badlands.res"),2)
		print("WEATHER ",installed," targets ",weather.receivers.size()," warnings ",weather.warnings)
		if not installed or not weather.warnings.is_empty():
			get_tree().quit(4)
			return
	if args.has("rooms"):
		var cameras := args[0].path_join("cameras.json")
		exact = JSON.parse_string(FileAccess.get_file_as_string(cameras))
		if args.has("district_review"):
			exact.merge(detail)
			exact.merge(Survey.INFRA)
			exact.merge(Survey.SETTING)
			var stations := FileAccess.open(args[0].path_join("resolved.json"),FileAccess.WRITE)
			stations.store_string(JSON.stringify(exact))
			stations.close()
		views = exact.duplicate()
		if args.has("district_review"):
			# The sector bearing is supplied in XZ. Cast in the live scene
			# so an eroded shelf or a cut bank can lift the camera.
			for key: String in views:
				if key.begins_with("sector_"):
					exact.erase(key)
	if args.has("walk"):
		views = _walk(raid.zone.plan)
	if args.has("plain"):
		Game.settings.post_fx = false
		ScreenFx.apply()
	if args.has("overcast"):
		# Review diffuse lighting without introducing another raid weather type.
		raid.zone.atmosphere.cover = 1.
		raid.zone.light_for_hour(raid.zone.daylight_hour)
	if args.has("torch"):
		raid.zone.light_for_hour(23.)
		for lamp in raid.zone.find_children("*","Light3D",true,false):
			lamp.visible = false
		var torch := SpotLight3D.new()
		torch.spot_range = 34.
		torch.spot_angle = 26.
		torch.light_energy = 8.
		torch.shadow_enabled = true
		cam.add_child(torch)
	elif args.has("evening"):
		raid.zone.light_for_hour(18.28)
	elif args.has("night"):
		raid.zone.light_for_hour(23.0)
	for key in views:
		if args.size()>1 and not args.has(key) and not args.has("low") and not args.has("districts") and not args.has("walk") and not args.has("rooms"):
			continue
		var v: Array = views[key]
		# Load the distant camera's collision cells before casting onto a
		# cap. A ground-only hit would put the eye inside the mesa.
		var f := Vector3(v[0],v[1],v[2]) if exact.has(key) else Vector3(v[0],0.,v[1])
		if key=="rim":
			f.y = 238.
		raid.zone.land.focus(f)
		await get_tree().physics_frame
		await get_tree().physics_frame
		if exact.has(key):
			cam.position = Vector3(v[0],v[1],v[2])
			cam.look_at(Vector3(v[3],v[4],v[5]))
		else:
			var ray := PhysicsRayQueryParameters3D.create(Vector3(v[0],v[6] if v.size()>6 else 900.0,v[1]),Vector3(v[0],-30,v[1]),1)
			ray.exclude = [raid.player.get_rid()]
			var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty() or (key=="rim" and hit.position.y<235.):
				push_error("No ground under " + key)
				get_tree().quit(3)
				return
			cam.position = hit.position+Vector3.UP*v[2]
			var dir := Vector3(v[3]-v[0],0,v[4]-v[1]).normalized()
			cam.look_at(cam.position+dir+Vector3.UP*v[5])
		raid.zone.grade.snap()
		await _settle(5 if args.has("walk") or args.has("rooms") else 12)
		var begin := Time.get_ticks_usec()
		var frames := 120 if args.has("profile") else (4 if args.has("walk") or args.has("rooms") else 24)
		var times: Array[float] = []
		var prev := begin
		for frame in frames:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			times.append((now-prev)*.001)
			prev = now
		times.sort()
		if args.has("profile"):
			print("TEXTURE ",key," texture_bytes ",int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)))
			print("PROFILE ",key," p95_ms %.2f p99_ms %.2f max_ms %.2f static_bytes %d vram_bytes %d" % [
				times[ceili(.95*frames)-1], times[ceili(.99*frames)-1], times.back(),
				Performance.get_monitor(Performance.MEMORY_STATIC),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)])
		print("VIEW ",key," ",cam.position," ms %.2f calls %d triangles %d" % [
			(Time.get_ticks_usec()-begin)/(frames*1000.0),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		get_viewport().get_texture().get_image().save_jpg(args[0].path_join(key+".jpg"),.90)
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
	for key: String in plan.buildings:
		var info: Dictionary = plan.buildings[key]
		var xf := Transform3D(Basis(Vector3.UP,deg_to_rad(info.yaw)),Vector3(info.anchor[0],info.floor_y,info.anchor[1]))
		var path: Array = info.paths[0]
		var a := xf*Vector3(path[0][0],0,path[0][1])
		var b := xf*Vector3(path[1][0],0,path[1][1])
		var pt := a.lerp(b,.54)
		shots["floor_"+key] = [pt.x,pt.z,1.64,b.x,b.z,-.078,pt.y+.48]
	for i in plan.stops.size():
		var row: Array = plan.stops[i]
		var offset: float = {8:-3.74,9:-5.5,12:5.74,17:3.75}.get(i,1.86) # Look past the stopped vehicles.
		shots["R%02d" % i] = [row[1]+offset,row[3]+5.28,1.63,row[1],row[3]-.48,-.136]
	return shots

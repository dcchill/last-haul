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
	if args.has("peds"):
		Game.settings.environment_detail = 2
	if args.has("short_shadows"):
		Game.settings.shadows = 0
	Game.settings.merge({"post_fx":not args.has("no_fx"),"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0,"dither":0.0,"scanlines":0.0,"sharpen":0.0},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var start := Time.get_ticks_msec()
	var inspection
	if args.has("catalog") or args.has("survey"):
		inspection = load("res://tools/maps/woodlands/inspection.gd").new()
		if args.has("catalog") or args.has("count"):
			inspection.start()
	var raid := Raid.new()
	raid.headless_test = not args.has("live")
	var conditions := Raid.roll_conditions(1, [], "woodlands")
	conditions.merge({"insertion":"woodlands_northwest","time":"day","weather":"clear","climate":{}},true)
	if args.has("static"):
		# Reproduce the unpopulated art baseline across population changes.
		conditions.population = "none"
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
		if args.has("cabins"):
			await cabin_walk(raid,folder)
		elif args.has("backcountry"):
			await backcountry_walk(raid,folder)
		elif args.has("school"):
			await school_walk(raid,folder)
		elif args.has("street_run"):
			await street_run(raid,folder)
		elif args.has("cove"):
			await valley_walk(raid,folder)
		elif args.has("settlement"):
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
	if args.has("catalog") or (args.has("survey") and args.has("count")):
		await inspection.contact(raid.zone,cam,folder)
		if args.has("catalog"):
			get_tree().quit()
			return
	if args.has("cove"):
		views = {
			"bunker":[-2418,-224,1.66,-2432,-252,2.1],
			"relay":[-2142,2410,1.66,-2120,2448,9.0],
			"mill":[515,470,1.66,547,422,5.0],
			"quarantine":[2004,37,1.66,2016,0,2.3],
			"town":[3050,-554,1.66,3110,-569,3.2],
			"creek":[597,411,1.66,575,421,1.5],
			"turnoff":[367,916,1.66,368,858,2.1],
			"pine":[-2908,-2068,1.65,-2888,-2059,-1.0],
			"north":[1708,-2700,1.65,1658,-2634,-9.0],
			"south":[-3112,1424,1.65,-3082,1408,-1.0],
			"east":[2328,2184,1.65,2282,2140,-3.0],
			"overhead":[506,-182,8000,0,0,0]}
		if args.has("inside") or args.has("both"):
			var interiors := {
				"vault":[-2432,-247,1.67,-2435,-255,1.3],
				"exchange":[-2124,2442,1.66,-2121,2446,1.3],
				"line":[545,434,1.66,540,419,1.6],
				"ward":[2016,5,1.66,2012,0,1.2],
				"market":[3104,-572,1.66,3100,-578,1.4]}
			if args.has("both"):
				views.erase("overhead")
				views.merge(interiors)
			else:
				views = interiors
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
		if raid.zone.has_node("Valley"):
			var valley := raid.zone.get_node("Valley")
			for node in valley.find_children("*","OmniLight3D",true,false):
				node.visible = false
			var shared: Dictionary = valley.get_child(0).materials
			if shared.has("bulb"):
				shared.bulb.emission_enabled = false
	if args.has("fog"):
		raid.zone.grade.base_density = 0.018
	if args.has("aerial"):
		views = {"overhead":views.overhead}
	if args.has("detail"):
		views.merge({
			"portal":[-2429,-237,1.65,-2433,-244,2.1],
			"receiver":[-2125,2429,1.66,-2121,2446,3.15],
			"lattice":[-2160,2399,1.66,-2117,2445,18.0],
			"landing":[621,412,1.66,676,412,1.1],
			"bridge":[633,423,1.66,647,412,1.6],
			"bay":[554,450,1.66,543,432,3.6],
			"intake":[2019,16,1.66,2015,6,1.55],
			"street_east":[3100,-548,1.66,3145,-575,2.4],
			"arcade":[3098,-555,1.66,3104,-576,2.9],
			"workshop":[3144,-573,1.66,3147,-576,1.5],
			"west_edge":[-4427,175,1.66,-4498,174,5.3],
			"north_gate":[-163,-3146,1.66,-153,-3165,1.32],
			"south_gate":[-2559,2776,1.66,-2568,2798,1.41],
			"east_gate":[5418,-518,1.66,5438,-509,1.35]})
	if args.has("detail") and args.has("only"):
		for label in views.keys():
			if label in ["bunker","relay","mill","quarantine","town","creek","turnoff","pine","north","south","east","overhead"]:
				views.erase(label)
	if args.has("both"):
		for label in ["pine","north","south","east"]:
			views.erase(label)
	if args.has("focus"):
		for label in views.keys():
			if label not in ["intake","west_edge","north_gate","south_gate","east_gate"]:
				views.erase(label)
	if args.has("vehicles") and args.has("cove"):
		for label in views.keys():
			if label not in ["mill","quarantine","town","landing","bay","intake","street_east","arcade","workshop"]:
				views.erase(label)
		var sites: Dictionary = load("res://tools/maps/woodlands/inspection.gd").new().views(raid.zone,["quick","static"])
		for label in ["van","lift","tractor","hardware","barber","motor_service","industrial_sawmill","drying_yard","small_town","quarantine_zone","farmhouse"]:
			var row: Array = sites[label]
			# The main cove cameras use terrain-relative targets.
			row[5] -= terrain.height_at(row[3],row[4])
			views[label] = row
	if args.has("repeat"):
		for label in views.keys():
			if label not in ["line","intake","street_east","east_gate"]:
				views.erase(label)
	if args.has("survey"):
		views = inspection.views(raid.zone,args)
	if args.has("backcountry") and args.has("cove"):
		# Ground-relative eye and target heights. Keep the same vectors across passes.
		views = {
			"creek_west":[-2728,1096,1.66,-2705,1096,0.89],
			"creek_east":[-2695,1095,1.66,-2715,1096,1.16],
			"creek_bank":[-2717,1087,1.66,-2711,1096,0.91],
			"creek_guard":[-2718,1096,1.94,-2715.3,1095.2,1.05],
			"creek_aerial":[-2722,1076,21,-2712,1096,0.3],
			"creek_ford":[-2684,853,1.66,-2684,835,0.41],
			"headwater":[2336,2198,1.66,2346,2219,0.55],
			"steps":[2340.5,2213,1.66,2349,2225,0.26],
			"gorge":[2351,2219,1.66,2344,2215,0.24],
			"ridge_trail":[1647,-2624,1.66,1633,-2608,0.56],
			"lookout":[1634,-2609,1.66,1616,-2556,7],
			"ridge_return":[1632,-2604,1.66,1636,-2616,0.8]}
		if args.has("select"):
			for key in views.keys():
				if not args.has(key):
					views.erase(key)
	if args.has("school"):
		if args.has("lead"):
			# Approach from outside visual range, then cut to the bus apron.
			var lot: Node3D = raid.zone.school
			cam.position = lot.global_position+Vector3(0,6,775)
			cam.look_at(lot.global_position)
			var start_lot := Time.get_ticks_msec()
			await settle(24)
			print("SCHOOL STAGED ", lot.has_node("VisitorTerminal") and not lot.is_processing(),
				" floor ",lot.position," elapsed over 24 frames ",Time.get_ticks_msec()-start_lot)
		views = {
			"approach":[3449,-418,1.69,3460,-435,2.32],
			"doorway":[3463,-428,1.69,3460,-435,1.95],
			"drive":[3468,-393,1.68,3460,-435,2.5],
		}
		if args.has("site"):
			views["site"] = [3460,-411,92]
		if args.has("concrete"):
			views["turnoff"] = [3468,-360,1.68,3459,-381,0.6]
			views["inbound"] = [3459,-380,1.68,3463,-430,1.24]
			views["outbound"] = [3464,-419,1.68,3461,-397,0.34]
		if args.has("rooms"):
			if not args.has("round"):
				views = {}
			var rooms := {
				"reception":[0,9.52,0,4.1,1.35], "counter":[1.27,6.78,1.2,5.03,1.16],
				"hall":[-3.35,0.51,10,-0.26,1.59], "library":[-16.85,-3.3,-22.6,-6,1.16],
				"barracks":[-20.71,3.64,-25.29,5.62,1.18], "personnel":[-10.34,2.1,-12.91,5.41,1.33],
				"stores":[-6.56,1.78,-6.25,6.18,1.05],"mess":[-13.27,-1.68,-8.1,-7.93,1.23],
				"kitchen":[-4.34,-7.73,-8.2,-10.78,1.34],"clinic":[0.24,-2.25,2.88,-6.1,1.15],
				"gym":[8.71,-4.05,16.63,-10,2.4],"hq":[8.21,2.27,12.24,5.8,1.19],
				"utilities":[18.67,2.09,20.87,6.28,1.23],"washroom":[25.29,4.07,23.35,3.39,1.32],
				"playground":[-13.4,20,-21,14,1.32],"motor":[19,24,15,14,1.36],
				"relief":[5.38,15.69,7.42,11.57,1.4],
			}
			for id in rooms:
				var p: Array = rooms[id]
				views[id] = [3460+p[0],-444+p[1],1.74,3460+p[2],-444+p[3],p[4]+0.1]
		if args.has("select"):
			for key in views.keys():
				if not args.has(key):
					views.erase(key)
	for key in views:
		var v: Array = views[key]
		cam.position = Vector3(v[0],terrain.height_at(v[0],v[1])+v[2],v[1])
		if key == "site":
			cam.set_orthogonal(112,0.2,1000)
			cam.rotation = Vector3(-PI/2,0,0)
		elif key == "overhead":
			cam.set_orthogonal(5980.0,1,14500)
			cam.rotation = Vector3(-PI/2,0,0)
			raid.zone.get_node("DayCycle").set_process(false)
			var env: Environment = cam.get_world_3d().environment
			env.volumetric_fog_enabled = false
			env.fog_enabled = false
			for geometry in raid.zone.find_children("*","GeometryInstance3D",true,false):
				geometry.visibility_range_end = 0
		else:
			cam.look_at(Vector3(v[3],v[5]+(terrain.height_at(v[3],v[4]) if args.has("cove") else 0.0),v[4]))
		raid.zone.grade.snap()
		var vehicle_timing: bool = args.has("vehicles") and key in ["van","lift","tractor","mill"]
		var quick: bool = (args.has("cove") or args.has("survey")) and args.has("quick") and not vehicle_timing
		await settle(60 if quick else (20 if not args.has("station") and key in ["verge","breach","office","understory"] else 190))
		if args.has("backcountry"):
			# Camera cuts cover kilometres. The low-poly remote tile may still
			# cover this position even after foliage has finished streaming.
			var remaining := 600
			while remaining>0 and (terrain._task>=0 or terrain._ground_at.distance_to(Vector2(v[0],v[1]))>=24):
				await settle(1)
				remaining -= 1
			if remaining==0:
				push_error("Ground still streaming at "+key)
				get_tree().quit(1)
				return
			await settle(3)
		if vehicle_timing or key in ["road","forest","street","farm","store"] or (key == "office" and args.has("station")) or ((args.has("cove") or args.has("survey")) and not args.has("quick") and key != "overhead"):
			await measure(key)
		save(folder,key)
		if key == "site":
			cam.set_perspective(65.0,0.05,14000)
		if args.has("school") and args.has("round") and key in ["approach","doorway","reception","gym","clinic"]:
			for sample in [["dusk",18.0],["night",22.0]]:
				raid.zone.light_for_hour(sample[1])
				raid.zone.grade.snap()
				await settle(24)
				save(folder,sample[0]+"_"+key)
			raid.zone.light_for_hour(9.5)
			raid.zone.grade.snap()
		if key == "road" and args.has("motion"):
			await measure("moving",cam,terrain)
			break
		if args.has("quick") and key == "office":
			break
	if args.has("chart"):
		await charts(raid,folder)
	get_tree().quit()

func school_walk(raid: Raid,folder: String) -> void:
	var player := raid.player
	var lot := raid.zone.get_node("Valley/Woodlands Elementary") as Node3D
	var at := lot.to_global(Vector3(0,0.15,16.58))
	raid.zone.terrain._ensure_solid(at,1,100)
	player.global_position = at
	player.velocity = Vector3.ZERO
	player._yaw = 0
	player.intent_override = DPMIntent.new()
	await settle(90)
	player.view.set_third_person(true)
	await settle(30)
	save(folder,"third")
	player.intent_override.move = Vector2(0,-1)
	for step in 290:
		await get_tree().physics_frame
		if lot.to_local(player.global_position).z<7.33:
			break
	player.intent_override.move = Vector2.ZERO
	await settle(20)
	print("SCHOOL WALK ",lot.to_local(player.global_position)," grounded ",player.is_on_floor())
	player.view.set_third_person(false)
	player._yaw = -0.81
	await settle(50)
	save(folder,"entered")
	var records := raid.zone.get_node("FieldRecords/Evidence_school_desk")
	print("READER ", records.get_prompt(player))
	records.interact(player)
	await settle(92)
	save(folder,"roster")

func charts(raid: Raid,folder: String) -> void:
	# Exercise discovery on the temporary profile before photographing the
	# normal FIELD OS Control. No marker is injected into a saved game.
	var svc := preload("res://scripts/field_os/service.gd").new()
	svc.setup(raid.player,raid,null)
	for poi in raid.zone.map_data.pois:
		raid.player.position = Vector3(poi.pos.x,raid.zone.terrain.height_at(poi.pos.x,poi.pos.y)+0.12,poi.pos.y)
		raid.zone.update_visited(raid.player.position)
		svc._update_position()
		print("DISCOVERY ",poi.name," ",svc.chart.pois.has(poi.name))
	svc.data.prefs.heading = false
	var chart := MapScreen.new()
	chart.raid = raid
	chart.svc = svc
	add_child(chart)
	chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chart.open()
	for aerial in [false,true]:
		chart.satellite = aerial
		chart.queue_redraw()
		await settle(6)
		save(folder,"satellite" if aerial else "relief")
	chart.satellite = false
	chart.zoom = 13.0
	chart.pan = chart.size/2-chart.transform_map()*Vector2(3110,-550)
	chart.queue_redraw()
	await settle(6)
	save(folder,"street_chart")

## A continuous HUD-on walk from the east entrance through the trading street.
## Keep screenshot readback outside each 150-frame timing interval.
func street_run(raid: Raid,folder: String) -> void:
	var p := raid.player
	var terrain: DemTerrain = raid.zone.terrain
	var start := Vector3(3196,terrain.height_at(3196,-556)+0.25,-556)
	terrain._ensure_solid(start,1,100)
	p.intent_override = DPMIntent.new()
	p.position = start
	p.velocity = Vector3.ZERO
	p._yaw = PI/2
	await settle(190)
	save(folder,"east_end")
	p.intent_override.move = Vector2(0,-1)
	var halfway := false
	for block in 20:
		await measure("street_%02d" % block)
		print("STREET ",p.position," floor ",p.is_on_floor())
		if p.position.x<3145 and not halfway:
			save(folder,"forecourt")
			halfway = true
		if p.position.x<3075:
			break
	p.intent_override.move = Vector2.ZERO
	await settle(20)
	save(folder,"west_end")

func backcountry_walk(raid: Raid,folder: String) -> void:
	var p := raid.player
	var terrain: DemTerrain = raid.zone.terrain
	p.intent_override = DPMIntent.new()
	for leg in [["bridge",Vector2(-2726,1096),Vector2.RIGHT],["ford",Vector2(-2684,855),Vector2.UP]]:
		var start: Vector2 = leg[1]
		var direction: Vector2 = leg[2]
		var spawn := Vector3(start.x,terrain.height_at(start.x,start.y)+0.25,start.y)
		terrain._ensure_solid(spawn,1,100)
		p.position = spawn
		p.velocity = Vector3.ZERO
		p._yaw = atan2(-direction.x,-direction.y)
		await settle(220)
		save(folder,leg[0]+"_approach")
		p.intent_override.move = Vector2(0,-1)
		var halfway := false
		var progress := 0.0
		for block in 60:
			await measure("%s_%02d" % [leg[0],block])
			progress = (Vector2(p.position.x,p.position.z)-start).dot(direction)
			print("WALK ",leg[0]," ",p.position," floor ",p.is_on_floor())
			if progress>13 and not halfway:
				halfway = true
				save(folder,leg[0]+"_crossing")
			if progress>29:
				break
		p.intent_override.move = Vector2.ZERO
		await settle(65)
		save(folder,leg[0]+"_arrival")
		if progress<29 or not p.is_on_floor():
			push_error("Incomplete traversal at "+leg[0])
			return

func valley_walk(raid: Raid,folder: String) -> void:
	var p := raid.player
	p.intent_override = DPMIntent.new()
	var terrain: DemTerrain = raid.zone.terrain
	for label in ["Eidolon bunker","Relay Station","Industrial Sawmill","Quarantine Zone","Small Town"]:
		var lot = raid.zone.get_node("Valley/"+label)
		var start: Vector3 = lot.to_global(Vector3(0,0,lot.d+6))
		start.y = terrain.height_at(start.x,start.z)+0.25
		terrain._ensure_solid(start,1,100)
		p.position = start
		p.velocity = Vector3.ZERO
		p._yaw = lot.rotation.y
		await settle(145)
		var key: String = label.to_snake_case()
		save(folder,key+"_approach")
		p.intent_override.move = Vector2(0,-1)
		for i in 345:
			await get_tree().physics_frame
			if lot.to_local(p.position).z<lot.d-2.41:
				break
		p.intent_override.move = Vector2.ZERO
		await settle(35)
		print("WALK ",label," local ",lot.to_local(p.position)," floor ",p.is_on_floor()," visit ",raid.zone.current_building)
		save(folder,key+"_entered")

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

## Live raid, fixed cameras in lot coordinates, then the normal player controller.
func cabin_walk(raid: Raid, folder: String) -> void:
	var terrain: DemTerrain = raid.zone.terrain
	var player := raid.player
	player.intent_override = DPMIntent.new()
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = Game.settings.fov
	camera.far = player.camera.far
	var args := OS.get_cmdline_user_args()
	var valley := args.has("cottages")
	var sites := ["Potter House","Orchard Cottage"] if valley else ["Ridge Cabin","Hollow Cabin","General Store","Cove Diner","Sheriff","Pharmacy"]
	if args.has("meadow"):
		sites = ["Meadow Cabin"]
	for title in sites:
		var lot := raid.zone.get_node(("Valley/" if valley else "Settlements/")+title) as Node3D
		var key: String = title.to_snake_case()
		var w: float = lot.get("w")
		var d: float = lot.get("d")
		var start := lot.to_global(Vector3(0,0,d+6.0))
		start.y = terrain.height_at(start.x,start.z)+.28
		terrain._ensure_solid(start,1,100)
		terrain._show_ground(Vector2(lot.position.x,lot.position.z),DemTerrain.SPLIT)
		player.global_position = start
		player.velocity = Vector3.ZERO
		player._yaw = lot.rotation.y
		player.dpm.state.body_yaw = player._yaw
		player.reset_physics_interpolation()
		await settle(180)
		print("SITE ",key," ",lot.global_transform," FOV ",camera.fov)
		var views := {}
		if valley or title.ends_with("Cabin"):
			views = {
				"oblique":[-w-1.,1.63,d+3.9,0,1.71,d*.4],
				"porch":[-1.2,1.63,d+2.54,-w+.42,1.05,d+.43],
				"front":[0,1.63,d+5.4,0,1.88,d],
				"side":[w+4.3,1.63,1.2,w,1.84,0],
				"roof":[w*.92,9.2,5,0,1.5,0],
				"rear":[-w*.87,1.63,-d-4.3,0,1.81,-d],
				"stock":[-2.4,1.63,-d-2.34,-.6,1.14,-d-.4],
				"lap":[w+1.01,1.63,-2.45,w,1.51,-1.65],
				"entry":[.16,1.63,d+.85,-.12,1.19,-1.18],
				"room":[.05,1.63,d-1.03,-.69,1.23,-1.65],
				"hearth":[-w+2.46 if valley else -1.04,1.63,-d+2.74,-w+.94,.87,-d+.99],
				"work":[.23,1.63,-d+1.92,.14,1.11,-d+.58],
				"bed":[1.31 if valley else 1.04,1.63,-1.33 if valley else .05,w-1,.95,-d+1.22],
				"reverse":[-.64,1.63,-1.56,.6,1.04,d],
			}
		elif title=="Sheriff":
			views["sign"] = [-w-3.,1.63,d+1.5,-w,3.22,0]
		else:
			views["stock"] = [.4,1.63,.03,.59,1.76,-d]
			if title=="General Store":
				views["sign"] = [w+3.,1.63,d+1.5,w,3.22,0]
		camera.current = true
		for kind: String in views:
			var v: Array = views[kind]
			camera.position = lot.to_global(Vector3(v[0],v[1],v[2]))
			if kind in ["oblique","front","side","rear","stock","lap","sign","porch"] and (absf(v[2])>d or absf(v[0])>w):
				camera.position.y = terrain.height_at(camera.position.x,camera.position.z)+v[1]
			camera.look_at(lot.to_global(Vector3(v[3],v[4],v[5])))
			raid.zone.grade.snap()
			await settle(48)
			print("POSE ", key, "_",kind," ",camera.global_transform)
			save(folder,key+"_"+kind)
			if kind in ["oblique","room"]:
				await measure(key+"_"+kind)
			if kind in ["front","work","room"] and args.has("clay"):
				for hour: float in [18.0,22.0,9.5]:
					raid.zone.light_for_hour(hour)
					raid.zone.grade.snap()
					await settle(32)
					if hour!=9.5:
						save(folder,key+"_"+kind+"_"+str(int(hour)))
			if kind in ["oblique","rear","room"] and args.has("clay"):
				var clay := StandardMaterial3D.new()
				clay.albedo_color = Color("bcb7ac")
				var opaque: Array[GeometryInstance3D] = []
				for child in lot.get_children():
					if child is GeometryInstance3D and child.get_meta("peds_slot","")!="pane":
						opaque.append(child)
						child.material_override = clay
				await settle(32)
				save(folder,key+"_"+kind+"_clay")
				for child in opaque:
					child.material_override = null
		player.camera.current = true
		if not valley and not title.ends_with("Cabin"):
			continue
		for i in 28:
			await get_tree().physics_frame
		save(folder,key+"_approach")
		player.intent_override.move = Vector2(0,-1)
		var threshold := false
		for i in 300:
			await get_tree().physics_frame
			if not threshold and lot.to_local(player.position).z < d+.42:
				threshold = true
				save(folder,key+"_door")
			if lot.to_local(player.position).z < -.91:
				break
		player.intent_override.move = Vector2.ZERO
		await settle(60)
		save(folder,key+"_inside")
		print("WALK ",key," ",lot.to_local(player.position)," floor ",player.is_on_floor())
		if not player.is_on_floor() or lot.to_local(player.position).z >= -.91:
			push_error("Walk stopped before cabin worktop "+key)
	print("MODE ",raid.zone.insertions.size()," starts ",raid.zone.extractions.size()," exits ",raid.zone.containers.size()," containers")
	camera.free()

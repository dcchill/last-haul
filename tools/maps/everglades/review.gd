extends Node
const MARINE := {
	"approach": [141,123,136,131,0.6],
	"pier": [139.6,124,136,131,0.6],
	"fan": [139,128,137,130,0.8],
	"shore": [-33,-121,-26,-124,0.6],
	"beach": [-31,-120,-26,-124,0.6],
	"skiff": [-27.8,-121.7,-26.6,-123,0.32],
	"motor": [-28,-127.4,-28.9,-126.5,0.86],
	"floats": [-23,-124,-24,-124.6,0.38],
	"rack": [-97,-142,-95.4,-145,1.0],
	"pot": [-95.7,-148.8,-95.2,-149.65,0.2],
	"bank": [-143,-70,-140,-67,0.55],
	"fronds": [-221.5,-171,-223,-171.6,0.48],
	"pads": [-198,-185.4,-198,-187,-0.29],
	"roots": [-408.3,29.3,-409.8,29,0.28],
	"reeds": [-206,-172,-207.4,-173.5,0.28],
	"log": [136.5,-19.1,136,-20.5,0.23],
	"trunk": [-211.1,-171.2,-212.5,-171.3,1.25],
	"workshop": [14.6,3.1,16,2.35,0.82],
	"weed": [-198,-167.6,-197.5,-169,-0.27],
	"raft": [-207.2,-179.6,-208.7,-180.3,-0.12],
}
## Matched player-height views in a real Blackwater raid. Pass an absolute folder after --.
const VIEWS := {
	"grove": [-205,141,-191,130,1.4],
	"highway": [-317.9,-169.95,-300,-140,1.4],
	"bridge": [-144,-70,-115,-101,1.1],
	"rail": [-139.1,-75.6,-137,-76,0.9],
	"landing": [145,118,137,126,0.7],
	"marina": [-3,15,-4,5,1.8],
	"notices": [-5.1,9.2,-5.48,7.7,1.5],
	"ranger": [-16,71,-6,54,2.1],
	"store": [-11,5,-2,-2,1.2],
	"office": [12.1,-2.3,16,-4,1.0],
	"desk": [14.6,-4.6,16,-4,0.88],
}

## Building fronts and backs, in each building's own space: [node, from x, from z, to x, to z, to y(, from y)].
## Pass "exteriors", and "only=a,b" to take the ones whose names start that way.
const EXTERIORS := {
	"marina_approach": ["Northwest/Bait & Tackle Marina Store",-24,23,-5,5,2.6],
	"marina_front": ["Northwest/Bait & Tackle Marina Store",-3,15,-4,5,1.8],
	"marina_near": ["Northwest/Bait & Tackle Marina Store",-8.2,9.6,-10.6,7.5,1.5],
	"marina_eave": ["Northwest/Bait & Tackle Marina Store",3.2,11.5,-1,7.5,3.1],
	"marina_dock": ["Northwest/Bait & Tackle Marina Store",12,16,9,7,2.0],
	"marina_east": ["Northwest/Bait & Tackle Marina Store",29,10,16,0,2.4],
	"marina_back": ["Northwest/Bait & Tackle Marina Store",19,-20,4,-7,2.4],
	"marina_west": ["Northwest/Bait & Tackle Marina Store",-37,-13,-24,-3,2.2],
	"detail_marina_chest": ["Northwest/Bait & Tackle Marina Store",-7.0,10.4,-7.6,8.1,1.65],
	"detail_marina_tank": ["Northwest/Bait & Tackle Marina Store",20.6,-3.4,17.8,-5.6,1.65],
	"detail_marina_table": ["Northwest/Bait & Tackle Marina Store",7.4,10.3,6.7,8.0,1.65],
	"detail_marina_roller": ["Northwest/Bait & Tackle Marina Store",13.6,9.9,12.4,7.6,1.65],
	"detail_marina_meter": ["Northwest/Bait & Tackle Marina Store",0.2,-9.6,1.5,-7.5,1.65],
	"detail_marina_sign": ["Northwest/Bait & Tackle Marina Store",-18.4,7.2,-17.5,4.6,1.65],
	"detail_marina_floats": ["Northwest/Bait & Tackle Marina Store",-30.4,2.2,-27.6,2.9,1.65],
	"detail_marina_hood": ["Northwest/Bait & Tackle Marina Store",19.0,5.0,16.6,3.7,1.65],
	"cook_approach": ["Northwest/Cook Shack",-14,-17,0,-5,2.2],
	"cook_near": ["Northwest/Cook Shack",-3.6,-10.4,-5.4,-5.5,1.7],
	"cook_back": ["Northwest/Cook Shack",14,14,3,4,2.2],
	"cabin_approach": ["East/Family Cabin",-15,-17,0,-5,2.2],
	"cabin_near": ["East/Family Cabin",-2.6,-10.4,-5,-5.7,1.6],
	"cabin_back": ["East/Family Cabin",15,14,3,4,2.2],
	"bunkhouse_approach": ["East/Crew Bunkhouse",17,17,1,5,2.2],
	"bunkhouse_near": ["East/Crew Bunkhouse",5.5,10,3,5.5,1.6],
	"bunkhouse_back": ["East/Crew Bunkhouse",-17,-14,-3,-4,2.2],
	"lodge_approach": ["East/Gulf Lodge Motel",10,32,-8,9,3.2],
	"lodge_near": ["East/Gulf Lodge Motel",-12,15,-15.5,9,1.8],
	"lodge_wing": ["East/Gulf Lodge Motel",-44,15,-31,1,2.2],
	"lodge_back": ["East/Gulf Lodge Motel",24,-24,6,-9,2.4],
	"ranger_approach": ["South/Wildlife Ranger Station",-20,28,0,9,2.6],
	"ranger_near": ["South/Wildlife Ranger Station",-1,15.5,-0.6,10,1.8],
	"ranger_east": ["South/Wildlife Ranger Station",41,20,27,8,2.2],
	"ranger_back": ["South/Wildlife Ranger Station",-22,-22,-6,-9,2.4],
	"shed_approach": ["East/Boat Repair Shed",21,25,0,7,3.2],
	"shed_near": ["East/Boat Repair Shed",-6,15,-9.5,9,2.1],
	"shed_back": ["East/Boat Repair Shed",-26,-18,-12,-6,2.8],
	"cold_approach": ["Warehouse/Gulf Cold Storage",66,-36,34,-8,4.0],
	"cold_near": ["Warehouse/Gulf Cold Storage",45,-13,36,-18,2.4],
	"cold_north": ["Warehouse/Gulf Cold Storage",-30,-54,-8,-29,3.6],
	"cold_south": ["Warehouse/Gulf Cold Storage",34,48,12,24,3.6],
	"net_approach": ["East/Wrecked Net Shed",10,16,-1,3,1.8],
	"net_near": ["East/Wrecked Net Shed",-1.5,9,-3.4,5,1.6],
	"smoke_approach": ["East/Burnt Smokehouse",8,16,-3,3,1.8],
	"smoke_near": ["East/Burnt Smokehouse",-4.6,9,-6,4.5,1.6],
	"tip_approach": ["Northwest/Collapsed Pier Shack",-10,15,-1,3,1.8],
	"tip_near": ["Northwest/Collapsed Pier Shack",-1.6,8.6,-3.4,4.5,1.6],
	"roadside_approach": ["Northwest/Boarded Roadside Shack",-10,-13,0,-3,1.8],
	"roadside_near": ["Northwest/Boarded Roadside Shack",2.6,-8.6,1,-4,1.6],
}

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	get_window().size = Vector2i(1920,1080)
	get_window().position = Vector2i(-5000,-5000)
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://everglades_review.json"
	Profile.new_profile()
	Game.settings.merge(Graphics.PRESETS.Low if args.has("low") else Graphics.PRESETS.High,true)
	Game.settings.merge({"post_fx":not args.has("no_fx"),"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0,"dither":0.0,"scanlines":0.0,"sharpen":0.0},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var loading := Time.get_ticks_msec()
	var raid := Raid.new()
	raid.headless_test = true
	var c := Raid.roll_conditions(3, [], "everglades")
	c.merge({"insertion":"sw_grove","airboat":true,"time":"day","weather":"clear","climate":{}},true)
	if args.has("rain"):
		c.climate = {"precip":"rain","precip_rate":0.75}
	if args.has("fog"):
		c.weather = "fog"
	raid.setup(c)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	print("LOAD ms ",Time.get_ticks_msec()-loading)
	raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(22.0 if args.has("night") else (18.0 if args.has("dusk") else 9.5))
	raid.player.set_physics_process(false)
	raid.player.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 65
	cam.current = true
	var marina := raid.zone.get_node("Buildings/Northwest/Bait & Tackle Marina Store") as Node3D
	var models := {}
	for node in raid.zone.find_children("*","GeometryInstance3D",true,false):
		var mesh: Mesh
		var copies := 1
		if node is MeshInstance3D:
			mesh = node.mesh
		elif node is MultiMeshInstance3D and node.multimesh:
			mesh = node.multimesh.mesh
			copies = node.multimesh.instance_count
		if not mesh:
			continue
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as ShaderMaterial
			if mat and mat.shader == Props.Revamp.SHADER:
				models[mat.resource_name] = models.get(mat.resource_name,0)+copies
				break
	var total := 0
	for count in models.values():
		total += count
	print("MODELS ",models.size()," kinds, ",total," placements ",models)
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var views := EXTERIORS if args.has("exteriors") else (MARINE if args.has("marine") else VIEWS)
	var only := PackedStringArray()
	for arg in args:
		if arg.begins_with("only="):
			only = arg.trim_prefix("only=").split(",")
	for key: String in views:
		if not only.is_empty() and not Array(only).any(func(o: String) -> bool: return key.begins_with(o)):
			continue
		if args.has("sample") and key not in ["pier","fan","skiff","pot","fronds","reeds","trunk"]:
			continue
		if args.has("quick") and key not in ["grove","bridge","marina","desk"]:
			continue
		var v: Array = views[key]
		var xf := marina.global_transform if key in ["marina","notices","store","office","desk","workshop"] else Transform3D.IDENTITY
		if v[0] is String:
			xf = (raid.zone.get_node("Buildings/"+v[0]) as Node3D).global_transform
			v = v.slice(1)
		cam.position = xf * Vector3(v[0],v[5] if v.size() > 5 else 1.65,v[1])
		cam.look_at(xf * Vector3(v[2],v[4],v[3]))
		raid.zone.grade.snap()
		for i in 70:
			await RenderingServer.frame_post_draw
		var frame := Time.get_ticks_usec()
		var times := PackedFloat32Array()
		var gpu := 0.0
		var cpu := 0.0
		for i in 100:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			times.append((now-frame)/1000.0)
			frame = now
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		times.sort()
		print("SHOT ",key," median ",times[49]," p95 ",times[94]," p99 ",times[98]," max ",times[99]," gpu ",gpu/100.0," cpu ",cpu/100.0," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," memory ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
		get_viewport().get_texture().get_image().save_jpg(folder.path_join(key+".jpg"),0.95)
	get_tree().quit()

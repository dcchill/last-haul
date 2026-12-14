extends Node
## Places revamp assets in a real Woodlands raid and photographs them.
##   godot --path . --position -4000,-4000 res://tools/revamp/review.tscn -- <abs folder> <layout.json> [dusk|night|torch|rain] [view,..]
## A layout lists {"place": [{asset, at:[x,z], yaw, y, micro}], "views": {name: [x,z,h,tx,tz,ty,fov]}};
## heights are above the terrain unless "floor" gives an absolute level.

const Look := preload("res://scripts/art/revamp_props.gd")

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	get_window().size = Vector2i(1920, 1080)
	get_window().position = Vector2i(-5000, -5000)
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://revamp_review.json"
	Profile.new_profile()
	Game.settings.merge(Graphics.PRESETS.High, true)
	Game.settings.merge({"post_fx": true, "psx": false, "blocky_upscale": false, "upscaler": 0, "grain": 0.0, "dither": 0.0, "scanlines": 0.0, "sharpen": 0.0}, true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	var raid := Raid.new()
	raid.headless_test = true
	var conditions := Raid.roll_conditions(1, [], "woodlands")
	conditions.merge({"insertion": "woodlands_northwest", "time": "day", "weather": "clear", "climate": {}}, true)
	if args.has("rain"):
		conditions.climate = {"precip": "rain", "precip_rate": 0.75}
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(22.0 if args.has("night") else (18.0 if args.has("dusk") else float(plan.get("hour", 9.5))))
	raid.player.set_physics_process(false)
	raid.player.visible = false
	var terrain: DemTerrain = raid.zone.terrain
	for path in plan.get("hide", []):
		var n := raid.zone.get_node_or_null(path)
		if n:
			n.visible = false
		else:
			print("MISSING ", path)
	var level := func(p: Dictionary) -> float:
		if p.get("road", false):
			var road := terrain._roads.nearest(p.at[0], p.at[1])
			if road.get("on", false):
				return road.y + DemTerrain.ROAD_LIFT
		return float(p.floor) if p.has("floor") else terrain.height_at(p.at[0], p.at[1])
	for p: Dictionary in plan.place:
		var n: Node3D
		if p.has("kind"):
			n = Props.place(raid.zone, p.kind, Vector3.ZERO)
		else:
			n = (load("res://assets/revamp/%s.glb" % p.asset) as PackedScene).instantiate() as Node3D
			add_child(n)
			Look.dress(n, p.get("micro", "hard"), float(p.get("strength", 1.0)))
		n.position = Vector3(p.at[0], level.call(p) + float(p.get("y", 0.0)), p.at[1])
		n.rotation_degrees = Vector3(p.get("pitch", 0.0), p.get("yaw", 0.0), p.get("roll", 0.0))
	var cam := Camera3D.new()
	add_child(cam)
	cam.near = 0.03
	cam.current = true
	if args.has("torch"):
		var lamp := raid.player.flashlight.duplicate() as SpotLight3D
		cam.add_child(lamp)
		lamp.visible = true
	await settle(60)
	var only := ""
	for a in args.slice(2):
		if a not in ["dusk", "night", "torch", "rain"]:
			only = a
	for key: String in plan.views:
		if only != "" and key not in only.split(","):
			continue
		var v: Array = plan.views[key]
		cam.fov = v[6] if v.size() > 6 else 65.0
		var base: float = float(plan.floor) if plan.has("floor") else terrain.height_at(v[0], v[1])
		var tbase: float = float(plan.floor) if plan.has("floor") else terrain.height_at(v[3], v[4])
		cam.position = Vector3(v[0], base + v[2], v[1])
		cam.look_at(Vector3(v[3], tbase + v[5], v[4]))
		raid.zone.grade.snap()
		await settle(120)
		var img := get_viewport().get_texture().get_image()
		img.save_jpg(folder.path_join(key + ".jpg"), 0.94)
		print("SHOT ", key, " calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()

func settle(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

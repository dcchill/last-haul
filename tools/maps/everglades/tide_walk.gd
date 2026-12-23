extends Node3D
## Start once per route. Drive both directions by normal player intent,
## retaining the real floor, water, deck gaps and rail collisions.
const Layout := preload("res://tools/maps/everglades/layout.gd")
var raid: Raid
var folder: String
var photos := false
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	Profile.save_path = "user://blackwater_crossing_check.json"
	Profile.new_profile()
	var args := OS.get_cmdline_user_args()
	photos = not args.is_empty() and DisplayServer.get_name()!="headless"
	if photos:
		folder = args[0]
		get_window().position = Vector2i(-5000,-5000)
		get_window().size = Vector2i(1280,720)
		DirAccess.make_dir_recursive_absolute(folder)
		Game.settings.merge(Graphics.PRESETS.High,true)
		Graphics.apply(get_tree())
		ScreenFx.apply()
	raid = Raid.new()
	raid.headless_test = true
	var cond := Raid.roll_conditions(3,[],"everglades")
	cond.merge({"insertion":"highway_south","population":"none","weather":"clear","climate":{}},true)
	raid.setup(cond)
	add_child(raid)
	# A population of none can still spawn armed scavengers. Isolate the route.
	raid.zone.enemy_spawns.clear()
	while not raid.started:
		await get_tree().process_frame
	raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(9.7)
	raid.player.intent_override = DPMIntent.new()
	raid.player.camera.current = true
	for span in Layout.FOOTBRIDGES:
		var a := Layout.w(span[1],span[2])
		var b := Layout.w(span[3],span[4])
		var d := (b-a).normalized()
		await _cross(span[0],a-d*1.4,b+d*1.4)
	await _cross("Highway",Vector2(125.,339.),Vector2(127.,321.))
	print("WALK failures ",failures)
	raid.free()
	get_tree().quit(int(failures>0))

func _cross(key: String, a: Vector2, b: Vector2) -> void:
	var player := raid.player
	player.global_position = Vector3(a.x,.36,a.y)
	player.velocity = Vector3.ZERO
	for frame in 30:
		await get_tree().physics_frame
	var grounded := 0
	var path := 0.
	for leg in 2:
		var goal := b if leg==0 else a
		var next := 1.
		for frame in 1020:
			var start := Vector2(player.position.x,player.position.z)
			var to := goal-start
			if to.length()<.39:
				break
			player._yaw = atan2(-to.x,-to.y)
			player._pitch = -.21 if leg==0 else -.095
			player.intent_override.move = Vector2(0,-1)
			await get_tree().physics_frame
			if player.is_on_floor():
				grounded += 1
			path += start.distance_to(Vector2(player.position.x,player.position.z))
			if photos and a.distance_to(b)-to.length()>next:
				await RenderingServer.frame_post_draw
				var name_ := "%s_%d_%02d.jpg"%[key,leg,int(next)]
				if get_viewport().get_texture().get_image().save_jpg(folder.path_join(name_),.92)!=OK:
					failures += 1
				next += 12.
		player.intent_override.move = Vector2.ZERO
		if goal.distance_to(Vector2(player.position.x,player.position.z))>.6 or not player.is_on_floor():
			failures += 1
			printerr("WALK blocked ",key," ",player.position," to ",goal," dead ",player.dead," ",player.get_meta("death_cause",""))
			return
	print("WALK ",key," round trip ",snappedf(path,.01),"m. Grounded ticks ",grounded)

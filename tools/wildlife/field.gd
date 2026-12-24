extends Node
## Reproducible wardrobe and movement inspection on the actual map colliders.
## Action timing is forced here. The normal director chooses actions in raids.
const Director := preload("res://scripts/wildlife/director.gd")
var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/wildlife.json"))
var raid: Raid
var camera: Camera3D
var output: String

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	Profile.save_path = "user://wildlife_%d.json" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	Profile.new_profile()
	Game.settings.merge(Graphics.PRESETS.High,true)
	Game.settings.merge({"psx":false,"upscaler":0,"blocky_upscale":false},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	seed(7451)
	raid = Raid.new()
	raid.headless_test = true
	var c := Raid.roll_conditions(1,[],args[1])
	c.merge({"time":"day","weather":"clear","population":"none","whiteout_clear":args[1]=="whiteout","climate_forced":true},true)
	c.climate.start_hour = 9.5
	c.climate.precip = ""
	raid.setup(c)
	add_child(raid)
	while not raid.started:
		await get_tree().physics_frame
	raid.clear_scavengers()
	raid.clear_infected()
	raid.player.condition.god_mode = true
	raid.player.set_physics_process(false)
	raid.player.hide()
	raid.wildlife = Director.new()
	raid.add_child(raid.wildlife)
	raid.wildlife.begin(raid)
	raid.wildlife.set_physics_process(false)
	camera = Camera3D.new()
	camera.fov = 55
	add_child(camera)
	camera.current = true
	for key in args.slice(2):
		await _take(key)
	raid.queue_free()
	await get_tree().process_frame
	Profile.delete_save()
	get_tree().quit()

func _take(key: String) -> void:
	var point: Vector3 = raid.zone.player_spawn.origin
	point += Vector3(7,0,3)
	if raid.zone is ZoneWoodlands:
		point = Vector3(603,raid.zone.terrain.height_at(603,367),367)
	elif raid.zone is ZoneEverglades:
		point = Vector3(-224,0,167)
	elif raid.conditions.zone=="whiteout":
		point = raid.zone.terrain.ground(Vector2(-462,-304))
	elif raid.conditions.zone=="badlands":
		point = Vector3(-731,7.65,615)
		raid.zone.land.focus(point)
	raid.player.global_position = point+Vector3(-5,1,-2)
	camera.global_position = point+Vector3(-2.65,1.25,-1.05)
	camera.look_at(point+Vector3.UP*.53)
	for i in 90:
		await get_tree().physics_frame
	var result := raid.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*3,point-Vector3.UP*4,1))
	print("GROUND ",point," ",result)
	if result:
		point = result.position
	await shot(key+"-before")
	var near := Vector3(-2.65,1.25,-1.05)
	var aim := Vector3.UP*float(cfg.species[key].height)
	if key=="deer":
		near *= 1.38
	var frames := 0
	for stage in 4:
		var id := key+"/field"
		var rec := {"id":id,"group":id,"species":key,"stage":stage,"apex":key=="wolf" and stage==3,"yaw":0.}
		var d: Director = raid.wildlife
		var animal := d._spawn(rec,point+Vector3.UP*.015)
		var start := animal.global_position
		for i in 324:
			if i==0:
				animal._enter("watch" if stage else "feed",1.)
			if i==60:
				animal._enter("wander",1.,start+Vector3.FORWARD*5.)
			if i==120:
				if stage>0 and key!="deer":
					animal.focus = raid.player
					animal.last_seen = animal.global_position+Vector3.FORWARD*5.
					animal.memory = 5.
					animal._warn()
				else:
					animal._enter("watch",.6)
			if i==156 and (not stage or key=="deer"):
				animal._enter("flee",1.,start+Vector3.FORWARD*10.)
			if i==216:
				animal.apply_damage(DamageInfo.melee(500.,animal.eye_pos(),Vector3.FORWARD,raid.player))
			d.routes_left = 2
			animal.step(1./60.,0.)
			var offset := near*lerpf(1.,1.65,smoothstep(54.,90.,i))
			if i>=216:
				offset = near*lerpf(1.65,1.,smoothstep(216.,278.,i))
			camera.global_position = animal.global_position+offset
			camera.look_at(animal.global_position+aim*(1.-.42*smoothstep(216.,258.,i)))
			if i in [57,117,174,213,318]:
				print("FRAME ",key," ",stage," ",i," ",animal.action," ",animal.global_position," head=",animal.eye_pos())
			if i==57:
				await shot(key+"-"+str(stage))
			if i==318 and stage==3:
				await shot(key+"-settled")
			if i%3==0:
				await shot("%s-%04d"%[key,frames])
				frames += 1
			await get_tree().physics_frame
		d.active.clear()
		d.animals.clear()
		d.leaders.clear()
		animal.free()

func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(output.path_join(label+".jpg"),.94)

extends Node
## Exercise every named point against actual collision, navigation and room
## exclusions. Move the observer between sites so streamed collision is live.
const Habitat := preload("res://scripts/wildlife/habitat.gd")
var output := ""

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	Profile.save_path = "user://wildlife_survey_%d.json"%OS.get_process_id()
	if DisplayServer.get_name()!="headless":
		output = OS.get_environment("LH_SITE_VIEWS")
		if not output.is_empty():
			DirAccess.make_dir_recursive_absolute(output)
			Game.settings.merge(Graphics.PRESETS.High,true)
			Game.settings.merge({"psx":false,"upscaler":0,"blocky_upscale":false},true)
			Graphics.apply(get_tree())
			ScreenFx.apply()
	for key in OS.get_cmdline_user_args():
		Profile.new_profile()
		var raid := Raid.new()
		var c := Raid.roll_conditions(1,[],key)
		c.merge({"wildlife":true,"weather":"clear","time":"day","drifter_count":4},true)
		raid.headless_test = true
		raid.setup(c)
		add_child(raid)
		while not raid.started:
			await get_tree().physics_frame
		var d := raid.wildlife
		raid.player.condition.god_mode = true
		raid.player.set_physics_process(false)
		raid.player.hide()
		for n in 120:
			await get_tree().physics_frame
		print("INSERT ",key," ",raid.player.global_position," ",d.metrics())
		d.set_physics_process(false)
		_clear_site(d)
		d.seen.clear()
		d.seen_groups.clear()
		var total := Vector2i.ZERO
		var camera := Camera3D.new()
		raid.add_child(camera)
		camera.current = true
		for site in Habitat.cfg.regions[key].sites:
			var at := Vector3(site[2],0,site[3])
			if key in ["whiteout","woodlands"]:
				at.y = raid.zone.terrain.height_at(at.x,at.z)
			if key=="badlands":
				raid.zone.land.focus(at)
			raid.player.global_position = at+Vector3(48,1,15)
			camera.global_position = raid.player.global_position
			camera.look_at(at)
			for i in 30:
				await get_tree().physics_frame
			var valid := 0
			var pos := Vector3.INF
			var linked := 0
			for n in 12:
				var placed: Vector3 = d._place({"id":"%s/%s/%s"%[key,n,site[0]]},at)
				if placed.is_finite():
					valid += 1
					if pos.is_finite():
						var route := raid.routes.path(raid.get_world_3d().navigation_map,pos,placed)
						if not route.is_empty() and route[-1].distance_to(placed)<1.:
							linked += 1
					pos = placed
			print("SITE ",key," ",site[0]," valid=",valid," connected=",linked," last=",pos," exposure=",Habitat.exposure_at(at,Habitat.sources(raid)))
			if pos.is_finite():
				at.y = pos.y
				total += _count(raid,site,at,camera)
				if not output.is_empty():
					await _view(raid,site,pos,camera)
			await get_tree().physics_frame
		print("APPROACH ",key," active=",total.x," ordinary=",total.y," ",d.metrics())
		raid.queue_free()
		await get_tree().process_frame
		await get_tree().physics_frame
		print("CLEAN ",get_tree().get_nodes_in_group("wildlife").size()," ",Stimuli.listeners.size())
	Profile.delete_save()
	get_tree().quit()

func _clear_site(d: Node) -> void:
	for a in d.animals:
		a.free()
	d.animals.clear()
	d.active.clear()
	d.leaders.clear()

func _count(raid: Raid, site: Array, at: Vector3, camera: Camera3D) -> Vector2i:
	# Controlled approaches, one group at a time. The observer looks away
	# during activation, then closes to within the encounter radius.
	var d := raid.wildlife
	var total := Vector2i.ZERO
	var exposure := Habitat.exposure_at(Vector3(at.x,0,at.z),Habitat.sources(raid))
	for i in 32:
		var pack := Habitat.roll({"zone":raid.conditions.zone,"time":"day","seed":i},site,exposure)
		if pack.is_empty():
			continue
		d.groups = [pack]
		raid.player.global_position = at+Vector3(48,1,15)
		camera.global_position = raid.player.global_position
		camera.look_at(camera.global_position+Vector3.RIGHT)
		d._survey()
		raid.player.global_position = at+Vector3(13,1,5)
		d._survey()
		if d.animals.is_empty():
			continue
		d._refresh = 0.
		d.routes_left = 0
		for animal in d.animals:
			animal.next_check = 0.
			total.x += 1
			if not animal.stage:
				total.y += 1
		for tick in 2:
			d._simulate(1./60.,false)
		_clear_site(d)
	return total

func _view(raid: Raid, site: Array, pos: Vector3, camera: Camera3D) -> void:
	var d := raid.wildlife
	var key: String = Habitat.cfg.habitats[site[1]].keys()[0]
	var id: String = "survey/"+site[0]
	var a = d._spawn({"id":id,"group":id,"species":key,"stage":0,"apex":false,"yaw":0.},pos)
	camera.fov = 60
	var aim := pos+Vector3.UP*float(a.profile.height)
	for side in [-1.,1.]:
		camera.global_position = pos+Vector3(5.8*side,1.54,-2.)
		if a._clear(aim,camera.global_position):
			break
	camera.look_at(aim)
	for tick in 24:
		a.step(1./60.,0.)
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(output.path_join(site[0]+".jpg"),.84)
	_clear_site(d)

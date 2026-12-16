extends "res://tests/screenshot.gd"

func _ready() -> void:
	Profile.save_path = "user://coop-pose-%d.json" % OS.get_process_id()
	Profile.new_profile()
	var studio := _studio(Vector3(2.6,1.5,-2.2),Vector3(0,1,-0.4),45)
	var camera: Camera3D = studio.get_child(2)
	var actors := []
	for i in 2:
		var p := Player.new()
		p.remote = true
		p.safe_mode = true
		p.setup(Profile.loadout,Profile.character)
		studio.add_child(p)
		p.set_physics_process(false)
		p.dpm.state.grounded = true
		actors.append(p)
	var helper: Player = actors[0]
	var patient: Player = actors[1]
	patient.down = true
	camera.make_current()
	for mode in [1,2,3]:
		patient.down = mode!=3
		patient.evacuated = mode if mode!=3 else 0
		helper.evacuating = patient.evacuated
		helper.condition.treating = mode==3
		helper.rescue_scale = 0.4 if mode!=3 else 1.0
		patient.position.z = -0.69 if mode==1 else 0.22
		if mode==3:
			patient.position.z = -0.79
			patient._yaw = PI
			patient.dpm.state.camera_yaw = PI
			patient.dpm.state.body_yaw = PI
			patient.condition.accepts_aid = true
		for distance in [1,2]:
			var centre := Vector3(0,0.95,-0.65) if mode==1 else Vector3(0,1.0,0)
			if mode==3:
				centre = Vector3(0,1.05,-0.4)
			camera.look_at_from_position(centre+Vector3(2.7,0.6,-1.7)*distance,centre)
			for i in 15:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var path := "res://.godot/coop-shot/pose%d-%d.png" % [mode,distance]
			var err := get_viewport().get_texture().get_image().save_png(path)
			print("POSE ",path," ",err)
	helper.hide()
	helper.body.hide()
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(10,10)
	ground.mesh = plane
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color(0.28,0.30,0.32)
	ground.material_override = surface
	studio.add_child(ground)
	var items := preload("res://scripts/coop/items.gd").new()
	items.make_body(studio,patient,{"slot":"2","pos":[0,0,0],"yaw":0.0})
	patient.dead = true
	for distance in [1,2]:
		camera.look_at_from_position(Vector3(1.65,1.8,0.5)*distance,Vector3(0,0.2,0))
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path := "res://.godot/coop-shot/body-%d.png" % distance
		print("BODY ",path," ",get_viewport().get_texture().get_image().save_png(path))
	get_tree().quit()

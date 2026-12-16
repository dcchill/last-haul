extends Node
var raid: Raid
var camera: Camera3D

func _ready() -> void:
	Profile.save_path = "user://events_review_%s.json"%OS.get_process_id()
	Profile.new_profile()
	raid = Raid.new()
	raid.headless_test = true
	var c := Raid.roll_conditions(14,[],"woodlands")
	c.world_events = true
	c.time = "day"
	c.weather = "clear"
	raid.setup(c)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	var w = raid.world_events
	w.set_physics_process(false)
	raid.player.visible = false
	camera = Camera3D.new()
	add_child(camera)
	camera.make_current()
	camera.fov = 65
	camera.far = 14000
	var p := raid.player.global_position
	camera.global_position = p+Vector3.UP*1.7
	camera.look_at(camera.global_position+Vector3(0,.8,-1))
	await photo("baseline")
	print(w.start("formation"))
	var e: Dictionary = w.active[w.serial]
	e.dir = Vector3.RIGHT
	e.p = p+Vector3.FORWARD*112
	e.altitude = 104
	e.age = e.mid
	w.flights.update(e,.016)
	await photo("approach")
	var j: Node3D = e.jets[0]
	camera.global_position = j.global_position+Vector3(12,5,8)
	camera.look_at(j.global_position)
	await photo("airframe")
	camera.global_position = j.global_position+Vector3(8,-3,-9)
	camera.look_at(j.global_position)
	await photo("underside")
	w.finish(e,"review")
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-42,138,0)
	fill.light_energy = .75
	add_child(fill)
	for type in ["SD-4","Rover"]:
		var u = preload("res://scripts/world/whiteout/watch.gd").new()
		u.assemble(p+Vector3.UP*(1.65 if type=="SD-4" else .46),type,true)
		add_child(u)
		u.display(2)
		camera.global_position = u.global_position+Vector3(1.2,.45,-1.6)
		camera.look_at(u.global_position)
		await photo(type)
		camera.global_position = u.global_position+Vector3(3,1,-5)
		camera.look_at(u.global_position)
		await photo(type+"-approach")
		u.queue_free()
	var answer: String = w.start("insert")
	print(answer)
	if answer.begins_with("started"):
		var lift: Dictionary = w.active[w.serial]
		raid.player.global_position = lift.lz+Vector3.RIGHT*21
		camera.global_position = lift.lz+Vector3(14,2,-12)
		camera.look_at(lift.lz+Vector3.UP*1.7)
		await photo("streaming")
		await photo("road")
		lift.age = 29.5
		w.flights.update(lift,.016)
		print("Deployed ",lift.members," phase ",lift.phase," at ",lift.lz," result ",lift.get("result",""))
		if lift.members.is_empty():
			push_error("Review landing failed to disembark")
		await photo("landing")
	Profile.delete_save()
	get_tree().quit()

func photo(label: String) -> void:
	for i in 40:
		await RenderingServer.frame_post_draw
	var times := []
	var last := Time.get_ticks_usec()
	for i in 90:
		await RenderingServer.frame_post_draw
		var usec := Time.get_ticks_usec()
		times.append((usec-last)/1000.0)
		last = usec
	times.sort()
	print(label," ms median/p95/p99 ",times[45]," ",times[85]," ",times[89]," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_viewport().get_texture().get_image().save_jpg("res://.tmp/events-"+label+".jpg",.94)

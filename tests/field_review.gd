extends Node
## Rendered regression probe. Launch with VSync off and a disposable profile.
var tablet
var world
var errors := 0
var folder := "res://.tmp/field_"

func check(ok: bool, title: String) -> void:
	print("PASS " if ok else "FAIL ", title)
	errors += int(not ok)

func _ready() -> void:
	Profile.save_path = "user://field_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	var zone := OS.get_environment("FIELD_ZONE")
	if zone != "":
		folder += zone + "_"
	if zone == "":
		world = load("res://scripts/world/bunker_hub.gd").new()
		add_child(world)
	else:
		world = Raid.new()
		world.setup(Raid.roll_conditions(Profile.begin_raid(), [], zone))
		Game.raid = world
		add_child(world)
		while not world.started:
			await get_tree().process_frame
		world.player.condition.god_mode = true
	tablet = world.inventory_ui
	await get_tree().create_timer(0.8).timeout
	await capture("before")
	world.player.view.set_third_person(true)
	check(tablet.open("Inventory"), "Open")
	await get_tree().create_timer(0.38).timeout
	await capture("approach")
	await get_tree().create_timer(0.5).timeout
	check(not world.player.view.third_person and world.player.tablet_active, "First person")
	for part in tablet.device.rig.get_children():
		if part is MeshInstance3D and part != tablet.device.panel:
			print("Housing triangles/surfaces ", part.mesh.get_faces().size()/3, " / ", part.mesh.get_surface_count())
	var center: Vector2 = tablet.device.size * 0.5
	print("center ", tablet.device.point(center))
	tablet.panel.set_hover(Profile.loadout.pockets.stacks()[0] if not Profile.loadout.pockets.is_empty() else Profile.loadout.carried_grids()[1].stacks()[0])
	await capture("inventory")
	for id in ["Home", "Medical", "Navigation", "HELIX", "Hardware", "Intelligence", "Network", "Field Guide", "Settings", "Operations", "Messages", "deCay"]:
		tablet.shell.activate(id)
		await capture(id)
		if id == "Navigation" and zone != "":
			tablet.map_screen.satellite = true
			await capture("aerial")
	tablet._set_open(false)
	await get_tree().create_timer(0.6).timeout
	check(world.player.view.third_person and not world.player.ui_open, "Perspective restored")
	check(tablet.device.screen.render_target_update_mode == SubViewport.UPDATE_DISABLED, "Display suspended")
	world.player.view.set_third_person(false)
	await capture("after")
	print("REVIEW END ", errors)
	get_tree().quit(errors)

func capture(id: String) -> void:
	for i in (0 if id == "approach" else 12):
		await get_tree().process_frame
	if id in ["before", "inventory", "after", "Navigation"]:
		var times := []
		var last := Time.get_ticks_usec()
		for i in 100:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		times.sort()
		print("PERF ", id, " avg/p95/p99/worst ", [times.reduce(func(a,b): return a+b)/times.size(), times[94], times[98], times[-1]], " draws/prims/MB ", [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0])
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(folder + id + ".png")
	if OS.get_environment("FIELD_DOCS") == "1" and id in ["before","approach","Home","inventory","Navigation","Medical","after"]:
		DirAccess.make_dir_recursive_absolute("res://Documentation/FieldOS")
		image.save_jpg("res://Documentation/FieldOS/"+id.to_lower()+".jpg",0.92)

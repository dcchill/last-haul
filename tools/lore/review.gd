extends Node
## Review the actual production player and UI, with a throwaway save.
const Sites := preload("res://scripts/lore/sites.gd")
const Evidence := preload("res://scripts/lore/evidence.gd")
var args := OS.get_cmdline_user_args()
var before := "before" in args
var render := DisplayServer.get_name() != "headless"
var destination := "res://.tmp/lore_review/"
var failures := 0

func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL ", detail)
		failures += 1

func _ready() -> void:
	Profile.save_path = "user://lore_review_%s.json" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination))
	for map: String in Sites.PLACEMENTS:
		if map in args or "all" in args:
			await visit(map)
	Profile.delete_save()
	print("FIELD REVIEW failures=", failures)
	get_tree().quit(int(failures > 0))

func visit(map: String) -> void:
	Profile.new_profile()
	var stage
	var start := Time.get_ticks_msec()
	if map == "bunker":
		stage = load("res://scripts/world/bunker_hub.gd").new()
		add_child(stage)
	else:
		Profile.begin_raid()
		stage = Raid.new()
		var conditions := Raid.roll_conditions(2, [], map)
		conditions.time = "dusk" if "dusk" in args else "day"
		conditions.weather = "clear"
		stage.setup(conditions)
		add_child(stage)
		if not stage.started:
			await stage.ready_to_play
	var load_ms := Time.get_ticks_msec() - start
	var player: Player = stage.player
	var world: Node3D = stage.bunker if map == "bunker" else stage.zone
	var expected := []
	print("DEPLOY ", map, " ms=", load_ms, " nodes=", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	check(not before or not world.has_node("FieldRecords"), "before requires an unmodified map build")
	for site: String in Sites.PLACEMENTS[map]:
		var record_mix := site == "intake" and "mix" in args
		var recorder: AudioEffectRecord
		if record_mix:
			recorder = AudioEffectRecord.new()
			AudioServer.add_bus_effect(0, recorder)
			recorder.set_recording_active(true)
		var pose := Sites.placement(world, map, site)
		var distance := 2.85
		if site in ["housing", "cable", "research", "freight", "quarters", "intake", "farm"]:
			distance = 1.96
		var approach := pose * Vector3(0, .06, distance)
		if site == "freight":
			# Approach along the warehouse aisle between the racks and the wall.
			approach = pose * Vector3(1.36, .06, 1.05)
		player.global_position = approach
		player.velocity = Vector3.ZERO
		player._yaw = atan2(approach.x - pose.origin.x, approach.z - pose.origin.z)
		player._pitch = -.18
		player.reset_physics_interpolation()
		if map == "whiteout":
			world.stream_at(approach, true)
		for n in 12:
			await get_tree().physics_frame
		var space := world.get_world_3d().direct_space_state
		var ground_query := PhysicsRayQueryParameters3D.create(pose.origin + Vector3.UP * .45, pose.origin + Vector3.DOWN, 1)
		var station := world.get_node_or_null("FieldRecords/Evidence_" + site)
		if station:
			ground_query.exclude = [station.get_child(1).get_rid()]
		var ground := space.intersect_ray(ground_query)
		print("SITE ", site, " at=", pose.origin, " floor=", ground.get("position", null), " approach=", player.global_position)
		if station:
			check(not ground.is_empty() and absf(ground.position.y - pose.origin.y) < .02, site+" floor")
			var clearance := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = station.get_child(0).get_meta("size") - Vector3(.04, .08, .04)
			clearance.shape = box
			clearance.transform = pose.translated(Vector3.UP * (box.size.y * .5 + .06))
			clearance.collision_mask = 1 | 16 | 64
			clearance.collide_with_areas = true
			for hit in space.intersect_shape(clearance):
				if not station.is_ancestor_of(hit.collider):
					check(false, "%s overlaps %s at %s" % [site, hit.collider.get_path(), hit.collider.global_position])
		if render:
			await capture(site, "approach")
			if "paired" in args and station:
				station.visible = false
				await capture(site, "hidden")
				station.visible = true
		if record_mix:
			await get_tree().create_timer(4.0).timeout
			recorder.set_recording_active(false)
			var sample := recorder.get_recording()
			AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
			check(sample != null and sample.save_to_wav(destination + "intake_mix.wav") == OK,
				"record gameplay audio")
		if not before:
			var initial := player.global_position
			Input.action_press("move_forward")
			for n in 16:
				await get_tree().physics_frame
			Input.action_release("move_forward")
			print("WALK ",site," metres=",initial.distance_to(player.global_position))
		player.global_position = pose * Vector3(0, .07, 1.04 if site == "freight" else 1.32)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		for n in 12:
			await get_tree().physics_frame
		var focus := Vector3(0, 1, 0)
		var art := stage.find_child("Records_" + site, true, false) as Node3D
		if art:
			focus = art.get_meta("focus")
		var direction := (pose * focus - player.eye_pos()).normalized()
		player._pitch = asin(direction.y)
		player._yaw = atan2(-direction.x, -direction.z)
		for n in 6:
			await get_tree().physics_frame
		print("REACH ", site, " feet=", player.global_position, " focus=", player.focus_prompt)
		if render:
			await capture(site, "close")
		if not before:
			check(art != null and station != null and player.focus == station, site+" focus")
			if station and player.focus == station:
				Input.action_press("interact")
				await get_tree().physics_frame
				Input.action_release("interact")
				await get_tree().physics_frame
				var ui: Node = stage.inventory_ui
				check(ui.is_open, site+" FIELD OS open")
				for row in station.records:
					expected.append(row.id)
					check(row.id in Evidence.discovered(), site+" field copy "+row.id)
				if ui.is_open:
					check(ui.shell.memory["Field Guide"].record == station.record_id, site+" page")
					var id: String = station.radio_ids[0]
					check(Evidence.voiced(id), site+" audio imported")
					Evidence.play(id)
					await get_tree().physics_frame
					check(Evidence.current() == id and Evidence.receiver().archive.playing, site+" replay")
					Evidence.stop()
					check(Evidence.current() == "", site+" stop")
					ui.abort()
					await get_tree().physics_frame
					check(not player.ui_open, site+" controls restored")
	stage.free()
	await get_tree().process_frame
	if not before:
		check(Evidence.receiver() == null, map+" receiver released")
		Profile.new_profile()
		check(Profile.load_save(), map+" save reload")
		check(not expected.is_empty() and expected == Evidence.discovered(), map+" saved copies")
		print("RELOAD ", map, " records=", Evidence.discovered().size())

func capture(site: String, view: String) -> void:
	for n in (4 if "quick" in args else 12):
		await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	var samples := 3 if "quick" in args else 30
	for n in samples:
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec()-start) / (samples*1000.0)
	print("FRAME %s/%s %.2f ms %d draws %d objects %.1f MiB textures" % [
		site, view, ms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	var prefix := "before" if before else ("dusk" if "dusk" in args else "after")
	var path := destination + "_".join([prefix, site, view]) + ".jpg"
	if get_viewport().get_texture().get_image().save_jpg(path, .94) != OK:
		failures += 1

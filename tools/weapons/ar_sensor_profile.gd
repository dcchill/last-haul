extends "res://tools/drifters/benchmark.gd"
## Sensor CPU only. Reuse the pursuit benchmark and the actual pooled bodies,
## physics and visibility queries. Run with --headless --fixed-fps 60.
const Sensor := preload("res://scripts/combat/ar_sensor.gd")
const SAMPLES := 240

func run() -> void:
	if not OS.is_debug_build() or DisplayServer.get_name() != "headless":
		get_tree().quit(2)
		return
	Profile.save_path = "user://ar_profile_%d.json" % OS.get_process_id()
	Profile.new_profile()
	seed(7451)
	raid = Raid.new()
	raid.headless_test = true
	var conditions := Raid.roll_conditions(1, [], "perimeter")
	conditions.merge({"population":"none", "time":"day", "weather":"clear", "ehis":true}, true)
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().physics_frame
	raid.clear_scavengers()
	raid.clear_infected()
	raid.player.set_physics_process(false)
	raid.player.weapons.set_process(false)
	raid.player.weapons.stack = ItemStack.create("rifle_slr")
	raid.player.weapons.aim_held = true
	raid.player.weapons.ads_t = 1.0
	raid.player.condition.god_mode = true
	raid.player.global_position = ORIGIN
	raid.player.view.set_third_person(false)
	camera = raid.player.camera
	camera.make_current()
	camera.fov = 50
	camera.rotation = Vector3.ZERO
	_platform()
	for i in 4:
		await get_tree().physics_frame
	print("AR CPU ", Engine.get_version_info().string, " ", OS.get_processor_name())
	for n in [32, 256]:
		await _trial(n, false)
		await _trial(n, true)
	await _trial(256, true, true)
	raid.queue_free()
	await get_tree().process_frame
	Profile.delete_save()
	get_tree().quit(1 if failures else 0)

func _trial(count: int, scan: bool, shared := false) -> void:
	# Use field spacing on the benchmark platform. The nearest row starts
	# at 10 m, well inside the scan limit, and advances toward the observer.
	scenario = "field"
	arrange(count)
	var barrier: Node3D
	if shared:
		# Stress a pane sharing one RID with 95 other volumes, as can
		# happen in a street block. Only the first shape allows a return.
		var shell := StaticBody3D.new()
		shell.set_meta("surface", "concrete")
		add_child(shell)
		shell.position = ORIGIN + Vector3(0, 1.05, -3)
		var boxes := []
		for index in 96:
			boxes.append([Vector3(1.2 * index, 0, 0), Vector3(1.15, 2.1, 0.04)])
		Zone.add_boxes(shell, boxes, Transform3D.IDENTITY)
		shell.get_child(0).set_meta("ar_scan_material", "glass")
		barrier = shell
	elif scan:
		var door := Door.new()
		door.setup(1.15, 2.1, "wood")
		add_child(door)
		door.position = ORIGIN + Vector3(-0.575, 0, -3)
		barrier = door
	var part := ItemStack.create(AROptic.SPECTRE if scan else AROptic.SENTINEL)
	raid.player.weapons.stack.parts.optic = part
	if scan:
		AROptic.press(part, "mode", false)
	var sensor := Sensor.new()
	var view := camera.get_viewport().get_visible_rect()
	var glass := Rect2(view.get_center() - view.size.y * Vector2(0.10, 0.075), view.size.y * Vector2(0.2, 0.15))
	var readings := PackedInt64Array()
	var total := 0
	var peak := 0
	var contacts := 0
	var updates := 0
	for tick in SAMPLES + 60:
		await get_tree().physics_frame
		var before := Time.get_ticks_usec()
		var marks := sensor.sample(camera, raid.player, glass, part, scan, 1.0 / 60.0)
		var us := Time.get_ticks_usec() - before
		if tick < 60:
			continue
		readings.append(us)
		total += us
		peak = maxi(peak, manager.proxies.size())
		var acquired := false
		for mark in marks:
			if mark.uncertain == scan:
				contacts += 1
				acquired = true
		updates += int(acquired)
	readings.sort()
	print("AR CPU ", JSON.stringify({"scan":scan, "shared":shared, "population":count, "peak_bodies":peak,
		"n":SAMPLES, "contacts":contacts, "acquired_frames":updates, "mean_us":float(total) / SAMPLES,
		"median_us":readings[SAMPLES / 2], "p95_us":readings[floori(SAMPLES * 0.95)],
		"p99_us":readings[floori(SAMPLES * 0.99)], "max_us":readings[-1]}))
	if not updates or not manager.pop.conserved():
		failures += 1
	sensor.clear()
	if barrier:
		barrier.queue_free()
	raid.clear_infected()
	await get_tree().physics_frame

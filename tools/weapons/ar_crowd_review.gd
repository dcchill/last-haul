extends "res://tools/weapons/ar_review.gd"
## A repeatable Woodlands sight line with a staged Scavenger and 32 live
## infected rigs. Hold the poses while changing optics and adding cover.
## godot --path . res://tools/weapons/ar_crowd_review.tscn -- ABS_FOLDER woodlands [forest]

var _group: Node3D

func _benchmark() -> void:
	_stage(Game.raid)
	await settle(90)
	# Load mesh, material and shader caches before the timed passes.
	for id in ["part_holo_compact", AROptic.SENTINEL, AROptic.SPECTRE]:
		_equip(id)
		await settle(60)
	for i in 3:
		await super._benchmark()
	Game.raid.queue_free()
	await settle(10)

func _ground(terrain: DemTerrain, x: float, distance: float) -> Vector3:
	var at := actor.global_transform * Vector3(x, 0, -distance)
	at.y = terrain.height_at(at.x, at.z)
	return at

func _stage(raid: Raid) -> void:
	_group = Node3D.new()
	raid.add_child(_group)
	var terrain: DemTerrain = raid.zone.terrain
	if not OS.get_cmdline_user_args().has("forest"):
		actor.global_position = Vector3(-218, terrain.height_at(-218, -2247) + 0.02, -2247)
		terrain._ensure_solid(actor.global_position, 1, 100)
		actor._yaw = -PI * 0.5
		actor.rotation.y = actor._yaw
		actor.reset_physics_interpolation()
	var a := _ground(terrain, -0.96, 19)
	var b := _ground(terrain, 0.96, 19)
	var scav := Scavenger.new()
	scav.setup(raid, {"pos":a}, "rifle_slr", 40)
	_group.add_child(scav)
	scav.set_physics_process(false)
	scav.rotation.y = actor.rotation.y + PI
	seed(8891)
	for i in 32:
		var unit: Infected = Stalker.new() if i % 3 == 1 else Runner.new()
		var row := floori((i - 1) / 8.0)
		var x := (3.15 + 1.44 * (i % 4) + randf_range(-0.25, 0.25)) * (-1.0 if i % 8 < 4 else 1.0)
		unit.position = b if not i else _ground(terrain, x, 15.3 + 2.63 * row + randf())
		unit.rotation.y = actor.rotation.y + PI + randf_range(-0.28, 0.28)
		_group.add_child(unit)
		unit.set_physics_process(false)
		unit._animate(0.1)
	actor._pitch = atan2((a.y + b.y) * 0.5 + 1.25 - actor.camera.global_position.y, 19.0)
	actor.head.rotation.x = actor._pitch
	print("STAGED ", actor.camera.global_position, " pitch ", actor._pitch, " scav ", a, " runner ", b)

func _crowd_capture(label: String, expected: int) -> void:
	await _shot(label, true, expected)
	# The shader can reject a physics contact behind drawn foliage. Test
	# both upper label areas in the actual 1080p frame, clear of the reticle.
	var image := get_viewport().get_texture().get_image()
	var ink := [0, 0]
	for side in 2:
		for x in 92:
			for y in range(477, 517):
				var pixel := image.get_pixel(866 + 95 * side + x, y)
				if pixel.r8 > 168 and pixel.r8 - pixel.b8 > 55:
					ink[side] += 1
	var leaves := label.ends_with("_visible") and OS.get_cmdline_user_args().has("forest")
	print("DRAWN ", label, " warm label pixels ", ink)
	if (ink[0] > 60) != (expected > 0 and not leaves) or (ink[1] > 60) != (expected > 0):
		failures += 1
		push_error("Unexpected lens pixels in " + label)

func _exercise(raid: Raid, id: String) -> void:
	if zone_id != "woodlands":
		failures += 1
		push_error("This sight line requires Woodlands")
		return
	if not _group:
		_stage(raid)
		await settle(40)
	var prefix := id.trim_prefix("part_ar_") + "_crowd_"
	_equip(id)
	var w := actor.weapons
	var part := w.ar_display.part
	await _crowd_capture(prefix + "visible", 2)
	var labels: Array[String] = []
	for mark in w.ar_display.sensor._contacts:
		labels.append(mark.label)
	print("CROWD ", id, " labels ", labels)
	if not labels.has("HUMAN") or not labels.has("INFECTED"):
		failures += 1
	var screen := Door.new()
	screen.setup(1.8, 2.45, "wood")
	raid.add_child(screen)
	var center := actor.camera.global_transform * Vector3(-0.9, -1.3, -6.0)
	screen.global_transform = Transform3D(actor.global_basis, center)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_advance(1)
	await _crowd_capture(prefix + "blocked", 0)
	if id == AROptic.SPECTRE:
		AROptic.press(part, "mode", false)
		_advance(5)
		await _crowd_capture(prefix + "scan", 2)
		_advance(16)
		await _crowd_capture(prefix + "quiet", 0)
	screen.queue_free()
	if id == AROptic.SPECTRE:
		raid.queue_free()
		await settle(8)
	await get_tree().physics_frame
	await get_tree().physics_frame

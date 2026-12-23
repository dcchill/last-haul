extends Node3D
## Survey built map collisions, including scripted doors. The measured path
## is a 2.8 m face-normal ray through the centre, not a traversal guarantee.
const Sensor := preload("res://scripts/combat/ar_sensor.gd")
const Unit := preload("res://scripts/world/whiteout/watch.gd")

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	Profile.save_path = "user://ar_survey_%d.json" % OS.get_process_id()
	Profile.new_profile()
	var failed := false
	var surveyed := 0
	for id: String in Raid.ZONE_IDS:
		var args := OS.get_cmdline_user_args()
		if args.size() and not args.has(id):
			continue
		var conditions := Raid.roll_conditions(1, [], id)
		var rng := RandomNumberGenerator.new()
		rng.seed = conditions.seed
		var zone := Raid.make_zone(id)
		add_child(zone)
		zone.build(rng, conditions)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var stats := _survey(zone)
		surveyed += 1
		stats.zone = id
		stats.seed = conditions.seed
		if stats.isolated.is_empty() or not stats.examples.has("blocked"):
			failed = true
		for label in stats.examples:
			var point: Dictionary = stats.examples[label]
			var ok: bool = await _probe(point, label != "blocked")
			failed = failed or not ok
			point.passed = ok
		print("AR SURVEY ", JSON.stringify(stats))
		zone.queue_free()
		await get_tree().process_frame
	Profile.delete_save()
	get_tree().quit(int(failed or not surveyed))

func _survey(zone: Zone) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var sensor := Sensor.new()
	var stats := {"panels":0, "tagged":0, "doors":0, "eligible":{}, "isolated":{}, "examples":{}}
	var ray := PhysicsRayQueryParameters3D.new()
	ray.hit_from_inside = true
	ray.collision_mask = Sensor.WORLD_MASK
	for body: StaticBody3D in zone.find_children("*", "StaticBody3D", true, false):
		if not (body.collision_layer & Sensor.WORLD_MASK):
			continue
		if body.get_parent() is Door:
			stats.doors += 1
		var tagged := body.has_meta("ar_scan_panel")
		var owners := body.get_shape_owners()
		if owners.size() > Sensor.MAX_SHAPES:
			continue
		for owner in owners:
			var shape := body.shape_owner_get_owner(owner) as CollisionShape3D
			if not shape or not shape.shape is BoxShape3D:
				continue
			if not tagged and not body.has_meta("thickness") and not shape.has_meta("ar_scan_material"):
				continue
			stats.tagged += 1
			var box := shape.shape as BoxShape3D
			var axis := box.size.min_axis_index()
			var frame := shape.global_transform
			var dir := frame.basis[axis].normalized()
			if absf(dir.y) > 0.3:
				continue
			stats.panels += 1
			ray.from = frame.origin - dir * 1.4
			ray.to = frame.origin + dir * 1.4
			ray.exclude = []
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit.collider != body or body.shape_find_owner(hit.shape) != owner:
				continue
			var material := String(shape.get_meta("ar_scan_material", body.get_meta("surface", "")))
			var allowed := sensor._thin_sheet(hit, ray.from, ray.to)
			if allowed:
				stats.eligible[material] = stats.eligible.get(material, 0) + 1
			ray.exclude = [body.get_rid()]
			if not space.intersect_ray(ray).is_empty():
				continue
			if allowed:
				stats.isolated[material] = stats.isolated.get(material, 0) + 1
			var key := material if allowed else "blocked"
			if not stats.examples.has(key):
				stats.examples[key] = {"path":str(zone.get_path_to(body)), "eye":ray.from, "target":ray.to}
	return stats

func _probe(point: Dictionary, eligible: bool) -> bool:
	var camera := Camera3D.new()
	add_child(camera)
	camera.global_position = point.eye
	camera.look_at(point.target)
	camera.make_current()
	var target := Unit.new()
	target.assemble(point.target, "Rover", true)
	add_child(target)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var rect := camera.get_viewport().get_visible_rect()
	var window := Rect2(rect.get_center() - Vector2(10, 10), Vector2(20, 20))
	var sensor := Sensor.new()
	var part := ItemStack.create(AROptic.SENTINEL)
	var ok := sensor.sample(camera, self, window, part, true, 0).is_empty()
	part = ItemStack.create(AROptic.SPECTRE)
	AROptic.press(part, "mode", false)
	var contacts := sensor.sample(camera, self, window, part, true, 0)
	if eligible:
		ok = ok and contacts.size() == 1 and contacts[0].uncertain
	else:
		ok = ok and contacts.is_empty()
	target.queue_free()
	camera.queue_free()
	await get_tree().process_frame
	return ok

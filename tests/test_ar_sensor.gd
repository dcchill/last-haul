extends RefCounted
## Real Godot collision queries, game actors, material tags and door bodies.

const Sensor := preload("res://scripts/combat/ar_sensor.gd")
const Unit := preload("res://scripts/world/whiteout/watch.gd")

var t
var _root: Node3D
var _cam: Camera3D
var _window: Rect2
var _sensor: Sensor
var _part: ItemStack

func _begin() -> void:
	_root = Node3D.new()
	t.add_child(_root)
	_cam = Camera3D.new()
	_root.add_child(_cam)
	_cam.position = Vector3.UP
	_cam.current = true
	_cam.fov = 70
	_cam.environment = Environment.new()
	var rect := _cam.get_viewport().get_visible_rect()
	_window = Rect2(rect.get_center() - rect.size * 0.18, rect.size * 0.36)
	_sensor = Sensor.new()
	_part = ItemStack.create(AROptic.SENTINEL)

func _end() -> void:
	_sensor.clear()
	_root.queue_free()
	await t.get_tree().process_frame

func _sync() -> void:
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame

func _read(scan := false, dt := 0.12) -> Array:
	return _sensor.sample(_cam, _root, _window, _part, scan, dt)

func _check_label(want: String, reason: String, scan := false, dt := 0.12) -> void:
	var hits := _read(scan, dt)
	t.eq(hits.size(), 1 if want else 0, reason)
	if want and not hits.is_empty():
		t.eq(hits[0].label, want, reason + " label")
		t.eq(hits[0].uncertain, want == "UNVERIFIED", reason + " uncertainty")
		t.check(_window.has_point(hits[0].center), reason + " in glass")

func _machine(pos: Vector3, style := "SD-4") -> Unit:
	var unit := Unit.new()
	unit.assemble(pos, style, true)
	_root.add_child(unit)
	return unit

func _door(wood := true) -> Door:
	var door := Door.new()
	door.setup(1.5, 2.2, "wood" if wood else "metal")
	_root.add_child(door)
	door.position = Vector3(-0.75, 0, -4)
	return door

func test_visible_entity_and_camera() -> void:
	_begin()
	var drone := _machine(Vector3(0, 1, -12))
	await _sync()
	_check_label("MACHINE", "autonomous security unit")
	var contacts := _read()
	if not contacts.is_empty():
		t.check(contacts[0].center.is_equal_approx(_window.get_center()), "camera projection")
		t.check(is_equal_approx(contacts[0].depth, 12), "view space depth")
	drone.hide()
	_check_label("", "no stale contact on hidden target", false, 0)
	drone.show()
	drone.position.x = 8
	_check_label("", "target still on screen but outside glass", false, 0)
	drone.position = Vector3(0, 1, 12)
	_check_label("", "behind eye")
	drone.position = Vector3(0, 1, -31)
	_check_label("UNKNOWN", "insufficient detail for classification")
	_cam.fov = 23
	_check_label("MACHINE", "same target viewed with magnification")
	_cam.environment.fog_enabled = true
	_cam.environment.fog_density = 0.06
	_check_label("", "fog limits recognition immediately", false, 0)
	_cam.environment.fog_enabled = false
	_cam.set_cull_mask_value(1, false)
	_check_label("", "layer removed from render", false, 0)
	_cam.set_cull_mask_value(1, true)
	_cam.far = 15
	_check_label("", "camera far plane", false, 0)
	_cam.far = 100
	var prev := Game.raid
	var raid := Raid.new()
	var outdoors := ZoneOutdoor.new()
	outdoors.grade = ZoneGrade.new()
	raid.zone = outdoors
	Game.raid = raid
	outdoors.grade.night = 1.0
	_check_label("", "outdoor darkness suppresses long returns", false, 0)
	outdoors.grade.night = 0.0
	_check_label("MACHINE", "daylight restores recognition", false, 0)
	Game.raid = prev
	outdoors.grade.free()
	outdoors.free()
	raid.free()
	var other := Camera3D.new()
	_root.add_child(other)
	other.make_current()
	_check_label("", "inactive eye")
	_cam.make_current()
	_check_label("MACHINE", "active eye")
	drone.queue_free()
	_check_label("", "no ghost during deferred deletion", false, 0)
	await _end()

func test_actor_recognition_and_occlusion() -> void:
	_begin()
	var human := Scavenger.new()
	human.setup(null, {"pos":Vector3(0, 0, -12)}, "rifle_slr", 40)
	_root.add_child(human)
	human.set_physics_process(false)
	await _sync()
	_check_label("HUMAN", "scav model")
	human.set_meta("faction", "eidolon")
	_check_label("HUMAN", "no disclosure of faction", false, 0)
	var door := _door()
	await _sync()
	_check_label("", "newly occluded actor", false, 0)
	_check_label("", "Sentinel cannot request a scan", true)
	door.queue_free()
	await _sync()
	_check_label("HUMAN", "cover removed")
	human.queue_free()
	var infected := Runner.new()
	infected.position = Vector3(0, 0, -11)
	_root.add_child(infected)
	infected.set_physics_process(false)
	await _sync()
	_check_label("INFECTED", "animated infected body")
	infected.state = Infected.S.DEAD
	_check_label("", "no cached contact on death", false, 0)
	await _end()

func test_machine_pool_and_clear() -> void:
	_begin()
	var units: Array[Unit] = []
	for i in 5:
		units.append(_machine(Vector3(i - 2, 1, -11), "Rover"))
	await _sync()
	var hits := _read()
	t.eq(hits.size(), Sensor.MAX_CONTACTS, "crowded glass stays legible")
	_sensor.clear()
	t.check(hits.is_empty(), "dropping the sight clears the borrowed contact set")
	for i in 4:
		units[i].hide()
	_check_label("MACHINE", "one moving unit left")
	var damage := DamageInfo.new()
	damage.amount = 1000
	units[4].apply_ballistic(damage)
	_check_label("", "destroyed machinery drops off without waiting for discovery", false, 0)
	await _end()

func test_spectre_activation_and_single_leaf() -> void:
	_begin()
	_part = ItemStack.create(AROptic.SPECTRE)
	_machine(Vector3(0, 1, -12))
	await _sync()
	_check_label("MACHINE", "Spectre visible recognition")
	var door := _door()
	await _sync()
	_check_label("", "scan request insufficient without manual selection", true)
	AROptic.press(_part, "mode", false)
	_check_label("", "inactive scan")
	_check_label("UNVERIFIED", "Spectre through a wood door", true)
	_check_label("", "intermittent pulse gap", true, 0.55)
	_check_label("UNVERIFIED", "next pulse", true, 0.23)
	door.lock_with("sealed")
	_check_label("", "secured leaf", true, 0)
	door.locked = false
	_check_label("", "keyed leaf remains protected", true, 0)
	door.key_id = ""
	door.set_meta("ar_scan_protected", true)
	_check_label("", "explicitly protected assembly", true, 0)
	door.remove_meta("ar_scan_protected")
	var second := _door()
	await _sync()
	_check_label("", "two overlapping leaves", true, 0)
	second.queue_free()
	await _sync()
	_check_label("UNVERIFIED", "second leaf removed", true, 0)
	AROptic.press(_part, "mode", false)
	_check_label("", "mode changed to basic while aimed", true, 0)
	AROptic.press(_part, "mode", false)
	_check_label("", "mode changed to visible while aimed", true, 0)
	AROptic.press(_part, "mode", false)
	_check_label("UNVERIFIED", "scan re-enabled", true, 0)
	AROptic.press(_part, "power", false)
	_check_label("", "powered off", true, 0)
	AROptic.press(_part, "power", false)
	_check_label("", "boot cannot resume previous scan", true, 0)
	_part.ar_boot = 0
	_part.ar.mode = AROptic.SCAN
	_part.optic = 0.4
	_check_label("", "damaged scanner", true, 0)
	_part.optic = 1.0
	_part.battery = 0.0
	_check_label("", "dead battery", true, 0)
	_part = ItemStack.create(AROptic.SENTINEL)
	_part.ar.mode = AROptic.SCAN
	_check_label("", "forged Sentinel mode cannot grant a scan", true)
	await _end()

func test_spectre_material_gate() -> void:
	const Street := preload("res://scripts/world/badlands/street.gd")
	_begin()
	_part = ItemStack.create(AROptic.SPECTRE)
	AROptic.press(_part, "mode", false)
	var human := Scavenger.new()
	human.setup(null, {"pos":Vector3(0, 0, -12)}, "rifle_slr", 9)
	_root.add_child(human)
	human.set_physics_process(false)
	var door := _door(false)
	await _sync()
	_check_label("", "metal door blocks", true)
	door.queue_free()
	Street.body(_root, Vector3(0, 0, -5), 3, 0.075, 2.5, "wood")
	var screen: StaticBody3D = _root.get_child(-1)
	await _sync()
	_check_label("UNVERIFIED", "Badlands single-board barrier", true)
	screen.set_meta("reinforced", true)
	_check_label("", "reinforced barrier", true, 0)
	screen.remove_meta("reinforced")
	screen.add_to_group("terrain_ground")
	_check_label("", "terrain blocks even with a thin prefab tag", true, 0)
	screen.remove_from_group("terrain_ground")
	screen.set_meta("surface", "concrete")
	_check_label("", "structural material", true, 0)
	screen.set_meta("surface", "wood")
	screen.set_meta("thickness", 0.25)
	_check_label("", "thick material", true, 0)
	screen.remove_meta("thickness")
	_check_label("", "untagged thickness", true, 0)
	screen.set_meta("thickness", 0.075)
	screen.set_meta("pen_resist", 40.0)
	_check_label("", "high resistance", true, 0)
	screen.set_meta("pen_resist", 16.0)
	_check_label("UNVERIFIED", "panel passes again", true, 0)
	Street.body(_root, Vector3(0, 0, -7), 3, 0.6, 2.5)
	await _sync()
	_check_label("", "concrete behind a valid panel", true, 0)
	screen.queue_free()
	var thick: StaticBody3D = _root.get_child(-1)
	thick.set_meta("surface", "wood")
	thick.set_meta("pen_resist", 12)
	thick.set_meta("thickness", 0.05)
	await _sync()
	_check_label("", "actual thick geometry overrides thin tag", true, 0)
	thick.queue_free()
	Street.body(_root, Vector3(0, 0, -5), 3, 0.075, 2.5, "wood")
	screen = _root.get_child(-1)
	Zone.add_boxes(screen, [[Vector3(0, 1, -8), Vector3(2, 2, 0.04)]], Transform3D.IDENTITY)
	await _sync()
	_check_label("", "multi-panel collider cannot exclude its sibling volume", true, 0)
	screen.set_meta("ar_scan_panel", true)
	_check_label("", "even a tagged panel cannot bypass a sibling volume", true, 0)
	screen.get_child(-1).position.x += 3
	await _sync()
	_check_label("UNVERIFIED", "one isolated crossing on a shared collider", true, 0)
	screen.remove_meta("ar_scan_panel")
	screen.get_child(0).set_meta("ar_scan_material", "wood")
	_check_label("UNVERIFIED", "per-shape authorization on a shared collider", true, 0)
	_cam.position.z = -5
	await _sync()
	_check_label("", "eye embedded in a panel", true, 0)
	await _end()

func test_scan_range_and_uncertainty() -> void:
	_begin()
	_part = ItemStack.create(AROptic.SPECTRE)
	AROptic.press(_part, "mode", false)
	var drone := _machine(Vector3(0, 1, -33))
	_door()
	await _sync()
	_check_label("", "beyond the scan limit", true)
	drone.position.z = -30
	await _sync()
	_check_label("UNVERIFIED", "inside the scan limit", true)
	var hits := _read(true, 0)
	if not hits.is_empty():
		t.check(hits[0].depth < 5, "occlusion depth describes the door")
		var before: Vector2 = hits[0].center
		hits = _read(true, 0.2)
		t.check(not hits.is_empty() and hits[0].center != before, "uncertain return drifts")
	drone.hide()
	_check_label("", "scan loses hidden body immediately", true, 0)
	await _end()

func test_foreground_actor() -> void:
	_begin()
	var human := Scavenger.new()
	human.setup(null, {"pos":Vector3(0, 0, -7)}, "rifle_slr", 9)
	_root.add_child(human)
	human.set_physics_process(false)
	_machine(Vector3(0, 1, -14))
	await _sync()
	_check_label("HUMAN", "actor blocks a machine in the same line")
	await _end()

func test_sensor_requires_active_first_person_sight() -> void:
	Profile.new_profile()
	_begin()
	var player := Player.new()
	player.start_in_first_person = true
	player.setup(Profile.loadout, Profile.character)
	_root.add_child(player)
	player.set_physics_process(false)
	var weapon := player.weapons
	weapon.set_process(false)
	weapon.stack = ItemStack.create("rifle_slr")
	weapon.stack.parts.optic = _part
	player.camera.make_current()
	_machine(Vector3(0, 1.6, -10))
	await _sync()
	var seen := func() -> int: return _sensor.sample(player.camera, player, _window, _part, false, 0.001).size()
	weapon.aim_held = true
	weapon.ads_t = 0
	t.eq(seen.call(), 0, "hip fire")
	weapon.ads_t = 1
	t.eq(seen.call(), 1, "self hitboxes excluded")
	weapon.aim_held = false
	t.eq(seen.call(), 0, "ADS released before weapon lowers")
	weapon.aim_held = true
	player.ui_open = true
	t.eq(seen.call(), 0, "inventory hides sight")
	player.ui_open = false
	player.view.set_third_person(true)
	t.eq(seen.call(), 0, "third-person camera")
	player.camera.make_current()
	player.view.sights = 0.4
	t.eq(seen.call(), 0, "incomplete eye transition")
	player.view.sights = 1.0
	t.eq(seen.call(), 1, "through sight after handoff")
	weapon.stack.parts.erase("optic")
	t.eq(seen.call(), 0, "previous attachment invalidated immediately")
	await _end()

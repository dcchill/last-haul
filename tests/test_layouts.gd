extends RefCounted
## Audits every room in each zone scene: furniture stays in the room,
## nothing overlaps, loot can be reached on foot, and each kind of room holds the
## furniture that makes it that kind of room.

var t

## Pieces a room must contain to read as its recipe. Each entry is a list of
## alternatives, any one of which satisfies it.
const REQUIRED := {
	"living": [["sofa", "sofa_red"], ["tv_stand"]],
	"kitchen": [["fridge"], ["stove"], ["kitchen_counter"]],
	"kitchenette": [["fridge"], ["kitchen_counter"]],
	"bedroom": [["bed_double"], ["nightstand"], ["wardrobe"]],
	"kids": [["bed_single"], ["nightstand"]],
	"bath": [["toilet"], ["bathroom_cabinet"], ["bathtub"]],
	"powder": [["toilet"], ["bathroom_cabinet"]],
	"studio": [["bed_double"], ["sofa"], ["tv_stand"]],
	"office": [["desk"], ["chair"]],
	"exec": [["desk"], ["chair"]],
	"meeting": [["conference_table"]],
	"cubicles": [["cubicle"]],
	"break": [["fridge"], ["kitchen_counter"], ["dining_table"]],
	"restroom": [["toilet"], ["bathroom_sink"]],
	"ward": [["hospital_bed"], ["privacy_curtain"]],
	"icu": [["hospital_bed"], ["patient_monitor"]],
	"er": [["gurney"], ["med_cabinet"]],
	"nurse": [["nurse_station"]],
	"lab": [["lab_bench"]],
	"biolab": [["lab_bench"], ["decon_shower"]],
	"server": [["server_rack"]],
	"pharmacy_store": [["store_shelf"], ["checkout"]],
	"convenience": [["store_shelf"], ["checkout"]],
	"diner": [["diner_booth"], ["stove"]],
	"laundromat": [["washer"]],
	"cafeteria": [["dining_table"], ["stove"], ["display_case"]],
	"cells": [["cot"], ["toilet"], ["cell_bars"]],
	"armory": [["locker"], ["gun_safe"]],
	"dorm": [["bed_single", "cot"], ["locker"]],
	"warehouse": [["rack_pallet"], ["pallet_stack", "pallet"]],
	"dock": [["forklift"], ["pallet_stack", "pallet"]],
	"plant": [["generator", "transformer", "compressor_unit"]],
	"workshop": [["workbench", "scavenger_workbench"], ["tool_chest", "tool_trolley", "tool_box"]],
	"core": [["server_rack"]],
	"cooling": [["generator", "compressor_unit", "water_pump", "transformer"]],
	"nest": [["pallet_stack", "pallet", "barrel"]],
	"flooded": [["barrel"], ["pallet_stack", "pallet"]],
	"crawlway": [],
	"service": [["electrical_box", "switchgear_cab", "compressor_unit", "water_pump", "portable_generator"], ["pipe_section"]],
	"stairwell": [],
	"airlock": [],
}
## [zone id, rooms the audit must at least find].
const ZONES := [["perimeter", 300], ["everglades", 60], ["terminal", 15], ["eidolon", 8]]
## Chairs tuck under tables and drawers into cubicles; curtains, fixtures and things set on a surface overlap by design.
const MAY_OVERLAP := ["cubicle", "chair", "dining_chair", "privacy_curtain", "light_ceiling", "light_ceiling_off", "light_emergency"]
## A container this close to walkable floor can be searched.
const REACH := 1.8

func _footprint(kind: String, xf: Transform3D) -> Rect2:
	var a: AABB = xf * Props.entry(kind).mesh.get_aabb()
	return Rect2(a.position.x, a.position.z, a.size.x, a.size.z)

func test_every_room_layout() -> void:
	for zone: Array in ZONES:
		_audit_zone(zone[0], zone[1])

func _audit_zone(id: String, at_least: int) -> void:
	var z: Zone = Raid.make_zone(id)
	t.add_child(z)
	var problems := {}
	var rooms := 0
	for b: MapBuilding in z.find_children("*", "Node3D", true, false).filter(func(n): return n is MapBuilding):
		var pieces := []
		for n in b.find_children("*", "Node3D", true, false):
			if n is MapFurniture or n is MapContainer:
				pieces.append([n.kind, b.global_transform.affine_inverse() * n.global_transform, n])
		for n in b.find_children("*", "Node3D", true, false):
			if n is MapRoom:
				rooms += 1
				_audit(b, n, pieces, problems)
	var keys := problems.keys()
	keys.sort()
	for k in keys:
		print("  layout issue (%s): " % id, k, " x", problems[k])
		t.check(false, "%s layout: %s (%d)" % [id, k, problems[k]])
	t.check(rooms >= at_least, "%s rooms audited (%d)" % [id, rooms])
	z.free()

func _note(problems: Dictionary, what: String) -> void:
	problems[what] = int(problems.get(what, 0)) + 1

func _audit(b: MapBuilding, r: MapRoom, pieces: Array, problems: Dictionary) -> void:
	var inv := r.global_transform.affine_inverse() * b.global_transform
	var rect := r.rect()
	var kinds := []
	var own := []
	for p in pieces:
		var xf: Transform3D = inv * p[1]
		# Height is judged relative to the room's own floor, so underground rooms audit too.
		if xf.origin.y < 3.9 and xf.origin.y > -0.5 and rect.grow(0.05).has_point(Vector2(xf.origin.x, xf.origin.z)):
			kinds.append(p[0])
			if r.is_ancestor_of(p[2]) and xf.origin.y < 0.05 and not p[0] in MAY_OVERLAP and not Props.entry(p[0]).cols.is_empty() and not (p[2] is MapFurniture and not p[2].solid):
				own.append([p[0], _footprint(p[0], xf)])
	for i in own.size():
		if not rect.grow(0.05).encloses(own[i][1]):
			_note(problems, "%s: %s outside the room" % [r.recipe, own[i][0]])
		for j in range(i + 1, own.size()):
			if (own[i][1] as Rect2).grow(-0.03).intersects((own[j][1] as Rect2).grow(-0.03)):
				_note(problems, "%s: %s overlaps %s" % [r.recipe, own[i][0], own[j][0]])
	for need in REQUIRED.get(r.recipe, []):
		if not need.any(func(k): return k in kinds):
			_note(problems, "%s: missing %s" % [r.recipe, "/".join(need)])

func test_loot_is_reachable() -> void:
	for zone: Array in ZONES:
		await _reach_loot(zone[0])

func _reach_loot(id: String) -> void:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(1, [], id))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 120000:
		await t.get_tree().process_frame
	var map := r.get_world_3d().navigation_map
	while NavigationServer3D.map_get_closest_point(map, r.zone.player_spawn.origin).distance_to(r.zone.player_spawn.origin) > 2.0 and Time.get_ticks_msec() - start < 240000:
		await t.get_tree().physics_frame
	var far := 0
	for c: LootContainer in r.zone.containers:
		# Authored furniture, merged kit models and individual drawers all
		# expose an interaction volume. A parent need not own a single mesh.
		var shapes := c.find_children("*","CollisionShape3D",true,false)
		if shapes.is_empty():
			far += 1
			continue
		var trigger := shapes.front() as CollisionShape3D
		var box: AABB = trigger.global_transform * trigger.shape.get_debug_mesh().get_aabb()
		var p := NavigationServer3D.map_get_closest_point(map, Vector3(box.get_center().x, box.position.y, box.get_center().z))
		var q := p.clamp(box.position, box.end)
		if p.distance_to(q) > REACH:
			far += 1
			print("  loot out of reach: ", c.label, " at ", c.global_position, " (%.1f m)" % p.distance_to(q))
	t.eq(far, 0, "%s: every container is within reach of walkable floor" % id)
	r.queue_free()
	await t.get_tree().process_frame
	await t.get_tree().physics_frame

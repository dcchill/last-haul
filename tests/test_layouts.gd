extends RefCounted
## Audits every furnished room on the Outbreak Perimeter map: furniture stays in the
## room, nothing overlaps, doors stay connected, loot is reachable, windows stay
## clear, and each kind of room holds the furniture that makes it that kind of room.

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
}
## Booths sit against the glass on purpose. A low headboard or a sink counter under a
## window is normal in a small room.
const WINDOW_OK := ["diner_booth", "bed_double", "bed_single", "kitchen_counter", "checkout"]

func _make_raid() -> Raid:
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(1, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	return r

func test_every_room_layout() -> void:
	Profile.new_profile()
	var r: Raid = await _make_raid()
	var zone: ZonePerimeter = r.zone
	t.check(zone.interior_rooms.size() > 300, "rooms audited (%d)" % zone.interior_rooms.size())
	var by_recipe := {}
	var problems := {}
	for room in zone.interior_rooms:
		var f: Interiors = room
		by_recipe[f.recipe] = int(by_recipe.get(f.recipe, 0)) + 1
		_audit(f, problems)
	var keys := problems.keys()
	keys.sort()
	for k in keys:
		print("  layout issue: ", k, " x", problems[k])
		t.check(false, "layout: %s (%d rooms)" % [k, problems[k]])
	print("  rooms: ", zone.interior_rooms.size(), " recipes: ", by_recipe.size(), " containers: ", zone.containers.size())
	t.check(not by_recipe.has("apartment"), "no one-room placeholder apartments remain")
	r.queue_free()
	await t.get_tree().process_frame

func _note(problems: Dictionary, what: String) -> void:
	problems[what] = int(problems.get(what, 0)) + 1

func _audit(f: Interiors, problems: Dictionary) -> void:
	var solid := f.items.filter(func(i): return not i.ghost)
	for i in solid.size():
		var a: Rect2 = solid[i].rect
		if not f.rect.grow(0.03).encloses(a):
			_note(problems, "%s: %s outside the room" % [f.recipe, solid[i].kind])
		for j in range(i + 1, solid.size()):
			if a.grow(-0.03).intersects(solid[j].rect.grow(-0.03)):
				_note(problems, "%s: %s overlaps %s" % [f.recipe, solid[i].kind, solid[j].kind])
		if not solid[i].kind in WINDOW_OK and f._covers_window(solid[i].kind, a):
			_note(problems, "%s: %s covers a window" % [f.recipe, solid[i].kind])
	var flood := f._flood(f._grid)
	if flood.is_empty():
		_note(problems, "%s: doors cut off" % f.recipe)
	else:
		for it in f.items:
			if it.loot and not f._touches_reach(flood, it.rect):
				_note(problems, "%s: %s out of reach" % [f.recipe, it.kind])
	for need in REQUIRED.get(f.recipe, []):
		var found := false
		for it in f.items:
			if it.kind in need:
				found = true
				break
		if not found:
			_note(problems, "%s: missing %s" % [f.recipe, "/".join(need)])

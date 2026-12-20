extends RefCounted
## The plan installed by a raid must pass even when the GIS toolchain isn't installed.
const Stock := preload("res://scripts/world/environmental_loot.gd")
var t

func test_installed_storage_contract() -> void:
	var land: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/river_bend.json"))
	var homes := 0
	for group in ["buildings","blocks"]:
		for key: String in land[group]:
			if key in ["shade","custody"]:
				continue
			var p: Dictionary = land[group][key]
			t.check(Stock.valid_plan(p),key+" has physical storage")
			t.check(not p.containers.has("stores"),key+" has no duplicate allocation")
			if group=="blocks":
				t.check(p.has_all(["family","role","use","site","rooms","walls","paths","bays","stock"]),key+" has a building program")
				if p.family=="house":
					homes += 1
	t.check(homes>=102,"retained occupied dwellings")
	var plan: Dictionary = land.blocks.block_164.duplicate(true)
	var initial: Array = plan.searches.duplicate(true)
	plan.searches = [initial[0]]
	t.check(not Stock.valid_plan(plan),"reject one generic holder")
	plan.searches = initial.duplicate(true)
	plan.searches.append(initial[0])
	t.check(not Stock.valid_plan(plan),"reject duplicated fixture")
	plan.searches = initial.duplicate(true)
	plan.searches[0].role = "misc"
	t.check(not Stock.valid_plan(plan),"reject unknown room role")
	plan.searches = initial.duplicate(true)
	plan.furniture[int(initial[0].index)][0] = "duffel_bag"
	t.check(not Stock.valid_plan(plan),"reject portable replacement")
	t.eq(Stock.purpose("val_antibiotics"),"health","medical supplies go to health fixtures")
	t.eq(Stock.purpose("book_fieldcraft_1"),"personal","books belong in household storage")

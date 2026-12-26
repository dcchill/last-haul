extends RefCounted
## Recovery requests from the Ellis duty desk. Each issue can come home on
## a separate deployment. A FIELD OS copy alone cannot establish custody.
const FILE := "ellis_recoveries"
const Catalog := preload("res://scripts/world/badlands/dispatch_catalog.gd")
const CASES := Catalog.CASES

var _profile: Node

func _init(profile: Node) -> void:
	_profile = profile

static func _carried(profile: Node) -> Dictionary:
	var items := {}
	for stack: ItemStack in profile.loadout.all_stacks_flat():
		if stack.found_in_raid:
			items[stack.id] = true
	return items

## Called before settlement clears the found-in-raid flags on the survivor's
## actual loadout. No second save, trade, currency change or remote profile.
static func file_returns(profile: Node) -> void:
	var carried := _carried(profile)
	var filed: Dictionary = profile.flags.get(FILE, {})
	for task: Dictionary in CASES:
		var complete := true
		for id: String in task.items:
			if carried.has(id):
				filed[id] = true
			if not filed.has(id):
				complete = false
		if complete:
			profile.tablet.guide["Ellis AFB / " + task.title] = task.report
			if profile.tablet.tracked == task.id:
				profile.tablet.tracked = ""
	if not filed.is_empty():
		profile.flags[FILE] = filed

func visible_assignments() -> Array:
	var carried := _carried(_profile)
	var filed: Dictionary = _profile.flags.get(FILE, {})
	var result := []
	for task: Dictionary in CASES:
		var steps := []
		var location := ""
		var complete := true
		for id: String in task.items:
			var site: Array = task.items[id]
			var status := "Filed"
			if not filed.has(id):
				complete = false
				if carried.has(id):
					status = "Carry through extraction"
				else:
					status = site[0] + "  /  " + site[1]
					if location.is_empty():
						location = site[0]
			steps.append({"progress": ItemDB.display_name(id) + "  /  " + status})
		result.append({
			"id": task.id, "title": task.title, "source": "West JCC  /  Ellis duty desk",
			"location": location, "description": task.description,
			"state": "Filed" if complete else ("Extract" if location.is_empty() else "Open"),
			"objectives": steps, "actions": [] if complete else ["track"],
			"rewards": ["Field Guide  /  Ellis AFB  /  " + task.title]
		})
	return result

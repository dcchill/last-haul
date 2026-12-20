extends RefCounted
## Recovery requests from the Ellis duty desk. Each issue can come home on
## a separate deployment. A FIELD OS copy alone cannot establish custody.
const FILE := "ellis_recoveries"
const CASES := [
	{
		"id": "ellis_orders", "title": "The duty copy",
		"description": "General Harlow's staff needs the duty copy of the movement orders. Search the courier crate at headquarters and bring it through extraction.",
		"items": {"bl_west_orders": ["Ellis AFB", "Headquarters"]},
		"report": "The duty copy lists two separate movements for the day of the Ellis Incident. Medical transport was due at Haven. A second crew was assigned to pick up sealed equipment at the range."
	},
	{
		"id": "ellis_manifest", "title": "Seats on the last bus",
		"description": "Family services needs the Mercy Springs log and the Haven patient list. Check the driver's suitcase beside the bed at Mercy and the courier crate in the Haven ward. Extract the papers together or on separate trips.",
		"items": {
			"bl_ellis_records": ["Mercy Springs", "Cottage northwest of the crossroads"],
			"bl_haven_triage": ["Camp Haven", "Evacuation ward"]
		},
		"report": "The list at Mercy records passengers cleared to travel. The Haven roll records patients received. A checked name at Mercy alone cannot tell a family who made it out."
	},
	{
		"id": "ellis_custody", "title": "A break in custody",
		"description": "West wants the range recorder and its matching research file before Redline reaches them. Check the courier crates. The intake at Site 09 is restricted.",
		"items": {
			"bl_prototype": ["Proving Grounds", "Range control"],
			"bl_eidolon_data": ["Eidolon Site 09", "Intake"]
		},
		"report": "The range recorder and the Site 09 intake file carry the same dispatch number. The transport signature is missing. The desk has reopened the 2035 transfer inquiry."
	},
	{
		"id": "ellis_salvage", "title": "The third circuit",
		"description": "The repair crew needs three pieces to trace a buried power line. Search local stores and extract what you find. Stock changes between deployments.",
		"items": {
			"bl_sunfield_relay": ["Sunfield", "Inverter cabinet service area"],
			"bl_quarry_plans": ["Blackrock Quarry", "Crusher or tool crib"],
			"bl_aircraft_recorder": ["The Boneyard", "Stripping bay beside the aircraft"]
		},
		"report": "The last entry on the cargo recording gives the crew a time for the outage. The relay tag and the Blackrock survey put the range and Haven on one circuit. If the range lost power then, the ward did too."
	}
]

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

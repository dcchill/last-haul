@tool
extends RefCounted
## Data-only contract shared by the editor and the existing campaign settlement.
const DISPATCHES := "res://data/campaign/dispatches.json"
const FAMILIES := {
	"Dispatch": DISPATCHES,
	"Inquiry": "res://data/campaign/cases.json",
	"Ending": "res://data/campaign/finals.json",
	"Letter": "res://data/campaign/letters.json",
}
static var project_root := String(ProjectSettings.get_setting("quest_studio/project_root", ""))
static var CASE_DATA := read_json(FAMILIES.Inquiry)
static var ENDING_DATA := read_json(FAMILIES.Ending)
static var LETTER_DATA := read_json(FAMILIES.Letter)
const MAPS := {"everglades":"Blackwater Everglades", "badlands":"Badlands", "whiteout":"Whiteout", "woodlands":"Woodlands (exploration only)"}
const COMMANDS := ["East", "Central", "West"]
# The record identity must match the actual interaction station in the evidence register.
const SITES := {
	"visitor": ["everglades", "EDEN visitor center", "Central", "qw_tour_card"],
	"marina": ["everglades", "Marina", "East", "qw_boatbook"],
	"conservatory": ["everglades", "Conservatory", "East", "qw_census"],
	"headquarters": ["everglades", "EDEN headquarters", "East", "qw_seizure"],
	"bl_ellis": ["badlands", "Ellis AFB", "West", "qw_ellis_orders"],
	"bl_mercy": ["badlands", "Mercy Springs", "Central", "qw_mercy_driver"],
	"bl_sunfield": ["badlands", "Sunfield", "West", "qw_sunfield_trip"],
	"bl_boneyard": ["badlands", "The Boneyard", "West", "qw_boneyard_parts"],
	"bl_haven": ["badlands", "Camp Haven", "Central", "qw_haven_tags"],
	"cable": ["whiteout", "Cable office", "West", "qw_blankets"],
	"housing": ["whiteout", "Staff housing", "Central", "qw_wages"],
	"plant": ["whiteout", "Powerhouse", "West", "qw_pump"],
	"research": ["whiteout", "C02 research", "West", "qw_receipt"],
	"intake": ["woodlands", "Quarantine intake", "East", "qw_intake"],
	"mill": ["woodlands", "Sawmill", "East", "qw_filters"],
	"relay": ["woodlands", "Relay station", "East", "qw_limit"],
	"farm": ["woodlands", "Farm kitchen", "East", "qw_kitchen"],
	"school_desk": ["woodlands", "Elementary school office", "East", "qw_east_roster"],
	"school_aid": ["woodlands", "Elementary school aid desk", "East", "qw_east_stores"],
	"school_clinic": ["woodlands", "Elementary school clinic", "East", "qw_east_clinic"],
}
const Ellis := preload("res://scripts/world/badlands/dispatch_catalog.gd")
const ENEMIES := {"drifter":"Drifter", "stalker":"Stalker", "brute":"Brute", "scavenger":"Scavenger", "redline":"Redline operative"}

# Each card corresponds to a field consumed by Orders at the existing return boundary.
const CARDS := {
	"site": ["Inspect field station", "Verified interaction at an existing field record desk."],
	"second": ["Inspect another station", "Both stations on the same raid, in any order."],
	"kill": ["Eliminate enemy", "Player-attributed deaths on the successful return."],
	"proof": ["Recover item", "Keep the required quantity recovered on this trip."],
	"item": ["Hand in supplies", "Surrender carried loose supplies on successful return."],
	"quiet": ["Fire no shots", "Verified personal shot count must be zero."],
	"vehicle": ["Return a vehicle", "The vehicle must be registered in the garage on return."],
	"extract": ["Extract safely", "All requirements settle together on successful extraction."],
	"fee": ["Scrip", "Paid by the campaign return transaction."],
	"xp_skill": ["Skill experience", "Granted by the character progression service."],
	"reward_item": ["Stash delivery", "Requires sufficient stash capacity at settlement."],
}

## The desktop app sets a source project root in its own project settings.
## All raw game data continues to resolve against the selected Last Haul checkout.
static func source_path(path: String) -> String:
	if project_root != "" and path.begins_with("res://"):
		return project_root.path_join(path.trim_prefix("res://"))
	return path

static func family_paths() -> Dictionary:
	var paths := {}
	for family in FAMILIES:
		paths[family] = source_path(FAMILIES[family])
	return paths

static func read_json(path: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(source_path(path)))
	if parsed is Dictionary:
		return parsed
	push_error("Invalid campaign catalogue: " + path)
	return {}

static func evidence() -> Dictionary:
	var out := {}
	var rows = JSON.parse_string(FileAccess.get_file_as_string(source_path("res://data/lore/evidence.json")))
	if rows is Array:
		for row in rows:
			out[row.id] = row
	return out

static func items() -> Dictionary:
	var out := {}
	for file in ["items", "armory", "whiteout_items", "badlands_items", "attachments"]:
		out.merge(read_json("res://data/%s.json" % file).get("items", {}))
	return out

static func skills() -> Dictionary:
	return read_json("res://data/progression/skills.json").get("skills", {})

static func spec(job: Dictionary) -> Array:
	if job.get("studio", false):
		return [job.get("zone",""), MAPS.get(job.get("zone",""), "Unknown region"), job.get("command",""), ""]
	return SITES.get(job.get("site",""), ["", "", "", ""])

static func fresh(title := "New dispatch") -> Dictionary:
	return {"studio":true, "title":title, "brief":"", "reply":"", "zone":"everglades",
		"command":"East", "site":"", "fee":100, "repeatable":false, "requires_all":[], "requires_any":[]}

static func is_protected(id: String, definition: Dictionary) -> bool:
	if "wildlife" in definition.get("tags",[]):
		return true
	for task in Ellis.CASES:
		if task.items.has(id):
			return true
	return false

static func positive(value: Variant, limit: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value == int(value) and value > 0 and value <= limit

static func job_errors(id: String, job: Dictionary, all_jobs: Dictionary, item_defs: Dictionary, skill_defs: Dictionary, records: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if id.is_empty() or not id.is_valid_identifier():
		errors.append("ID must be a stable identifier.")
	for field in ["title", "brief", "reply"]:
		if not job.get(field) is String or job[field].strip_edges().is_empty():
			errors.append("%s is required." % field.capitalize())
	var region: Array = spec(job)
	if not MAPS.has(region[0]) or region[2] not in COMMANDS:
		errors.append("Select an active map and dispatch office.")
	if region[0] == "woodlands":
		errors.append("Woodlands currently has no extraction points. Choose a playable return region.")
	var first = job.get("site","")
	if job.has("case_gate"):
		var cases := CASE_DATA
		if not cases.has(job.case_gate) or not cases[job.case_gate].choices.any(func(choice): return choice[0] == job.get("case_choice","")):
			errors.append("Select a real inquiry outcome.")
	if job.has("ending_gate") and not ENDING_DATA.has(job.ending_gate):
		errors.append("Select a registered ending.")
	var required_records = job.get("record_gates",[])
	if not required_records is Array:
		errors.append("Required records must be a list.")
	else:
		for record in required_records:
			if not records.has(record):
				errors.append("Unknown required record: " + str(record))
	if not job.get("studio",false) and first == "":
		errors.append("A legacy dispatch requires its field station.")
	for site in [first, job.get("second","")]:
		if site == "":
			continue
		var loc: Array = SITES.get(site, [])
		if loc.is_empty() or loc[0] != region[0] or records.get(loc[3],{}).get("site") != site or records.get(loc[3],{}).get("zone") != region[0]:
			errors.append("Field station %s has no verified record on this map." % site)
	if job.has("second") and (first == "" or first == job.second or job.second == ""):
		errors.append("Choose two distinct field stations.")
	for field in ["item", "proof", "reward_item"]:
		if job.has(field) and not item_defs.has(job[field]):
			errors.append("%s references an unavailable item." % field.capitalize())
	for pair in [["item","count"], ["proof","proof_count"], ["kill","kill_count"], ["reward_item","reward_count"], ["xp_skill","xp_amount"]]:
		if job.has(pair[0]) and not positive(job.get(pair[1],1), 1000):
			errors.append("%s must have a positive whole amount (up to 1000)." % pair[0].capitalize())
		if job.has(pair[1]) and not job.has(pair[0]):
			errors.append("%s has no target." % pair[1].capitalize())
	for field in ["item","reward_item"]:
		if job.has(field) and is_protected(job[field],item_defs.get(job[field],{})):
			errors.append("Story records and tagged wildlife specimens require their original custody handler. Use Recover item to retain them.")
	if job.has("item") and (item_defs.get(job.item,{}).has("container") or item_defs.get(job.item,{}).has("weapon")):
		errors.append("Generic hand-in accepts loose supplies, not assembled weapons or containers that may hold other items.")
	if job.has("item_fir") and not job.has("item"):
		errors.append("Found-on-this-trip condition requires a supply target.")
	if job.has("reward_item") and int(job.get("reward_count",1)) > int(item_defs.get(job.reward_item,{}).get("stack",1)):
		errors.append("Stash delivery must fit in a single item stack.")
	if job.has("kill") and not ENEMIES.has(job.kill):
		errors.append("Choose a registered enemy type.")
	if job.has("xp_skill") and not skill_defs.has(job.xp_skill):
		errors.append("Select a registered skill.")
	if not positive(job.get("fee"),400):
		errors.append("Scrip fee must be 1–400 (existing dispatch economy).")
	for field in ["requires_all", "requires_any"]:
		var refs = job.get(field,[])
		if not refs is Array:
			errors.append("%s must be a list." % field)
			continue
		for ref in refs:
			if ref == id or not all_jobs.has(ref):
				errors.append("%s has a self-link or missing dispatch: %s." % [field,ref])
			elif all_jobs[ref].get("archived",false):
				errors.append("Prerequisite is archived: "+str(ref))
	return errors

## Structural availability, allowing an ANY cycle when an independent route
## can actually break it. Dynamic knowledge and reputation gates are analyzed separately.
static func cycle_errors(jobs: Dictionary) -> Array[String]:
	var reachable := {}
	var remaining := jobs.keys()
	var advanced := true
	while advanced and not remaining.is_empty():
		advanced = false
		for id in remaining.duplicate():
			var entry: Dictionary = jobs[id]
			var all = entry.get("requires_all",[])
			var any = entry.get("requires_any",[])
			if all is Array and any is Array and all.all(func(ref): return reachable.has(ref)) and (any.is_empty() or any.any(func(ref): return reachable.has(ref))):
				reachable[id] = true
				remaining.erase(id)
				advanced = true
	var errors: Array[String] = []
	for id in remaining:
		errors.append("Unreachable prerequisite at "+id)
	return errors

static func validate(data: Dictionary, item_defs: Dictionary, skill_defs: Dictionary, records: Dictionary) -> Array:
	var issues := []
	for type in FAMILIES:
		if not data.get(type) is Dictionary or data[type].is_empty():
			issues.append([type,"","Missing or empty canonical catalogue."])
	if not issues.is_empty():
		return issues
	for id in data.Dispatch:
		for error in job_errors(id,data.Dispatch[id],data.Dispatch,item_defs,skill_defs,records):
			issues.append(["Dispatch",id,error])
	for error in cycle_errors(data.Dispatch):
		issues.append(["Dispatch",error.trim_prefix("Unreachable prerequisite at "),error])
	for type in ["Inquiry","Letter"]:
		for id in data[type]:
			var entry: Dictionary = data[type][id]
			for field in (["title","lead","finding"] if type == "Inquiry" else ["title","to","body","reply"]):
				if not entry.get(field) is String or entry[field].strip_edges().is_empty():
					issues.append([type,id,field.capitalize()+" is required."])
			for record in entry.get("records",[]):
				if not records.has(record):
					issues.append([type,id,"Missing evidence record "+record])
			for site in entry.get("sites",[]):
				if not SITES.has(site):
					issues.append([type,id,"Missing site "+site])
	for id in data.Ending:
		var entry: Dictionary = data.Ending[id]
		for field in ["title","brief","after"]:
			if not entry.get(field) is String or entry[field].strip_edges().is_empty():
				issues.append(["Ending",id,field.capitalize()+" is required."])
		var legs: Array = entry.get("jobs",[])
		if legs.size() != 2 or not legs.all(func(key): return data.Dispatch.has(key)):
			issues.append(["Ending",id,"Two registered return legs required."])
		elif spec(data.Dispatch[legs[0]])[0] == spec(data.Dispatch[legs[1]])[0]:
			issues.append(["Ending",id,"Ending legs must use different maps."])
	return issues

static func summary(job: Dictionary, items_by_id: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for site in [job.get("site",""),job.get("second","")]:
		if site != "":
			lines.append("Inspect "+SITES.get(site,["",site])[1])
	for field in ["kill","proof","item"]:
		if not job.has(field):
			continue
		match field:
			"kill": lines.append("Personally eliminate %d × %s" % [int(job.get("kill_count",1)),ENEMIES.get(job.kill,"Choose target")])
			"proof": lines.append("Recover and retain %d × %s found on this trip" % [int(job.get("proof_count",1)),items_by_id.get(job.proof,{}).get("name","Choose item")])
			"item": lines.append("Surrender %d × %s (%s)" % [int(job.get("count",1)),items_by_id.get(job.item,{}).get("name","Choose supply"),"found this trip" if job.get("item_fir",false) else "any source"])
	if job.get("quiet",false): lines.append("Fire no shots")
	if job.get("vehicle",false): lines.append("Return a registered vehicle")
	lines.append("Extract safely from "+String(MAPS.get(spec(job)[0],"Choose region")))
	return lines

static func unlocked(job: Dictionary, completed: Dictionary, decisions: Dictionary = {}, ending := "", known_records: Array = []) -> bool:
	var all: Array = job.get("requires_all",[])
	var any: Array = job.get("requires_any",[])
	return all.all(func(id): return completed.has(id)) and (any.is_empty() or any.any(func(id): return completed.has(id))) and (
		not job.has("case_gate") or decisions.get(job.case_gate,"") == job.get("case_choice","")) and (
		not job.has("ending_gate") or ending == job.ending_gate) and job.get("record_gates",[]).all(func(id): return id in known_records)

## Pure evaluator used by both simulator and actual return transaction. Facts are
## constructed from authoritative raid results, live inventory and garage state.
static func blockers(job: Dictionary, facts: Dictionary, check_custody := true) -> Array[String]:
	var missing: Array[String] = []
	if facts.get("outcome") != "extracted":
		missing.append("Extract safely.")
	if facts.get("zone") != spec(job)[0]:
		missing.append("Return from the required region.")
	for site in [job.get("site",""),job.get("second","")]:
		if site != "" and site not in facts.get("desks",[]):
			missing.append("Inspect " + SITES.get(site,["",site])[1] + ".")
	if job.get("quiet",false) and facts.get("shots",-1) != 0:
		missing.append("Fire no shots.")
	if job.get("vehicle",false) and not facts.get("vehicle",false):
		missing.append("Return a vehicle to the garage.")
	if job.has("kill") and int(facts.get("kills",{}).get(job.kill,0)) < int(job.get("kill_count",1)):
		missing.append("Eliminate the required enemy count.")
	if not check_custody:
		return missing
	if job.has("proof") and int(facts.get("proof",0)) < int(job.get("proof_count",1)):
		missing.append("Recover the required items on this trip.")
	if job.has("item") and int(facts.get("supplies",0)) < int(job.get("count",1)):
		missing.append("Carry the required supplies for surrender.")
	if job.has("reward_item") and not facts.get("reward_space",false):
		missing.append("Make room in the stash for the delivery.")
	return missing

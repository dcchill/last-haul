extends RefCounted
## Descriptive facts travel in the owner's serialized instance. No stash of
## former items, rewards, economy modifiers, replica entities or inventory IDs.

const LIMIT := 4
const COUNTERS := ["extracts", "services", "changes", "damage"]
const SOURCES := {
	"issue":"Settlement issue", "vendor":"Bought at the counter",
	"relay":"DeCay delivery", "hangar":"Hangar purchase",
}
const ACTIONS := {
	"fit":"Parts changed", "overhaul":"Garage overhaul", "repair":"Repaired",
	"replacement":"Part replaced", "install":"Part fitted", "remove":"Part removed",
	"refit":"Loadout changed", "paint":"Repainted", "hit":"Damage sustained",
	"battery":"Battery replaced", "clean":"Cleaned", "desiccant":"Dried",
	"lube_cold":"Cold lube applied", "lube_general":"Lubricated",
	"optic_repair":"Optic repaired", "recharge":"Optic recharged", "abandoned":"Left in the field",
	"recovery":"Recovered after abandonment",
}
const COMPONENT_WORK := {
	"replacement":"replaced", "install":"fitted", "repair":"repaired",
	"remove":"removed", "hit":"damaged",
}

## Recent work references catalog IDs. Never accept a seller's free text in
## a service history. Only display names from local, recognized definitions.
static func action_text(code: String) -> String:
	if ACTIONS.has(code):
		return ACTIONS[code]
	if code.length() > 64 or code.count("/") != 1:
		return ""
	var verb := code.get_slice("/", 0)
	var id := code.get_slice("/", 1)
	if verb in ["fitted", "removed"] and ItemDB.get_def(id).has("part"):
		return "%s %s" % [ItemDB.display_name(id), verb]
	if COMPONENT_WORK.has(verb):
		var part := VehicleDB.part(id)
		if not part.is_empty():
			return "%s %s" % [String(part.name).capitalize(), COMPONENT_WORK[verb]]
	return ""

static func tracks(def: Dictionary) -> bool:
	if int(def.get("stack", 1)) != 1:
		return false
	# Covers distinctive finds such as the Collector's tags and encrypted
	# radio, as well as the numbered access keys and MedTac archive.
	if def.get("category") in ["valuable", "electronics"] and def.get("rarity") in ["rare", "epic", "experimental"]:
		return true
	return def.has("weapon") or def.has("armor") or def.get("part", {}).get("slot", "") in ["optic", "barrel", "sensor"]

static func valid(log) -> bool:
	if not log is Dictionary or log.size() > 7:
		return false
	for key in log:
		var value = log[key]
		if key in COUNTERS:
			if not (value is int or value is float) or not is_finite(value) or value < 0 or value > 9999999 or value != int(value):
				return false
		elif key == "source" or key == "last":
			if not value is String or not (value in Raid.ZONE_STATES or (key == "source" and value in SOURCES)):
				return false
		elif key == "work":
			if not value is Array or value.size() > LIMIT:
				return false
			for code in value:
				if not code is String or action_text(code).is_empty():
					return false
		else:
			return false
	return true

static func restore(log) -> Dictionary:
	if not valid(log):
		return {}
	var result: Dictionary = log.duplicate(true)
	# JSON reads all numbers as floats. Keep counts integral through
	# subsequent manifest validation and escrow round trips.
	for key in COUNTERS:
		if result.has(key):
			result[key] = int(result[key])
	return result

static func record(log: Dictionary, counter: String, action: String = "") -> void:
	if counter in COUNTERS:
		log[counter] = mini(9999999, int(log.get(counter, 0)) + 1)
	if not action_text(action).is_empty():
		var work: Array = log.get_or_add("work", [])
		work.push_front(action)
		if work.size() > LIMIT:
			work.pop_back()

static func identify(s: ItemStack) -> void:
	if s.market_id.is_empty():
		s.market_id = Coop.random_id()

static func received(s: ItemStack, source: String) -> void:
	if tracks(s.def()) and source in SOURCES:
		identify(s)
		s.service.get_or_add("source", source)

static func work_on(s: ItemStack, counter: String, action: String) -> void:
	if tracks(s.def()):
		identify(s)
		record(s.service, counter, action)

static func returned(log: Dictionary, result: Dictionary, found: bool) -> void:
	record(log, "extracts")
	var zone: String = result.get("conditions", {}).get("zone", "")
	if zone in Raid.ZONE_STATES:
		log["last"] = zone
		if found:
			log.get_or_add("source", zone)

## The profile and co-op commit journal own exactly-once settlement. Visit
## each carried object once, including fitted optics and barrels.
static func extracted(loadout: Loadout, result: Dictionary) -> void:
	if result.get("outcome") != "extracted":
		return
	for stack: ItemStack in loadout.all_stacks_flat():
		if tracks(stack.def()):
			identify(stack)
			returned(stack.service, result, stack.found_in_raid)
		for part: ItemStack in stack.parts.values():
			if tracks(part.def()):
				identify(part)
				returned(part.service, result, part.found_in_raid)

static func summary(log: Dictionary, detail := false) -> String:
	if log.is_empty() or not valid(log):
		return "No service record"
	var where := "Origin unknown"
	var source: String = log.get("source", "")
	if SOURCES.has(source):
		where = SOURCES[source]
	elif source in Raid.ZONE_STATES:
		where = "Recovered in " + Raid.zone_short_name(source)
	var lines := [where]
	var totals := PackedStringArray()
	for key in COUNTERS:
		if log.has(key):
			var label: String = {"extracts":"Returns", "changes":"Refits", "services":"Service jobs", "damage":"Damage reports"}[key]
			totals.append("%s %d" % [label, log[key]])
	if not totals.is_empty():
		lines.append("  ·  ".join(totals))
	if detail:
		if log.has("last") and log.last != source:
			lines.append("Last return from " + Raid.zone_short_name(log.last))
		var actions := PackedStringArray()
		for code in log.get("work", []):
			actions.append(action_text(code))
		if not actions.is_empty():
			lines.append("  /  ".join(actions))
	return "\n".join(lines)

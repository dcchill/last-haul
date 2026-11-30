class_name TraitDB
extends RefCounted
## Trait definitions and point-economy rules, from data/progression/traits.json.
##
## A trait is selectable when it is not "pending" (its supporting system exists) and its
## "phase" is wired. Pending traits stay in the data so the creator can show them greyed out
## with the reason, but nothing can select, randomize or load them.

const PATH := "res://data/progression/traits.json"
const DEFAULT_PHASE := 5
## Body regions the Old Injury choice offers.
const REGIONS := ["leg_l", "leg_r", "arm_l", "arm_r", "shoulder_l", "shoulder_r", "torso"]
const KNOWLEDGE := ["medtac", "medical", "mechanical", "electrical", "security", "locks", "tracking", "biology"]

static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = SkillDB.read(PATH, "TraitDB")
		for e in validate():
			push_warning("TraitDB: " + e)
	return _data

## Replaces the loaded definitions (tests). Pass {} to reload from disk.
static func override(d: Dictionary) -> void:
	_data = d.duplicate(true)

static func all() -> Dictionary:
	return data().get("traits", {})

static func ids() -> Array:
	return all().keys()

static func has(id: String) -> bool:
	return all().has(id)

static func entry(id: String) -> Dictionary:
	return all().get(id, {})

static func trait_name(id: String) -> String:
	return String(entry(id).get("name", id))

## Negative: points spent. Positive: points refunded.
static func cost(id: String) -> int:
	return int(entry(id).get("cost", 0))

static func is_drawback(id: String) -> bool:
	return cost(id) > 0

static func is_pending(id: String) -> bool:
	return entry(id).has("pending")

static func is_selectable(id: String) -> bool:
	return has(id) and not is_pending(id) and int(entry(id).get("phase", DEFAULT_PHASE)) <= int(data().get("wired_phase", 0))

static func selectable() -> Array:
	return ids().filter(is_selectable)

static func pending_ids() -> Array:
	return ids().filter(is_pending)

static func categories() -> Array:
	return data().get("categories", [])

static func in_category(cat: String) -> Array:
	return ids().filter(func(id): return entry(id).get("category", "") == cat)

static func points() -> int:
	return int(data().get("points", 0))

static func max_drawbacks() -> int:
	return int(data().get("max_drawbacks", 99))

static func refund_cap() -> int:
	return int(data().get("refund_cap", 99))

## Everything a trait does, as [{text, good}] for the UI.
static func describe(id: String) -> Array:
	var d := entry(id)
	var out := SkillEffects.describe(d.get("effects", {}), String(d.get("when", "")))
	for s in d.get("xp", {}):
		out.append({"text": "Starts with %d %s XP" % [int(d.xp[s]), SkillDB.skill_name(s)], "good": true})
	for k in d.get("infection", {}):
		var names := {"severity": "Starting HELIX level", "activity": "Starting HELIX activity", "potential": "Starting adaptation potential"}
		out.append({"text": "%s %+d%%" % [names.get(k, k), int(d.infection[k])], "good": k == "potential"})
	if d.has("injury_floor"):
		out.append({"text": "Injury that never heals below %d%%" % int(float(d.injury_floor) * 100.0), "good": false})
	return out

static func validate() -> Array:
	var errs := []
	var traits: Dictionary = _data.get("traits", {})
	var cats: Array = _data.get("categories", []).map(func(c): return c.id)
	for id in traits:
		var d: Dictionary = traits[id]
		for k in ["name", "category", "cost", "desc"]:
			if not d.has(k):
				errs.append("%s: missing '%s'" % [id, k])
		if d.get("category", "") not in cats:
			errs.append("%s: unknown category" % id)
		for k in d.get("effects", {}):
			if not SkillEffects.is_known(k):
				errs.append("%s: unknown effect '%s'" % [id, k])
		if d.has("when") and not SkillEffects.CONDITIONS.has(d.when):
			errs.append("%s: unknown condition '%s'" % [id, d.when])
		for s in d.get("xp", {}):
			if not SkillDB.has(s):
				errs.append("%s: unknown skill '%s'" % [id, s])
		for x in d.get("excludes", []):
			if not traits.has(x):
				errs.append("%s excludes unknown trait '%s'" % [id, x])
			elif id not in traits[x].get("excludes", []):
				errs.append("%s excludes %s, but not the other way round" % [id, x])
		for r in d.get("requires", []):
			if not traits.has(r):
				errs.append("%s requires unknown trait '%s'" % [id, r])
		for k in d.get("knows", []):
			if k not in KNOWLEDGE:
				errs.append("%s: unknown knowledge '%s'" % [id, k])
		var does: bool = not d.get("effects", {}).is_empty() or not d.get("xp", {}).is_empty() or not d.get("knows", []).is_empty() \
			or d.has("infection") or d.has("injury_floor")
		if not d.has("pending") and not does:
			errs.append("%s: selectable but does nothing" % id)
		if d.has("pending") and does:
			errs.append("%s: pending but defines an effect" % id)
	return errs

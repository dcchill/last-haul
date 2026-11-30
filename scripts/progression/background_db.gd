class_name BackgroundDB
extends RefCounted
## Previous occupations, from data/progression/backgrounds.json. A background gives starting
## skill experience and knowledge. It never locks a skill, trait or perk.

const PATH := "res://data/progression/backgrounds.json"

static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = SkillDB.read(PATH, "BackgroundDB")
		for e in validate():
			push_warning("BackgroundDB: " + e)
	return _data

## Replaces the loaded definitions (tests). Pass {} to reload from disk.
static func override(d: Dictionary) -> void:
	_data = d.duplicate(true)

static func all() -> Dictionary:
	return data().get("backgrounds", {})

static func ids() -> Array:
	return all().keys()

static func has(id: String) -> bool:
	return all().has(id)

static func entry(id: String) -> Dictionary:
	return all().get(id, {})

static func background_name(id: String) -> String:
	return String(entry(id).get("name", "Unrecorded"))

## Traits that fit this occupation. A suggestion for the creator and random builds only.
static func suits(id: String) -> Array:
	return entry(id).get("suits", [])

static func validate() -> Array:
	var errs := []
	var bgs: Dictionary = _data.get("backgrounds", {})
	for id in bgs:
		var d: Dictionary = bgs[id]
		for k in ["name", "xp", "desc", "bio"]:
			if not d.has(k):
				errs.append("%s: missing '%s'" % [id, k])
		for s in d.get("xp", {}):
			if not SkillDB.has(s):
				errs.append("%s: unknown skill '%s'" % [id, s])
		for tid in d.get("suits", []):
			if not TraitDB.has(tid):
				errs.append("%s suits unknown trait '%s'" % [id, tid])
		for k in d.get("knows", []):
			if k not in TraitDB.KNOWLEDGE:
				errs.append("%s: unknown knowledge '%s'" % [id, k])
	return errs

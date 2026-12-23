class_name PerkDB
extends RefCounted
## Perk definitions, from data/progression/perks.json. Two shapes of skill exist:
## - paired: perks carry a "milestone" and each milestone offers those perks, one choice.
## - ranked: perks have no milestone. Each milestone takes a new perk or raises an owned one
##   to rank II. The "capstone" perk is only offered at the last milestone.

const PATH := "res://data/progression/perks.json"
const MAX_RANK := 2
## What "Specialist" can be chosen for, and the calibers each family covers.
const FAMILIES := {
	"pistol": {"name": "Handguns", "weapons": ["pistol_p9"]},
	"smg": {"name": "Submachine guns", "weapons": ["smg_hornet", "smg_vektor_m45"]},
	"shotgun": {"name": "Shotguns", "weapons": ["shotgun_farmhand"]},
	"rifle": {"name": "Rifles", "weapons": ["rifle_ak47", "rifle_ak105", "rifle_aks74u", "rifle_rem700", "rifle_slr", "rifle_meridian", "rifle_mcx", "rifle_m16_service", "rifle_parallax"]},
}

static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = SkillDB.read(PATH, "PerkDB")
		for e in validate():
			push_warning("PerkDB: " + e)
	return _data

## Replaces the loaded definitions (tests). Pass {} to reload from disk.
static func override(d: Dictionary) -> void:
	_data = d.duplicate(true)

static func all() -> Dictionary:
	return data().get("perks", {})

static func ids() -> Array:
	return all().keys()

static func has(id: String) -> bool:
	return all().has(id)

static func entry(id: String) -> Dictionary:
	return all().get(id, {})

static func perk_name(id: String) -> String:
	return String(entry(id).get("name", id))

static func of_skill(skill_id: String) -> Array:
	return ids().filter(func(id): return entry(id).get("skill", "") == skill_id)

static func is_paired(skill_id: String) -> bool:
	return of_skill(skill_id).any(func(id): return entry(id).has("milestone"))

static func max_rank(id: String) -> int:
	return MAX_RANK if entry(id).has("rank2") else 1

static func effects(id: String, rank: int) -> Dictionary:
	if rank <= 0:
		return {}
	var d := entry(id)
	return d.get("rank2", d.get("effects", {})) if rank >= 2 else d.get("effects", {})

static func family_of(weapon_id: String) -> String:
	for f in FAMILIES:
		if weapon_id in FAMILIES[f].weapons:
			return f
	return ""

static func validate() -> Array:
	var errs := []
	var perks: Dictionary = _data.get("perks", {})
	for id in perks:
		var d: Dictionary = perks[id]
		for k in ["name", "skill", "desc", "effects"]:
			if not d.has(k):
				errs.append("%s: missing '%s'" % [id, k])
		if not SkillDB.has(d.get("skill", "")):
			errs.append("%s: unknown skill" % id)
		for block in [d.get("effects", {}), d.get("rank2", {})]:
			for k in block:
				if not SkillEffects.is_known(k):
					errs.append("%s: unknown effect '%s'" % [id, k])
		if d.get("effects", {}).is_empty():
			errs.append("%s: does nothing" % id)
		if d.has("when") and not SkillEffects.CONDITIONS.has(d.when):
			errs.append("%s: unknown condition '%s'" % [id, d.when])
		if d.has("milestone") and int(d.milestone) not in SkillDB.milestones():
			errs.append("%s: milestone %d does not exist" % [id, int(d.milestone)])
	return errs

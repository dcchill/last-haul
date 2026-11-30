class_name PerkManager
extends RefCounted
## Perk ownership and choice rules. State is {skill: {"2": perk, "4": perk, ...}}: one perk per
## reached milestone. A perk's rank is how many of the skill's milestones name it. Choices are
## permanent. Pure functions over that dictionary and the skills dictionary.

static func rank(slots: Dictionary, id: String) -> int:
	var n := 0
	for m in slots.get(PerkDB.entry(id).get("skill", ""), {}).values():
		if m == id:
			n += 1
	return mini(n, PerkDB.max_rank(id))

static func owned(slots: Dictionary) -> Array:
	var out := []
	for s in slots:
		for m in slots[s]:
			if slots[s][m] not in out:
				out.append(slots[s][m])
	return out

## Milestones reached with no perk chosen yet, lowest first.
static func open_milestones(slots: Dictionary, skills: Dictionary, skill_id: String) -> Array:
	var taken: Dictionary = slots.get(skill_id, {})
	return SkillProgression.milestones_reached(skills, skill_id).filter(func(m): return not taken.has(str(m)))

static func open_count(slots: Dictionary, skills: Dictionary) -> int:
	var n := 0
	for s in SkillDB.ids():
		n += open_milestones(slots, skills, s).size()
	return n

## Perks that may fill a milestone, given what the skill already has.
static func options(slots: Dictionary, skill_id: String, milestone: int) -> Array:
	var paired := PerkDB.is_paired(skill_id)
	var last: int = SkillDB.milestones().back()
	# With nothing left to deepen, the alternative to the capstone is a new perk, so the last
	# milestone is always a choice.
	var deepen := PerkDB.of_skill(skill_id).any(func(id): return rank(slots, id) > 0 and rank(slots, id) < PerkDB.max_rank(id))
	return PerkDB.of_skill(skill_id).filter(func(id):
		var d := PerkDB.entry(id)
		if paired:
			return int(d.get("milestone", 0)) == milestone
		if d.get("capstone", false):
			return milestone == last and rank(slots, id) == 0
		# At the last milestone the alternative to the capstone is deepening something owned.
		if milestone == last and deepen and rank(slots, id) == 0:
			return false
		return rank(slots, id) < PerkDB.max_rank(id))

## Why a perk can't be taken at a milestone. Empty means it can.
static func blocker(slots: Dictionary, skills: Dictionary, skill_id: String, milestone: int, id: String, param := "") -> String:
	if not PerkDB.has(id) or PerkDB.entry(id).get("skill", "") != skill_id:
		return "Unknown perk."
	if milestone not in SkillDB.milestones() or SkillProgression.level(skills, skill_id) < milestone:
		return "Needs %s %d." % [SkillDB.skill_name(skill_id), milestone]
	if slots.get(skill_id, {}).has(str(milestone)):
		return "Already chosen."
	if id not in options(slots, skill_id, milestone):
		return "Not offered at this level."
	if PerkDB.entry(id).get("choice", "") == "family" and not PerkDB.FAMILIES.has(param):
		return "Choose a firearm family first."
	return ""

## Fills a milestone. Returns "" on success.
static func choose(slots: Dictionary, params: Dictionary, skills: Dictionary, skill_id: String, milestone: int, id: String, param := "") -> String:
	var why := blocker(slots, skills, skill_id, milestone, id, param)
	if why != "":
		return why
	if not slots.has(skill_id):
		slots[skill_id] = {}
	slots[skill_id][str(milestone)] = id
	if param != "":
		params[id] = param
	return ""

## Usable slots from saved data: replays each choice in order and drops any that isn't legal,
## such as an unknown perk or one above the skill's level.
static func sanitize(saved: Variant, saved_params: Variant, skills: Dictionary) -> Dictionary:
	var out := {"slots": {}, "params": {}}
	if not saved is Dictionary:
		return out
	for s in SkillDB.ids():
		if not saved.get(s) is Dictionary:
			continue
		for m in SkillDB.milestones():
			var id := SkillProgression.text(saved[s].get(str(m)))
			var param := SkillProgression.text(saved_params.get(id)) if saved_params is Dictionary else ""
			if id != "":
				choose(out.slots, out.params, skills, s, m, id, param if PerkDB.entry(id).has("choice") else "")
	return out

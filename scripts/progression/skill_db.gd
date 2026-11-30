class_name SkillDB
extends RefCounted
## Skill definitions, the XP curve, XP events and learning volumes, from
## data/progression/skills.json. validate() reports anything gameplay can't use.

const PATH := "res://data/progression/skills.json"

static var _data: Dictionary = {}
static var _thresholds: Array = []

static func data() -> Dictionary:
	if _data.is_empty():
		_data = read(PATH, "SkillDB")
		_thresholds.clear()
		for e in validate():
			push_warning("SkillDB: " + e)
	return _data

## Replaces the loaded definitions (tests). Pass {} to reload from disk.
static func override(d: Dictionary) -> void:
	_data = d.duplicate(true)
	_thresholds.clear()

## Shared JSON loader for the progression databases.
static func read(path: String, who: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("%s: cannot open %s" % [who, path])
		return {"broken": true}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("%s: invalid JSON in %s" % [who, path])
		return {"broken": true}
	return parsed

static func ids() -> Array:
	return data().get("skills", {}).keys()

static func has(id: String) -> bool:
	return data().get("skills", {}).has(id)

static func skill(id: String) -> Dictionary:
	return data().get("skills", {}).get(id, {})

static func skill_name(id: String) -> String:
	return String(skill(id).get("name", id))

static func groups() -> Array:
	return data().get("groups", [])

static func in_group(group: String) -> Array:
	return ids().filter(func(id): return skill(id).get("group", "") == group)

static func num(key: String, default := 0.0) -> float:
	return float(data().get(key, default))

static func milestones() -> Array:
	return data().get("milestones", []).map(func(m): return int(m))

# ------------------------------------------------------------------ curve

static func max_level() -> int:
	return data().get("curve", []).size()

## Total XP needed to stand at `level`.
static func xp_for_level(level: int) -> float:
	if _thresholds.is_empty():
		var sum := 0.0
		_thresholds.append(0.0)
		for c in data().get("curve", []):
			sum += float(c)
			_thresholds.append(sum)
	return float(_thresholds[clampi(level, 0, _thresholds.size() - 1)])

static func max_xp() -> float:
	return xp_for_level(max_level())

static func level_for_xp(total: float) -> int:
	var lv := 0
	for i in range(1, max_level() + 1):
		# Half a point of tolerance, so saved decimals can't cost a level.
		if total + 0.001 >= xp_for_level(i):
			lv = i
	return lv

## The skill's own effects at a level: per-level values scaled, plus thresholds reached.
static func effects_at(id: String, level: int) -> Dictionary:
	var out := {}
	if level <= 0:
		return out
	var s := skill(id)
	for k in s.get("per_level", {}):
		out[k] = SkillEffects.default_value(k) + float(s.per_level[k]) * level
	var steps: Array = s.get("at_level", {}).keys()
	steps.sort_custom(func(a, b): return int(a) < int(b))
	for at in steps:
		if level >= int(at):
			out.merge(s.at_level[at], true)
	return out

# ------------------------------------------------------------------ events

static func event(id: String) -> Dictionary:
	return data().get("events", {}).get(id, {})

# ------------------------------------------------------------------ books

static func books() -> Dictionary:
	return data().get("books", {})

static func volumes() -> Array:
	return books().get("volumes", [])

static func book_id(skill_id: String, volume: int) -> String:
	return "book_%s_%d" % [skill_id, volume]

## Item definitions for every volume, generated so fifty near-identical entries aren't written
## by hand. ItemDB adds them to its own.
static func book_items() -> Dictionary:
	var out := {}
	for s in ids():
		var title := String(books().get("titles", {}).get(s, skill_name(s)))
		var vols := volumes()
		for i in vols.size():
			var v: Dictionary = vols[i]
			var span := "level %d" % int(v.min) if int(v.min) == int(v.max) else "levels %d to %d" % [int(v.min), int(v.max)]
			out[book_id(s, i + 1)] = {
				"name": "%s, Vol. %s" % [title, v.roman], "short": "VOL %s" % v.roman, "category": "book",
				"w": 1, "h": 1, "weight": 0.5, "value": int(v.value), "rarity": ["common", "common", "uncommon", "rare", "rare"][mini(i, 4)],
				"desc": "A training volume on %s. Read it in the settlement to learn faster from %s." % [skill_name(s), span],
				"icon": book_id(s, 1), "book": {"skill": s, "volume": i + 1, "min": int(v.min), "max": int(v.max)}}
	return out

## Loot table entries for volumes: {table: [[item, weight, min, max]]}. Later ones are rarer.
static func book_loot() -> Dictionary:
	var out := {}
	var share: Array = books().get("loot_share", [])
	var total := 0.0
	for x in share:
		total += float(x)
	for table in books().get("loot", {}):
		var l: Dictionary = books().loot[table]
		out[table] = []
		for s in l.skills:
			for i in share.size():
				out[table].append([book_id(s, i + 1), float(l.weight) * float(share[i]) / total / l.skills.size(), 1, 1])
	return out

# ------------------------------------------------------------------ validation

static func validate() -> Array:
	var errs := []
	var d := _data
	var prev := 0.0
	if d.get("curve", []).is_empty():
		errs.append("the XP curve is empty")
	for c in d.get("curve", []):
		if float(c) <= prev:
			errs.append("the XP curve must rise at every level")
		prev = float(c)
	for m in d.get("milestones", []):
		if int(m) < 1 or int(m) > d.get("curve", []).size():
			errs.append("milestone %d is outside the level range" % int(m))
	var skills: Dictionary = d.get("skills", {})
	for id in skills:
		var s: Dictionary = skills[id]
		for k in ["name", "group", "blurb"]:
			if not s.has(k):
				errs.append("%s: missing '%s'" % [id, k])
		if s.get("group", "") not in d.get("groups", []):
			errs.append("%s: unknown group" % id)
		var blocks: Array = [s.get("per_level", {})]
		blocks.append_array(s.get("at_level", {}).values())
		for b in blocks:
			for k in b:
				if not SkillEffects.is_known(k):
					errs.append("%s: unknown effect '%s'" % [id, k])
	for id in d.get("events", {}):
		var e: Dictionary = d.events[id]
		if not skills.has(e.get("skill", "")):
			errs.append("event %s: unknown skill" % id)
		if float(e.get("xp", 0)) <= 0.0 or float(e.get("cap", 0)) <= 0.0:
			errs.append("event %s: needs xp and a per-raid cap" % id)
		var decay := float(e.get("decay", 1.0))
		if decay <= 0.0 or decay > 1.0:
			errs.append("event %s: decay must be above 0 and at most 1" % id)
	return errs

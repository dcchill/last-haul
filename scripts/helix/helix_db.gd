class_name HelixDB
extends RefCounted
## HELIX tuning and adaptation definitions, loaded from data/helix.json.
## Thresholds, stage symptoms, tier costs and every adaptation family live in data.
## Named executors use the values resolved here.
##
## To add a new family, add an entry under "families" with five active levels or a single passive tier. Every key in
## "effects" must be one HelixEffects knows. validate() reports anything it can't use.

const PATH := "res://data/helix.json"

static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		load_data()
	return _data

static func load_data(path := PATH) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("HelixDB: cannot open %s" % path)
		_data = _fallback()
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("HelixDB: invalid JSON in %s" % path)
		_data = _fallback()
		return
	_data = parsed
	for e in validate():
		push_warning("HelixDB: " + e)

## Replaces the loaded definitions (tests, modding). Pass {} to reload from disk.
static func override(d: Dictionary) -> void:
	_data = d.duplicate(true)
	if _data.is_empty():
		load_data()

static func _fallback() -> Dictionary:
	return {"loadout_slots": 0, "tiers": [], "critical_min": 101, "stages": [{"name": "Latent", "min": 0, "desc": "", "mods": {}}], "families": {}}

# ------------------------------------------------------------------ tuning

static func num(key: String, default := 0.0) -> float:
	return float(data().get(key, default))

static func slots() -> int:
	return int(data().get("loadout_slots", 2))

static func stages() -> Array:
	return data().get("stages", [])

static func tiers() -> Array:
	return data().get("tiers", [])

static func max_tier() -> int:
	return tiers().size()

## Infection level needed for a tier (1-based). Tier 0 needs nothing.
static func tier_min(tier: int) -> float:
	if tier <= 0:
		return 0.0
	var t: Array = tiers()
	return float(t[mini(tier, t.size()) - 1].get("min", 0)) if not t.is_empty() else 999.0

static func tier_cost(tier: int) -> float:
	var t: Array = tiers()
	if tier <= 0 or t.is_empty():
		return 0.0
	return float(t[mini(tier, t.size()) - 1].get("cost", 0))

static func critical_min() -> float:
	return num("critical_min", 90.0)

## Highest tier unlocked by an infection level (0 = none).
static func tier_for_level(level: float) -> int:
	var best := 0
	var t: Array = tiers()
	for i in t.size():
		if level >= float(t[i].get("min", 0)):
			best = i + 1
	return best

# ------------------------------------------------------------------ families

static func family_ids() -> Array:
	return data().get("families", {}).keys()

static func has_family(id: String) -> bool:
	return data().get("families", {}).has(id)

static func family(id: String) -> Dictionary:
	return data().get("families", {}).get(id, {})

static func family_name(id: String) -> String:
	return String(family(id).get("name", id))

static func family_color(id: String) -> Color:
	var c: Array = family(id).get("color", [0.6, 0.78, 0.32])
	return Color(float(c[0]), float(c[1]), float(c[2])) if c.size() >= 3 else Color(0.6, 0.78, 0.32)

## Passive families work while slotted. They have no activation, duration or cooldown.
static func is_passive(id: String) -> bool:
	return bool(family(id).get("passive", false))

static func tier_count(id: String) -> int:
	return family(id).get("tiers", []).size()

## Tier definition with defaults filled in (cost from the tier table, activity from
## activity_per_point). The cooldown is the tier's own value scaled by
## cooldown_tier_mult once per tier above I. Returns {} for an unknown family or tier.
static func tier_def(id: String, tier: int) -> Dictionary:
	var ts: Array = family(id).get("tiers", [])
	if tier < 1 or tier > ts.size():
		return {}
	var d: Dictionary = ts[tier - 1].duplicate(true)
	d["tier"] = tier
	d["family"] = id
	if is_passive(id):
		d["cost"] = 0.0
		d["activity"] = 0.0
		d["duration"] = 0.0
		d["cooldown"] = 0.0
	elif d.has("cooldown"):
		d["cooldown"] = float(d.cooldown) * pow(num("cooldown_tier_mult", 1.0), tier - 1)
	if not d.has("cost"):
		d["cost"] = tier_cost(tier)
	if not d.has("activity"):
		d["activity"] = float(d.cost) * num("activity_per_point", 0.4)
	if not d.has("effects"):
		d["effects"] = {}
	return d

# ------------------------------------------------------------------ validation

## Returns a list of human-readable problems. Empty means the data is usable.
static func validate() -> Array:
	var errs: Array = []
	var d := data()
	var t: Array = d.get("tiers", [])
	if t.size()!=5 or d.get("points",[]).size()!=5:
		errs.append("five thresholds and purchase costs required")
	for amount in d.get("points",[]):
		if amount<0:
			errs.append("negative purchase cost")
	for key in ["lab_fee","respec_fee","respec_seconds","rest_rate","crisis_seconds","capacity_start","capacity_max","concurrent_surcharge"]:
		if num(key,-1)<0:
			errs.append("invalid cost or limit "+key)
	var prev := -1.0
	for i in t.size():
		var m := float(t[i].get("min", -1))
		if m <= prev:
			errs.append("tier %d threshold must be above the previous tier" % (i + 1))
		prev = m
	if critical_min() <= prev:
		errs.append("critical_min must be above the last tier threshold")
	var st: Array = d.get("stages", [])
	if st.is_empty() or float(st[0].get("min", 1)) != 0.0:
		errs.append("stages must start at 0")
	var sprev := -1.0
	for s in st:
		if float(s.get("min", -1)) <= sprev:
			errs.append("stage %s threshold out of order" % s.get("name", "?"))
		sprev = float(s.get("min", -1))
		for k in s.get("mods", {}):
			if k not in Infection.STAGE_MOD_DEFAULTS:
				errs.append("stage %s: unknown symptom key '%s'" % [s.get("name", "?"), k])
	if slots() < 1 or slots() > 3:
		errs.append("loadout_slots must be 1-3 (three input actions exist)")
	for fid in family_ids():
		var f := family(fid)
		for k in ["name", "branch", "tiers", "unlock"]:
			if not f.has(k):
				errs.append("%s: missing '%s'" % [fid, k])
		var ts: Array = f.get("tiers", [])
		if ts.size() != (1 if is_passive(fid) else t.size()):
			errs.append("%s: has %d tiers, the tier table has %d" % [fid, ts.size(), t.size()])
		for i in ts.size():
			var td: Dictionary = ts[i]
			var passive := bool(f.get("passive", false))
			for k in (["name", "effects"] if passive else ["name", "duration", "cooldown", "effects"]):
				if not td.has(k):
					errs.append("%s tier %d: missing '%s'" % [fid, i + 1, k])
			if passive and (td.has("after") or td.has("duration")):
				errs.append("%s tier %d: passive tiers can't have a duration or after-effect" % [fid, i + 1])
			if not passive and (float(td.get("duration", 0)) <= 0.0 or float(td.get("cooldown", -1)) < 0 or float(td.get("instability", -1)) < 0 or float(td.get("stamina", -1)) < 0 or float(td.get("cost",0))<0):
				errs.append("%s tier %d: needs duration > 0 and nonnegative costs and cooldown" % [fid, i + 1])
			for k in td.get("effects", {}):
				if not HelixEffects.is_known(k):
					errs.append("%s tier %d: unknown effect '%s'" % [fid, i + 1, k])
			var af: Dictionary = td.get("after", {})
			for k in af.get("effects", {}):
				if not HelixEffects.is_known(k):
					errs.append("%s tier %d after-effect: unknown effect '%s'" % [fid, i + 1, k])
			if not af.is_empty() and (not af.has("label") or float(af.get("duration", 0)) <= 0.0):
				errs.append("%s tier %d after-effect: needs a label and a duration" % [fid, i + 1])
		var u: Dictionary = f.get("unlock", {})
		for item_id in u.get("items", {}):
			if not ItemDB.has(item_id):
				errs.append("%s unlock: unknown item '%s'" % [fid, item_id])
		var chain := [fid]
		var parent := String(f.get("requires",""))
		while parent != "":
			if not has_family(parent) or parent in chain:
				errs.append("Invalid prerequisite chain for "+fid)
				break
			chain.append(parent)
			parent = family(parent).get("requires","")
		if f.get("branch","") not in d.paths or not d.research.has(f.get("branch","")) or int(u.get("fee",0)) < 0 or float(u.get("potential",0))<0:
			errs.append("Invalid research or fee for "+fid)
		if u.get("items",{}).values().any(func(n): return n<1):
			errs.append("Invalid sample count for "+fid)
		if is_passive(fid) and int(f.get("capacity",0)) not in range(1,5):
			errs.append("Invalid capacity for "+fid)
		for branch in f.get("evolutions",{}).values():
			for key in branch.get("effects",{}):
				if not HelixEffects.is_known(key):
					errs.append("Unknown branch effect "+key)
	for pair in d.conflicts + d.synergies:
		if pair.size()!=2 or not has_family(pair[0]) or not has_family(pair[1]) or pair[0]==pair[1]:
			errs.append("Invalid compatibility pair")
	for record in d.research.values():
		if not ItemDB.has(record.item):
			errs.append("Invalid sample "+record.item)
	return errs

static func band(value: float, instability := false) -> String:
	var labels: Array = data().instability_labels if instability else data().infection_labels
	var i := 0
	while i+1 < labels.size() and value >= data().bands[i+1]:
		i += 1
	return labels[i]

static func expressed(id: String, level: int, evolution: String) -> Dictionary:
	var d := tier_def(id, level)
	if evolution == "" or (level < 4 and not is_passive(id)):
		return d
	var branch: Dictionary = family(id).evolutions.get(evolution,{})
	for k in branch:
		if k == "effects":
			d.effects.merge(branch.effects,true)
		elif k == "speed_add":
			d.effects.speed_mult += branch[k]
		else:
			d[k] = branch[k]
	if not branch.is_empty():
		d.name = evolution
		d["evolved"] = true
	return d

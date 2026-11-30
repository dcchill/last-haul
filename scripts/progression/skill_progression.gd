class_name SkillProgression
extends RefCounted
## XP and level rules. Pure functions over a skills dictionary {id: {level, xp, total_xp}}
## and an XP ledger, in the style of Infection, so they can run on a host for co-op.
##
## Anti-farming: every XP event has a per-raid cap, pays less each time it repeats, and (where
## it has a target) only pays a limited number of times per target. Nothing pays for an
## action that achieved nothing: callers scale by what was actually done.

## One award can't be scaled past this, whatever a caller passes.
const MAX_SCALE := 3.0

static func new_state() -> Dictionary:
	var d := {}
	for id in SkillDB.ids():
		d[id] = {"level": 0, "xp": 0.0, "total_xp": 0.0}
	return d

static func new_ledger() -> Dictionary:
	return {"events": {}, "sources": {}, "gained": {}}

## A clean state from saved data. Unknown skills are dropped, and level and progress are
## recomputed from the total, so a hand-edited or outdated level can't be trusted over it.
static func sanitize(saved: Variant) -> Dictionary:
	var d := new_state()
	if saved is Dictionary:
		for id in d:
			var e: Variant = saved.get(id)
			if e is Dictionary:
				_set_total(d, id, _number(e.get("total_xp", 0.0)))
	return d

static func sanitize_ledger(saved: Variant) -> Dictionary:
	var l := new_ledger()
	if not saved is Dictionary:
		return l
	if saved.get("events") is Dictionary:
		for id in saved.events:
			var e: Variant = saved.events[id]
			if not SkillDB.event(String(id)).is_empty() and e is Dictionary:
				l["events"][String(id)] = {"n": int(_number(e.get("n", 0))), "paid": maxf(0.0, _number(e.get("paid", 0.0)))}
	if saved.get("sources") is Dictionary:
		for k in saved["sources"]:
			l["sources"][String(k)] = int(_number(saved["sources"][k]))
	if saved.get("gained") is Dictionary:
		for id in saved["gained"]:
			if SkillDB.has(String(id)):
				l["gained"][String(id)] = maxf(0.0, _number(saved["gained"][id]))
	return l

## Text from saved data, or nothing when it is some other type.
static func text(v: Variant) -> String:
	return String(v) if v is String or v is StringName else ""

static func _number(v: Variant) -> float:
	if v is float or v is int:
		return float(v) if is_finite(float(v)) else 0.0
	return 0.0

static func level(state: Dictionary, id: String) -> int:
	return int(state.get(id, {}).get("level", 0))

static func total(state: Dictionary, id: String) -> float:
	return float(state.get(id, {}).get("total_xp", 0.0))

## XP needed inside the current level to reach the next. 0 at the top level.
static func to_next(state: Dictionary, id: String) -> float:
	var lv := level(state, id)
	return 0.0 if lv >= SkillDB.max_level() else SkillDB.xp_for_level(lv + 1) - SkillDB.xp_for_level(lv)

static func fraction(state: Dictionary, id: String) -> float:
	var need := to_next(state, id)
	return 1.0 if need <= 0.0 else clampf(float(state.get(id, {}).get("xp", 0.0)) / need, 0.0, 1.0)

static func _set_total(state: Dictionary, id: String, value: float) -> void:
	var v := clampf(value, 0.0, SkillDB.max_xp())
	var lv := SkillDB.level_for_xp(v)
	state[id] = {"level": lv, "xp": maxf(0.0, v - SkillDB.xp_for_level(lv)), "total_xp": v}

## Adds raw XP. Returns the levels reached, in order. Rejects unknown skills and bad amounts.
static func add(state: Dictionary, id: String, amount: float) -> Array:
	if not state.has(id) or not is_finite(amount) or amount <= 0.0:
		return []
	var before := level(state, id)
	_set_total(state, id, total(state, id) + amount)
	return range(before + 1, level(state, id) + 1)

## Starting experience from a background or trait, held under the starting level cap.
static func grant_start(state: Dictionary, id: String, amount: float) -> void:
	if not state.has(id) or amount <= 0.0:
		return
	var cap := SkillDB.xp_for_level(int(SkillDB.num("start_level_cap", 2)) + 1) - 1.0
	_set_total(state, id, minf(total(state, id) + amount, cap))

## How many milestones a skill has reached: the number of perk choices it has earned.
static func milestones_reached(state: Dictionary, id: String) -> Array:
	var lv := level(state, id)
	return SkillDB.milestones().filter(func(m): return lv >= m)

# ------------------------------------------------------------------ events

## What an event pays now, before multipliers, recording it in the ledger. 0 when it is
## invalid, spent, or capped. `once` lists targets already credited in this survivor's life.
static func claim(ledger: Dictionary, event_id: String, source: String, scale: float, pressure: bool, once: Array) -> float:
	var e := SkillDB.event(event_id)
	if e.is_empty() or not is_finite(scale) or scale <= 0.0:
		return 0.0
	var limit := int(e.get("per_source", 0))
	# An event about a specific target is meaningless without one.
	if limit > 0 and source == "":
		return 0.0
	var key := "%s|%s" % [event_id, source]
	if bool(e.get("once", false)) and key in once:
		return 0.0
	if limit > 0 and int(ledger["sources"].get(key, 0)) >= limit:
		return 0.0
	var rec: Dictionary = ledger["events"].get(event_id, {"n": 0, "paid": 0.0})
	var room := float(e.get("cap", 0.0)) - float(rec.paid)
	if room <= 0.0:
		return 0.0
	var pay := float(e.xp) * minf(scale, MAX_SCALE) * pow(float(e.get("decay", 1.0)), int(rec.n))
	if pressure:
		pay *= float(e.get("pressure", 1.0))
	pay = minf(pay, room)
	rec.n = int(rec.n) + 1
	rec.paid = float(rec.paid) + pay
	ledger["events"][event_id] = rec
	if limit > 0:
		ledger["sources"][key] = int(ledger["sources"].get(key, 0)) + 1
	if bool(e.get("once", false)):
		once.append(key)
	return pay

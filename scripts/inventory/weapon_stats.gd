class_name WeaponStats
extends RefCounted
## The one place attachment modifiers become weapon numbers. Definitions come from
## data/attachments.json (ItemDB.stat_config); nothing here knows an attachment by id.
##
## A weapon is built in layers, always from its immutable definition:
##   1. the weapon block,
##   2. raw multipliers: a part's platform baseline ("base") and the penalty for an empty slot,
##   3. attachment percentages, multiplied per stat and then limited,
##   4. conditional percentages (laser on, bipod down...), limited on their own.
## Multiplication makes the result independent of the order parts went on.

static func config() -> Dictionary:
	return ItemDB.stat_config

## What attachments add to a weapon model's own JSON (mounts, furniture groups, split mesh), keyed "set/model".
static func host(key: String) -> Dictionary:
	return config().get("hosts", {}).get(key, {})

static func ids() -> Array:
	return config().get("stats", {}).keys()

static func label(stat: String) -> String:
	return String(config().stats[stat].label)

## +1 when a larger multiplier is better for the shooter, -1 when a smaller one is.
static func better(stat: String) -> int:
	return int(config().stats[stat].better)

## A suppressor or other wearing part that has nothing left.
static func depleted(p: ItemStack) -> bool:
	return WeaponParts.part_of(p).has("durability") and p.durability <= 0.0

## Percentages of one part that still count: a spent part stops hiding noise and flash,
## but keeps weighing, handling and heating like before.
static func _mods_of(p: ItemStack) -> Dictionary:
	var mods: Dictionary = WeaponParts.part_of(p).get("mods", {})
	if not depleted(p):
		return mods
	var out := mods.duplicate()
	out.erase("ns")
	out.erase("flash")
	return out

static func _multiply(into: Dictionary, mods: Dictionary) -> void:
	for stat in mods:
		into[stat] = float(into.get(stat, 1.0)) * (1.0 + float(mods[stat]) / 100.0)

## Keeps an aggregate within how far it may improve, and above zero.
static func _limit(totals: Dictionary, limits: Callable) -> void:
	var floor_v := float(config().get("floor", 0.1))
	for stat in totals:
		var cap := float(limits.call(stat))
		var v := float(totals[stat])
		if cap > 0.0:
			v = maxf(v, 1.0 - cap) if better(stat) < 0 else minf(v, 1.0 + cap)
		totals[stat] = maxf(floor_v, v)

## Stat -> multiplier from every fitted part. Only stats that something changes appear.
static func passive(parts: Dictionary) -> Dictionary:
	var out := {}
	for slot in WeaponParts.ORDER:
		if parts.has(slot):
			_multiply(out, _mods_of(parts[slot]))
	_limit(out, func(stat): return config().stats[stat].get("limit", 0.0))
	return out

## Stat -> multiplier from the effects whose state is currently true, e.g. {"laser": true}.
static func conditional(parts: Dictionary, state: Dictionary) -> Dictionary:
	var out := {}
	if state.is_empty():
		return out
	for slot in WeaponParts.ORDER:
		if not parts.has(slot):
			continue
		for effect in WeaponParts.part_of(parts[slot]).get("when", []):
			if bool(state.get(String(effect.state), false)):
				_multiply(out, effect.mods)
	_limit(out, func(stat): return config().get("conditional_limits", {}).get(stat, 0.0))
	return out

## The raw multipliers: platform baselines and empty-slot penalties.
static func _raw(w: Dictionary, base: Dictionary, parts: Dictionary) -> void:
	for slot in WeaponParts.ORDER:
		var mods: Dictionary = WeaponParts.part_of(parts[slot]).get("base", {}) if parts.has(slot) else base.get("missing", {}).get(slot, {})
		for k in mods:
			w[k] = float(w.get(k, 1.0)) * float(mods[k])

static func _apply(w: Dictionary, totals: Dictionary) -> void:
	for stat in totals:
		var m := float(totals[stat])
		match stat:
			"vr": _scale(w, "recoil_v", m)
			"hr": _scale(w, "recoil_h", m)
			"erg":
				_scale(w, "handling", m)
				_scale(w, "ads_time", 1.0 / m)
			"sw": _scale(w, "sway", m)
			"stb":
				_scale(w, "stability", m)
				_scale(w, "recoil_recover", m)
			"sd": _scale(w, "aim_drain", m)
			"ns": _scale(w, "noise", m)
			"hfs": _scale(w, "spread_hip", m)
			"heat": _scale(w, "heat", m)
			"heat_penalty": _scale(w, "heat_penalty", m)
			"flash": _scale(w, "flash", m)
			"range": _scale(w, "range", m)

static func _scale(w: Dictionary, key: String, m: float) -> void:
	w[key] = float(w.get(key, 1.0 if key != "aim_drain" else 0.0)) * m

## A build's weapon block: `parts` is slot -> ItemStack on a weapon whose definition is `base`.
static func build(base: Dictionary, parts: Dictionary, state := {}) -> Dictionary:
	var w := base.duplicate()
	if parts.has("magazine"):
		w.mag = WeaponParts.part_of(parts.magazine).get("capacity", base.mag)
	_raw(w, base, parts)
	_apply(w, passive(parts))
	_apply(w, conditional(parts, state))
	var quiet := bool(base.get("suppressed", false))
	if parts.has("muzzle"):
		quiet = quiet or (bool(WeaponParts.part_of(parts.muzzle).get("suppressed", false)) and not depleted(parts.muzzle))
	w["suppressed"] = quiet
	return w

## Which conditional states any fitted part cares about.
static func states_used(parts: Dictionary) -> Array:
	var out := []
	for p in parts.values():
		for effect in WeaponParts.part_of(p).get("when", []):
			if not String(effect.state) in out:
				out.append(String(effect.state))
	return out

## "Ergonomics +6%, Aim sway -3%" for percentage modifiers.
static func describe(mods: Dictionary) -> String:
	var out := []
	for stat in ids():
		if mods.has(stat) and absf(float(mods[stat])) > 0.04:
			out.append("%s %+d%%" % [label(stat), roundi(float(mods[stat]))])
	return ", ".join(out)

const STATE_LABEL := {"laser": "Laser on", "ir": "Laser on, in the dark", "bipod": "Bipod deployed", "stabilizer": "Stabiliser on"}

## One line per conditional effect of a part definition.
static func describe_conditions(part: Dictionary) -> Array:
	return part.get("when", []).map(func(e): return "%s: %s" % [STATE_LABEL.get(e.state, e.state), describe(e.mods)])

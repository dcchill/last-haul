class_name TraitManager
extends RefCounted
## Trait selection rules: point accounting, exclusions, prerequisites, drawback limits,
## background compatibility and random builds. Pure functions over a list of trait ids.

## Points used by beneficial traits.
static func spent(traits: Array) -> int:
	var n := 0
	for id in traits:
		n += maxi(0, -TraitDB.cost(id))
	return n

## Points given back by drawbacks, up to the refund cap.
static func refunded(traits: Array) -> int:
	var n := 0
	for id in traits:
		n += maxi(0, TraitDB.cost(id))
	return mini(n, TraitDB.refund_cap())

static func points_left(traits: Array) -> int:
	return TraitDB.points() + refunded(traits) - spent(traits)

static func drawbacks(traits: Array) -> int:
	return traits.filter(TraitDB.is_drawback).size()

static func excludes(a: String, b: String) -> bool:
	return b in TraitDB.entry(a).get("excludes", []) or a in TraitDB.entry(b).get("excludes", [])

## Why a trait can't be added to this selection. Empty means it can.
static func blocker(traits: Array, id: String, background := "") -> String:
	if not TraitDB.has(id):
		return "Unknown trait."
	var d := TraitDB.entry(id)
	if TraitDB.is_pending(id):
		return "Not available yet: needs %s." % d.pending
	if not TraitDB.is_selectable(id):
		return "Not available yet."
	if id in traits:
		return "Already chosen."
	for other in traits:
		if excludes(id, other):
			return "Can't be combined with %s." % TraitDB.trait_name(other)
	for r in d.get("requires", []):
		if r not in traits:
			return "Requires %s." % TraitDB.trait_name(r)
	if id in BackgroundDB.entry(background).get("conflicts", []):
		return "Doesn't fit a %s." % BackgroundDB.background_name(background)
	if TraitDB.is_drawback(id) and drawbacks(traits) >= TraitDB.max_drawbacks():
		return "No more than %d drawbacks." % TraitDB.max_drawbacks()
	if points_left(traits + [id]) < 0:
		return "Needs %d more points." % -points_left(traits + [id])
	return ""

## Every problem with a whole selection, for confirmation. Empty means it is valid.
static func validate(traits: Array, background := "") -> Array:
	var errs := []
	var seen := []
	for id in traits:
		if not TraitDB.has(id):
			errs.append("Unknown trait '%s'." % id)
			continue
		if not TraitDB.is_selectable(id):
			errs.append("%s is not available yet." % TraitDB.trait_name(id))
		if id in seen:
			errs.append("%s is chosen twice." % TraitDB.trait_name(id))
		for other in seen:
			if other != id and excludes(id, other):
				errs.append("%s can't be combined with %s." % [TraitDB.trait_name(id), TraitDB.trait_name(other)])
		seen.append(id)
		for r in TraitDB.entry(id).get("requires", []):
			if r not in traits:
				errs.append("%s requires %s." % [TraitDB.trait_name(id), TraitDB.trait_name(r)])
		if id in BackgroundDB.entry(background).get("conflicts", []):
			errs.append("%s doesn't fit a %s." % [TraitDB.trait_name(id), BackgroundDB.background_name(background)])
	if drawbacks(traits) > TraitDB.max_drawbacks():
		errs.append("Too many drawbacks: %d of %d." % [drawbacks(traits), TraitDB.max_drawbacks()])
	if points_left(traits) < 0:
		errs.append("%d points over budget." % -points_left(traits))
	return errs

## A usable list from saved data. Drops unknown, unavailable, repeated and conflicting traits,
## and any whose prerequisite is gone. It never drops a trait over points: the budget may be
## rebalanced later, and that must not take something away from an existing survivor.
static func sanitize(saved: Variant) -> Array:
	var out := []
	if not saved is Array:
		return out
	for raw in saved:
		var id := SkillProgression.text(raw)
		if TraitDB.is_selectable(id) and id not in out and not out.any(func(o): return excludes(o, id)):
			out.append(id)
	var changed := true
	while changed:
		changed = false
		for id in out.duplicate():
			if TraitDB.entry(id).get("requires", []).any(func(r): return r not in out):
				out.erase(id)
				changed = true
	return out

## Parameters some traits carry, such as which region an Old Injury is in.
static func sanitize_params(saved: Variant, traits: Array) -> Dictionary:
	var out := {}
	for id in traits:
		if TraitDB.entry(id).get("choice", "") == "region":
			var v := SkillProgression.text(saved.get(id)) if saved is Dictionary else ""
			out[id] = v if v in TraitDB.REGIONS else TraitDB.REGIONS[0]
	return out

## A random valid survivor: {background, traits, params}. Deterministic for a given rng.
## `allow_start_state` false leaves out traits that alter starting HELIX or injuries.
static func random_build(rng: RandomNumberGenerator, allow_start_state := true) -> Dictionary:
	var bgs := BackgroundDB.ids()
	var background: String = bgs[rng.randi() % bgs.size()]
	var pool := TraitDB.selectable().filter(func(id): return allow_start_state or not TraitDB.entry(id).get("start_state", false))
	var traits: Array = []
	# One or two things that fit the old job, then a few of anything.
	var fitting := BackgroundDB.suits(background).filter(func(id): return id in pool)
	for id in _shuffled(fitting, rng).slice(0, rng.randi_range(1, 2)):
		if blocker(traits, id, background) == "":
			traits.append(id)
	var flaws := rng.randi_range(0, mini(2, TraitDB.max_drawbacks()))
	for id in _shuffled(pool.filter(TraitDB.is_drawback), rng):
		if flaws <= 0:
			break
		if blocker(traits, id, background) == "":
			traits.append(id)
			flaws -= 1
	var want := traits.size() + rng.randi_range(1, 4)
	for id in _shuffled(pool.filter(func(i): return not TraitDB.is_drawback(i)), rng):
		if traits.size() >= want:
			break
		if blocker(traits, id, background) == "":
			traits.append(id)
	var params := {}
	for id in traits:
		if TraitDB.entry(id).get("choice", "") == "region":
			params[id] = TraitDB.REGIONS[rng.randi() % TraitDB.REGIONS.size()]
	return {"background": background, "traits": traits, "params": params}

static func _shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var keep = out[i]
		out[i] = out[j]
		out[j] = keep
	return out

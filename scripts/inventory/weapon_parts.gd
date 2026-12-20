class_name WeaponParts
extends RefCounted
## Swappable weapon parts. A weapon definition lists its own `slots` and the `factory` part in each.
## A part definition says which slot it goes in, what it opens, blocks and needs, and how it changes
## the weapon's stats. Weapons without `slots` are untouched by everything here.

const Rails := preload("res://scripts/inventory/weapon_rails.gd")
const LABEL := {"bipod": "Bipod", "magazine": "Magazine", "barrel": "Barrel", "handguard": "Handguard", "stock": "Stock", "mount": "Scope mount",
	"grip": "Pistol grip", "rear": "Rear sight", "optic": "Optic", "cheek": "Cheek rest", "muzzle": "Muzzle",
	"magnifier": "Magnifier", "under": "Under rail", "side": "Side rail", "cover": "Rail cover", "module": "Stabiliser", "sensor": "Sensor"}
## Slots in the order they are built, shown and have their effects applied.
const ORDER := ["barrel", "handguard", "stock", "mount", "grip", "rear", "optic", "magnifier", "cheek", "muzzle", "under", "side", "cover",
	"module", "sensor", "bipod", "magazine"]
## Need a bench: only swapped in the hub.
const BENCH := ["barrel", "handguard", "stock", "mount", "grip", "module", "sensor"]
const FIELD_TIME := 2.0
const FIELD_NOISE := 5.0
## Extra aimed spread, in degrees, with nothing usable to aim through.
const NO_SIGHT_SPREAD := 2.2

static func moddable(s: ItemStack) -> bool:
	return s != null and s.def().get("weapon", {}).has("slots")

static func part_of(s: ItemStack) -> Dictionary:
	return s.def().get("part", {}) if s != null else {}

static func factory(weapon_id: String) -> Dictionary:
	return ItemDB.weapon(weapon_id).get("factory", {})

## Slots open on this build, in display order.
static func slots(s: ItemStack) -> Array:
	return _open(s, s.parts) if moddable(s) else []

static func _open(s: ItemStack, parts: Dictionary) -> Array:
	var open: Array = (s.def().weapon.slots as Array).duplicate()
	for slot in parts:
		open.append_array(part_of(parts[slot]).get("opens", []))
	return ORDER.filter(func(x): return x in open)

static func _find(s: ItemStack, slot: String) -> ItemStack:
	return s.parts.get(slot)

## A family can share rail hardware while retaining model-specific magazines.
static func matches_host(w: Dictionary, p: Dictionary) -> bool:
	if p.is_empty() or not w.has("slots"):
		return false
	if p.has("hosts") and w.model not in p.hosts:
		return false
	if p.slot == "under" and p.get("bipod", false) and "bipod" in w.slots:
		return false
	return w.platform == p.platform or w.platform in p.get("also", [])

static func needs_magazine(s: ItemStack) -> bool:
	return factory(s.id).has("magazine") and not s.parts.has("magazine")

## Why this part cannot go on, or "" when it can. It replaces whatever is in its slot.
static func refusal(s: ItemStack, part: ItemStack) -> String:
	var p := part_of(part)
	if not moddable(s) or not matches_host(s.def().weapon, p):
		return "Does not fit this weapon"
	var slot: String = p.slot
	if slot == "magazine" and s.rounds > 0:
		return "Unload rounds first"
	for need in p.get("needs", {}):
		var have := _find(s, need)
		if have == null:
			return "Fit a %s first" % String(LABEL[need]).to_lower()
		if not have.id in p.needs[need]:
			return "Does not fit the %s" % ItemDB.display_name(have.id)
	if not slot in slots(s):
		return "No %s on this build" % String(LABEL[slot]).to_lower()
	for other in s.parts:
		if other == slot:
			continue
		var q := part_of(s.parts[other])
		if slot in q.get("blocks", []) or other in p.get("blocks", []):
			return "The %s is in the way" % ItemDB.display_name(s.parts[other].id)
		# A replacement must still carry what is mounted to it.
		if q.get("needs", {}).has(slot) and not part.id in q.needs[slot]:
			return "Remove the %s first" % ItemDB.display_name(s.parts[other].id)
	if Rails.CONTACT.has(part.id) or slot == "magnifier":
		var trial := s.parts.duplicate()
		trial[slot] = part
		var positions := s.rail_positions.duplicate()
		if s.parts.get(slot)!=part:
			positions.erase(slot)
		var layout := Rails.resolve(s.id,trial,positions)
		if not layout.missing.is_empty():
			if slot=="magnifier":
				return "The optic and magnifier need a longer top rail"
			if Rails.rail(s.id,trial,slot).is_empty():
				if s.id=="rifle_rem700" and slot=="under":
					return "Fit a railed chassis first"
				return "No compatible mounting surface on this build"
			return "Insufficient rail clearance for the %s" % LABEL[slot].to_lower()
	return ""

## The build after putting `part` in (or emptying) `slot`: {"parts": .., "out": [removed stacks]}.
static func _plan(s: ItemStack, slot: String, part: ItemStack) -> Dictionary:
	var parts: Dictionary = s.parts.duplicate()
	var out := []
	if parts.has(slot):
		out.append(parts[slot])
		parts.erase(slot)
	if part != null:
		parts[slot] = part
	# Whatever has lost its mount comes off too.
	var again := true
	while again:
		again = false
		var open := _open(s, parts)
		for k in parts.keys():
			var held := true
			for need in part_of(parts[k]).get("needs", {}):
				held = held and parts.has(need) and parts[need].id in part_of(parts[k]).needs[need]
			if not k in open or not held:
				out.append(parts[k])
				parts.erase(k)
				again = true
	var positions := s.rail_positions.duplicate()
	positions.erase(slot)
	var layout := Rails.resolve(s.id,parts,positions)
	# Losing a rail can invalidate a long accessory even if the new
	# furniture still exposes the same slot.
	for lost in layout.missing:
		if lost=="optic" and parts.has("magnifier"):
			out.append(parts.magnifier)
			parts.erase("magnifier")
			if not Rails.options(s.id,parts,"optic").is_empty():
				continue
		out.append(parts[lost])
		parts.erase(lost)
	return {"parts": parts, "out": out, "positions": Rails.resolve(s.id,parts,positions).positions}

## What would come off along with this slot's part.
static func would_remove(s: ItemStack, slot: String) -> Array:
	return _plan(s, slot, null).out

## Fits `part`, taken from whichever of `grids` holds it. Everything displaced goes back into the
## grids; if it does not all fit, nothing changes. Returns "" or why not.
static func fit(s: ItemStack, part: ItemStack, grids: Array) -> String:
	var why := refusal(s, part)
	if why != "":
		return why
	var from: InvGrid = null
	for g in grids:
		if g.contains(part):
			from = g
	if from == null:
		return "That part is gone"
	var e := from.find_entry(part)
	var pos: Vector2i = e.pos
	var rot: bool = e.rot
	var plan := _plan(s, part_of(part).slot, part)
	if not plan.parts.values().has(part):
		return "No compatible mounting surface on this build"
	from.remove(part)
	if not _store(plan.out, grids):
		from.place(part, pos, rot)
		return "No room for what comes off"
	_commit(s, plan)
	return ""

## Takes off a slot's part, and whatever was mounted to it. All or nothing.
static func remove(s: ItemStack, slot: String, grids: Array) -> String:
	if not s.parts.has(slot):
		return "Nothing fitted"
	if slot == "magazine" and s.rounds > 0:
		return "Unload rounds first"
	var plan := _plan(s, slot, null)
	if not _store(plan.out, grids):
		return "No room for what comes off"
	_commit(s, plan)
	return ""

static func _commit(s: ItemStack, plan: Dictionary) -> void:
	for p in plan.out:
		p.found_in_raid = p.found_in_raid or s.found_in_raid
	s.parts = plan.parts
	s.rail_positions = plan.positions.duplicate(true)

static func _store(stacks: Array, grids: Array) -> bool:
	var done := []
	for st in stacks:
		var ok := false
		for g in grids:
			if g.add_auto(st):
				done.append([g, st])
				ok = true
				break
		if not ok:
			for d in done:
				d[0].remove(d[1])
			return false
	return true

## Whether the fixed or folding sights line up: a rear sight and something in front of it.
static func irons(s: ItemStack) -> bool:
	if not moddable(s):
		return true
	if not "rear" in slots(s):
		return true
	var rear := _find(s, "rear")
	if rear == null:
		return false
	var hg := _find(s, "handguard")
	if bool(part_of(rear).get("own_front", false)):
		return hg != null and bool(part_of(hg).get("front_rail", false))
	var barrel := _find(s, "barrel")
	return barrel != null and bool(part_of(barrel).get("front_sight", false)) and not (hg != null and bool(part_of(hg).get("hides_front", false)))

static func _view_optic(s: ItemStack) -> ItemStack:
	return s.parts.get("magnifier", s.parts.get("optic"))

static func sight_kind(s: ItemStack) -> String:
	var optic := _view_optic(s)
	if optic != null:
		return String(part_of(optic).get("sight", "dot"))
	if not integrated_optic(s).is_empty():
		return String(integrated_optic(s).get("sight", "scope"))
	return "iron" if irons(s) else "none"

## An optic built into the weapon itself (the M-77's thermal scope): never a part, so it can't be
## removed, and with no optic slot nothing can be mounted over it. Empty for every other weapon.
static func integrated_optic(s: ItemStack) -> Dictionary:
	return s.def().get("weapon", {}).get("optic", {}) if s != null else {}

## The electronics of whatever scope is in use: a fitted night-vision or thermal sight, or the optic
## built into the weapon (improved by a sensor module). Empty for plain glass.
static func electronic_optic(s: ItemStack) -> Dictionary:
	if s == null:
		return {}
	var fitted := _find(s, "optic")
	if fitted != null:
		return part_of(fitted).get("device", {}).get("optic", {})
	var out := integrated_optic(s)
	var sensor := _find(s, "sensor")
	if sensor != null and not out.is_empty():
		out = out.duplicate()
		out["enhance"] = part_of(sensor).get("device", {}).get("enhance", {})
	return out

## Fixed magnification steps of an integrated optic, low to high. Empty means a smooth range.
static func zoom_steps(s: ItemStack) -> Array:
	var steps: Array = integrated_optic(s).get("zoom_steps", [])
	var out := steps.map(func(x): return float(x))
	out.sort()
	return out

static func zoom_range(s: ItemStack) -> Vector2:
	if not zoom_steps(s).is_empty():
		return Vector2(zoom_steps(s).front(), zoom_steps(s).back())
	if not moddable(s):
		return Vector2.ONE
	var optic := _view_optic(s)
	if optic == null or part_of(optic).get("sight", "dot") != "scope":
		return Vector2.ONE
	var zoom: Array = part_of(optic).get("zoom", [1.0, 1.0])
	return Vector2(float(zoom[0]), float(zoom[1]))

static func bipod_braced(s: ItemStack, crouching: bool, grounded: bool, speed: float) -> bool:
	if not moddable(s):
		return false
	var under := _find(s, "bipod") if s.parts.has("bipod") else _find(s, "under")
	return crouching and grounded and speed < 0.1 and under != null and bool(part_of(under).get("bipod", false))

static func has_barrel(s: ItemStack) -> bool:
	return not "barrel" in slots(s) or s.parts.has("barrel")

## The weapon block with every fitted part, and every missing one, applied (passive effects only;
## pass `state` for conditional ones, see WeaponStats.conditional).
static func effective(s: ItemStack, state := {}) -> Dictionary:
	var base: Dictionary = s.def().get("weapon", {})
	if not base.has("slots"):
		return base
	return WeaponStats.build(base, s.parts, state)

## How long fitting or removing this part takes in the field.
static func swap_time(part: ItemStack) -> float:
	return float(part_of(part).get("time", FIELD_TIME))

## Projectile damage multiplier for a weapon whose definition states its own base damage ("damage",
## meaning with its caliber's default round). Ammunition, armor and hit zones keep working on top:
## every round of that caliber is scaled by the same factor.
static func damage_scale(w: Dictionary) -> float:
	if not w.has("damage"):
		return 1.0
	var ids := ItemDB.ammo_ids_for_caliber(String(w.get("caliber", "")))
	var ref := float(ItemDB.ammo(ids[0]).get("damage", 0.0)) if not ids.is_empty() else 0.0
	return float(w.damage) / ref if ref > 0.0 else 1.0

## Identifies a build, so models are only rebuilt when it changes.
static func signature(s: ItemStack) -> String:
	if s == null:
		return ""
	var out := String(s.def().get("weapon", {}).get("model", "")) + ("@" + s.finish if s.finish != "" else "")
	for slot in ORDER:
		if s.parts.has(slot):
			var p: ItemStack = s.parts[slot]
			out += "|" + p.id + ("!" if WeaponStats.depleted(p) else "") + ("@" + p.finish if p.finish != "" else "")
			if s.rail_positions.has(slot):
				var stop: Array = s.rail_positions[slot]
				out += "#%s/%d" % [stop[0],int(stop[1])]
	return out

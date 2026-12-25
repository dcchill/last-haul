class_name WeaponParts
extends RefCounted
## Swappable weapon parts. A weapon definition lists its own `slots` and the `factory` part in each.
## A part definition says which slot it goes in, what it opens, blocks and needs, and how it changes
## the weapon's stats. Weapons without `slots` are untouched by everything here.

const Rails := preload("res://scripts/inventory/weapon_rails.gd")
const LABEL := {"bipod": "Bipod", "magazine": "Magazine", "barrel": "Barrel", "handguard": "Handguard", "stock": "Stock", "mount": "Scope mount",
	"grip": "Pistol grip", "rear": "Rear sight", "optic": "Optic", "cheek": "Cheek rest", "muzzle": "Muzzle",
	"riser": "Riser", "magnifier": "Magnifier", "under": "Under rail", "side": "Side rail", "cover": "Rail cover", "module": "Stabiliser", "sensor": "Sensor"}
## Slots in the order they are built, shown and have their effects applied.
const ORDER := ["barrel", "handguard", "stock", "mount", "grip", "rear", "optic", "riser", "magnifier", "cheek", "muzzle", "under", "side", "cover",
	"module", "sensor", "bipod", "magazine"]
## Need a bench: only swapped in the hub.
const BENCH := ["barrel", "handguard", "stock", "mount", "grip", "module", "sensor"]
const UNRESOLVED := "Unrecognized attachment saved. Restore missing content before editing."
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

## Version 2 separates one more part on the affected hosts.
static func _second_split(id: String) -> String:
	if id == "rifle_ak105":
		return "handguard"
	return "riser" if factory(id).has("riser") else ""

static func parts_version(id: String) -> int:
	return 1 if _second_split(id).is_empty() else 2

static func legacy_factory(id: String, fitted: Dictionary, version := 0) -> Dictionary:
	if version >= parts_version(id):
		return {}
	var w := ItemDB.weapon(id)
	var missing := {}
	var second := _second_split(id)
	for slot in w.get("separated_factory", []):
		if version == 1 and slot != second:
			continue
		if slot == "magnifier" and w.factory.has("riser") and fitted.get("optic") != w.factory.optic:
			continue
		if slot == "riser" and fitted.get("optic") not in ["part_m249_optic", "part_m249_para_optic"]:
			continue
		if fitted.has(slot) or (slot == "muzzle" and "barrel" in w.slots and not fitted.has("barrel")):
			continue
		var part_id: String = w.factory[slot]
		var needs: Dictionary = ItemDB.get_def(part_id).part.get("needs", {})
		if needs.keys().all(func(k): return fitted.get(k) in needs[k]):
			missing[slot] = part_id
	return missing

## Slots open on this build, in display order.
static func slots(s: ItemStack) -> Array:
	return _open(s, s.parts) if moddable(s) else []

## Let players discover the riser before fitting an optic.
static func editor_slots(s: ItemStack) -> Array:
	var keys := slots(s)
	if "optic" in keys and "riser" not in keys and not Rails.rail(s.id, s.parts, "optic").is_empty():
		keys.insert(keys.find("optic") + 1, "riser")
	return keys

static func _open(s: ItemStack, parts: Dictionary) -> Array:
	var open: Array = (s.def().weapon.slots as Array).duplicate()
	for slot in parts:
		open.append_array(part_of(parts[slot]).get("opens", []))
	if "optic" in open and parts.has("optic") and part_of(parts.optic).get("sight", "dot") != "iron":
		open.append("riser")
	return ORDER.filter(func(x): return x in open)

static func _find(s: ItemStack, slot: String) -> ItemStack:
	return s.parts.get(slot)

## A family can share rail hardware while retaining model-specific magazines.
static func matches_host(w: Dictionary, p: Dictionary) -> bool:
	if p.get("slot") not in ORDER or not p.has("platform") or not w.has("slots") or not w.has("platform") or not w.has("model"):
		return false
	if p.has("hosts") and w.model not in p.hosts:
		return false
	if p.slot == "riser":
		return true
	if p.slot == "rear" and "rear" in w.get("separated_factory", []) and not p.get("paired_irons", false):
		return false
	if p.slot == "under" and p.get("bipod", false) and "bipod" in w.slots:
		return false
	return w.platform == p.platform or w.platform in p.get("also", [])

static func needs_magazine(s: ItemStack) -> bool:
	return factory(s.id).has("magazine") and not s.parts.has("magazine")

static func _failure(code: String, message: String, slot = "") -> Dictionary:
	return {"code":code, "message":message, "slot":slot, "plan":{}}

## Check the whole proposed build. The selected slot helps explain conflicts.
## Saved and imported layouts must be exact. An edit may re-seat a neighbour.
static func _check(s: ItemStack, parts: Dictionary, positions: Dictionary, edited := "") -> Dictionary:
	if not moddable(s):
		return _failure("weapon", "Unknown weapon")
	if not Rails.well_formed(positions):
		return _failure("position", "Check rail positions")
	for k in parts:
		if not parts[k] is ItemStack:
			return _failure("unknown", "Unknown attachment", k)
		var item := parts[k] as ItemStack
		var p := part_of(item)
		if p.is_empty() or item.count != 1:
			return _failure("unknown", "Unknown attachment", k)
		if k not in ORDER or p.get("slot") != k:
			return _failure("slot", "Wrong slot", k)
		if not matches_host(s.def().weapon,p):
			return _failure("host", "Does not fit this weapon", k)
	var open := _open(s,parts)
	for k in ORDER:
		if not parts.has(k):
			continue
		var p := part_of(parts[k])
		for need in p.get("needs",{}):
			if need not in ORDER:
				return _failure("unknown", "Unknown attachment requirement", k)
			if not parts.has(need) or parts[need].id not in p.needs[need]:
				if edited == need:
					return _failure("dependent", "Remove the %s first" % ItemDB.display_name(parts[k].id), k)
				if not parts.has(need):
					return _failure("required", "Fit a %s first" % LABEL[need].to_lower(), k)
				return _failure("parent", "Does not fit the %s" % ItemDB.display_name(parts[need].id), k)
	for k in ORDER:
		if not parts.has(k):
			continue
		var p := part_of(parts[k])
		if k not in open:
			return _failure("closed", "No %s on this build" % LABEL[k].to_lower(), k)
		for blocked in p.get("blocks",[]):
			if parts.has(blocked):
				var other = k if edited == blocked else blocked
				return _failure("blocked", "The %s is in the way" % ItemDB.display_name(parts[other].id), blocked)
	if s.rounds > 0 and factory(s.id).has("magazine") and not parts.has("magazine"):
		return _failure("unloaded", "Fit a magazine before loading")
	var layout := Rails.resolve(s.id,parts,positions)
	if not layout.missing.is_empty():
		var lost: String = layout.missing.front()
		if edited == "magnifier":
			return _failure("clearance", "The optic and magnifier need a longer top rail", lost)
		if Rails.rail(s.id,parts,lost).is_empty():
			if s.id == "rifle_rem700" and lost == "under":
				return _failure("rail", "Fit a railed chassis first", lost)
			return _failure("rail", "No compatible mounting surface on this build", lost)
		return _failure("clearance", "Insufficient rail clearance for the %s" % LABEL[lost].to_lower(), lost)
	if edited == "":
		for k in positions:
			if layout.seats.get(k,{}).get("key",[]) != [positions[k][0],int(positions[k][1])]:
				return _failure("position", "Check rail positions", k)
	return {"code":"ok", "message":"", "slot":edited, "plan":{"parts":parts,"positions":layout.positions,"out":[]}}

## Complete or intentionally stripped. Assembly orders also require a barrel and magazine.
static func validate_build(s: ItemStack) -> String:
	if not moddable(s):
		return "Unknown weapon"
	return _check(s,s.parts,s.rail_positions).message if s.unresolved_parts.is_empty() else UNRESOLVED

## Compatibility only. Callers own access, stock and pricing. Replacements never
## discard children. Explicit removal returns the entire cascade for review.
static func evaluate(s: ItemStack, slot: String, part: ItemStack, operation := "fit") -> Dictionary:
	if not moddable(s):
		return _failure("weapon", "Unknown weapon")
	if not s.unresolved_parts.is_empty():
		return _failure("unknown", UNRESOLVED)
	if slot not in ORDER:
		return _failure("slot", "Wrong slot")
	if operation == "remove" and part == null:
		if not s.parts.has(slot):
			return _failure("empty", "Nothing fitted")
		if slot == "magazine" and s.rounds > 0:
			return _failure("loaded", "Unload rounds first")
		var removal := removal_plan(s,slot)
		var checked := _check(s,removal.parts,removal.positions)
		if checked.code == "ok":
			checked.plan.out = removal.out
		return checked
	if operation != "fit" or part == null or part_of(part).is_empty():
		return _failure("unknown", "Unknown attachment")
	if part_of(part).get("slot") != slot:
		return _failure("slot", "Wrong slot")
	if not matches_host(s.def().weapon,part_of(part)):
		return _failure("host", "Does not fit this weapon")
	if slot == "magazine" and s.rounds > 0 and s.parts.get(slot) != part:
		return _failure("loaded", "Unload rounds first")
	var parts := s.parts.duplicate()
	parts[slot] = part
	var positions := s.rail_positions.duplicate()
	if s.parts.get(slot) != part:
		positions.erase(slot)
	var result := _check(s,parts,positions,slot)
	if result.code == "ok" and s.parts.has(slot) and s.parts[slot] != part:
		result.plan.out.append(s.parts[slot])
	# Furniture swaps have always returned accessories that lose their
	# mounting surface. Expose those returns in both editors. A named parent
	# requirement (e.g. the long barrel) is still a hard conflict.
	elif result.code in ["closed","rail","clearance"] and slot in ["mount","stock","handguard"] and result.slot != slot and s.parts.has(slot):
		var cascade := removal_plan(s,slot,part)
		if cascade.parts.get(slot) == part:
			var check := _check(s,cascade.parts,cascade.positions)
			if check.code == "ok":
				check.plan.out = cascade.out
				return check
	return result

static func returns_hint(s: ItemStack, slot: String, part: ItemStack) -> String:
	var result := evaluate(s,slot,part,"fit" if part else "remove")
	if result.code != "ok":
		return result.message
	return _returns(s,slot,result.plan.out)

static func _returns(s: ItemStack, slot: String, displaced: Array) -> String:
	var extras: Array = displaced.filter(func(p): return p != s.parts.get(slot))
	if extras.is_empty():
		return ""
	return "Also removes " + ", ".join(extras.map(func(p): return ItemDB.display_name(p.id)))

static func empty_hint(s: ItemStack, slot: String) -> String:
	if slot == "riser":
		if slot not in slots(s):
			return "Fit an optic first."
		return "The riser needs more rail space. Try removing the magnifier."
	if slot == "magazine" and s.rounds > 0:
		return "Unload rounds first."
	if slot not in slots(s):
		return "Integrated. No interchangeable parts." if slot != "" else "No attachment slots."
	var text := "No compatible attachments for this slot."
	for p in s.parts.values():
		if slot in part_of(p).get("blocks",[]):
			return text + " Remove the %s first." % ItemDB.display_name(p.id)
	return text

## UI catalog order remains stable. No ownership or pricing filters here.
static func compatible_ids(s: ItemStack, slot: String, hints: Variant = null) -> Array:
	var ids := []
	if slot not in slots(s):
		return ids
	for id in ItemDB.items:
		var p: Dictionary = ItemDB.items[id].get("part",{})
		if p.get("slot") != slot or not matches_host(s.def().weapon,p):
			continue
		var result := evaluate(s,slot,ItemStack.create(id))
		if result.code == "ok":
			ids.append(id)
			if hints is Dictionary:
				hints[id] = _returns(s,slot,result.plan.out)
	return ids

static func refusal(s: ItemStack, part: ItemStack) -> String:
	return evaluate(s,part_of(part).get("slot",""),part).message

## Remove explicitly, or restore legacy layouts with no slot selected.
## Retain each detached stack. Recheck after every loss of a parent.
static func removal_plan(s: ItemStack, slot := "", replacement: ItemStack = null) -> Dictionary:
	var parts := s.parts.duplicate()
	var positions := s.rail_positions.duplicate()
	var out := []
	var lost := slot
	while true:
		if parts.has(lost):
			out.append(parts[lost])
			parts.erase(lost)
		positions.erase(lost)
		if replacement:
			parts[slot] = replacement
			replacement = null
		var result := _check(s,parts,positions)
		if result.code == "ok":
			result.plan.out = out
			return result.plan
		if not result.slot is String and not result.slot is StringName:
			break
		lost = result.slot
		if result.code == "position" or not parts.has(lost):
			break
		if result.code == "clearance" and lost == "optic" and parts.has("magnifier"):
			lost = "magnifier"
	return {"parts":parts,"out":out,"positions":Rails.resolve(s.id,parts,positions).positions}

static func would_remove(s: ItemStack, slot: String) -> Array:
	var result := evaluate(s,slot,null,"remove")
	return result.plan.get("out",[])

## Fits `part`, taken from whichever of `grids` holds it. Everything displaced goes back into the
## grids; if it does not all fit, nothing changes. Returns "" or why not.
static func fit(s: ItemStack, part: ItemStack, grids: Array) -> String:
	var result := evaluate(s,part_of(part).get("slot",""),part)
	if result.code != "ok":
		return result.message
	var from: InvGrid = null
	for g in grids:
		if g.contains(part):
			from = g
	if from == null:
		return "That part is gone"
	if part in s.parts.values():
		return "Already fitted"
	return _exchange(s,result.plan,grids,from,part)

## Takes off a slot's part, and whatever was mounted to it. All or nothing.
static func remove(s: ItemStack, slot: String, grids: Array) -> String:
	var result := evaluate(s,slot,null,"remove")
	if result.code != "ok":
		return result.message
	return _exchange(s,result.plan,grids)

## Only single, non-stackable attachments move. Stage their exact cells without
## emitting grid signals until the complete build and all returns are in place.
static func _exchange(s: ItemStack, plan: Dictionary, grids: Array, source: InvGrid = null, part: ItemStack = null) -> String:
	var original := s.parts
	var before := {}
	var changed := {}
	for g in grids:
		if not before.has(g):
			before[g] = g.entries
			g.entries = g.entries.duplicate()
		if g.contains(s):
			changed[g] = true
	if source:
		source.entries.erase(source.find_entry(part))
		changed[source] = true
	s.parts = plan.parts
	var error := ""
	for stack in plan.out:
		var placed := false
		for g in grids:
			var space: Dictionary = g.find_space(stack)
			if not space.is_empty():
				g.entries.append({"stack":stack,"pos":space.pos,"rot":space.rot})
				changed[g] = true
				placed = true
				break
		if not placed:
			error = "No room for what comes off"
			break
	for g in changed:
		if not g.room_for(0):
			error = "Storage weight limit exceeded"
	for g in before:
		if error != "" or not changed.has(g):
			g.entries = before[g]
	# The trial build was only for checking storage mass. Compare the
	# actual receiver to the proposed parts once at commit.
	s.parts = original
	if error != "":
		return error
	_commit(s,plan)
	for g in changed:
		g.changed.emit()
	return ""

static func _commit(s: ItemStack, plan: Dictionary) -> void:
	if s.parts != plan.parts:
		var changes := []
		for slot in plan.parts:
			if plan.parts[slot] != s.parts.get(slot):
				changes.append("fitted/" + plan.parts[slot].id)
		if changes.is_empty() and plan.out.size() == 1:
			changes.append("removed/" + plan.out.front().id)
		preload("res://scripts/inventory/service_record.gd").work_on(s, "changes", changes[0] if changes.size() == 1 else "fit")
	for p in plan.out:
		if AROptic.is_ar(p.id):
			AROptic.stow(p)
		p.found_in_raid = p.found_in_raid or s.found_in_raid
	s.parts = plan.parts
	s.rail_positions = plan.positions.duplicate(true)

## Whether the fixed or folding sights line up: a rear sight and something in front of it.
static func irons(s: ItemStack) -> bool:
	if not moddable(s):
		return true
	if s.def().weapon.get("no_irons", false):
		return false
	if not "rear" in slots(s):
		return true
	var rear := _find(s, "rear")
	if rear == null:
		return false
	if part_of(rear).get("paired_irons", false):
		return true
	var hg := _find(s, "handguard")
	if bool(part_of(rear).get("own_front", false)):
		return hg != null and bool(part_of(hg).get("front_rail", false))
	var barrel := _find(s, "barrel")
	return barrel != null and bool(part_of(barrel).get("front_sight", false)) and not (hg != null and bool(part_of(hg).get("hides_front", false)))

static func magnified(s: ItemStack) -> bool:
	return s.parts.has("magnifier") and part_of(s.parts.magnifier).get("sight", "") == "scope"

static func riser_magnification(s: ItemStack) -> float:
	return float(part_of(_find(s, "riser")).get("magnification", 1.0)) if s else 1.0

static func _view_optic(s: ItemStack) -> ItemStack:
	return s.parts.magnifier if magnified(s) else s.parts.get("optic")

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

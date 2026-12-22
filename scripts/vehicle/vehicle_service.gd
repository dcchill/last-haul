class_name VehicleService
extends RefCounted
## Work done on a vehicle: fitting and removing parts, repairs and refuelling. Every change
## checks everything first and then moves items and condition in one step, so nothing is
## duplicated or lost. `place` is "field" in a raid and "garage" at home.

const FIELD := "field"
const GARAGE := "garage"
const POUR_SECONDS := 5.0
const FIELD_NOISE := 9.0

## What F (or sprint and F, `remove`) would do at a slot:
## {"verb": install|replace|repair|remove|"", "why": reason when "", "seconds": float,
##  "stack": the carried part used by install and replace}.
static func plan(v: Vehicle, id: String, loadout: Loadout, place := FIELD, remove := false) -> Dictionary:
	var st := v.state
	var slot := st.slot(id)
	var part := st.part_of(id)
	if st.destroyed():
		return _no("Wrecked beyond repair")
	if v.occupant != null or v.speed_kmh() > Vehicle.EXIT_KMH:
		return _no("Not while someone is aboard")
	# A lock keeps out what is behind the doors.
	if v.access.locked and slot.has("door"):
		return _no("Locked")
	if part.engine_off and (v.drive.engine_running or v.drive.cranking > 0.0):
		return _no("Stop the engine first")
	var swap_ok: bool = part.replaceable and (place == GARAGE or part.field_swap)
	if remove:
		if not part.replaceable or not st.installed(id):
			return _no("Nothing to take off")
		if not swap_ok:
			return _no("Removing it needs a garage")
		if not _has_tool(loadout, part.swap_tool):
			return _no(_need(part.swap_tool))
		var out := ItemStack.create(st.parts[id].item)
		if not loadout.can_store(out):
			return _no("No room to carry it")
		return {"verb": "remove", "why": "", "seconds": float(part.swap_s)}
	var spare := find_part(v, id, loadout)
	if not st.installed(id):
		if spare == null:
			return _no("Needs a %s" % part.name)
		if not swap_ok:
			return _no("Fitting it needs a garage")
		if not _has_tool(loadout, part.swap_tool):
			return _no(_need(part.swap_tool))
		return {"verb": "install", "why": "", "seconds": float(part.swap_s), "stack": spare}
	var c := st.condition(id)
	var repair: Dictionary = part.get("repair", {})
	var cap := 1.0 if place == GARAGE else float(repair.get("field_cap", 0.0))
	var repairable: bool = not repair.is_empty() and c < cap - 0.001 and (place == GARAGE or c >= float(repair.field_from))
	var better := spare != null and spare.durability / 100.0 > c + 0.05
	# A spare that beats what a repair could reach is the better job.
	if better and swap_ok and _has_tool(loadout, part.swap_tool) and (not repairable or spare.durability / 100.0 > minf(cap, c + float(repair.get("gain", 0.0)))):
		return {"verb": "replace", "why": "", "seconds": float(part.swap_s) * 1.5, "stack": spare}
	if repairable:
		if not _has_tool(loadout, repair.tool):
			return _no(_need(repair.tool))
		for mat: String in repair.materials:
			if loadout.count_item(mat) < int(repair.materials[mat]):
				return _no("Needs %s" % materials_text(repair.materials))
		return {"verb": "repair", "why": "", "seconds": float(repair.s)}
	if c >= 0.999:
		return _no("")
	if better and not swap_ok:
		return _no("Replacing it needs a garage")
	return _no("Needs a garage" if place == FIELD else "Needs a new %s" % part.name)

## Carries out the plan. False when there was nothing to do.
static func perform(v: Vehicle, id: String, loadout: Loadout, place := FIELD, remove := false) -> bool:
	var p := plan(v, id, loadout, place, remove)
	var st := v.state
	match p.verb:
		"remove":
			var before: Dictionary = st.parts[id].duplicate()
			var fuel := st.fuel_l
			if not loadout.add_auto(st.remove(id)):
				st.parts[id] = before
				st.fuel_l = fuel
				return false
		"install":
			if not loadout.remove_stack(p.stack):
				return false
			st.install(id, p.stack)
		"replace":
			if not loadout.remove_stack(p.stack):
				return false
			var fuel := st.fuel_l
			var old := st.remove(id)
			if not loadout.add_auto(old):
				st.install(id, old)
				st.fuel_l = fuel
				loadout.add_auto(p.stack)
				return false
			st.install(id, p.stack)
		"repair":
			var repair: Dictionary = st.part_of(id).repair
			var cap := 1.0 if place == GARAGE else float(repair.field_cap)
			for mat: String in repair.materials:
				loadout.take_item(mat, int(repair.materials[mat]))
			st.parts[id].condition = minf(cap, st.condition(id) + float(repair.gain))
		_:
			return false
	var action := "replacement" if p.verb == "replace" else String(p.verb)
	preload("res://scripts/inventory/service_record.gd").record(st.service, "changes" if action == "remove" else "services", action + "/" + st.slot(id).part)
	v.refresh()
	return true

static func compatible(v: Vehicle, id: String, stack: ItemStack) -> bool:
	var fit: Dictionary = stack.def().get("vehicle_part", {})
	if fit.is_empty() or fit.part != v.state.slot(id).part:
		return false
	if fit.has("sizes") and v.def.size not in fit.sizes:
		return false
	if fit.has("classes") and v.def["class"] not in fit.classes:
		return false
	return not fit.has("fuel") or fit.fuel == v.def.fuel.type

## The best carried part that fits the slot, or null.
static func find_part(v: Vehicle, id: String, loadout: Loadout) -> ItemStack:
	var best: ItemStack = null
	for s: ItemStack in _carried(loadout):
		if compatible(v, id, s) and (best == null or s.durability > best.durability):
			best = s
	return best

# ------------------------------------------------------------------ fuel

## A carried can with something in it, the right fuel first. Null when there is none.
static func find_can(v: Vehicle, loadout: Loadout) -> ItemStack:
	var wrong: ItemStack = null
	for s: ItemStack in _carried(loadout):
		var fuel: Dictionary = s.def().get("fuel", {})
		if fuel.is_empty() or s.durability <= 0.01:
			continue
		if fuel.type == v.def.fuel.type:
			return s
		wrong = s
	return wrong

static func refuel_blocker(v: Vehicle, can: ItemStack) -> String:
	if can == null:
		return "You have no fuel"
	if can.def().fuel.type != v.def.fuel.type:
		return "It takes %s, not %s" % [v.def.fuel.type, can.def().fuel.type]
	if v.drive.engine_running or v.drive.cranking > 0.0:
		return "Stop the engine first"
	if v.state.fuel_capacity() <= 0.0:
		return "There is no fuel tank"
	if v.state.fuel_l >= v.state.fuel_capacity() - 0.05:
		return "The tank is full"
	return ""

## Pours as much as fits. Returns the litres moved; the can keeps the rest.
static func refuel(v: Vehicle, loadout: Loadout) -> float:
	var can := find_can(v, loadout)
	if refuel_blocker(v, can) != "":
		return 0.0
	var moved := minf(can.durability, v.state.fuel_capacity() - v.state.fuel_l)
	can.durability -= moved
	v.state.fuel_l += moved
	loadout.changed.emit()
	v.refresh()
	return moved

# ------------------------------------------------------------------ helpers

static func materials_text(materials: Dictionary) -> String:
	var out: Array[String] = []
	for mat: String in materials:
		out.append("%d %s" % [int(materials[mat]), ItemDB.display_name(mat).to_lower()])
	return ", ".join(out)

static func _carried(loadout: Loadout) -> Array:
	var out := []
	for g: InvGrid in loadout.carried_grids():
		out.append_array(g.stacks())
	if loadout.hands != null:
		out.append(loadout.hands)
	return out

static func _has_tool(loadout: Loadout, tool: String) -> bool:
	return tool == "" or loadout.count_item(tool) > 0

static func _need(tool: String) -> String:
	return "Needs a %s" % ItemDB.display_name(tool).to_lower()

static func _no(why: String) -> Dictionary:
	return {"verb": "", "why": why, "seconds": 0.0}

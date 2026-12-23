extends RefCounted
## A station has to be installed in the host's accessible quarters. Recheck at
## commit time so a stale panel cannot operate a moved or dismantled piece.
const Case := preload("res://scripts/build/field_case.gd")
const Record := preload("res://scripts/inventory/service_record.gd")
const WRITE_ERROR := "Couldn't save. Nothing moved."
const OUT_OF_REACH := "Move closer to the station."
var piece: BuildPiece
var iid: String
var state: BuildState

func _init(source: BuildPiece) -> void:
	piece = source
	iid = source.iid
	state = source.world.service.st()

func ready(cap: String) -> bool:
	if not is_instance_valid(piece) or not piece.is_inside_tree() or piece.is_queued_for_deletion():
		return false
	var w := piece.world
	if w.service.profile != Profile or not Coop.authority() or Profile.coop_pending or Profile.raid_in_progress:
		return false
	if not is_instance_valid(w.player) or w.player.global_position.distance_to(piece.global_position) > w.player.interaction_range + 1.0:
		return false
	var i := piece.inst()
	return not i.is_empty() and i.phase == "completed" and i.upgrade.is_empty() and state.room_unlocked(i.room) \
			and not BuildDefs.capability(BuildDefs.buildable(i.def),cap).is_empty()

func slots() -> Dictionary:
	return state.displays.get(iid, {})

func _publish(kind: String) -> void:
	Profile.stash.changed.emit()
	piece.world.service.changed.emit(kind, iid)

## Both directions use an exact, non-mergeable stack. Suppress intermediate
## inventory notifications until the two locations are durably committed.
func move(slot: String, stack: ItemStack, to_case: bool) -> String:
	if not ready("display"):
		return OUT_OF_REACH
	if slot not in Case.SLOTS or not stack:
		return "Choose an item and a compartment."
	var current := slots()
	var stash := Profile.stash
	var before := stash.entries.duplicate()
	var old_id := stack.market_id
	var known := state.catalogued.has(stack.id)
	if to_case:
		if not stash.contains(stack) or current.has(slot) or not Case.eligible(stack):
			return "Check the stash and the empty spaces in the case."
		var model := Case.model(stack,slot)
		if not model:
			return "That won't fit in this compartment."
		model.free()
		Record.identify(stack)
		stash.set_block_signals(true)
		stash.remove(stack)
		current[slot] = stack
		state.catalogued[stack.id] = true
	else:
		if current.get(slot) != stack or stash.contains(stack):
			return "That item has moved."
		var spot := stash.find_space(stack)
		if spot.is_empty():
			return "Make room in the stash first."
		stash.set_block_signals(true)
		if not stash.place(stack, spot.pos, spot.rot):
			stash.set_block_signals(false)
			return "Make room in the stash first."
		current.erase(slot)
	if current.is_empty():
		state.displays.erase(iid)
	else:
		state.displays[iid] = current
	if not Profile.save():
		stash.entries = before
		stack.market_id = old_id
		if to_case:
			current.erase(slot)
			if current.is_empty():
				state.displays.erase(iid)
			if not known:
				state.catalogued.erase(stack.id)
		else:
			current[slot] = stack
			state.displays[iid] = current
		stash.set_block_signals(false)
		return WRITE_ERROR
	stash.set_block_signals(false)
	_publish("display")
	return ""

func tier() -> int:
	return int(BuildDefs.capability(BuildDefs.buildable(piece.inst().def),"crafting").get("tier",0))

func weapons() -> Array:
	var selection := []
	for slot in ["primary", "secondary"]:
		var gun := Profile.loadout.get_slot(slot)
		if gun and gun.def().has("weapon"):
			selection.append(gun)
	if tier() >= 2:
		for gun in Profile.stash.stacks():
			if gun.def().has("weapon"):
				selection.append(gun)
	return selection

func maintenance_targets() -> Array:
	var targets := weapons()
	if tier() >= 2:
		for part in Profile.stash.stacks():
			if AROptic.is_ar(part.id):
				targets.append(part)
	return targets

## The bench rechecks both the exact hardware and the displayed price.
## No spare battery item is created. The sealed pack charges in place.
func service_optic(target: ItemStack, part: ItemStack, repair: bool, quote: int) -> String:
	if not ready("crafting"):
		return OUT_OF_REACH
	if not part or not AROptic.is_ar(part.id) or target not in maintenance_targets() \
			or (target != part and AROptic.fitted(target) != part):
		return "Check the optic and its mount."
	var price := AROptic.repair_price(part) if repair else AROptic.recharge_price(part)
	if price <= 0 or price != quote:
		return "Check the current service price."
	if not Profile.can_afford(price):
		return "Need %s for service." % UITheme.money(price - Profile.currency)
	var stash := Profile.stash
	var entries := stash.entries.duplicate()
	if repair and AROptic.needs_processor(part):
		var index := entries.find_custom(func(e): return e.stack.id == AROptic.PROCESSOR)
		if index == -1:
			return "Put a photonic processor in the stash."
		stash.set_block_signals(true)
		stash.remove(entries[index].stack)
		stash.set_block_signals(false)
	var previous := [part.battery, part.optic, part.market_id, part.service.duplicate(true)]
	Profile.currency -= price
	if repair:
		part.optic = 1.0
	else:
		part.battery = 1.0
	Record.work_on(part, "services", "optic_repair" if repair else "recharge")
	if not Profile.save():
		Profile.currency += price
		stash.entries = entries
		part.battery = previous[0]
		part.optic = previous[1]
		part.market_id = previous[2]
		part.service = previous[3]
		return WRITE_ERROR
	Profile.changed.emit()
	_publish("maintenance")
	return "%s for %s." % ["Optic repaired" if repair else "Pack charged", UITheme.money(price)]

func service_weapon(gun: ItemStack, supply: ItemStack) -> String:
	if not ready("crafting"):
		return OUT_OF_REACH
	if not gun in weapons() or not supply or not supply.def().has("maintenance") or not Profile.stash.contains(supply):
		return "Check the weapon and supplies."
	if AROptic.supply_blocked(gun, supply.def().maintenance.kind):
		return "Use the optic service controls above."
	var before := {}
	for field in ["lube","lube_level","fouling","moisture","temp_c","optic","battery","jam","service","market_id"]:
		before[field] = gun.service.duplicate(true) if field == "service" else gun.get(field)
	var survivor := Profile.character
	var progress := survivor.to_dict()
	var thrift := survivor._thrift.duplicate()
	var message := PlayerCondition.service(gun,supply,survivor)
	if before.keys().all(func(field): return gun.get(field) == before[field]):
		return "No work needed. Supplies kept."
	var stash := Profile.stash
	var entries := stash.entries.duplicate()
	var count := supply.count
	stash.set_block_signals(true)
	if not survivor.thrift("service", survivor.mod("service_save")):
		if count > 1:
			supply.count -= 1
		else:
			stash.remove(supply)
	if not Profile.save():
		for field in before:
			gun.set(field,before[field])
		survivor.from_dict(progress)
		survivor._thrift = thrift
		supply.count = count
		stash.entries = entries
		stash.set_block_signals(false)
		return WRITE_ERROR
	stash.set_block_signals(false)
	_publish("maintenance")
	return message

extends RefCounted
## The dispatch desk controls the same records as field recovery and the
## hangar. A displayed offer is good for the shown condition and loadout.

static func quote(p: Object, rec: Dictionary, air: bool) -> Dictionary:
	return {
		"uid": rec.uid, "air": air, "state": rec.data.get("state", {}).duplicate(true),
		"status": rec.get("status", ""), "loadout": p.loadout.to_dict(),
		"vehicle": p.selected_vehicle, "aircraft": p.selected_aircraft, "raid": p.raid_counter,
	}

static func submit(p: Object, offer: Dictionary, action: String, part := "") -> String:
	if p.raid_in_progress or p.coop_pending or not Coop.authority():
		return "Only the owner can use the desk between deployments."
	var air: bool = offer.air
	var rec := AircraftHangar.record(p, offer.uid) if air else VehicleGarage.record(p, offer.uid)
	if rec.is_empty() or quote(p, rec, air) != offer:
		return "The work order changed. Check the bay again."
	if offer.state.is_empty():
		return "Condition unavailable. Check the bay again."
	if air and rec.status != AircraftHangar.STORED:
		return "Recover the aircraft first."
	if not air and action != "select" and not VehicleGarage.service_ready(p):
		return "Build a garage dispatch desk first."

	# Defer notifications until the profile image, including the service
	# record, is durable. On failure reinstate the original grids and stack
	# references so the open bunker and carried inventory stay connected.
	var before: Dictionary = rec.data.duplicate(true)
	var cash: int = p.currency
	var items := {}
	var grids := {}
	var hands: ItemStack = p.loadout.hands
	var blocked := []
	for source in BuildInventory.new(p).sources():
		var grid: InvGrid = source.grid
		grids[grid] = grid.entries.duplicate(true)
		for s: ItemStack in grid.stacks():
			items[s] = [s.count, s.durability]
	for owner in grids.keys() + [p.loadout, p]:
		if not owner.is_blocking_signals():
			owner.set_block_signals(true)
			blocked.append(owner)
	var result := _apply(p, rec, air, action, part)
	var problem := ""
	if not result.ok:
		problem = result.get("reason", "Service unavailable.")
	elif not p.save():
		problem = "Save failed. Work cancelled."
	if not problem.is_empty():
		p.currency = cash
		p.selected_vehicle = offer.vehicle
		p.selected_aircraft = offer.aircraft
		p.loadout.hands = hands
		rec.data = before
		for grid in grids:
			grid.entries = grids[grid]
		for s in items:
			s.count = items[s][0]
			s.durability = items[s][1]
	for owner in blocked:
		owner.set_block_signals(false)
	if problem.is_empty():
		if action in ["part", "fuel", "mod", "paint"]:
			for grid in grids:
				grid.changed.emit()
			p.loadout.changed.emit()
		p.changed.emit()
	return problem

static func _apply(p: Object, rec: Dictionary, air: bool, action: String, part: String) -> Dictionary:
	var uid: String = rec.uid
	if air:
		match action:
			"select": return AircraftHangar.select(p, "" if p.selected_aircraft == uid else uid)
			"repair": return AircraftHangar.repair(p, uid)
			"fuel": return AircraftHangar.refuel(p, uid)
	else:
		match action:
			"select": return {"ok":VehicleGarage.select(p, "" if p.selected_vehicle == uid else uid)}
			"repair": return VehicleGarage.overhaul(p, uid)
			"fuel": return VehicleGarage.refuel(p, uid, INF)
			"mod": return VehicleGarage.fit_mod(p, uid, part)
			"paint": return VehicleGarage.set_paint(p, uid, part)
			"part":
				var v := VehicleGarage.build(rec)
				if v != null:
					var ok := v.state.parts.has(part) and VehicleService.perform(v, part, p.loadout, VehicleService.GARAGE)
					if ok:
						rec.data = v.to_dict()
					v.free()
					return {"ok":ok, "reason":"Check tools, parts and space in your pack."}
	return {"ok":false, "reason":"Unknown work order."}

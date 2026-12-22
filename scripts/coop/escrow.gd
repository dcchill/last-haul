extends RefCounted
## Host tracks input material on live objects only. The durable, owner-local
## reserve is outside all inventory grids, so trade and crafting cannot see it.
const KEY := "coop_reserve_v1"
const Manifest := preload("res://scripts/coop/manifest.gd")

static func roots(kit: Loadout) -> Array:
	var out := kit.pockets.stacks()
	for key in Loadout.SLOTS+["hands"]:
		if kit.get_slot(key):
			out.append(kit.get_slot(key))
	return out

static func _mark(s: ItemStack, slot: String) -> void:
	if slot!="":
		s.found_in_raid = false
	s.raid_origin = slot
	s.round_origins.clear()
	for i in s.rounds:
		s.round_origins.append(slot)
	for part in s.parts.values():
		_mark(part,slot)
	if s.contents:
		for nested in s.contents.stacks():
			_mark(nested,slot)

static func deploy(kit: Loadout, slot: String) -> void:
	for s in roots(kit):
		_mark(s,slot)

static func unloaded(s: ItemStack) -> Array:
	var counts := {}
	for i in s.rounds:
		var source: String = s.round_origins[i] if i < s.round_origins.size() else s.raid_origin
		counts[source] = counts.get(source,0)+1
	var stacks := []
	for source in counts:
		while counts[source]>0:
			var loose := ItemStack.create(s.ammo_type,counts[source])
			loose.raid_origin = source
			stacks.append(loose)
			counts[source] -= loose.count
	return stacks

static func _dependency(source: String, receiver: String, confirmed: Dictionary) -> String:
	return "" if source == receiver or confirmed.has(source) else source

## A field recovery is a snapshot, not a delivery. A bag or weapon with any
## unresolved material stays together and accessible to the players still out.
static func pending(s: ItemStack, receiver: String, confirmed: Dictionary) -> bool:
	if _dependency(s.raid_origin, receiver, confirmed) != "":
		return true
	for origin in s.round_origins:
		if _dependency(origin, receiver, confirmed) != "":
			return true
	for part: ItemStack in s.parts.values():
		if pending(part, receiver, confirmed):
			return true
	if s.contents:
		for child: ItemStack in s.contents.stacks():
			if pending(child, receiver, confirmed):
				return true
	return false

## Split only across ownership boundaries. Independent contents from a
## dependent bag go to the owner's delivery reserve with no prerequisite.
static func _partition(s: ItemStack, parent: String, receiver: String, confirmed: Dictionary, parcels: Array) -> bool:
	var source := _dependency(s.raid_origin,receiver,confirmed)
	if s.contents:
		for child in s.contents.stacks():
			if _partition(child,source,receiver,confirmed,parcels):
				s.contents.remove(child)
	for key in s.parts.keys():
		if _partition(s.parts[key],source,receiver,confirmed,parcels):
			s.parts.erase(key)
			s.rail_positions.erase(key)
	if s.rounds>0:
		for ammo in unloaded(s):
			if _partition(ammo,source,receiver,confirmed,parcels):
				s.rounds -= ammo.count
	if WeaponParts.moddable(s) and WeaponParts.validate_build(s) != "":
		# A borrowed parent can leave a child (or loaded rounds) without a
		# seat. The remaining items already share this receiver's claim.
		var plan := WeaponParts.removal_plan(s)
		WeaponParts._commit(s,plan)
		for part in plan.out:
			parcels.append({"source":source,"item":part.to_dict()})
		if WeaponParts.needs_magazine(s) and s.rounds > 0:
			for ammo in unloaded(s):
				parcels.append({"source":source,"item":ammo.to_dict()})
			s.rounds = 0
	s.raid_origin = ""
	s.round_origins.clear()
	if source == parent:
		return false
	parcels.append({"source":source,"item":s.to_dict()})
	return true

static func partition(kit: Loadout, receiver: String, confirmed: Dictionary) -> Array:
	var parcels := []
	for s in roots(kit):
		if _partition(s,"",receiver,confirmed,parcels):
			kit.remove_stack(s)
	return parcels

static func partition_cargo(grid: InvGrid, receiver: String, confirmed: Dictionary) -> Array:
	var parcels := []
	for s in grid.stacks():
		if _partition(s,"",receiver,confirmed,parcels):
			grid.remove(s)
	return parcels

static func reserve(profile: Node, raid: String, receiver: String, parcels: Array) -> bool:
	if parcels.is_empty():
		return true
	var waiting: Dictionary = profile.flags.get(KEY,{}).duplicate(true)
	for i in parcels.size():
		var parcel = parcels[i]
		if not parcel is Dictionary or not parcel.get("source") in ["","1","2","3","4","5","6"] or not Manifest.item(parcel.get("item"),0):
			return false
		var id := "%s/%s/%d" % [raid,receiver,i]
		waiting[id] = {"raid":raid,"source":parcel.source,"item":parcel.item}
	profile.flags[KEY] = waiting
	return true

## Commit the grant and removal of its claim in one image replacement.
## Retry released parcels on a later bunker visit if all grids were full.
static func deliver(profile: Node, raid: String, proofs: Dictionary, close: bool) -> Dictionary:
	var summary := {"delivered":0,"cancelled":0,"pending":0}
	if not profile.flags.has(KEY) or profile.coop_pending:
		return summary
	var before: Dictionary = profile.to_dict()
	var waiting: Dictionary = profile.flags[KEY]
	var dirty := false
	for id in waiting.keys():
		var parcel: Dictionary = waiting[id]
		if parcel.source != "":
			if parcel.raid != raid:
				continue
			if not proofs.has(parcel.source):
				if close:
					waiting.erase(id)
					dirty = true
					summary.cancelled += 1
				continue
			parcel.source = ""
			dirty = true
		var s := ItemStack.from_dict(parcel.item)
		if s == null:
			continue
		_mark(s,"")
		_clean(s)
		if profile.store_item(s):
			waiting.erase(id)
			dirty = true
			summary.delivered += 1
	summary.pending = waiting.size()
	if dirty:
		if waiting.is_empty():
			profile.flags.erase(KEY)
		if not profile.save():
			profile.from_dict(before)
			return {"error":true,"pending":profile.flags[KEY].size(),"delivered":0,"cancelled":0}
	return summary

static func _clean(s: ItemStack) -> void:
	s.found_in_raid = false
	Reliability.settle_between_raids(s)
	if s.contents:
		for nested in s.contents.stacks():
			_clean(nested)

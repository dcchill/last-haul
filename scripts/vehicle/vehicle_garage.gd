class_name VehicleGarage
extends RefCounted
## The vehicles the player owns and what can be done to them at home: storage in bays,
## choosing which one deploys, overhauls, refuelling, modifications and paint, and settling
## what a raid did to the one that went out. Records live in Profile.vehicles
## ({"uid", "type", "data": Vehicle.to_dict()}), so nothing here needs a vehicle in a scene
## unless one is being worked on. `p` is the Profile (a throwaway one in tests).

const FUEL_ITEM := "fuel_gasoline"
const Log := preload("res://scripts/inventory/service_record.gd")

static func cfg() -> Dictionary:
	return VehicleDB.data().get("garage", {})

static func new_uid() -> String:
	return "veh-%d-%d" % [int(Time.get_unix_time_from_system()), randi() % 1000000]

# ------------------------------------------------------------------ bays

## Garage dispatch desks standing finished in the bunker.
static func equipment(p: Object) -> int:
	var n := 0
	for inst: Dictionary in p.bunker.instances.values():
		if String(inst.get("def", "")) == String(cfg().bay_item) and String(inst.get("phase", "")) == "completed":
			n += 1
	return n

## Places to keep a vehicle: one is always available, each desk adds more.
static func capacity(p: Object) -> int:
	var b: Dictionary = cfg().bays
	return mini(int(b.max), int(b.base) + equipment(p) * int(b.per_bay))

## Work on stored vehicles needs the desk.
static func service_ready(p: Object) -> bool:
	return equipment(p) > 0

static func find(p: Object, uid: String) -> int:
	for i in p.vehicles.size():
		if p.vehicles[i].uid == uid:
			return i
	return -1

static func record(p: Object, uid: String) -> Dictionary:
	var i := find(p, uid)
	return p.vehicles[i] if i >= 0 else {}

## Keeps a vehicle. Returns its uid, or "" when every bay is taken.
static func store(p: Object, type: String, data: Dictionary, uid := "") -> String:
	var i := find(p, uid) if uid != "" else -1
	if i >= 0:
		p.vehicles[i] = {"uid": uid, "type": type, "data": data.duplicate(true)}
		return uid
	if p.vehicles.size() >= capacity(p):
		return ""
	var id := uid if uid != "" else new_uid()
	p.vehicles.append({"uid": id, "type": type, "data": data.duplicate(true)})
	return id

static func scrap(p: Object, uid: String) -> bool:
	var i := find(p, uid)
	if i < 0:
		return false
	p.vehicles.remove_at(i)
	if p.selected_vehicle == uid:
		p.selected_vehicle = ""
	return true

## Chooses the vehicle that goes out on the next deployment ("" for none).
static func select(p: Object, uid: String) -> bool:
	if uid != "" and find(p, uid) < 0:
		return false
	p.selected_vehicle = uid
	return true

static func name_of(rec: Dictionary) -> String:
	return String(VehicleDB.get_def(String(rec.type)).get("name", rec.type))

## A short line for lists.
static func summary(rec: Dictionary) -> String:
	var d: Dictionary = rec.data
	var st: Dictionary = d.get("state", {})
	var worst := 1.0
	for part: Dictionary in (st.get("parts", {}) as Dictionary).values():
		if String(part.get("item", "")) != "":
			worst = minf(worst, float(part.get("condition", 1.0)))
	var mods: Array = (st.get("mods", {}) as Dictionary).values()
	return "%s, fuel %.0f L, worst part %d%%, %.1f km%s" % [name_of(rec), float(st.get("fuel", 0.0)), roundi(worst * 100.0), float(st.get("km", 0.0)), (", " + ", ".join(mods)) if not mods.is_empty() else ""]

# ------------------------------------------------------------------ raid

static func departure_note(p: Object, zone: String) -> String:
	if not Coop.authority():
		return ""
	var lines := PackedStringArray()
	var ground := record(p, p.selected_vehicle)
	if not ground.is_empty():
		if zone in ["whiteout", "woodlands"]:
			lines.append("%s selected. No road exit here. Leave it in the garage to keep it." % name_of(ground))
		else:
			lines.append("%s selected. Drive it out or lose it." % name_of(ground))
	var air := AircraftHangar.record(p, p.selected_aircraft)
	if not air.is_empty() and AircraftDB.supports(air.type, zone):
		var fee := int(AircraftHangar.cfg().get("deploy_fee_scrip", 0))
		lines.append("%s selected. Crew fee %d scrip." % [AircraftHangar.name_of(air), fee] if p.can_afford(fee) else "Not enough scrip for the flight crew. Aircraft stays home.")
	return "\n".join(lines)

## Marks the chosen vehicle as the one out on this deployment.
static func deploy(p: Object) -> void:
	p.deployed_vehicle = p.selected_vehicle if find(p, p.selected_vehicle) >= 0 else ""

## Builds the vehicle a record describes. Owned, so its key is never needed again.
static func build(rec: Dictionary) -> Vehicle:
	var v := Vehicle.create(String(rec.type))
	if v == null:
		return null
	v.from_dict(rec.data)
	v.access.owned = true
	v.access.locked = false
	v.access.authorized = true
	v.set_meta("garage_uid", String(rec.uid))
	return v

## A stored vehicle as scenery for the bunker's garage: frozen, with no doors, parts or physics to
## use. Add it to the tree and set its transform. Null when the type cannot be built.
static func display(rec: Dictionary) -> Vehicle:
	var v := build(rec)
	if v == null:
		return null
	for c in v.get_children():
		if c is VehicleInteractPoint or c is VehiclePartPoint:
			v.remove_child(c)
			c.queue_free()
	v._points.clear()
	v.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	v.freeze = true
	v.set_physics_process(false)
	v.set_process(false)
	return v

## Applies a finished raid to the vehicles. `result.vehicle` is {"uid", "type", "data"} for one
## that left with the player. Anything out that did not come home is gone.
static func settle(p: Object, result: Dictionary) -> void:
	var out: String = p.deployed_vehicle
	p.deployed_vehicle = ""
	var brought: Variant = result.get("vehicle")
	var kept := ""
	var lost_name := ""
	if String(result.get("outcome", "")) == "extracted" and brought is Dictionary and not (brought as Dictionary).is_empty():
		var b: Dictionary = brought
		var uid := String(b.get("uid", ""))
		kept = store(p, String(b.type), b.data, uid if uid == out else "")
		if kept == "":
			lost_name = "%s (no free bay)" % VehicleDB.get_def(String(b.type)).get("name", b.type)
		else:
			result["vehicle_kept"] = kept
			var saved: Dictionary = record(p, kept).data.get_or_add("state", {})
			Log.returned(saved.get_or_add("service", {}), result, uid.is_empty())
	if out != "" and kept != out:
		var rec := record(p, out)
		if not rec.is_empty():
			lost_name = name_of(rec)
			scrap(p, out)
	if lost_name != "":
		result["vehicle_lost"] = lost_name

# ------------------------------------------------------------------ work at the garage

## The set of things to do to the stored vehicle, each blocked or priced.
static func overhaul_cost(rec: Dictionary) -> int:
	var wear := 0.0
	for part: Dictionary in (rec.data.get("state", {}).get("parts", {}) as Dictionary).values():
		if String(part.get("item", "")) != "":
			wear += 1.0 - float(part.get("condition", 1.0))
	return ceili(wear * float(cfg().fee_scrip))

static func overhaul(p: Object, uid: String) -> Dictionary:
	if not service_ready(p):
		return _no("Build a garage dispatch desk first")
	var rec := record(p, uid)
	if rec.is_empty():
		return _no("No such vehicle")
	var cost := overhaul_cost(rec)
	if cost <= 0:
		return _no("Nothing needs doing")
	if not p.can_afford(cost):
		return _no("Needs %d scrip" % cost)
	p.spend(cost)
	for part: Dictionary in (rec.data.state.parts as Dictionary).values():
		# Parts that are not fitted stay missing: the garage mends, it does not supply.
		if String(part.get("item", "")) != "":
			part["condition"] = 1.0
	Log.record(rec.data.state.get_or_add("service", {}), "services", "overhaul")
	return {"ok": true, "cost": cost}

## Pours fuel from the stash and the bunker's containers into the stored tank.
static func refuel(p: Object, uid: String, litres: float) -> Dictionary:
	if not service_ready(p):
		return _no("Build a garage dispatch desk first")
	var rec := record(p, uid)
	if rec.is_empty():
		return _no("No such vehicle")
	var v := build(rec)
	var room := v.state.fuel_capacity() - v.state.fuel_l
	var want := minf(litres, room)
	if want < 0.5:
		v.free()
		return _no("The tank is full" if room < 0.5 else "Nothing to add")
	var inv := BuildInventory.new(p)
	var poured := 0.0
	# Cans are drawn one by one, so a part-used can gives only what it holds.
	for source in inv.sources():
		for e in (source.grid as InvGrid).entries.duplicate():
			var s: ItemStack = e.stack
			if s.id != FUEL_ITEM or poured >= want:
				continue
			var take := minf(s.durability, want - poured)
			s.durability -= take
			poured += take
			if s.durability <= 0.01:
				(source.grid as InvGrid).remove(s)
			else:
				(source.grid as InvGrid).changed.emit()
	if poured <= 0.0:
		v.free()
		return _no("No fuel in the stash")
	v.state.fuel_l += poured
	rec["data"] = v.to_dict()
	v.free()
	return {"ok": true, "litres": poured}

## Fits a modification, paying for it from the stash. Replaces what held the category.
static func fit_mod(p: Object, uid: String, mod_id: String) -> Dictionary:
	if not service_ready(p):
		return _no("Build a garage dispatch desk first")
	var rec := record(p, uid)
	if rec.is_empty():
		return _no("No such vehicle")
	var v := build(rec)
	var why := v.state.mod_blocker(mod_id)
	if why != "":
		v.free()
		return _no(why)
	var inv := BuildInventory.new(p)
	var plan := inv.plan_take(VehicleGarage.mod_cost(mod_id))
	if not plan.ok:
		v.free()
		return {"ok": false, "reason": "Missing %s" % VehicleService.materials_text(plan.missing), "missing": plan.missing}
	inv.apply_take(plan)
	v.state.fit_mod(mod_id)
	Log.record(v.state.service, "changes", "fit")
	v.refresh()
	rec["data"] = v.to_dict()
	v.free()
	return {"ok": true}

static func mod_cost(mod_id: String) -> Dictionary:
	return VehicleState.mod_def(mod_id).get("cost", {})

static func set_paint(p: Object, uid: String, paint_id: String) -> Dictionary:
	if not service_ready(p):
		return _no("Build a garage dispatch desk first")
	var rec := record(p, uid)
	var table: Dictionary = VehicleDB.data().get("paints", {})
	if rec.is_empty() or not table.has(paint_id):
		return _no("Unknown vehicle or paint")
	if String(rec.data.state.get("paint", "factory")) == paint_id:
		return _no("Already that colour")
	var inv := BuildInventory.new(p)
	var plan := inv.plan_take(table[paint_id].get("cost", {}))
	if not plan.ok:
		return {"ok": false, "reason": "Missing %s" % VehicleService.materials_text(plan.missing)}
	inv.apply_take(plan)
	rec.data.state["paint"] = paint_id
	Log.record(rec.data.state.get_or_add("service", {}), "changes", "paint")
	return {"ok": true}

## What the dispatch desk's panel shows.
static func panel_text(p: Object = null) -> String:
	var pr: Object = p if p != null else Profile
	var lines: Array[String] = ["Garage", "", "Bays: %d of %d in use." % [pr.vehicles.size(), capacity(pr)], ""]
	if pr.vehicles.is_empty():
		lines.append("Nothing stored. Drive a vehicle out through a highway roadblock to keep it.")
	for rec: Dictionary in pr.vehicles:
		lines.append("%s%s" % ["> " if rec.uid == pr.selected_vehicle else "  ", summary(rec)])
	lines.append("")
	lines.append("Choose a bay to inspect it. Select a vehicle for deployment separately.")
	return "\n".join(lines)

static func _no(why: String) -> Dictionary:
	return {"ok": false, "reason": why}

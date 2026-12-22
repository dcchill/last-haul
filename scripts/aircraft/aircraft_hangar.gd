class_name AircraftHangar
extends RefCounted
## The aircraft the player owns, between raids: buying one, its berth, repairs and fuel at
## home, choosing to deploy with it, and settling what a raid did to it. Like VehicleGarage,
## but an aircraft is also left behind in the field rather than simply lost: a record set down
## somewhere on a map waits there, with its condition, fuel and cargo, for a recovery raid,
## while scavengers and the weather work on it. Destroyed is gone for good.
##
## Records live in Profile.aircraft: {"uid", "type", "data": Aircraft.to_dict(), "status":
## "stored" | "field", "site": {"zone", "pos", "yaw"}, "raids_left", "since"}. `p` is the
## Profile (a throwaway one in tests). Prices and limits are data/aircraft.json `hangar`,
## `recovery` and `economy`.

const STORED := "stored"
const FIELD := "field"
const Log := preload("res://scripts/inventory/service_record.gd")

static func cfg() -> Dictionary:
	return AircraftDB.section("hangar")

static func recovery_cfg() -> Dictionary:
	return AircraftDB.section("recovery")

static func new_uid() -> String:
	return "air-%d-%d" % [int(Time.get_unix_time_from_system()), randi() % 1000000]

# ------------------------------------------------------------------ records

static func find(p: Object, uid: String) -> int:
	for i in p.aircraft.size():
		if String(p.aircraft[i].uid) == uid:
			return i
	return -1

static func record(p: Object, uid: String) -> Dictionary:
	var i := find(p, uid)
	return p.aircraft[i] if i >= 0 else {}

static func name_of(rec: Dictionary) -> String:
	return String(AircraftDB.get_def(String(rec.get("type", ""))).get("name", rec.get("type", "aircraft")))

## Berths: aircraft need their own pad and hangar space, not a vehicle bay.
static func capacity(_p: Object) -> int:
	return int(cfg().get("max_owned", 1))

static func price(type: String) -> int:
	return int((cfg().get("price", {}) as Dictionary).get(type, 0))

## Keeps an aircraft at home. Returns its uid, or "" when every berth is taken.
static func store(p: Object, type: String, data: Dictionary, uid := "") -> String:
	var i := find(p, uid) if uid != "" else -1
	var rec := {"uid": uid, "type": type, "data": data.duplicate(true), "status": STORED, "site": {}, "raids_left": 0, "since": int(p.raid_counter)}
	if i >= 0:
		# The removed pods stay at home, separate from the aircraft's raid data.
		if p.aircraft[i].has("stored_pods"):
			rec.stored_pods = p.aircraft[i].stored_pods
		p.aircraft[i] = rec
		return uid
	if p.aircraft.size() >= capacity(p):
		return ""
	rec.uid = uid if uid != "" else new_uid()
	p.aircraft.append(rec)
	return rec.uid

static func scrap(p: Object, uid: String) -> bool:
	var i := find(p, uid)
	if i < 0:
		return false
	p.aircraft.remove_at(i)
	if p.selected_aircraft == uid:
		p.selected_aircraft = ""
	return true

## Buys a new airframe: a full tank, the default stores loaded, a sound airframe.
static func buy(p: Object, type: String) -> Dictionary:
	var cost := price(type)
	if AircraftDB.get_def(type).is_empty() or cost <= 0:
		return _no("Not for sale")
	if p.aircraft.size() >= capacity(p):
		return _no("No free berth")
	if not p.can_afford(cost):
		return _no("Needs %d scrip" % cost)
	var st := AircraftState.new(AircraftDB.get_def(type), type)
	st.paint_id = "civilian"
	st.fuel_l = st.fuel_capacity()
	st.service.source = "hangar"
	p.spend(cost)
	var uid := store(p, type, {"type": type, "state": st.to_dict(), "cargo": {}, "faction": "player"})
	return {"ok": true, "uid": uid, "cost": cost}

static func select(p: Object, uid: String) -> Dictionary:
	if uid == "":
		p.selected_aircraft = ""
		return {"ok": true}
	var rec := record(p, uid)
	if rec.is_empty():
		return _no("No such aircraft")
	if String(rec.status) != STORED:
		return _no("It is still out in the field. Recover it first.")
	if bool(rec.data.get("state", {}).get("destroyed", false)):
		return _no("Wrecked")
	p.selected_aircraft = uid
	return {"ok": true}

## A line for lists and FIELD OS: exact figures, which only the owner's own records show.
static func summary(rec: Dictionary) -> String:
	var st: Dictionary = rec.get("data", {}).get("state", {})
	var def := AircraftDB.get_def(String(rec.type))
	var hp := float(st.get("health", 0.0)) / maxf(1.0, float(def.get("health", {}).get("max", 1000.0)))
	var where := "in the hangar"
	if String(rec.status) == FIELD:
		var site: Dictionary = rec.get("site", {})
		var pos: Array = site.get("pos", [0, 0, 0])
		where = "down in %s at %d, %d (%d raids left to recover)" % [Raid.zone_short_name(String(site.get("zone", ""))), int(pos[0]), int(pos[2]), int(rec.get("raids_left", 0))]
	return "%s · condition %d%% · fuel %.0f L · %s" % [name_of(rec), roundi(hp * 100.0), float(st.get("fuel", 0.0)), where]

# ------------------------------------------------------------------ at home

static func repair_cost(rec: Dictionary) -> int:
	var st: Dictionary = rec.data.get("state", {})
	var def := AircraftDB.get_def(String(rec.type))
	var missing := maxf(0.0, float(def.health.max) - float(st.get("health", 0.0)))
	return ceili(missing * float(cfg().get("repair_scrip_per_hp", 6)))

static func repair(p: Object, uid: String) -> Dictionary:
	var rec := record(p, uid)
	if rec.is_empty() or String(rec.status) != STORED:
		return _no("It has to be in the hangar")
	if bool(rec.data.state.get("destroyed", false)):
		return _no("Beyond repair")
	var cost := repair_cost(rec)
	if cost <= 0:
		return _no("Nothing needs doing")
	if not p.can_afford(cost):
		return _no("Needs %d scrip" % cost)
	p.spend(cost)
	var def := AircraftDB.get_def(String(rec.type))
	rec.data.state["health"] = float(def.health.max)
	rec.data.state["engine_failed"] = false
	Log.record(rec.data.state.get_or_add("service", {}), "services", "repair")
	return {"ok": true, "cost": cost}

static func refuel_cost(rec: Dictionary) -> int:
	var st: Dictionary = rec.data.get("state", {})
	var cap := float(AircraftDB.get_def(String(rec.type)).fuel.capacity_l)
	return ceili(maxf(0.0, cap - float(st.get("fuel", 0.0))) * float(cfg().get("fuel_scrip_per_l", 22)))

## Aviation fuel bought at the pad: the hangar fills the tank and bills it.
static func refuel(p: Object, uid: String) -> Dictionary:
	var rec := record(p, uid)
	if rec.is_empty() or String(rec.status) != STORED:
		return _no("It has to be in the hangar")
	var cost := refuel_cost(rec)
	if cost <= 0:
		return _no("The tank is full")
	if not p.can_afford(cost):
		return _no("Needs %d scrip" % cost)
	p.spend(cost)
	rec.data.state["fuel"] = float(AircraftDB.get_def(String(rec.type)).fuel.capacity_l)
	return {"ok": true, "cost": cost}

static func refit_plan(p: Object, uid: String) -> Dictionary:
	var rec := record(p, uid)
	if rec.is_empty() or rec.status != STORED or uid == p.deployed_aircraft:
		return _no("It has to be in the hangar")
	var saved: Dictionary = rec.data.get("state", {})
	if not saved.has("loadout") or not saved.has("stores") or saved.get("destroyed", false) or float(saved.get("health", 0)) <= 0:
		return _no("Airframe unavailable")
	var def := AircraftDB.get_def(rec.type)
	if not def.model.has("benches"):
		return _no("No transport kit for this aircraft")
	var target := "transport"
	if saved.loadout == "transport":
		target = String(rec.get("stored_pods", {}).get("loadout", def.spawn_loadout))
	var label := "Fit unarmed transport benches (6 seats)" if target == "transport" else "Refit %s (2 seats)" % AircraftDB.loadout(target).name
	return {"ok": true, "target": target, "label": label, "cost": int(cfg().loadout_change_scrip)}

static func refit(p: Object, uid: String, target: String) -> Dictionary:
	var plan := refit_plan(p, uid)
	if not plan.ok:
		return plan
	if target != plan.target:
		return _no("That configuration is unavailable")
	if not p.spend(plan.cost):
		return _no("Needs %d scrip" % plan.cost)
	var rec := record(p, uid)
	var saved: Dictionary = rec.data.state
	if target == "transport":
		rec.stored_pods = {"loadout": saved.loadout, "stores": saved.stores}
		saved.stores = {}
	else:
		# A found transport has no pods waiting at home. Fit empty ones.
		var st := AircraftState.new(AircraftDB.get_def(rec.type), rec.type)
		st.from_dict(rec.get("stored_pods", {"loadout": target}))
		saved.stores = st.stores
		rec.erase("stored_pods")
	saved.loadout = target
	Log.record(saved.get_or_add("service", {}), "changes", "refit")
	return {"ok": true, "note": "Fitted %s for %d scrip." % [AircraftDB.loadout(target).name, plan.cost]}

## Quote one belt against a copy of the fitted stores. The dealer delivers straight
## to the pods, so the bulk price never applies to loose rounds in the stash.
static func rearm_plan(p: Object, uid: String) -> Dictionary:
	var rec := record(p, uid)
	if rec.is_empty() or rec.status != STORED or uid == p.deployed_aircraft:
		return _no("It has to be in the hangar")
	var saved: Dictionary = rec.data.get("state", {})
	var st := AircraftState.new(AircraftDB.get_def(rec.type), rec.type)
	st.from_dict(saved)
	if st.destroyed() or saved.get("destroyed", false):
		return _no("Wrecked")
	var pylons := st.pylons_of("gun")
	if pylons.is_empty():
		return _no("No guns fitted")
	var loaded := st.rounds_of("gun")
	var capacity := st.capacity_of("gun")
	if loaded >= capacity:
		return _no("Gun pods full")
	var item := String(st.store_def(pylons[0]).ammo_item)
	var stock: Dictionary = AircraftDB.section("economy").trader.stock.get(item, {})
	var n := mini(capacity - loaded, int(stock.get("qty", 0)))
	var cost := roundi(ItemDB.buy_price(item) * n * float(stock.get("price_mult", 1.0)))
	if n <= 0 or cost <= 0:
		return _no("No belts available")
	# Share the belt between alternating guns, using any spare room last.
	var left := n
	var share := ceili(float(n) / pylons.size())
	for pylon in pylons:
		left -= st.load_rounds(pylon, mini(left, share))
	for pylon in pylons:
		left -= st.load_rounds(pylon, left)
	return {"ok": true, "n": n, "cost": cost, "loaded": loaded, "capacity": capacity, "stores": st.stores}

static func rearm(p: Object, uid: String) -> Dictionary:
	var plan := rearm_plan(p, uid)
	if not plan.ok:
		return plan
	if not p.spend(plan.cost):
		return _no("Needs %d scrip" % plan.cost)
	record(p, uid).data.state.stores = plan.stores
	return {"ok": true, "n": plan.n, "cost": plan.cost,
		"note": "Loaded %d gun rounds for %d scrip.  %d / %d aboard." % [plan.n, plan.cost, plan.loaded + plan.n, plan.capacity]}

# ------------------------------------------------------------------ raids

## Marks the chosen aircraft as the one going out, paying the ground crew. Not deployed when
## the fee cannot be paid; the raid goes ahead on foot.
static func deploy(p: Object) -> String:
	p.deployed_aircraft = ""
	var rec := record(p, String(p.selected_aircraft))
	if rec.is_empty() or String(rec.status) != STORED:
		return ""
	var fee := int(cfg().get("deploy_fee_scrip", 0))
	if fee > 0 and not p.can_afford(fee):
		return "Not enough scrip for the flight crew (%d). Deploying on foot." % fee
	if fee > 0:
		p.spend(fee)
	p.deployed_aircraft = String(rec.uid)
	return ""

## Aircraft records waiting in the field on `zone`, for the spawner.
static func in_field(p: Object, zone: String) -> Array:
	return p.aircraft.filter(func(r): return String(r.status) == FIELD and String(r.get("site", {}).get("zone", "")) == zone)

## Applies a finished raid. `result.aircraft` comes from raid_result(): what flew out, what was
## left standing and where, and what was destroyed. Fills result.aircraft_kept, _left and _lost
## for the results screen.
static func settle(p: Object, result: Dictionary) -> void:
	var out := String(p.deployed_aircraft)
	p.deployed_aircraft = ""
	var info: Dictionary = result.get("aircraft", {})
	var flown: Dictionary = info.get("flown_out", {})
	var handled := {}
	var lost: Array[String] = []
	var left: Array[String] = []
	# Flew out: home it goes, owned or claimed.
	if String(result.get("outcome", "")) == "extracted" and not flown.is_empty():
		var uid := String(flown.get("uid", ""))
		var recovered: bool = record(p, uid).get("status", "") == FIELD
		var kept := store(p, String(flown.type), flown.data, uid if find(p, uid) >= 0 else "")
		if kept == "":
			lost.append("%s (no free berth)" % name_of(flown))
		else:
			result["aircraft_kept"] = name_of(flown)
			var saved: Dictionary = record(p, kept).data.get_or_add("state", {})
			var log: Dictionary = saved.get_or_add("service", {})
			Log.returned(log, result, uid.is_empty())
			if recovered:
				Log.record(log, "", "recovery")
			handled[kept] = true
	# Owned airframes the raid knew about: destroyed, or left somewhere on the map.
	for d: Dictionary in info.get("owned", []):
		var uid := String(d.get("uid", ""))
		if uid == "" or handled.has(uid) or find(p, uid) < 0:
			continue
		handled[uid] = true
		if bool(d.get("destroyed", false)):
			lost.append(name_of(record(p, uid)))
			scrap(p, uid)
			continue
		var rec := record(p, uid)
		var already := String(rec.status) == FIELD
		rec["data"] = (d.data as Dictionary).duplicate(true)
		rec["status"] = FIELD
		if not already:
			Log.record(rec.data.get_or_add("state", {}).get_or_add("service", {}), "", "abandoned")
		rec["site"] = {"zone": String(d.zone), "pos": d.pos, "yaw": float(d.get("yaw", 0.0))}
		# Visiting it without flying it out does not restart the clock.
		rec["raids_left"] = int(rec.get("raids_left", 0)) - 1 if already else int(recovery_cfg().get("raids", 3))
		if already and int(rec.raids_left) < 0:
			lost.append("%s (not recovered in time)" % name_of(rec))
			scrap(p, uid)
			continue
		rec["since"] = int(p.raid_counter)
		left.append(name_of(rec))
		if p.selected_aircraft == uid:
			p.selected_aircraft = ""
		var fee := int(cfg().get("abandon_fee_scrip", 0))
		if fee > 0 and not already:
			p.currency = maxi(0, int(p.currency) - fee)
			result["aircraft_fee"] = fee
	# Deployed but never accounted for (the raid ended before it was placed): it stays home.
	# Everything else left out in the field weathers another raid.
	for rec: Dictionary in p.aircraft.duplicate():
		if String(rec.status) != FIELD or handled.has(String(rec.uid)):
			continue
		if not _weather_raid(p, rec, int(result.get("conditions", {}).get("raid_no", p.raid_counter))):
			lost.append("%s (not recovered in time)" % name_of(rec))
			scrap(p, String(rec.uid))
	if out != "" and not handled.has(out) and find(p, out) >= 0:
		# It never reached the map (no room to set it down, or a map it cannot fly): the crew
		# fee comes back and the airframe stays at home.
		record(p, out)["status"] = STORED
		p.currency = int(p.currency) + int(cfg().get("deploy_fee_scrip", 0))
	if not left.is_empty():
		result["aircraft_left"] = ", ".join(left)
	if not lost.is_empty():
		result["aircraft_lost"] = ", ".join(lost)

## One raid passes with the aircraft sitting out in the field: the countdown to its loss, fuel
## seeping away, scavengers taking from the hold now and then, a little more weathering.
## Returns false when it is gone for good.
static func _weather_raid(p: Object, rec: Dictionary, raid_no: int) -> bool:
	var rc := recovery_cfg()
	rec["raids_left"] = int(rec.get("raids_left", 0)) - 1
	if int(rec.raids_left) < 0:
		return false
	var r := RandomNumberGenerator.new()
	r.seed = hash(["air-field", String(rec.uid), raid_no])
	var st: Dictionary = rec.data.get("state", {})
	var fl: Array = rc.get("fuel_loss_l", [2.0, 10.0])
	st["fuel"] = maxf(0.0, float(st.get("fuel", 0.0)) - r.randf_range(float(fl[0]), float(fl[1])))
	var def := AircraftDB.get_def(String(rec.type))
	var dmg: Array = rc.get("damage", [0.0, 0.12])
	var hp := float(def.health.max)
	st["health"] = maxf(hp * 0.02, float(st.get("health", hp)) - hp * r.randf_range(float(dmg[0]), float(dmg[1])))
	if r.randf() < float(rc.get("scav_theft_chance", 0.5)):
		var cargo: Dictionary = rec.data.get("cargo", {})
		var grid := InvGrid.from_dict(cargo) if not cargo.is_empty() else null
		if grid != null:
			for s: ItemStack in grid.stacks():
				if r.randf() < float(rc.get("cargo_loss", 0.4)):
					grid.remove(s)
			rec.data["cargo"] = grid.to_dict()
		rec["robbed"] = true
	return true

## What a raid knows about aircraft, for its result: the one the player flew out on, and every
## owned airframe still in the world (where it stands, or that it was destroyed).
static func raid_result(raid: Node, outcome: String) -> Dictionary:
	var out := {"flown_out": {}, "owned": []}
	var zone := String(raid.conditions.get("zone", ""))
	var flown: Aircraft = raid.get_meta("aircraft_extracted", null) if raid.has_meta("aircraft_extracted") else null
	if outcome == "extracted" and is_instance_valid(flown) and not flown.wrecked:
		out.flown_out = {"uid": flown.uid, "type": flown.type_id, "data": flown.to_dict()}
	for a in raid.get_tree().get_nodes_in_group("aircraft"):
		if not is_instance_valid(a) or not a is Aircraft or (a as Aircraft).uid == "":
			continue
		var air := a as Aircraft
		if air == flown and outcome == "extracted":
			continue
		var at := air.global_position
		out.owned.append({"uid": air.uid, "destroyed": air.wrecked, "zone": zone, "pos": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)], "yaw": air.global_rotation.y, "data": air.to_dict()})
	return out

## Personal recovery objectives for FIELD OS: one per aircraft left in the field.
static func objectives(p: Object) -> Array:
	var out: Array = []
	for rec: Dictionary in p.aircraft:
		if String(rec.status) != FIELD:
			continue
		var site: Dictionary = rec.get("site", {})
		var pos: Array = site.get("pos", [0, 0, 0])
		var st: Dictionary = rec.data.get("state", {})
		var def := AircraftDB.get_def(String(rec.type))
		var lines: Array[String] = [
			"Last known position: %s, grid %d / %d" % [Raid.zone_short_name(String(site.get("zone", ""))), int(pos[0]), int(pos[2])],
			"Condition at last contact: %d%%, fuel %.0f L" % [roundi(float(st.get("health", 0.0)) / maxf(1.0, float(def.health.max)) * 100.0), float(st.get("fuel", 0.0))],
			"Recover within %d raid%s or it is written off" % [int(rec.raids_left), "" if int(rec.raids_left) == 1 else "s"],
		]
		if bool(rec.get("robbed", false)):
			lines.append("Expect the hold to have been picked over")
		out.append({"id": "downed-%s" % rec.uid, "title": "Downed Bird: %s" % name_of(rec), "zone": String(site.get("zone", "")), "pos": pos, "lines": lines})
	return out

## What the hangar board and console show.
static func panel_text(p: Object = null) -> String:
	var pr: Object = p if p != null else Profile
	var lines: Array[String] = ["Hangar", "", "Berths: %d of %d in use." % [pr.aircraft.size(), capacity(pr)], ""]
	if pr.aircraft.is_empty():
		lines.append("Empty. A Kestrel costs %d scrip, or fly a found one out." % price("kestrel"))
	for rec: Dictionary in pr.aircraft:
		lines.append("%s%s" % ["> " if String(rec.uid) == String(pr.selected_aircraft) else "  ", summary(rec)])
	lines.append("")
	lines.append("Console: hangar list | buy [type] | select <n> | repair <n> | refuel <n> | rearm <n> | scrap <n>. Deploying costs %d scrip in crew and transport." % int(cfg().get("deploy_fee_scrip", 0)))
	return "\n".join(lines)

static func _no(why: String) -> Dictionary:
	return {"ok": false, "reason": why}

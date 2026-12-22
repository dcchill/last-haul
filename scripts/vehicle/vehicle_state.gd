class_name VehicleState
extends RefCounted
## What a vehicle is made of and has left: components, fuel, battery charge, temperature and
## wear. No presentation and no physics; Vehicle feeds it what happened each tick, and the
## drive and model read it. Everything here is what a save would keep.

enum Band { BROKEN, CRITICAL, DAMAGED, WORN, HEALTHY }
const BAND_NAMES := ["broken", "critical", "damaged", "worn", "healthy"]
## Below this much fuel the dashboard warns.
const LOW_FUEL_L := 8.0

var def: Dictionary
## Slot id -> {"item": id or "" when removed, "condition": 0..1, "charge": 0..1 (batteries)}.
var parts: Dictionary = {}
var fuel_l := 0.0
var temp_c := 16.0
## Outside temperature. The environment sets this in Phase 6.
var ambient_c := 16.0
## Kilometres driven.
var odometer_km := 0.0
const Log := preload("res://scripts/inventory/service_record.gd")
var service := {}
## Fitted modification per category (category -> mod id, see "mods" in the data) and the paint.
var mods: Dictionary = {}
var paint := "factory"
var _slots: Dictionary = {}

func _init(d: Dictionary) -> void:
	def = d
	for s: Dictionary in def.slots:
		_slots[s.id] = s
		parts[s.id] = {"item": String(s.item), "condition": 1.0, "charge": 1.0}
	fuel_l = float(def.fuel.capacity_l)

static func band(c: float) -> int:
	if c <= 0.0:
		return Band.BROKEN
	if c < 0.25:
		return Band.CRITICAL
	if c < 0.5:
		return Band.DAMAGED
	return Band.WORN if c < 0.8 else Band.HEALTHY

static func band_name(c: float) -> String:
	return BAND_NAMES[band(c)]

func slot(id: String) -> Dictionary:
	return _slots.get(id, {})

func part_of(id: String) -> Dictionary:
	return VehicleDB.part(String(slot(id).part))

## A chassis has no item, so it is always in place.
func installed(id: String) -> bool:
	return parts.has(id) and (parts[id].item != "" or String(slot(id).item) == "")

func condition(id: String) -> float:
	return float(parts[id].condition) if installed(id) else 0.0

## The part's effect at its condition, from its definition's curve. Missing counts as broken.
func factor(id: String) -> float:
	if not parts.has(id):
		return 1.0
	return float(part_of(id).curve[band(condition(id))])

func slots_of(part: String) -> Array:
	return _slots.keys().filter(func(id): return _slots[id].part == part)

## The slot holding `part` for a wheel, a door or a lamp. "" when the vehicle has none.
func slot_for(part: String, key: String, value: Variant) -> String:
	for id: String in _slots:
		if _slots[id].part == part and _slots[id].has(key) and _slots[id][key] == value:
			return id
	return ""

# ------------------------------------------------------------------ what it means

func destroyed() -> bool:
	return condition("chassis") <= 0.0

## Share of rated pull that reaches the wheels.
func power() -> float:
	return factor("engine") * factor("transmission")

func brake_factor() -> float:
	return factor("brakes")

func wheel_grip(i: int) -> float:
	var id := slot_for("tire", "wheel", i)
	return factor(id) if id == "" or installed(id) else 0.2

func wheel_spring(i: int) -> float:
	return factor(slot_for("suspension", "wheel", i))

## A flat tyre rides lower; a missing wheel sits on its hub.
func wheel_radius(i: int) -> float:
	var id := slot_for("tire", "wheel", i)
	if id == "" or condition(id) > 0.0:
		return 1.0
	return 0.85 if installed(id) else 0.5

func lamp(i: int) -> float:
	var id := slot_for("headlight", "lamp", i)
	return 1.0 if id == "" else factor(id)

func fuel_capacity() -> float:
	return (float(def.fuel.capacity_l) + mod_add("fuel_l_add")) if installed("fuel_tank") else 0.0

# ------------------------------------------------------------------ modifications

static func mod_def(id: String) -> Dictionary:
	return (VehicleDB.data().get("mods", {}) as Dictionary).get(id, {})

func has_mod(id: String) -> bool:
	return mods.get(String(mod_def(id).get("category", "")), "") == id

## Product of an effect over every fitted mod (1.0 when none touches it).
func mod_mult(key: String) -> float:
	var m := 1.0
	for id: String in mods.values():
		m *= float(mod_def(id).get("effects", {}).get(key, 1.0))
	return m

## Sum of an additive effect over every fitted mod.
func mod_add(key: String) -> float:
	var a := 0.0
	for id: String in mods.values():
		a += float(mod_def(id).get("effects", {}).get(key, 0.0))
	return a

func mod_mass() -> float:
	var kg := 0.0
	for id: String in mods.values():
		kg += float(mod_def(id).get("mass", 0.0))
	return kg

## Why `id` cannot be fitted now. Empty means it can; fitting replaces the category's mod.
func mod_blocker(id: String) -> String:
	if mod_def(id).is_empty():
		return "Unknown modification"
	if has_mod(id):
		return "Already fitted"
	if destroyed():
		return "Wrecked beyond repair"
	return ""

func fit_mod(id: String) -> bool:
	if mod_blocker(id) != "":
		return false
	mods[String(mod_def(id).category)] = id
	return true

func strip_mod(category: String) -> String:
	var id := String(mods.get(category, ""))
	mods.erase(category)
	fuel_l = minf(fuel_l, fuel_capacity())
	return id

## Charge in electrical units.
func battery_units() -> float:
	if not installed("battery"):
		return 0.0
	return float(parts.battery.charge) * float(def.electrical.capacity)

## Whether there is current for lamps and instruments.
func powered() -> bool:
	return battery_units() > 0.0 and condition("battery") > 0.0

func can_crank() -> bool:
	return battery_units() * factor("battery") >= float(def.electrical.min_start)

## Why the engine will not catch. Empty means it will.
func start_blocker() -> String:
	if destroyed():
		return "The vehicle is wrecked."
	if not installed("battery"):
		return "There is no battery."
	if not can_crank():
		return "The battery is flat."
	if condition("engine") <= 0.0:
		return "The engine is broken." if installed("engine") else "There is no engine."
	if fuel_l <= 0.0:
		return "It is out of fuel."
	if temp_c >= float(def.cooling.restart_below):
		return "The engine is too hot to restart."
	return ""

## Why a running engine would die now. Empty means it carries on.
func stall_reason() -> String:
	if destroyed() or condition("engine") <= 0.0:
		return "engine"
	if fuel_l <= 0.0:
		return "fuel"
	return "heat" if temp_c >= float(def.cooling.cutout) else ""

func overheating() -> bool:
	return temp_c >= float(def.cooling.overheat)

## How long the starter has to turn, as a multiple of the healthy time.
func start_time_mult() -> float:
	return 1.0 / maxf(0.35, factor("engine") * factor("battery"))

## Litres per minute at this load, before leaks.
func burn_rate(effort: float, offroad: bool, load_frac: float) -> float:
	var f: Dictionary = def.fuel
	var working := float(f.offroad_lpm if offroad else f.drive_lpm)
	working = lerpf(working, maxf(working, float(f.heavy_lpm)), clampf(load_frac, 0.0, 1.0))
	# A tired engine burns more for the same work.
	return lerpf(float(f.idle_lpm), working, effort) / (0.7 + 0.3 * maxf(factor("engine"), 0.1))

func leak_rate() -> float:
	if not installed("fuel_tank"):
		return 0.0
	return float(part_of("fuel_tank").leak_lpm[band(condition("fuel_tank"))])

# ------------------------------------------------------------------ time and use

## One tick. `ctx`: running, cranking, lights (bool), effort and load (0..1), speed (m/s),
## offroad and braking (bool). Missing keys are off or zero.
func tick(dt: float, ctx: Dictionary) -> void:
	var running: bool = ctx.get("running", false)
	var effort: float = ctx.get("effort", 0.0)
	var offroad: bool = ctx.get("offroad", false)
	var load_frac: float = ctx.get("load", 0.0)
	var speed: float = ctx.get("speed", 0.0)
	var drain := leak_rate()
	if running:
		drain += burn_rate(effort, offroad, load_frac)
	fuel_l = clampf(fuel_l - drain * dt / 60.0, 0.0, fuel_capacity())
	_electrics(dt, running, ctx.get("cranking", false), ctx.get("lights", false))
	_heat(dt, running, effort, offroad, load_frac, speed)
	_wear(dt, running, speed, offroad, ctx.get("braking", false))

func _electrics(dt: float, running: bool, cranking: bool, lights: bool) -> void:
	if not installed("battery"):
		return
	var e: Dictionary = def.electrical
	var change := 0.0
	if running:
		change += float(e.charge_rate)
	if cranking:
		change -= float(e.crank_draw)
	if lights:
		for id: String in slots_of("headlight"):
			if condition(id) > 0.0:
				change -= float(e.headlight_draw) / slots_of("headlight").size()
	parts.battery.charge = clampf(float(parts.battery.charge) + change * dt / float(e.capacity), 0.0, 1.0)

func _heat(dt: float, running: bool, effort: float, offroad: bool, load_frac: float, speed: float) -> void:
	var c: Dictionary = def.cooling
	var target := ambient_c
	if running:
		var rise := float(c.idle_rise) + float(c.load_rise) * effort + float(c.offroad_rise) * (effort if offroad else 0.0)
		rise += float(c.cargo_rise) * load_frac * effort
		rise -= minf(absf(speed) * float(c.airflow), float(c.airflow_max))
		target += rise / maxf(factor("radiator"), 0.3)
	temp_c += (target - temp_c) * (1.0 - exp(-dt / float(c.tau)))
	if running and overheating():
		damage("engine", float(c.damage_per_s) * dt)

func _wear(dt: float, running: bool, speed: float, offroad: bool, braking: bool) -> void:
	var w: Dictionary = def.wear
	var km := absf(speed) * dt / 1000.0
	odometer_km += km
	var rough := float(w.offroad_mult) if offroad else 1.0
	if running:
		_use("engine", float(w.engine_per_hour) * dt / 3600.0)
		_use("transmission", float(w.transmission_per_km) * km)
	for id: String in slots_of("tire"):
		_use(id, float(w.tire_per_km) * km * rough)
	if offroad:
		for id: String in slots_of("suspension"):
			_use(id, float(w.suspension_per_offroad_km) * km)
	if braking:
		_use("brakes", float(w.brakes_per_braking_km) * km)

## Wear never breaks a part by itself: it stops at critical, and damage does the rest.
func _use(id: String, amount: float) -> void:
	if installed(id) and condition(id) > 0.05:
		parts[id].condition = maxf(0.05, condition(id) - amount)

# ------------------------------------------------------------------ damage

func damage(id: String, amount: float) -> void:
	if not installed(id) or amount <= 0.0:
		return
	# Glass and lamps go in one blow once it is hard enough.
	var fragile: float = part_of(id).get("fragile", 0.0)
	if fragile > 0.0 and amount >= fragile:
		amount = 1.0
	var before := band(condition(id))
	parts[id].condition = maxf(0.0, condition(id) - amount)
	# Report a component changing condition bands, never each heat tick.
	if band(condition(id)) < before:
		Log.record(service, "damage", "hit/" + slot(id).part)

func _damage_all(table: Dictionary, amount: float) -> void:
	for id: String in table:
		damage(id, amount * float(table[id]))

## A collision on one face ("front", "rear", "left", "right", "bottom", "top") at `mps` of
## sudden speed change.
func impact(zone: String, mps: float) -> void:
	var d: Dictionary = def.damage
	var over := mps - float(d.impact_threshold)
	if over > 0.0:
		var amount := over * float(d.impact_per_mps)
		if zone == "front":
			amount *= mod_mult("front_damage_mult")
		_damage_all(d.zones.get(zone, {}), amount)

## A bullet or blow of `points` damage at a point in vehicle space.
func hit(local: Vector3, points: float) -> void:
	var d: Dictionary = def.damage
	var amount := points * float(d.hit_per_damage) * mod_mult("hit_mult")
	for box: Dictionary in d.hit_boxes:
		var size := Vehicle._vec(box.size)
		if AABB(Vehicle._vec(box.at) - size * 0.5, size).has_point(local):
			_damage_all(box.parts, amount)
			return
	damage("chassis", amount * 0.25)

# ------------------------------------------------------------------ parts in and out

## Puts the item's part in the slot. The caller owns taking the stack from wherever it was.
func install(id: String, stack: ItemStack) -> void:
	parts[id] = {"item": stack.id, "condition": clampf(stack.durability / 100.0, 0.0, 1.0), "charge": stack.battery}

## Takes the part out as an item that remembers its condition. Null when there is none.
func remove(id: String) -> ItemStack:
	if not installed(id) or String(slot(id).item) == "":
		return null
	var s := ItemStack.create(parts[id].item)
	s.durability = condition(id) * 100.0
	s.battery = float(parts[id].charge)
	parts[id] = {"item": "", "condition": 0.0, "charge": 0.0}
	if slot(id).part == "fuel_tank":
		fuel_l = 0.0
	return s

func to_dict() -> Dictionary:
	var saved := {"parts": parts.duplicate(true), "fuel": fuel_l, "temp": temp_c, "km": odometer_km, "mods": mods.duplicate(), "paint": paint}
	if not service.is_empty():
		saved.service = service.duplicate(true)
	return saved

func from_dict(d: Dictionary) -> void:
	service = Log.restore(d.get("service", {}))
	var saved: Dictionary = d.get("parts", {})
	for id: String in parts:
		if not saved.has(id):
			continue
		var s: Dictionary = saved[id]
		var item := String(s.get("item", ""))
		if item != "" and not ItemDB.has(item):
			item = ""
		parts[id] = {"item": item, "condition": clampf(float(s.get("condition", 1.0)), 0.0, 1.0), "charge": clampf(float(s.get("charge", 1.0)), 0.0, 1.0)}
	mods.clear()
	var saved_mods = d.get("mods", {})
	if saved_mods is Dictionary:
		for id in saved_mods.values():
			if not mod_def(String(id)).is_empty():
				mods[String(mod_def(String(id)).category)] = String(id)
	var chosen := String(d.get("paint", "factory"))
	paint = chosen if (VehicleDB.data().get("paints", {}) as Dictionary).has(chosen) else "factory"
	fuel_l = clampf(float(d.get("fuel", fuel_l)), 0.0, fuel_capacity())
	temp_c = float(d.get("temp", temp_c))
	odometer_km = float(d.get("km", 0.0))

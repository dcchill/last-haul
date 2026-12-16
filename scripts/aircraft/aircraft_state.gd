class_name AircraftState
extends RefCounted
## Everything persistent about one aircraft, and the lifecycle it is in: fuel, overall
## condition, external stores and their ammunition, gun heat, paint and grime. Holds no
## presentation and touches no scene, so a hangar record, a raid body and a test all use it.

## Flight lifecycle. Transitions are checked by `can_enter`; the reason a move is refused is
## what the player is told.
const INACTIVE := "inactive"
const STARTUP := "startup"
const READY := "ready"
const AIRBORNE := "airborne"
const LANDING := "landing"
const SHUTDOWN := "shutdown"
const EMERGENCY := "emergency"
const DESTROYED := "destroyed"
const ABANDONED := "abandoned"
const EXTRACTED := "extracted"
const LIFECYCLE := {
	INACTIVE: [STARTUP, ABANDONED, EXTRACTED, DESTROYED],
	STARTUP: [READY, SHUTDOWN, INACTIVE, DESTROYED, EMERGENCY],
	READY: [AIRBORNE, SHUTDOWN, DESTROYED, EXTRACTED, EMERGENCY],
	AIRBORNE: [LANDING, READY, EMERGENCY, DESTROYED],
	LANDING: [READY, AIRBORNE, EMERGENCY, DESTROYED],
	SHUTDOWN: [INACTIVE, STARTUP, DESTROYED, EMERGENCY],
	EMERGENCY: [INACTIVE, DESTROYED, AIRBORNE, READY],
	DESTROYED: [],
	ABANDONED: [],
	EXTRACTED: [],
}
## Condition bands, worst last. Effects step with them so they can be predicted.
const STAGE_NAMES := ["Sound", "Damaged", "Heavily damaged", "Critical", "Destroyed"]

var type_id := ""
var def: Dictionary = {}
var fuel_l := 0.0
var health := 0.0
var loadout_id := "unarmed"
var paint_id := "jcc"
## Pylon -> {"weapon": store id, "rounds": int}. Only fitted pylons appear.
var stores: Dictionary = {}
## Pylon -> heat 0..1 and whether it has locked out until cool. Not saved: a stored gun is cold.
var heat: Dictionary = {}
var overheated: Dictionary = {}
var dirt := 0.4
var wear := 0.3
var flight_s := 0.0
var km := 0.0
var lifecycle := INACTIVE
## The engine has failed and needs repair before it will start again.
var engine_failed := false
## Simulated air temperature, for nothing but the HUD and later thermal links.
var ambient_c := 16.0

func _init(d: Dictionary = {}, id := "") -> void:
	def = d
	type_id = id
	if not d.is_empty():
		fuel_l = 0.0
		health = max_health()
		# Only new aircraft start fully stocked. Restoring a save replaces
		# the stores with their saved counts, including empty pods.
		apply_loadout(String(d.get("spawn_loadout", "unarmed")))
		for pylon: String in stores:
			load_rounds(pylon, capacity(pylon))

# ------------------------------------------------------------------ condition

func max_health() -> float:
	return float(def.get("health", {}).get("max", 1000.0))

func health_frac() -> float:
	return clampf(health / max_health(), 0.0, 1.0) if max_health() > 0.0 else 0.0

func destroyed() -> bool:
	return lifecycle == DESTROYED or health <= 0.0

## 0 sound, 1 damaged, 2 heavily damaged, 3 critical, 4 destroyed.
func stage() -> int:
	if destroyed():
		return 4
	var f := health_frac()
	var bands: Array = def.get("health", {}).get("stages", [0.7, 0.4, 0.15])
	var s := 0
	for b in bands:
		if f < float(b):
			s += 1
	return s

func stage_name() -> String:
	return STAGE_NAMES[stage()]

## Fraction of the engine's power that is available, by condition band.
func power_factor() -> float:
	var d: Dictionary = def.get("damage", {})
	match stage():
		2: return float(d.get("heavy_power", 0.86))
		3: return float(d.get("critical_power", 0.62))
		4: return 0.0
	return 1.0

## Control authority left, 1 when sound.
func handling_factor() -> float:
	var loss := float(def.get("damage", {}).get("handling_loss", 0.28))
	return 1.0 - loss * clampf((0.7 - health_frac()) / 0.7, 0.0, 1.0)

## Applies damage. Returns true when this blow destroyed it.
func damage(amount: float) -> bool:
	if destroyed() or amount <= 0.0:
		return false
	health = maxf(0.0, health - amount)
	if health_frac() < float(def.get("damage", {}).get("engine_fail_health", 0.15)):
		engine_failed = true
	return health <= 0.0

## Restores condition up to `cap` (a fraction of the maximum). Returns what was mended.
func repair(amount: float, cap := 1.0) -> float:
	if destroyed():
		return 0.0
	var limit := max_health() * clampf(cap, 0.0, 1.0)
	var before := health
	health = clampf(health + maxf(0.0, amount), 0.0, maxf(limit, health))
	if health_frac() >= float(def.get("damage", {}).get("engine_fail_health", 0.15)):
		engine_failed = false
	return health - before

func start_blocker() -> String:
	if destroyed():
		return "Wrecked"
	if engine_failed:
		return "The engine has failed; it needs repair"
	if fuel_l <= 0.05:
		return "The tank is empty"
	return ""

# ------------------------------------------------------------------ lifecycle

## Why the lifecycle cannot move to `to`. Empty means it can.
func transition_blocker(to: String) -> String:
	if to == lifecycle:
		return ""
	# The reason a pilot can act on comes before the table's.
	if to == STARTUP and start_blocker() != "":
		return start_blocker()
	if not LIFECYCLE.has(lifecycle) or not (LIFECYCLE[lifecycle] as Array).has(to):
		return "Cannot go from %s to %s" % [lifecycle, to]
	if to == STARTUP:
		return start_blocker()
	return ""

func set_lifecycle(to: String) -> bool:
	if transition_blocker(to) != "":
		return false
	lifecycle = to
	return true

## Forces a terminal or recovery state regardless of the table (destruction, loading a save).
func force_lifecycle(to: String) -> void:
	lifecycle = to

# ------------------------------------------------------------------ fuel

func fuel_capacity() -> float:
	return float(def.get("fuel", {}).get("capacity_l", 0.0))

func fuel_frac() -> float:
	return clampf(fuel_l / fuel_capacity(), 0.0, 1.0) if fuel_capacity() > 0.0 else 0.0

## Litres a minute at engine rpm `rpm` (0..1) and rotor load `load` (0..1 of maximum thrust),
## while moving at `speed` m/s. Idle on the ground still burns.
func burn_rate(rpm: float, load_frac: float, speed: float) -> float:
	var f: Dictionary = def.get("fuel", {})
	if rpm <= 0.01:
		return 0.0
	var idle := float(f.idle_lpm) * clampf(rpm / 0.62, 0.3, 1.0)
	if rpm < 0.9:
		return idle
	# Hover is the thirstiest steady state; translational lift makes cruise cheaper.
	var cruise_t := clampf((speed - 8.0) / 30.0, 0.0, 1.0)
	var steady := lerpf(float(f.hover_lpm), float(f.cruise_lpm), cruise_t)
	var rate := lerpf(idle, steady, clampf(load_frac / 0.55, 0.0, 1.0))
	if load_frac > 0.55:
		rate = lerpf(rate, float(f.max_lpm), clampf((load_frac - 0.55) / 0.4, 0.0, 1.0))
	if stage() >= 2:
		rate += float(f.get("leak_lpm", 0.0)) * (1.0 if stage() >= 3 else 0.5)
	return rate

## Burns `dt` seconds at the given running condition. Returns the litres used.
func burn(dt: float, rpm: float, load_frac: float, speed: float) -> float:
	var used := minf(fuel_l, burn_rate(rpm, load_frac, speed) / 60.0 * dt)
	fuel_l = maxf(0.0, fuel_l - used)
	return used

## Pours fuel in. Returns the litres the tank took.
func add_fuel(litres: float) -> float:
	var took := clampf(litres, 0.0, maxf(0.0, fuel_capacity() - fuel_l))
	fuel_l += took
	return took

# ------------------------------------------------------------------ stores

## Fits the stores of a loadout. Ammunition in removed stores is returned as {item: n}.
func apply_loadout(id: String) -> Dictionary:
	var lo := AircraftDB.loadout(id)
	if lo.is_empty():
		return {}
	var returned := unload_all()
	loadout_id = id
	stores = {}
	heat = {}
	overheated = {}
	for pylon: String in (lo.pylons as Dictionary):
		stores[pylon] = {"weapon": String(lo.pylons[pylon]), "rounds": 0}
		heat[pylon] = 0.0
		overheated[pylon] = false
	return returned

## Empties every store. Returns the ammunition taken out, {item: count}.
func unload_all() -> Dictionary:
	var out := {}
	for pylon: String in stores:
		var s: Dictionary = stores[pylon]
		var w := AircraftDB.weapon(String(s.weapon))
		if int(s.rounds) > 0 and not w.is_empty():
			out[w.ammo_item] = int(out.get(w.ammo_item, 0)) + int(s.rounds)
		s.rounds = 0
	return out

func store_def(pylon: String) -> Dictionary:
	return AircraftDB.weapon(String(stores.get(pylon, {}).get("weapon", "")))

func rounds(pylon: String) -> int:
	return int(stores.get(pylon, {}).get("rounds", 0))

func capacity(pylon: String) -> int:
	return int(store_def(pylon).get("capacity", 0))

## Pylons carrying a store of `kind` ("gun" or "rocket").
func pylons_of(kind: String) -> Array:
	var out: Array = []
	for pylon: String in stores:
		if String(store_def(pylon).get("kind", "")) == kind:
			out.append(pylon)
	out.sort()
	return out

func rounds_of(kind: String) -> int:
	var n := 0
	for pylon in pylons_of(kind):
		n += rounds(pylon)
	return n

func capacity_of(kind: String) -> int:
	var n := 0
	for pylon in pylons_of(kind):
		n += capacity(pylon)
	return n

## Kinds of store fitted, in a fixed order.
func kinds() -> Array:
	var out: Array = []
	for k in ["gun", "rocket"]:
		if not pylons_of(k).is_empty():
			out.append(k)
	return out

## Takes one round from `pylon`. False when it is empty or locked out by heat.
func take_round(pylon: String) -> bool:
	if rounds(pylon) <= 0 or overheated.get(pylon, false):
		return false
	stores[pylon].rounds = rounds(pylon) - 1
	return true

## Loads up to `n` rounds into `pylon`. Returns the number that went in.
func load_rounds(pylon: String, n: int) -> int:
	if not stores.has(pylon):
		return 0
	var took := clampi(n, 0, capacity(pylon) - rounds(pylon))
	stores[pylon].rounds = rounds(pylon) + took
	return took

## Adds heat for one round. Locks the gun out once it reaches 1.
func heat_round(pylon: String) -> void:
	var w := store_def(pylon)
	heat[pylon] = minf(1.0, float(heat.get(pylon, 0.0)) + float(w.get("heat_per_round", 0.0)))
	if heat[pylon] >= 1.0:
		overheated[pylon] = true

func cool(dt: float) -> void:
	for pylon: String in heat:
		var w := store_def(pylon)
		heat[pylon] = maxf(0.0, float(heat[pylon]) - float(w.get("cool_per_s", 0.15)) * dt)
		if overheated.get(pylon, false) and heat[pylon] <= float(w.get("overheat_recover", 0.4)):
			overheated[pylon] = false

## The hottest gun, for the HUD.
func gun_heat() -> float:
	var h := 0.0
	for pylon in pylons_of("gun"):
		h = maxf(h, float(heat.get(pylon, 0.0)))
	return h

func gun_locked() -> bool:
	for pylon in pylons_of("gun"):
		if not overheated.get(pylon, false):
			return false
	return not pylons_of("gun").is_empty()

# ------------------------------------------------------------------ mass

## Fuel, stores and loaded ammunition, in kilograms. The cargo is weighed separately.
func payload_kg() -> float:
	var kg := fuel_l * float(def.get("fuel", {}).get("kg_per_l", 0.74))
	for pylon: String in stores:
		var w := store_def(pylon)
		kg += float(w.get("mass", 0.0)) + rounds(pylon) * float(w.get("round_kg", 0.0))
	return kg

# ------------------------------------------------------------------ persistence

func to_dict() -> Dictionary:
	var st := {}
	for pylon: String in stores:
		st[pylon] = {"weapon": String(stores[pylon].weapon), "rounds": rounds(pylon)}
	return {
		"type": type_id,
		"fuel": snappedf(fuel_l, 0.01),
		"health": snappedf(health, 0.1),
		"loadout": loadout_id,
		"paint": paint_id,
		"stores": st,
		"dirt": snappedf(dirt, 0.01),
		"wear": snappedf(wear, 0.01),
		"flight_s": snappedf(flight_s, 0.1),
		"km": snappedf(km, 0.01),
		"engine_failed": engine_failed,
		"destroyed": destroyed(),
	}

## Reads a saved state. Values are clamped, so a hand-edited save cannot hold more fuel or
## ammunition than the airframe carries, or less than none.
func from_dict(d: Dictionary) -> void:
	var lo := String(d.get("loadout", "unarmed"))
	if AircraftDB.loadout(lo).is_empty():
		lo = "unarmed"
	apply_loadout(lo)
	fuel_l = clampf(float(d.get("fuel", 0.0)), 0.0, fuel_capacity())
	health = clampf(float(d.get("health", max_health())), 0.0, max_health())
	var p := String(d.get("paint", paint_id))
	paint_id = p if not AircraftDB.paint(p).is_empty() else paint_id
	var saved: Dictionary = d.get("stores", {})
	for pylon: String in stores:
		var s: Dictionary = saved.get(pylon, {})
		if String(s.get("weapon", "")) == String(stores[pylon].weapon):
			stores[pylon].rounds = clampi(int(s.get("rounds", 0)), 0, capacity(pylon))
	dirt = clampf(float(d.get("dirt", dirt)), 0.0, 1.0)
	wear = clampf(float(d.get("wear", wear)), 0.0, 1.0)
	flight_s = maxf(0.0, float(d.get("flight_s", 0.0)))
	km = maxf(0.0, float(d.get("km", 0.0)))
	engine_failed = bool(d.get("engine_failed", false))
	if bool(d.get("destroyed", false)) or health <= 0.0:
		health = 0.0
		lifecycle = DESTROYED
	else:
		lifecycle = INACTIVE

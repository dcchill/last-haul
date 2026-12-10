class_name ThermalOptic
extends RefCounted
## The M-77 Parallax's integrated digital thermal optic: imaging modes, battery drain, optical
## condition and how temperatures map to the display. Pure, like Reliability: state lives on the
## ItemStack (battery, optic) and the caller's mode and power switch, randomness is injected, and
## nothing here touches the scene. ThermalScope presents it; ThermalSignature supplies temperatures.
## All numbers come from thermal.json "thermal_optic".

const PASSIVE := ""

static func cfg() -> Dictionary:
	return ThermalDB.data().get("thermal_optic", {})

## Whether this weapon carries a thermal optic of its own.
static func fitted(s: ItemStack) -> bool:
	return s != null and bool(WeaponParts.integrated_optic(s).get("thermal", false))

## Whether the scope in use is electronic at all: the built-in one, or a fitted night-vision or
## thermal sight. `fitted` above is only the built-in optic, which alone wears and needs servicing.
static func electronic(s: ItemStack) -> bool:
	var optic := WeaponParts.electronic_optic(s)
	return bool(optic.get("thermal", false)) or optic.has("modes")

static func mode_order() -> Array:
	return cfg().get("mode_order", ["digital"])

static func mode_def(mode: String) -> Dictionary:
	return (cfg().get("modes", {}) as Dictionary).get(mode, {})

static func is_thermal(mode: String) -> bool:
	return bool(mode_def(mode).get("thermal", false))

## Whether the electronics run: switched on, with a battery that has charge and isn't too cold
## (the same cold-battery rule as every electronic sight). `was_on` gives recovery its hysteresis.
static func powered(_s: ItemStack, switched_on: bool, _was_on: bool) -> bool:
	return switched_on

## The imaging modes usable right now. Unpowered: none, only the passive backup glass. A sensor
## at zero condition still runs the daylight channel, but no thermal mode.
static func available(s: ItemStack, is_powered: bool) -> Array:
	if not is_powered:
		return []
	var modes: Array = WeaponParts.electronic_optic(s).get("modes", mode_order())
	return modes.filter(func(m): return not is_thermal(m) or s.optic > 0.0)

## What the optic actually shows for the mode the shooter selected.
static func shown_mode(s: ItemStack, selected: String, is_powered: bool) -> String:
	var modes := available(s, is_powered)
	if modes.is_empty():
		return PASSIVE
	return selected if selected in modes else String(modes[0])

## The next usable mode after `current`, wrapping. Returns `current` when nothing else is usable.
static func next_mode(s: ItemStack, current: String, is_powered: bool) -> String:
	var modes := available(s, is_powered)
	if modes.is_empty():
		return current
	var i := modes.find(current)
	return String(modes[(i + 1) % modes.size()])

## Battery drain while the optic is raised and running in `mode`.
## The optic has no battery: nothing drains.
static func drain(_s: ItemStack, _mode: String, _dt: float) -> void:
	pass

static func low_battery(_s: ItemStack) -> bool:
	return false

## Condition band: "ok" 75-100 %, "noise" 50-74 %, "clarity" 25-49 %, "failures" 1-24 %, "dead" 0 %.
static func band(condition: float) -> String:
	var b: Dictionary = cfg().get("condition_bands", {})
	if condition <= 0.0:
		return "dead"
	if condition < float(b.get("failures", 0.25)):
		return "failures"
	if condition < float(b.get("clarity", 0.5)):
		return "clarity"
	if condition < float(b.get("noise", 0.75)):
		return "noise"
	return "ok"

## How a damaged optic degrades the picture. noise: grain strength, burst: chance per second of a
## noise burst, blur: lost clarity, fail: chance per second of an imaging dropout.
static func impairment(condition: float) -> Dictionary:
	match band(condition):
		"noise":
			return {"noise": 0.10, "burst": 0.35, "blur": 0.0, "fail": 0.0}
		"clarity":
			return {"noise": 0.16, "burst": 0.6, "blur": 0.55, "fail": 0.0}
		"failures", "dead":
			return {"noise": 0.24, "burst": 0.9, "blur": 0.8, "fail": 0.45}
	return {"noise": 0.0, "burst": 0.0, "blur": 0.0, "fail": 0.0}

## Optical wear. The rifle itself is untouched: optic damage never stops it firing.
static func wear(s: ItemStack, amount: float) -> void:
	s.optic = clampf(s.optic - maxf(0.0, amount), 0.0, 1.0)

static func on_shot(s: ItemStack) -> void:
	wear(s, float(cfg().get("wear_per_shot", 0.0)))

## The shooter took `damage` while holding the rifle; a fall jars the optic harder.
static func on_holder_hurt(s: ItemStack, damage: float, fall := false) -> void:
	var k := float(cfg().get("wear_per_damage", 0.0)) * (float(cfg().get("wear_fall_damage_mult", 1.0)) if fall else 1.0)
	wear(s, damage * k)

static func repair(s: ItemStack) -> void:
	s.optic = minf(1.0, s.optic + float(cfg().get("repair_add", 0.6)))

## Degrees from black to white on the display. Cold air narrows it, so the same warm body stands
## out harder; hot air widens it and everything washes toward the background.
static func span_c(ambient_c: float) -> float:
	var pts: Array = cfg().get("span_c", [[0.0, 16.0]])
	if ambient_c <= float(pts[0][0]):
		return float(pts[0][1])
	for i in range(1, pts.size()):
		if ambient_c <= float(pts[i][0]):
			var t := (ambient_c - float(pts[i - 1][0])) / maxf(0.001, float(pts[i][0]) - float(pts[i - 1][0]))
			return lerpf(float(pts[i - 1][1]), float(pts[i][1]), t)
	return float(pts[-1][1])

## The lowest temperature the display shows, just under the surroundings.
static func floor_c(ambient_c: float) -> float:
	return ambient_c - span_c(ambient_c) * 0.2

## 0..1 display level of a temperature. `bloom` (0..1) is a fire in view: automatic gain backs off
## and everything else flattens.
static func level(t_c: float, ambient_c: float, bloom := 0.0) -> float:
	var span := span_c(ambient_c) * (1.0 + 3.0 * clampf(bloom, 0.0, 1.0))
	return clampf((t_c - floor_c(ambient_c)) / span, 0.0, 1.0)

## What reaches the sensor from a surface `dist` metres away: air, rain and fog pull it toward
## the surroundings.
static func apparent_c(surface_c: float, ambient_c: float, dist: float, rain := 0.0, fog := 0.0) -> float:
	var c := cfg()
	var k := float(c.get("atmosphere_per_m", 0.0)) * (1.0 + rain * float(c.get("atmosphere_rain_mult", 0.0)) + fog * float(c.get("atmosphere_fog_mult", 0.0)))
	return lerpf(ambient_c, surface_c, exp(-maxf(0.0, dist) * k))

## Fresh optic state for a rifle recovered from a boss: variable mechanical and optical condition and
## battery, and whatever was left in the magazine. `rng` makes it reproducible.
static func roll_recovered(s: ItemStack, rng: RandomNumberGenerator, rounds_left := -1) -> void:
	s.optic = rng.randf_range(0.35, 0.95)
	s.fouling = rng.randf_range(0.15, 0.55)
	s.lube_level = rng.randf_range(0.25, 0.7)
	var mag := int(s.def().get("weapon", {}).get("mag", 0))
	s.rounds = clampi(rounds_left if rounds_left >= 0 else rng.randi_range(0, mag), 0, mag + 1)

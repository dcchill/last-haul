class_name InfectedThermal
extends RefCounted
## Simplified temperature for one infected: a single tissue value that follows the air
## plus the heat the body makes. Cold and overheating slow it and dull its senses.
## Each archetype's tolerances are data (thermal.json "infected").

var profile: Dictionary = {}
var temp_c := 20.0
var cold := 0.0
var hot := 0.0
var speed_mult := 1.0
var sense_mult := 1.0
var _started := false

static func cfg() -> Dictionary:
	return ThermalDB.data().get("infected", {})

static func refuge_cfg() -> Dictionary:
	return cfg().get("refuge", {})

func setup(kind: String) -> void:
	profile = (cfg().get("archetypes", {}) as Dictionary).get(kind, {})
	_started = false

## Advances the tissue temperature. `effort` is 0 at rest and 1 at a full run.
func step(dt: float, air_c: float, effort: float) -> void:
	if profile.is_empty():
		return
	var target := air_c + float(profile.metabolic_c) + float(profile.exertion_c) * clampf(effort, 0.0, 1.0)
	if not _started:
		# Actors spawn already settled into the place they were standing.
		_started = true
		temp_c = air_c + float(profile.metabolic_c)
	temp_c = Thermal.relax(temp_c, target, float(profile.tau_s), dt)
	cold = clampf((float(profile.cold_ok_c) - temp_c) / (float(profile.cold_ok_c) - float(profile.cold_full_c)), 0.0, 1.0)
	hot = clampf((temp_c - float(profile.hot_ok_c)) / (float(profile.hot_full_c) - float(profile.hot_ok_c)), 0.0, 1.0)
	speed_mult = lerpf(1.0, float(profile.cold_speed), cold) * lerpf(1.0, float(profile.hot_speed), hot)
	sense_mult = lerpf(1.0, float(profile.cold_sense), cold) * lerpf(1.0, float(profile.hot_sense), hot)

func discomfort() -> float:
	return maxf(cold, hot)

## +1 wants warmth, -1 wants to cool down, 0 is content. An archetype acts sooner when
## the move is toward the conditions it prefers.
func wanted_direction() -> int:
	if profile.is_empty():
		return 0
	var need := float(refuge_cfg().get("min_discomfort", 0.35))
	var prefers := String(profile.get("prefers", ""))
	if cold >= hot and cold >= need * (0.6 if prefers == "warm" else 1.0):
		return 1
	if hot > cold and hot >= need * (0.6 if prefers == "cold" else 1.0):
		return -1
	return 0

class_name ThermalBody
extends RefCounted
## Whole-body heat balance in watts. Pure: it takes the environment, clothing and
## activity as inputs, so it can be tested without a scene or run on a host.

## Combined effect of everything worn this tick.
class Clothing:
	var clo := 0.0
	var ventilation := 1.0
	var wind_block := 0.0

const WORN_SLOTS := ["helmet", "head", "base", "outer", "gloves", "legs", "boots", "armor", "rig", "backpack"]
## Weather reaches these first; sweat reaches them last.
const LAYER_ORDER := ["helmet", "head", "gloves", "legs", "boots", "outer", "armor", "base"]

var core_c := 37.0
var baseline_c := 37.0
var sweat := 0.0
var shiver := 0.0
var net_w := 0.0
var loss_w := 0.0
var activity_w := 0.0
## Sweat this tick that the clothing failed to evaporate (0..1 of full output).
var sweat_excess := 0.0
var cause := ""

## Multipliers and shifts from infection and adaptations. Neutral by default.
var metabolic_mult := 1.0
var dissipation_mult := 1.0
var sweat_mult := 1.0
var regulation_mult := 1.0
var cold_tolerance_c := 0.0
var heat_tolerance_c := 0.0

## Sums worn insulation, discounted by coverage and wetness.
static func combine(worn: Array, out: Clothing) -> void:
	var loss := float(cfg().get("wet_insulation_loss", 0.75))
	out.clo = 0.0
	out.ventilation = 1.0
	out.wind_block = 0.0
	for s: ItemStack in worn:
		var c: Dictionary = s.def().get("clothing", {})
		if c.is_empty():
			continue
		var cover := float(c.get("coverage", 1.0))
		out.clo += float(c.get("insulation", 0.0)) * cover * (1.0 - loss * s.moisture)
		out.ventilation *= lerpf(1.0, float(c.get("ventilation", 1.0)), cover)
		out.wind_block = maxf(out.wind_block, float(c.get("wind_block", 0.0)) * cover)

static func cfg() -> Dictionary:
	return ThermalDB.data().get("body", {})

func step(dt: float, env: ThermalSample, activity: float, cl: Clothing, wetness := 0.0) -> void:
	var b := cfg()
	activity_w = activity
	var shiver_top := baseline_c - 0.4
	var below := shiver_top - core_c
	shiver = Thermal.ramp(below, float(b.shiver_span_c))
	if core_c < float(b.shiver_stop_c):
		shiver *= clampf((core_c - (float(b.shiver_stop_c) - 2.0)) / 2.0, 0.0, 1.0)
	var produced := (activity + shiver * float(b.shiver_w)) * metabolic_mult
	var air := env.effective_c()
	var felt := lerpf(Thermal.wind_chill(air, env.wind), air, clampf(cl.wind_block, 0.0, 1.0))
	var wind_eff := env.wind * (1.0 - clampf(cl.wind_block, 0.0, 1.0))
	var r := float(b.air_r) / (1.0 + float(b.wind_r) * wind_eff) + cl.clo * float(b.clo_r)
	var skin := core_c - float(b.skin_offset_c)
	var dry := (skin - felt) / maxf(0.01, r) * dissipation_mult
	if env.immersion > 0.0:
		dry += env.immersion * (skin - (env.air_c if is_nan(env.water_c) else env.water_c)) * float(b.immersion_w_per_c)
	var want_sweat := clampf((core_c - baseline_c - float(b.sweat_start_c)) / float(b.sweat_span_c), 0.0, 1.0)
	sweat = Thermal.relax(sweat, want_sweat, float(b.sweat_tau_s), dt)
	var output := sweat * float(b.sweat_w) * sweat_mult
	var capacity := float(b.evap_w) * cl.ventilation * (1.0 - env.humidity * 0.85) * dissipation_mult
	var evap := minf(output, maxf(0.0, capacity))
	sweat_excess = (output - evap) / maxf(1.0, float(b.sweat_w))
	loss_w = dry + evap
	var raw := produced - loss_w
	var restoring := (baseline_c - core_c) * float(b.restore_w_per_c)
	net_w = move_toward(raw, restoring, float(b.regulate_w) * regulation_mult)
	core_c += net_w * dt / (float(b.capacity_kj) * 1000.0)
	cause = _cause(raw, env, cl, wetness, activity)

func _cause(raw: float, env: ThermalSample, cl: Clothing, wetness: float, activity: float) -> String:
	if absf(raw) <= float(cfg().regulate_w):
		return ""
	if raw < 0.0:
		if env.immersion > 0.1:
			return "in water"
		if wetness > 0.35:
			return "wet clothes"
		if env.wind > 3.0 and cl.wind_block < 0.5:
			return "wind"
		if env.source_c < -2.0:
			return "cold source"
		return "cold air"
	if env.source_c > 2.0:
		return "heat source"
	if cl.ventilation < 0.3:
		return "poor ventilation"
	if activity > float(cfg().walk_w):
		return "exertion"
	return "hot air"

## Adds or removes heat directly (hot drinks, cold packs).
func add_heat_kj(kj: float) -> void:
	core_c += kj / float(cfg().capacity_kj)

## 0..1 cold severity after tolerance.
func cold_level() -> float:
	var b := cfg()
	var start := float(b.cold_effect_start_c)
	return clampf((start - (core_c + cold_tolerance_c)) / (start - float(b.cold_effect_full_c)), 0.0, 1.0)

## 0..1 heat severity after tolerance.
func heat_level() -> float:
	var b := cfg()
	var start := float(b.heat_effect_start_c)
	return clampf(((core_c - heat_tolerance_c) - start) / (float(b.heat_effect_full_c) - start), 0.0, 1.0)

## Effect multiplier for `key`, interpolated smoothly with severity.
func effect(key: String) -> float:
	var b := cfg()
	var m := lerpf(1.0, float(b.cold_effects.get(key, 1.0)), cold_level())
	return m * lerpf(1.0, float(b.heat_effects.get(key, 1.0)), heat_level())

## The band for the current temperature, after tolerance shifts.
func condition() -> Dictionary:
	var t := core_c
	if t < baseline_c:
		t += cold_tolerance_c
	else:
		t -= heat_tolerance_c
	for c in cfg().get("conditions", []):
		if t >= float(c.min):
			return c
	return {"name": "Normal", "kind": "", "level": 0, "hint": ""}

## Damage per second at lethal temperatures. 0 otherwise.
func lethal_dps() -> float:
	var b := cfg()
	var over := maxf(float(b.lethal_cold_c) - (core_c + cold_tolerance_c), (core_c - heat_tolerance_c) - float(b.lethal_heat_c))
	if over <= 0.0:
		return 0.0
	return lerpf(float(b.lethal_min_dps), float(b.lethal_max_dps), clampf(over / float(b.lethal_span_c), 0.0, 1.0))

# ------------------------------------------------------------------ moisture

## Weather soaks in from the outside; each layer passes on what it doesn't stop.
static func wet_layers(layers: Array, amount: float) -> void:
	var b := cfg()
	var incoming := amount
	for s: ItemStack in layers:
		var c: Dictionary = s.def().get("clothing", {})
		var through := incoming * (1.0 - float(c.get("water_resistance", 0.0)))
		s.moisture = minf(1.0, s.moisture + through)
		incoming = through * lerpf(float(b.layer_passthrough), 1.0, s.moisture)

## Sweat wets the innermost layer first.
static func sweat_into(layers: Array, amount: float) -> void:
	if layers.is_empty():
		return
	var s: ItemStack = layers[layers.size() - 1]
	s.moisture = minf(1.0, s.moisture + amount)

## Drying depends on air temperature, humidity, airflow and the garment itself.
static func dry_layers(layers: Array, env: ThermalSample, dt: float) -> void:
	var b := cfg()
	var warmth := clampf((env.effective_c() + 15.0) / 35.0, 0.05, 2.0)
	var air := (1.0 - env.humidity * 0.9) * (1.0 + minf(env.wind, 8.0) * 0.08)
	for s: ItemStack in layers:
		if s.moisture <= 0.0:
			continue
		var c: Dictionary = s.def().get("clothing", {})
		var keep := maxf(0.1, float(c.get("retention", 0.5)))
		var vent := 0.4 + float(c.get("ventilation", 0.5)) * 0.6
		s.moisture = maxf(0.0, s.moisture - float(b.dry_rate) * warmth * air * vent / keep * dt)

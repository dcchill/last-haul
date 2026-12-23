class_name Reliability
extends RefCounted
## Weapon condition and malfunction decisions. Pure: state lives on the ItemStack and
## randomness is injected, so an authoritative host can make every decision.

static func cfg() -> Dictionary:
	return ThermalDB.reliability()

static func _lube(s: ItemStack) -> Dictionary:
	var lubes: Dictionary = cfg().get("lubes", {})
	var key := s.lube if s.lube_level > 0.02 else ""
	return lubes.get(key, {})

## Lubricant shifts the working range in proportion to how much is left.
static func _cold_level(s: ItemStack, p: Dictionary) -> float:
	var shift := float(_lube(s).get("cold_shift", 0.0))
	if s.lube_level > 0.02:
		shift *= s.lube_level
	var ok := float(p.cold_ok)
	return clampf((ok - (s.temp_c + shift)) / maxf(1.0, ok - float(p.cold_bad)), 0.0, 1.0)

static func _heat_level(s: ItemStack, p: Dictionary) -> float:
	var ok := float(p.heat_ok) + float(_lube(s).get("heat_shift", 0.0))
	return clampf((s.temp_c - ok) / maxf(1.0, float(p.heat_bad) - float(p.heat_ok)), 0.0, 1.0)

## Per-shot chance of a stoppage for the weapon's present condition.
static func chance(s: ItemStack, ammo_mult := 1.0) -> float:
	var p := ThermalDB.weapon_profile(s.id)
	if p.is_empty():
		return 0.0
	var c := cfg()
	var cold := _cold_level(s, p)
	var heat := _heat_level(s, p)
	var v := float(p.base) + cold * cold * float(p.cold_p) + heat * heat * float(p.heat_p)
	v *= 1.0 + s.fouling * float(p.foul_mult)
	v *= 1.0 + (1.0 - s.lube_level) * float(p.dry_mult)
	v += s.moisture * (float(c.wet_base) + cold * float(c.wet_cold)) * float(p.wet_mult)
	return clampf(v * ammo_mult, 0.0, float(c.max_chance))

## The most likely reason for trouble right now, for player-facing feedback.
static func main_cause(s: ItemStack) -> String:
	var p := ThermalDB.weapon_profile(s.id)
	if p.is_empty():
		return ""
	var cold := _cold_level(s, p)
	var heat := _heat_level(s, p)
	var wet := s.moisture * (0.4 + cold)
	var dirty := maxf(s.fouling, 1.0 - s.lube_level) * 0.6
	var best := "dirty"
	var top := dirty
	for pair in [["cold", cold], ["heat", heat], ["wet", wet]]:
		if float(pair[1]) > top:
			top = float(pair[1])
			best = pair[0]
	return best

## Rolls one shot. Returns the stoppage kind, or "" when the weapon cycles.
static func roll(s: ItemStack, rng: RandomNumberGenerator, ammo_mult := 1.0) -> String:
	if rng.randf() >= chance(s, ammo_mult):
		return ""
	return pick_stoppage(s, rng)

static func pick_stoppage(s: ItemStack, rng: RandomNumberGenerator) -> String:
	var c := cfg()
	var weights: Dictionary = (c.get("cause_weights", {}) as Dictionary).get(main_cause(s), {})
	var manual := bool(ThermalDB.weapon_profile(s.id).get("manual", false))
	var total := 0.0
	var kinds: Array = weights.keys()
	kinds.sort()
	# Manually cycled actions have no gas system to short-stroke or stovepipe.
	if manual:
		kinds = kinds.filter(func(k): return k in ["fire", "frozen"])
		if kinds.is_empty():
			return "fire"
	for k in kinds:
		total += float(weights[k])
	var at := rng.randf() * total
	for k in kinds:
		at -= float(weights[k])
		if at <= 0.0:
			return k
	return "fire" if kinds.is_empty() else String(kinds[0])

static func stoppage(kind: String) -> Dictionary:
	return (cfg().get("stoppages", {}) as Dictionary).get(kind, {})

## Records one fired round: barrel heat, fouling and lubricant wear.
## `foul` and `wear` scale fouling and lubricant loss by how the shooter looks after it.
static func on_shot(s: ItemStack, foul := 1.0, wear := 1.0, heat := 1.0) -> void:
	var p := ThermalDB.weapon_profile(s.id)
	if p.is_empty():
		return
	var c := cfg()
	s.temp_c += heat * float(p.shot_kj) / (float(p.mass_kg) * float(p.capacity_kj))
	s.fouling = minf(1.0, s.fouling + float(c.foul_per_shot) * foul)
	s.lube_level = maxf(0.0, s.lube_level - float(c.lube_per_shot) * wear)

## Cycle time multiplier. Thick lubricant slows self-loading actions in the cold.
static func cycle_mult(s: ItemStack) -> float:
	var p := ThermalDB.weapon_profile(s.id)
	if p.is_empty() or bool(p.get("manual", false)):
		return 1.0
	return lerpf(1.0, float(cfg().sluggish_max), _cold_level(s, p))

## Extra spread in degrees from a very hot barrel.
static func heat_spread(s: ItemStack) -> float:
	var p := ThermalDB.weapon_profile(s.id)
	if p.is_empty():
		return 0.0
	return _heat_level(s, p) * float(cfg().heat_spread_max)

## Ordinary electronic sights always work. AR attachments manage their own power.
static func optic_on(_s: ItemStack, _was_on: bool) -> bool:
	return true

## Advances weapon temperature and moisture. Held weapons take a little warmth from
## the hands; stowed ones take more from the body and are sheltered from the air.
static func step_weapon(s: ItemStack, env: ThermalSample, dt: float, in_hand: bool, optic_powered := false) -> void:
	var p := ThermalDB.weapon_profile(s.id)
	if p.is_empty():
		return
	var c := cfg()
	var air := env.effective_c()
	var share := float(c.hand_warmth) if in_hand else float(c.stowed_warmth)
	var target := lerpf(air, float(c.body_surface_c), share)
	var ins := 0.0 if in_hand else float(c.stowed_insulation)
	s.temp_c = Thermal.relax(s.temp_c, target, Thermal.object_tau(p, env.wind, ins), dt)
	if in_hand:
		s.moisture = minf(1.0, s.moisture + (env.rain + env.snow * 0.5) * float(c.weapon_water_rate) * dt)
	var warmth := clampf((air + 15.0) / 35.0, 0.05, 2.0)
	s.moisture = maxf(0.0, s.moisture - float(c.weapon_dry_rate) * warmth * (1.0 - env.humidity * 0.9) * dt)

## How much is wrong with a weapon, for judging whether servicing achieved anything.
static func neglect(s: ItemStack) -> float:
	var optic := (1.0 - s.optic) * 0.8 if ThermalOptic.fitted(s) else 0.0
	return s.fouling + (1.0 - s.lube_level) * 0.7 + s.moisture * 0.6 + (0.4 if s.jam != "" else 0.0) + (1.0 - s.battery) * 0.4 + optic

## Everything at once, for someone who can read a weapon exactly.
static func readout(s: ItemStack, ammo_mult := 1.0) -> String:
	return "Foul %d%%  Lube %d%%  Wet %d%%  Risk %.1f%%" % [int(s.fouling * 100.0), int(s.lube_level * 100.0), int(s.moisture * 100.0), chance(s, ammo_mult) * 100.0]

## Applies a maintenance item to a weapon. Returns player-facing text. `strip` scales the
## lubricant that cleaning takes off.
static func apply_maintenance(kind: String, s: ItemStack, item: ItemStack = null, strip := 1.0) -> String:
	if AROptic.supply_blocked(s, kind) or AROptic.is_ar(s.id):
		return AROptic.WORKBENCH_HINT
	var c := cfg()
	var title := ItemDB.display_name(s.id)
	match kind:
		"lube_general", "lube_cold":
			s.lube = "cold" if kind == "lube_cold" else "general"
			s.lube_level = 1.0
			return "%s lubricated with %s" % [title, String(_lube(s).get("name", "lube"))]
		"clean":
			s.fouling = 0.0
			s.moisture *= float(c.clean_dry)
			s.lube_level *= lerpf(1.0, float(c.clean_strip), strip)
			s.jam = ""
			return "%s cleaned. Cleaning strips some lubricant" % title
		"desiccant":
			s.moisture = 0.0
			return "%s dried out" % title
		"warm":
			s.temp_c = maxf(s.temp_c, minf(s.temp_c + float(c.warm_add_c), float(c.warm_cap_c)))
			return "%s warmed" % title
		"optic_repair":
			if not ThermalOptic.fitted(s):
				return "%s has no optic module to service" % title
			ThermalOptic.repair(s)
			return "%s optic serviced: %d%%" % [title, roundi(s.optic * 100.0)]
		"battery":
			# A spare carried cold delivers less until it warms up in the sight.
			s.battery = ItemThermal.battery_capacity(item.temp_c) * item.potency if item != null else 1.0
			return "%s optic battery replaced" % title
	return ""

## Between raids everything returns to settlement conditions: room temperature, dry and
## unjammed, including whatever is packed inside it or mounted on it. Wear stays.
static func settle_between_raids(s: ItemStack) -> void:
	var c := cfg()
	s.temp_c = float(c.get("hub_c", 16.0))
	s.moisture = 0.0
	s.jam = ""
	if s.is_thermal_case():
		s.battery = 1.0  # coolers recharge at the settlement
	if AROptic.is_ar(s.id):
		AROptic.stow(s)
	if s.contents != null:
		for e in s.contents.entries:
			settle_between_raids(e.stack)
	for part in s.parts.values():
		settle_between_raids(part)

## One short status for the weapon panel. Empty when there's nothing to report.
static func status(s: ItemStack) -> String:
	if s.jam != "":
		return "%s [%s]" % [String(stoppage(s.jam).get("label", "Jammed")).to_upper(),Game.key_hint("reload")]
	var p := ThermalDB.weapon_profile(s.id)
	if p.is_empty():
		return ""
	if _heat_level(s, p) > 0.25:
		return "BARREL HOT"
	if _cold_level(s, p) > 0.3:
		return "ACTION STIFF"
	if s.moisture > 0.5:
		return "WET"
	if s.fouling > 0.6:
		return "FOULED"
	if s.lube_level < 0.15:
		return "NEEDS LUBE"
	return ""

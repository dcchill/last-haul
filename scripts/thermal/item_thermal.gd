class_name ItemThermal
extends RefCounted
## Temperature of carried and stored items. An item only has thermal behavior if its
## data gives it a class. Bad storage lowers potency down to a floor or makes an item
## temporarily unusable. It never destroys anything.

static func cfg() -> Dictionary:
	return ThermalDB.data().get("items", {})

## The thermal class for an item id, or {} if temperature doesn't affect it.
static func class_of(id: String) -> Dictionary:
	var c := cfg()
	var by_id: Dictionary = c.get("by_id", {})
	var key := ""
	if by_id.has(id):
		key = String(by_id[id])
	else:
		key = String((c.get("by_category", {}) as Dictionary).get(ItemDB.category(id), ""))
	return (c.get("classes", {}) as Dictionary).get(key, {})

static func is_frozen(s: ItemStack) -> bool:
	var p := class_of(s.id)
	return p.has("freeze_c") and s.temp_c < float(p.freeze_c)

## Why this item can't be used at its present temperature. Empty means it can.
static func blocked(s: ItemStack) -> String:
	if is_frozen(s):
		return "%s is frozen solid. Warm it up first" % ItemDB.display_name(s.id)
	return ""

## One stack exchanging heat with its surroundings.
static func step_stack(s: ItemStack, target: float, insulation: float, wind: float, dt: float) -> void:
	var p := class_of(s.id)
	if p.is_empty():
		return
	s.temp_c = Thermal.relax(s.temp_c, target, Thermal.object_tau(p, wind, insulation), dt)
	var over := maxf(float(p.safe_min) - s.temp_c, s.temp_c - float(p.safe_max))
	if over > 0.0:
		s.potency = maxf(float(p.floor), s.potency - over * float(p.loss_per_c_s) * dt)

## A case is a small air space: its interior lags the outside and its contents lag
## the interior. A powered cooler pulls toward its setpoint until its charge runs out.
static func step_case(c: ItemStack, target: float, insulation: float, wind: float, dt: float) -> void:
	var info: Dictionary = c.def().get("container", {})
	var total_ins := insulation + float(info.get("insulation", 0.0))
	var profile: Dictionary = cfg().get("case_profile", {})
	if info.has("setpoint_c") and c.battery > 0.0:
		c.battery = maxf(0.0, c.battery - dt / maxf(1.0, float(cfg().get("cooler_power_s", 1500.0))))
		c.temp_c = Thermal.relax(c.temp_c, float(info.setpoint_c), float(cfg().get("cooler_tau_s", 150.0)), dt)
	else:
		c.temp_c = Thermal.relax(c.temp_c, target, Thermal.object_tau(profile, wind, total_ins), dt)
	if c.contents == null:
		return
	for e in c.contents.entries:
		step_stack(e.stack, c.temp_c, 0.0, 0.0, dt)

## Advances everything carried, with pockets warmest and the pack coldest.
static func step_carried(l: Loadout, env: ThermalSample, dt: float) -> void:
	var carry: Dictionary = cfg().get("carry", {})
	var skin := float(cfg().get("body_surface_c", 30.0))
	var air := env.effective_c()
	_step_grid(l.pockets, carry.get("pockets", {}), air, skin, env.wind, dt)
	for slot in ["rig", "backpack"]:
		var bag: ItemStack = l.slots.get(slot)
		if bag != null and bag.contents != null:
			_step_grid(bag.contents, carry.get(slot, {}), air, skin, env.wind, dt)
	# Bulky salvage held in both hands is fully exposed to the air.
	if l.hands != null:
		step_stack(l.hands, air, 0.0, env.wind, dt)

static func _step_grid(g: InvGrid, how: Dictionary, air: float, skin: float, wind: float, dt: float) -> void:
	var target := lerpf(air, skin, float(how.get("warmth", 0.0)))
	var ins := float(how.get("insulation", 0.0))
	for e in g.entries:
		if e.stack.is_thermal_case():
			step_case(e.stack, target, ins, wind, dt)
		else:
			step_stack(e.stack, target, ins, wind, dt)
			if e.stack.contents != null:
				_step_grid(e.stack.contents, how, air, skin, wind, dt)

## Loot takes the temperature of the place it was found, the first time it's opened.
static func expose_loot(g: InvGrid, air_c: float) -> void:
	for e in g.entries:
		e.stack.temp_c = air_c
		if e.stack.contents != null:
			expose_loot(e.stack.contents, air_c)

## Stoppage multiplier from the temperature of the loaded rounds.
static func ammo_mult(ammo_id: String, temp: float) -> float:
	var c := cfg()
	if c.is_empty():
		return 1.0
	var cold := clampf((float(c.ammo_cold_ok) - temp) / float(c.ammo_cold_span), 0.0, 1.0)
	var hot := clampf((temp - float(c.ammo_hot_ok)) / float(c.ammo_hot_span), 0.0, 1.0)
	return 1.0 + cold * float(c.ammo_cold_mult) + hot * float(c.ammo_hot_mult)

## Usable charge fraction of a battery at this temperature. Recovers when warmed.
static func battery_capacity(temp: float) -> float:
	var c := cfg()
	if c.is_empty():
		return 1.0
	var cold := clampf((float(c.battery_cold_ok) - temp) / float(c.battery_cold_span), 0.0, 1.0)
	return lerpf(1.0, float(c.battery_cold_floor), cold)

## A treatment's numbers scaled by potency, so weak doses do less of everything.
static func scaled_treatment(t: Dictionary, potency: float) -> Dictionary:
	if potency >= 0.999:
		return t
	var out := t.duplicate()
	for k in ["suppression", "activity", "severity", "potential", "heal"]:
		if out.has(k):
			out[k] = float(out[k]) * potency
	return out

## Short storage status for the item panel.
static func describe(s: ItemStack) -> String:
	var p := class_of(s.id)
	if p.is_empty() and not s.is_thermal_case():
		return ""
	var bits := ["%d°C" % int(s.temp_c)]
	if not p.is_empty():
		bits.append("Keep %d to %d°C" % [int(p.safe_min), int(p.safe_max)])
		if s.potency < 0.995:
			bits.append("Potency %d%%" % int(s.potency * 100))
		if is_frozen(s):
			bits.append("FROZEN")
	if s.is_thermal_case():
		var info: Dictionary = s.def().container
		bits.append("Insulation %.1f" % float(info.get("insulation", 0.0)))
		if info.has("setpoint_c"):
			bits.append("Cooler charge %d%%" % int(s.battery * 100))
	return " · ".join(bits)

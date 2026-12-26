class_name PlayerThermal
extends Node
## Connects the player to the thermal world: gathers activity and clothing, advances
## the body, moisture, hunger and thirst on the world's fixed step, and exposes the
## resulting modifiers. The body math itself lives in ThermalBody.

var player: Player
var world: ThermalWorld
var body := ThermalBody.new()
var env := ThermalSample.new()
var clothing := ThermalBody.Clothing.new()
## Degrees per minute, smoothed for display.
var trend := 0.0
var wetness := 0.0
## Debug-only extra insulation.
var clo_bonus := 0.0
var core_min := 37.0
var core_max := 37.0

var _worn: Array = []
var _layers: Array = []
const ITEM_STEP := 1.0

var _item_t := 0.0
var _exertion_j := 0.0
var _prev_core := 37.0
var _worst_level := 0
var _worst_kind := ""

func _ready() -> void:
	name = "Thermal"
	body.baseline_c = float(ThermalBody.cfg().get("baseline_c", 37.0))
	body.core_c = body.baseline_c
	_prev_core = body.core_c
	if not player.safe_mode and Game.raid != null and Game.raid.thermal != null:
		world = Game.raid.thermal
		world.ticked.connect(_on_tick)
		if not player.remote and DisplayServer.get_name() != "headless":
			var fx := ThermalFx.new()
			fx.thermal = self
			add_child(fx)

## Short bursts of effort such as a melee strike.
func add_exertion(joules: float) -> void:
	_exertion_j += joules

func _activity() -> float:
	var b := ThermalBody.cfg()
	var hv := Vector2(player.velocity.x, player.velocity.z).length()
	var w := float(b.rest_w)
	if player.sprinting and hv > 0.5:
		w = float(b.sprint_w)
	elif hv > 0.3:
		w = float(b.crouch_w) if player.crouching else float(b.walk_w)
	var lf := clampf(player.carried_weight() / Player.CARRY_LIMIT, 0.0, 1.5)
	return w * (1.0 + float(b.load_extra) * lf * (0.0 if hv < 0.3 else 1.0))

func _gather() -> void:
	_worn.clear()
	_layers.clear()
	if player.loadout == null:
		return
	for slot in ThermalBody.WORN_SLOTS:
		var s: ItemStack = player.loadout.worn_layer(slot)
		if s != null and s.def().has("clothing"):
			_worn.append(s)
	for slot in ThermalBody.LAYER_ORDER:
		var s: ItemStack = player.loadout.worn_layer(slot)
		if s != null and s.def().has("clothing"):
			_layers.append(s)

func _on_tick(dt: float) -> void:
	if player == null or player.dead or player.safe_mode or not Coop.authority():
		return
	simulate(dt)

## Infection stage and equipped adaptations reshape the body before each step.
func _apply_physiology() -> void:
	var inf: Dictionary = player.survivor.infection
	var hx: HelixController = player.helix
	var h := func(key: String) -> float:
		return hx.mod(key) if hx != null else HelixEffects.default_value(key)
	body.baseline_c = float(ThermalBody.cfg().get("baseline_c", 37.0)) + Infection.mod(inf, "baseline_c_add")
	body.metabolic_mult = Infection.mod(inf, "metabolic_mult") * h.call("body_metabolic_mult")
	body.dissipation_mult = Infection.mod(inf, "dissipation_mult") * h.call("body_dissipation_mult")
	body.sweat_mult = h.call("body_sweat_mult")
	body.regulation_mult = h.call("body_regulation_mult") * player.character.mod("regulation_mult")
	body.cold_tolerance_c = Infection.mod(inf, "cold_tolerance_c") + h.call("cold_tolerance_c") + player.character.mod("cold_tolerance_c")
	body.heat_tolerance_c = Infection.mod(inf, "heat_tolerance_c") + h.call("heat_tolerance_c") + player.character.mod("heat_tolerance_c")

func simulate(dt: float) -> void:
	if player != null and player.safe_mode:
		return
	world.sample(player.global_position + Vector3.UP, env)
	if player.vehicle != null:
		player.vehicle.apply_cabin(env)
	elif player.aircraft != null:
		player.aircraft.apply_cabin(env)
	_gather()
	_apply_physiology()
	ThermalBody.combine(_worn, clothing)
	clothing.clo += clo_bonus
	var b := ThermalBody.cfg()
	var n := ThermalDB.data().get("needs", {}) as Dictionary
	var act := _activity() + _exertion_j / dt
	_exertion_j = 0.0
	var starving := _weakness(player.survivor.energy)
	var parched := _weakness(player.survivor.hydration)
	var meta := 1.0 - float(n.get("energy_heat", 0.0)) * starving
	var sweat_cap := 1.0 - float(n.get("hydration_sweat", 0.0)) * parched
	var keep_meta := body.metabolic_mult
	var keep_sweat := body.sweat_mult
	body.metabolic_mult = keep_meta * meta
	body.sweat_mult = keep_sweat * sweat_cap
	var previous := body.core_c
	body.step(dt, env, act, clothing, wetness)
	if absf(body.core_c-body.baseline_c)>absf(previous-body.baseline_c):
		var hx := player.helix
		var stress := hx.mod("cold_stress_mult" if body.core_c<body.baseline_c else "heat_stress_mult")
		body.core_c = lerpf(previous,body.core_c,stress*hx.mod("thermal_stress_mult"))
	var burned_kj := (act + body.shiver * float(b.shiver_w)) * body.metabolic_mult * dt / 1000.0
	body.metabolic_mult = keep_meta
	body.sweat_mult = keep_sweat
	_update_moisture(dt, b)
	_item_t += dt
	if _item_t >= ITEM_STEP:
		_step_gear(_item_t)
		_item_t = 0.0
	var hunger: float = player.helix.mod("hunger_mult") if player.helix != null else 1.0
	var thirst: float = player.helix.mod("thirst_mult") if player.helix != null else 1.0
	hunger *= player.helix.mod("consumption_mult") / player.helix.mod("conversion_mult")
	thirst *= player.helix.mod("consumption_mult")
	hunger *= player.character.mod("hunger_mult")
	thirst *= player.character.mod("thirst_mult")
	player.survivor.energy = maxf(0.0, player.survivor.energy - burned_kj * float(n.get("energy_per_kj", 0.0)) * hunger)
	player.survivor.hydration = maxf(0.0, player.survivor.hydration - (float(n.get("hydration_per_s", 0.0)) + body.sweat * float(n.get("hydration_per_sweat_s", 0.0))) * dt * thirst)
	core_min = minf(core_min, body.core_c)
	core_max = maxf(core_max, body.core_c)
	var rate := (body.core_c - _prev_core) / dt * 60.0
	_prev_core = body.core_c
	trend = lerpf(trend, rate, 0.08)
	var dps := body.lethal_dps()
	if dps > 0.0:
		player.condition._hurt_raw(dps * dt, "hypothermia" if body.core_c < body.baseline_c else "heatstroke")
	_warn()

## Equipped weapons exchange heat on a slower step than the body.
func _step_gear(dt: float) -> void:
	if player.loadout == null or player.weapons == null:
		return
	for slot in ["primary", "secondary"]:
		var s: ItemStack = player.loadout.slots.get(slot)
		if s != null:
			var held: bool = s == player.weapons.stack
			Reliability.step_weapon(s, env, dt, held, held and player.weapons.has_electronic_optic())
	ItemThermal.step_carried(player.loadout, env, dt)
	player.weapons.update_optic()

func _update_moisture(dt: float, b: Dictionary) -> void:
	if not _layers.is_empty():
		var water := (env.rain + env.snow * 0.5) * float(b.water_rate) * dt
		if env.immersion > 0.0:
			water += env.immersion * float(b.immersion_rate) * dt
		water *= player.character.mod("wet_mult")
		if water > 0.0:
			ThermalBody.wet_layers(_layers, water)
		if body.sweat_excess > 0.0:
			ThermalBody.sweat_into(_layers, body.sweat_excess * float(b.sweat_water_rate) * dt)
		ThermalBody.dry_layers(_layers, env, dt * player.character.mod("dry_mult"))
	var total := 0.0
	var weight := 0.0
	for s: ItemStack in _layers:
		var w := float(s.def().clothing.get("insulation", 0.1)) + 0.05
		total += s.moisture * w
		weight += w
	wetness = total / weight if weight > 0.0 else 0.0

## Warns once per worsening band, and re-arms after real recovery.
func _warn() -> void:
	var c := body.condition()
	var level := int(c.level)
	var kind := String(c.kind)
	if level > 0 and (kind != _worst_kind or level > _worst_level):
		_worst_level = level
		_worst_kind = kind
	elif level == 0:
		_worst_level = 0
		_worst_kind = ""

## Hunger or thirst as this survivor feels it, 0..1.
func _weakness(v: float) -> float:
	return _need_deficit(v) * player.character.mod("need_penalty_mult")

static func _need_deficit(v: float) -> float:
	var below := float((ThermalDB.data().get("needs", {}) as Dictionary).get("penalty_below", 35.0))
	return clampf((below - v) / maxf(1.0, below), 0.0, 1.0)

# ------------------------------------------------------------------ modifiers

func speed_mult() -> float:
	return _exposure("speed")

func max_stamina_mult() -> float:
	var n: Dictionary = ThermalDB.data().get("needs", {})
	return _exposure("stamina") * (1.0 - float(n.get("energy_stamina", 0.0)) * _weakness(player.survivor.energy))

func stamina_regen_mult() -> float:
	var n: Dictionary = ThermalDB.data().get("needs", {})
	var m := 1.0 - float(n.get("energy_regen", 0.0)) * _weakness(player.survivor.energy)
	m *= 1.0 - float(n.get("hydration_regen", 0.0)) * _weakness(player.survivor.hydration)
	return _exposure("regen") * m

func sway_mult() -> float:
	return _exposure("sway")

func sprint_drain_mult() -> float:
	return _exposure("drain")

func _exposure(key: String) -> float:
	return lerpf(1.0,body.effect(key),player.helix.mod("exposure_mult") if player and player.helix else 1.0)

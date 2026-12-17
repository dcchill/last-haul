class_name DPMCondition
extends RefCounted
## Translates existing gameplay systems into physical modifiers. It only reads them:
## carry weight, health, injuries, thermal, infection and HELIX keep their own logic.

const EQUIPMENT_TICKS := 12

var speed := 1.0
var handling := 1.0
var jump := 1.0
var recovery := 1.0
var balance := 1.0
var mass := 75.0
var can_sprint := true
var can_jump := true
var max_ledge := 2.05
## Carried load's effect on the center of mass, in body space (x right, z back).
var com_offset := Vector3.ZERO
var com_raise := 0.0
var _equipment_t := 0

func evaluate(p: Player, cfg: DPMConfig) -> void:
	var carried := p.carried_weight()
	mass = cfg.body_mass + carried
	var inj: Dictionary = p.survivor.injuries
	var felt := p.condition.felt_injuries()
	# Existing speed rules stay authoritative, including load, health, heat and HELIX.
	speed = p.speed_mult()
	var inertia := (cfg.body_mass + cfg.reference_load) / maxf(mass, 1.0)
	var muscle := p.thermal.speed_mult() if p.thermal != null else 1.0
	var adapted := p.helix.mod("handling_mult")
	handling = clampf(pow(inertia, cfg.inertia_exponent) * muscle * LimbInjuries.handling_mult(felt) * adapted, cfg.min_handling, 1.3)
	if handling < 1.0:
		handling = lerpf(1.0,handling,p.helix.mod("penalty_mult"))
	jump = (1.0 - 0.25 * clampf(p.load_factor(), 0.0, 1.0)) * sqrt(p.helix.mod("jump_mult")) * LimbInjuries.jump_mult(felt)
	var vitality := 0.7 + 0.3 * clampf(p.condition.health() / 60.0, 0.0, 1.0)
	recovery = clampf(handling * vitality * p.helix.mod("recovery_mult") * p.character.mod("recovery_mult"), 0.4, 1.6)
	balance = clampf(muscle * LimbInjuries.balance_mult(felt) * p.helix.mod("balance_mult") * p.character.mod("balance_mult"), 0.35, 1.5)
	var over := p.overloaded()
	var bulky := p.carrying_bulky()
	can_sprint = not over and not p.exhausted and LimbInjuries.can_sprint(inj)
	can_jump = not over and not bulky
	var ledge := 0.0 if over else (cfg.mantle_max_bulky if bulky else cfg.mantle_max)
	max_ledge = LimbInjuries.ledge_limit(inj, ledge)
	_equipment_t -= 1
	if _equipment_t <= 0:
		_equipment_t = EQUIPMENT_TICKS
		_evaluate_equipment(p, cfg)

## Mass distribution from the equipment profile in DPMConfig. Slots are grouped rather
## than simulating every carried object.
func _evaluate_equipment(p: Player, c: DPMConfig) -> void:
	com_offset = Vector3.ZERO
	com_raise = 0.0
	var l := p.loadout
	if l == null:
		return
	var total := maxf(c.body_mass + l.total_weight(), 1.0)
	var pack: ItemStack = l.slots.get("backpack")
	var rig: ItemStack = l.slots.get("rig")
	var weapon: ItemStack = p.weapons.stack if p.weapons != null else null
	var pack_kg := pack.total_weight() if pack != null else 0.0
	var rig_kg := rig.total_weight() if rig != null else 0.0
	var hand_kg := l.hands.total_weight() if l.hands != null else (weapon.total_weight() if weapon != null else 0.0)
	var base := c.stand_height * c.com_height_frac
	com_raise = (pack_kg * (c.pack_height - base) + rig_kg * (c.rig_height - base) + hand_kg * (c.hands_height - base)) / total
	com_offset.z = (pack_kg * c.pack_back - hand_kg * c.hands_forward) / total

func com_height(body_height: float, c: DPMConfig) -> float:
	return body_height * c.com_height_frac + com_raise * body_height / c.stand_height

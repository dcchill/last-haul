class_name LimbInjuries
extends RefCounted
## Persistent body-region injuries, stored in Profile.injuries as region -> severity
## (0..1). Pure functions over that dictionary, in the style of Infection. Injuries
## sit beside overall health and never deal damage themselves.

const REGIONS := ["leg_l", "leg_r", "arm_l", "arm_r", "shoulder_l", "shoulder_r", "torso"]
const LABEL := {
	"leg_l": "Left leg", "leg_r": "Right leg", "arm_l": "Left arm", "arm_r": "Right arm",
	"shoulder_l": "Left shoulder", "shoulder_r": "Right shoulder", "torso": "Torso",
}
const SHORT := {
	"leg_l": "L LEG", "leg_r": "R LEG", "arm_l": "L ARM", "arm_r": "R ARM",
	"shoulder_l": "L SHLDR", "shoulder_r": "R SHLDR", "torso": "TORSO",
}
## Severity at which a region counts as injured, then as crippled.
const HURT := 0.3
const CRIPPLED := 0.7

static func new_state() -> Dictionary:
	var d := {}
	for r in REGIONS:
		d[r] = 0.0
	return d

## A clean state from saved data. Unknown keys are dropped and values clamped.
static func sanitize(saved: Variant) -> Dictionary:
	var d := new_state()
	if saved is Dictionary:
		for r in REGIONS:
			d[r] = clampf(float(saved.get(r, 0.0)), 0.0, 1.0)
	return d

static func sev(state: Dictionary, region: String) -> float:
	return float(state.get(region, 0.0))

static func band(v: float) -> int:
	return 2 if v >= CRIPPLED else (1 if v >= HURT else 0)

static func total(state: Dictionary) -> float:
	var t := 0.0
	for r in REGIONS:
		t += sev(state, r)
	return t

## Adds injury from damage. Returns the new band if this crossed into it, otherwise -1.
static func add(state: Dictionary, region: String, damage: float) -> int:
	if not state.has(region) or damage <= 0.0:
		return -1
	var before := sev(state, region)
	var after := clampf(before + damage * DPMConfig.shared().injury_per_damage, 0.0, 1.0)
	state[region] = after
	return band(after) if band(after) > band(before) else -1

## Reduces every region, such as from a trauma kit or time between raids. `floors` holds
## regions that can't heal any further than a given severity (an old injury).
static func treat(state: Dictionary, amount: float, floors: Dictionary = {}) -> void:
	for r in REGIONS:
		var least := minf(sev(state, r), float(floors.get(r, 0.0)))
		state[r] = maxf(least, sev(state, r) - amount)

static func clear(state: Dictionary, floors: Dictionary = {}) -> void:
	treat(state, 1.0, floors)

## How much of the total can actually be treated.
static func treatable(state: Dictionary, floors: Dictionary = {}) -> float:
	var n := 0.0
	for r in REGIONS:
		n += maxf(0.0, sev(state, r) - float(floors.get(r, 0.0)))
	return n

## A copy with every severity scaled, for how badly the injuries are felt.
static func felt(state: Dictionary, scale: float) -> Dictionary:
	if is_equal_approx(scale, 1.0):
		return state
	var d := {}
	for r in REGIONS:
		d[r] = sev(state, r) * scale
	return d

## Which region a hit lands on, from its height on the body (0 feet, 1 top) and the side
## it arrives from. `right` is the body's right and `dir` is the direction of travel.
static func hit_region(right: Vector3, dir: Vector3, height_frac: float) -> String:
	var across := dir.dot(right)
	# A blow travelling toward the body's right arrives on its left side.
	var side := "l" if across > 0.0 else "r"
	if height_frac < 0.48:
		return "leg_" + side
	if absf(across) < 0.4:
		return "torso"
	return ("shoulder_" if height_frac >= 0.76 else "arm_") + side

# ------------------------------------------------------------------ physical effects

static func _pair(state: Dictionary, a: String, b: String) -> Vector2:
	var x := sev(state, a)
	var y := sev(state, b)
	return Vector2(maxf(x, y), minf(x, y))

static func speed_mult(state: Dictionary) -> float:
	var c := DPMConfig.shared()
	var legs := _pair(state, "leg_l", "leg_r")
	return 1.0 - c.leg_speed_worst * legs.x - c.leg_speed_other * legs.y

static func jump_mult(state: Dictionary) -> float:
	var legs := _pair(state, "leg_l", "leg_r")
	return 1.0 - DPMConfig.shared().leg_jump * (legs.x + legs.y) * 0.5

static func can_sprint(state: Dictionary) -> bool:
	return _pair(state, "leg_l", "leg_r").x < CRIPPLED

static func balance_mult(state: Dictionary) -> float:
	var c := DPMConfig.shared()
	var legs := _pair(state, "leg_l", "leg_r")
	return 1.0 - c.leg_balance * legs.x - c.torso_balance * sev(state, "torso")

static func handling_mult(state: Dictionary) -> float:
	return 1.0 - DPMConfig.shared().torso_handling * sev(state, "torso")

static func drain_mult(state: Dictionary) -> float:
	return 1.0 + DPMConfig.shared().torso_drain * sev(state, "torso")

static func sway_mult(state: Dictionary) -> float:
	var c := DPMConfig.shared()
	var arms := _pair(state, "arm_l", "arm_r").x
	var shoulders := _pair(state, "shoulder_l", "shoulder_r").x
	return 1.0 + c.arm_sway * arms + c.shoulder_sway * shoulders

## How far the weapon sags from a hurt shoulder (0..1).
static func shoulder_droop(state: Dictionary) -> float:
	return _pair(state, "shoulder_l", "shoulder_r").x

## Highest climbable ledge once hurt arms are taken into account.
static func ledge_limit(state: Dictionary, base: float) -> float:
	var c := DPMConfig.shared()
	var arms := _pair(state, "arm_l", "arm_r")
	if arms.y >= CRIPPLED:
		return minf(base, c.ledge_both_arms)
	if arms.x >= CRIPPLED:
		return minf(base, c.mantle_max_bulky)
	return base

## Short names of every injured region, worst first, for the HUD.
static func summary(state: Dictionary) -> Array:
	var hurt := REGIONS.filter(func(r): return sev(state, r) >= HURT)
	hurt.sort_custom(func(a, b): return sev(state, a) > sev(state, b))
	return hurt.map(func(r): return SHORT[r])

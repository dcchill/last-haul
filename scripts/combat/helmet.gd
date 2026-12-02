class_name Helmet
extends RefCounted
## Head armour: which scavs wear one, and how a ballistic head hit is reduced and
## wears the helmet down. The models themselves live in ItemModels.

const SCAV_LOOKS := ["bandit", "militia", "trader", "scavenger", "drunk"]
const SCAV_CHANCE := 0.35
const BALLISTIC_SHARE := 0.25

## Reduces a ballistic head hit by the helmet's rating and wears it down. Any other
## zone or kind, or a missing/broken helmet, leaves `damage` untouched.
static func absorb(stack: ItemStack, info: DamageInfo, damage: float, wear_mult := 1.0) -> float:
	if stack == null or stack.durability <= 0.0 or info.zone != "head" or info.kind != DamageInfo.Kind.BALLISTIC:
		return damage
	var a: Dictionary = stack.def().armor
	var reduction: float = a.reduction if info.penetration <= float(a.pen_rating) else a.pierced_reduction
	stack.durability = maxf(0.0, stack.durability - damage * 0.5 * wear_mult)
	info.blocked_by_armor = true
	return damage * (1.0 - reduction)

## The helmet a scav of `look` wears, or "" for none. Its own RNG keeps the roll from
## shifting a weapon or aim roll.
static func roll(seed_value: int, look: String) -> String:
	if look not in SCAV_LOOKS:
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "helmet"])
	if rng.randf() >= SCAV_CHANCE:
		return ""
	return "helmet_ballistic" if rng.randf() < BALLISTIC_SHARE else "helmet_steel"
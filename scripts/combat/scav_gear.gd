class_name ScavGear
extends RefCounted
## The wearable gear a scav of a given look may be wearing: chest rigs, body armour
## and backpacks. Each piece is a real, lootable item; a backpack is rolled full of
## scavenged supplies. The models themselves live in ItemModels.

## Chest bone height of the 1.8 m body the worn gear models are authored on.
const AUTHORED_CHEST := 1.2506
const LOOKS := {
	"outlaw": ["rig_outlaw"],
	"trader": ["rig_trader", "bag_trader"],
	"hunter": ["rig_hunter"],
	"militia": ["rig_militia", "bag_militia"],
	"bandit": ["armor_leather"],
	"survivalist": ["rig_survivalist", "bag_survivalist"],
	"scavenger": ["rig_scavenger", "bag_scavenger"],
}
## Chance a scav of that look wears each piece, by category.
const CHANCE := {"rig": 0.6, "armor": 0.6, "backpack": 0.5}

## The gear a scav of `look` wears, decided from the seed alone. Each piece has its
## own RNG so the roll never shifts a weapon or aim roll.
static func roll(seed_value: int, look: String) -> Array[String]:
	var out: Array[String] = []
	for id in LOOKS.get(look, []):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed_value, "gear", id])
		var chance: float = CHANCE.get(ItemDB.category(id), 0.0)
		if rng.randf() < chance:
			out.append(id)
	return out

## One concrete piece of gear. A backpack comes with its scavenged contents.
static func make(seed_value: int, id: String) -> ItemStack:
	var stack := ItemStack.create(id)
	if ItemDB.category(id) == "backpack":
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed_value, "pack", id])
		for item in ItemDB.roll_table("scav_backpack", rng):
			stack.contents.add_auto(item)
	return stack
class_name Consumables
extends RefCounted
## Food and drink effects, shared by the raid and the settlement.

## Why this can't be consumed right now. Empty means it can.
static func blocked(d: Dictionary) -> String:
	var c: Dictionary = d.get("consumable", {})
	var feeds := float(c.get("energy", 0.0)) > 0.0 and Profile.energy < 99.5
	var waters := float(c.get("hydration", 0.0)) > 0.0 and Profile.hydration < 99.5
	var warms := absf(float(c.get("heat_kj", 0.0))) > 0.0
	return "" if feeds or waters or warms else "You don't need this right now"

## A survivor eating or drinking: scaled by their rationing, and credited when it was needed.
static func consume(d: Dictionary, c: CharacterProgression, body: ThermalBody = null, potency := 1.0) -> void:
	var low := maxf(0.0, 70.0 - Profile.energy) + maxf(0.0, 70.0 - Profile.hydration)
	apply(d, body, potency, c.mod("food_mult"))
	var met := low - maxf(0.0, 70.0 - Profile.energy) - maxf(0.0, 70.0 - Profile.hydration)
	if met > 1.0:
		c.award("consume", {"scale": met / 30.0})

## Applies the item. `body` is null in the settlement, where temperature isn't simulated.
## Spoiled food feeds you less, but it's never poison.
static func apply(d: Dictionary, body: ThermalBody = null, potency := 1.0, benefit := 1.0) -> void:
	var c: Dictionary = d.get("consumable", {})
	var energy := float(c.get("energy", 0.0))
	var water := float(c.get("hydration", 0.0))
	Profile.energy = clampf(Profile.energy + (energy * potency * benefit if energy > 0.0 else energy), 0.0, 100.0)
	Profile.hydration = clampf(Profile.hydration + (water * potency * benefit if water > 0.0 else water), 0.0, 100.0)
	if body != null:
		body.add_heat_kj(float(c.get("heat_kj", 0.0)))

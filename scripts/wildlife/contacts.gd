extends RefCounted
## Only an animal committed to a close attack is a combat contact for NPCs.
## Neutral calls still go through Stimuli as locations to investigate.
const DEFENCE_M := 10.0

static func committed(raid: Raid, animal: Node3D) -> bool:
	if not raid.is_valid_combatant(animal) or not raid.is_valid_combatant(animal.threat):
		return false
	return animal.global_position.distance_squared_to(animal.threat.global_position) <= DEFENCE_M * DEFENCE_M

static func threatens(raid: Raid, animal: Node3D, defender: Node3D) -> bool:
	if not committed(raid, animal) or not raid.is_valid_combatant(defender):
		return false
	if defender is Scavenger and defender.kind in ["collector", "overseer"]:
		return false
	if animal.threat == defender:
		return true
	if raid._faction(animal.threat) != raid._faction(defender):
		return false
	return animal.global_position.distance_squared_to(defender.global_position) <= DEFENCE_M * DEFENCE_M

## The animal has already tested range, facing and line of sight at contact.
## Route to the same receiver as an infected melee attack, including seated players.
static func strike(victim: Node3D, info: DamageInfo) -> bool:
	if not is_instance_valid(victim) or not is_instance_valid(info.source) or info.amount <= 0:
		return false
	if victim is Player and victim.seated():
		victim.shell().take_melee(info, info.source)
	elif victim is Infected:
		victim.apply_melee(info)
	elif victim.has_method("apply_damage"):
		victim.apply_damage(info)
	else:
		return false
	return true

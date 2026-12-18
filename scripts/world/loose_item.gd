class_name LooseItem
extends Node3D
## A single item stack lying in the world. Bulky salvage is lifted with both hands.

var stack: ItemStack

func setup(s: ItemStack) -> void:
	add_to_group("loose_items")
	stack = s
	var m := ItemModels.build_stack(s)
	add_child(m)
	var b := ItemModels.bounds(s.id)
	if ItemModels.is_issue_item(s.id):
		b = ItemModels.place_issue_drop(m,s.id)
	elif ItemModels.has_worn_gear(s.id) or s.id.begins_with("helmet_"):
		# Center the revised mesh while retaining the established interaction volume.
		ItemModels.place_issue_drop(m,s.id)
	Interactables.add_trigger_box(self, b * 2.0 + Vector3(0.08, 0.1, 0.08), Vector3(0, b.y, 0))

func get_prompt(p) -> String:
	var n := ItemDB.display_name(stack.id)
	if stack.count > 1:
		n += " x%d" % stack.count
	if ItemDB.is_bulky(stack.id):
		if p.loadout.hands != null:
			return "%s (hands full)" % n
		return "Lift %s (both hands, %.0f kg)%s" % [n, stack.total_weight(), _appraisal(p)]
	return "Take %s%s" % [n, _appraisal(p)]

## What a trained eye sees in it: its price, then what it is for.
func _appraisal(p) -> String:
	var eye := CharacterProgression.of(p).mod("appraise")
	if eye <= 0.0:
		return ""
	var use := ""
	if eye >= 2.0:
		use = ", specimen" if ItemDB.has_tag(stack.id, "specimen") else ", %s" % ItemDB.category(stack.id)
	return " (%s%s)" % [UITheme.money(stack.total_value()), use]

## Made out from too far away to reach.
func spotted(_p) -> String:
	return ItemDB.display_name(stack.id)

func get_interact_time(p) -> float:
	return 1.2 * CharacterProgression.of(p).mod("lift_time_mult") if ItemDB.is_bulky(stack.id) else 0.0

func interact(p) -> void:
	if is_queued_for_deletion() or not Coop.authority():
		return
	var equipped := false
	if Coop.phase=="active":
		if stack.contents and not stack.contents.is_empty():
			for key in ["rig","backpack"]:
				if p.loadout.equip(key,stack):
					equipped = true
					break
		if not equipped and not p.loadout.can_store(stack):
			return
	if equipped or p.loadout.add_auto(stack):
		Sfx.play("pickup", -6.0)
		Stimuli.emit(global_position, 3.0 * CharacterProgression.of(p).mod("handling_noise_mult"), "interaction", p)
		if Game.raid:
			Game.raid.on_item_picked(stack, p)
		queue_free()
	else:
		if Game.raid:
			Game.raid.notify("No room for %s" % ItemDB.display_name(stack.id), "warn")

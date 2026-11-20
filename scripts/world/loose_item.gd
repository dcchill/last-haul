class_name LooseItem
extends Node3D
## A single item stack lying in the world. Bulky salvage is lifted with both hands.

var stack: ItemStack

func setup(s: ItemStack) -> void:
	stack = s
	var m := ItemModels.build(s.id)
	add_child(m)
	var b := ItemModels.bounds(s.id)
	Interactables.add_trigger_box(self, b * 2.0 + Vector3(0.08, 0.1, 0.08), Vector3(0, b.y, 0))

func get_prompt(p) -> String:
	var n := ItemDB.display_name(stack.id)
	if stack.count > 1:
		n += " x%d" % stack.count
	if ItemDB.is_bulky(stack.id):
		if p.loadout.hands != null:
			return "%s (hands full)" % n
		return "Lift %s (both hands, %.0f kg)" % [n, stack.total_weight()]
	return "Take %s" % n

func get_interact_time(_p) -> float:
	return 1.2 if ItemDB.is_bulky(stack.id) else 0.0

func interact(p) -> void:
	if p.loadout.add_auto(stack):
		Sfx.play("pickup", -6.0)
		Stimuli.emit(global_position, 3.0, "interaction", p)
		if Game.raid:
			Game.raid.on_item_picked(stack)
		queue_free()
	else:
		if Game.raid:
			Game.raid.notify("No room for %s" % ItemDB.display_name(stack.id), "warn")

extends Scavenger
## A local two-person detail, using the same perception, patrol, cover and
## corpse handling as other bespoke humans. No permanent affiliation change.
var offenders: Dictionary

func _init() -> void:
	kind = "west_jcc"
	set_meta("faction", kind)
	corpse_label = "West JCC sentry"
	seeks_cover = true
	helmet_stack = ItemStack.create("helmet_jcc_h7e")
	gear_stacks.append(ItemStack.create("armor_jcc_pc3"))

func _ready() -> void:
	super._ready()
	# The sentry wears a heavier coat than the shirt used to fit the standard
	# carrier. Adjust only its local mounting, keeping the chest bone anchor.
	if _model:
		var carrier := _gear_models[gear_stacks[0]].get_child(0) as Node3D
		carrier.scale *= Vector3(1.10, 1.0, 1.16)
		carrier.position.z += .023

func limit_goal(goal: Vector3) -> Vector3:
	return _anchor + (goal - _anchor).limit_length(58.0)

func _physics_process(delta: float) -> void:
	if target == null and raid_ref.field_distance(global_position) > 200.0:
		return
	super._physics_process(delta)

func hostile_to(actor: Object) -> bool:
	var member: Object = actor.pilot() if actor is Aircraft else actor
	return is_instance_valid(member) and offenders.has(member.get_instance_id())

func _react_to_attacker(info: DamageInfo) -> void:
	# The existing hit prefilter can alert the post without identifying a
	# shooter. Only a surviving sentry with actual sight can file a report.
	var shooter := info.source as Player
	if hp>0 and info.amount>0 and is_instance_valid(shooter) and _sees_actor(shooter):
		var hits := int(shooter.get_meta("west_witness",0))
		shooter.set_meta("west_witness",mini(hits+1,2))
		if hits==0 and shooter==raid_ref.player:
			raid_ref.notify("Ellis watch   /   Cease fire. I can see you.")
	super._react_to_attacker(info)

func provoke_west_watch(actor: Object) -> void:
	if not is_instance_valid(actor):
		return
	var member: Object = actor.pilot() if actor is Aircraft else actor
	if member is Player:
		offenders[member.get_instance_id()] = true

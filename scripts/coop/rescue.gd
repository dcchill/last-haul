extends RefCounted
## Timers live on the authority. The casualty holds the single aid reservation.
const BASE_SECONDS := 120.0
const MIN_SECONDS := 12.0
const CRITICAL_HP := 12.0
const REACH := 2.0
const RETAIN := 2.5
const KITS := {"med_kit":8.0,"treat_serum":12.0}
const SELF_KIT := "treat_serum"

static func incapacitate(p: Player, cause: String) -> bool:
	if p.safe_mode or p.dead or p.down or (not Coop.active() and p.loadout.count_item(SELF_KIT) == 0):
		return false
	p.down = true
	p.downs += 1
	p.set_meta("death_cause",cause)
	p.bleed_left = maxf(MIN_SECONDS,BASE_SECONDS / (1.0 + 0.25*(p.downs-1) + 0.12*LimbInjuries.total(p.survivor.injuries)))
	p.survivor.health = 0.0
	if p.condition.using_item():
		p.condition._cancel_item("Incapacitated")
	if is_instance_valid(p.condition.caregiver):
		p.condition.caregiver.condition._cancel_item("Patient incapacitated")
	p.condition._heal_pool = 0.0
	p._cancel_hold()
	p.helix.end_all()
	if not p.remote and Game.raid:
		if Game.raid.inventory_ui:
			Game.raid.inventory_ui.abort()
		var prompt := "Hold %s for EX-7" % Game.key_hint("interact") if p.loadout.count_item(SELF_KIT) else "5 distress call"
		Game.raid.notify("Downed   /   "+prompt,"danger")
	return true

static func bleed(p: Player, dt: float) -> void:
	var cold := maxf(0,36.0-p.thermal.body.core_c)
	p.bleed_left -= dt * (1.0 + cold*0.2 + (0.45 if p.condition.bleeding else 0.0))
	if p.bleed_left <= 0:
		p.down = false
		p.on_death()
		return
	if not Coop.active():
		if p.input_enabled and Input.is_action_pressed("interact"):
			aid(p,p,dt)
		else:
			interrupt(p,dt)

static func interrupt(target: Player, dt: float) -> void:
	if not target.has_meta("aid"):
		return
	var a: Dictionary = target.get_meta("aid")
	a.grace -= dt
	if a.grace <= 0:
		target.remove_meta("aid")

static func aid(helper: Player, target: Player, dt: float) -> bool:
	if helper.evacuating or target.evacuated or (target!=helper and (helper.seated() or target.seated())):
		return false
	if not Coop.authority() or helper.dead or target.dead or not target.down or target.bleed_left <= 0 or (helper.down and helper != target):
		return false
	if helper.global_position.distance_to(target.global_position) > REACH or helper.condition.using_item():
		return false
	if helper!=target:
		var query := PhysicsRayQueryParameters3D.create(helper.eye_pos(),target.eye_pos(),1|64)
		if not helper.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return false
	var kit := helper.loadout.find_stack(func(s): return s.id == SELF_KIT if helper == target else s.id in KITS and (s.id != "med_kit" or s.uses > 0))
	if not kit:
		return false
	var a: Dictionary = target.get_meta("aid",{})
	if a.is_empty():
		a = {"who":helper.get_instance_id(),"uid":kit.uid,"time":0.0,"grace":RETAIN,
			"hit":helper.condition.damage_taken,"origin":helper.global_position}
		target.set_meta("aid",a)
	if a.who != helper.get_instance_id() or a.uid != kit.uid:
		return false
	if a.hit != helper.condition.damage_taken or helper.global_position.distance_to(a.origin) > 0.45:
		target.remove_meta("aid")
		return false
	a.grace = RETAIN
	a.time += dt
	if a.time >= KITS[kit.id] + LimbInjuries.total(target.survivor.injuries):
		if kit.id == "med_kit":
			kit.uses -= 1
		if kit.id != "med_kit" or kit.uses <= 0:
			helper.condition._consume(kit)
		target.remove_meta("aid")
		target.remove_meta("death_cause")
		target.down = false
		target.bleed_left = 0.0
		target.survivor.health = minf(CRITICAL_HP,target.survivor.max_health())
		target.condition.bleeding = false
		if Infection.level(target.survivor.infection) >= 100.0:
			target.survivor.infection.severity = 95.0
	return true

class_name Scavenger
extends CharacterBody3D
## Armed human hostile. Wears one of the eight procedurally animated ScavModel looks.
## A scav may also be wearing rolled, lootable gear - a rig, body armour or a backpack -
## which comes off onto its body when it dies.

enum S { IDLE, PATROL, INVESTIGATE, COMBAT, RELOAD, DEAD }
const STATE_NAMES := ["IDLE", "PATROL", "INVESTIGATE", "COMBAT", "RELOAD", "DEAD"]
## The cover loop: move in, duck, peek, fire, duck again.
enum Cover { NONE, MOVE, DUCK, PEEK, FIRE }
## Seconds without sight before the brain treats contact as lost, and the same while hiding.
const CONTACT_S := 3.5
const HIDE_PATIENCE_S := 10.0

const VISION := 42.0
const HEIGHT := 1.75
## Crouched: the capsule, eye and hitboxes drop to these (times body_scale), at 55% speed.
const CROUCH_HEIGHT := 1.2
const CROUCH_EYE := 1.05
const CROUCH_TORSO := 0.60
const CROUCH_SPEED := 0.55
## Seconds to blend between standing and crouched.
const CROUCH_BLEND_S := 0.25
const SPEED := 3.1
## How long being shot at keeps the scav looking for cover.
const UNDER_FIRE_S := 4.0
## Cover search retry, and how long a peeked-but-unseen target is tolerated before giving up.
const COVER_RETRY_S := 2.5
const COVER_GIVE_UP_S := 4.0
## Peeks before a scav relocates.
const COVER_PEEKS_MIN := 3
const COVER_PEEKS_MAX := 4
const RUSH_WARNING_S := 1.5
## The body once it is down, and what searching it takes and holds.
const BODY_LENGTH := 1.8
const BODY_LIFT := 0.14
const CORPSE_SEARCH_S := 3.0
const CORPSE_GRID := Vector2i(8, 7)

var kind := "scavenger"
## Tunables a boss overrides in its own _init (see CollectorBoss). The defaults are the ordinary scav.
const NORMAL_HEALTH := 100.0
const REDLINE_HEALTH := NORMAL_HEALTH * 2.0
var max_hp := NORMAL_HEALTH
var vision := VISION
var view_deg := 65.0
var move_speed := SPEED
## Everything standing on the ground scales with this: the capsule, the hitboxes, the eye.
var body_scale := 1.0
var sense_interval := 0.2
## Chance a shot rolls a hit before modifiers, and the clamp it is held to.
var base_hit_chance := 0.25
var hit_chance_floor := 0.05
var hit_chance_ceil := 0.40
## Share of hits that go for the head.
var head_share := 0.08
var aim_delay := Vector2(0.45, 1.1)
var burst_rounds := 3
var burst_pause := Vector2(0.75, 1.35)
## Seconds he keeps hunting a target he has lost sight of.
var lose_target_s := 8.0
## Takes cover from the first shot instead of only when hurt or in a squad.
var seeks_cover := false
var hearing := 1.0
var corpse_label := "Scavenger's Body"
var corpse_grid_size := CORPSE_GRID
var corpse_search_s := CORPSE_SEARCH_S
var raid_ref: Raid
var squad_id := ""
var patrol: Array = []
var patrol_i := 0
var target: Node3D
var state := S.IDLE
var hp := 100.0
## What a thermal optic sees of this scavenger.
var thermal_signature: ThermalSignature
var weapon_stack: ItemStack
var weapon_def: Dictionary = {}
var reserve_rounds := 0
var _air_lock := Rocket.Lock.new()
## What is on his head, or null.
var helmet_stack: ItemStack
var _helmet_model: Node3D
## Wearable gear (rig, armour, backpack) and the worn model for each stack.
var gear_stacks: Array[ItemStack] = []
var _gear_models: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _sense_t := 0.0
var _aim_t := 0.0
var _shot_t := 0.0
var _burst_left := 0
var _burst_pause := 0.0
var _reload_t := 0.0
var _reload_duration := 0.0
var _last_seen_t := 999.0
var _last_known := Vector3.ZERO
## What this scav believes, and how sure it is of the target it can see (0..1).
var knowledge := ScavKnowledge.new()
var awareness := 0.0
var _aware_actor: Node3D = null
var _aware_centre := 0.5
## Seconds since this scav was last hit, and since it first spotted its target.
var _recently_hit_t := 0.0
var _spot_t := 999.0
## Set when shot at, so the scav looks for cover even if it cannot see the shooter.
var _under_fire_t := 0.0
## Suppressive fire at an unseen position never rolls a hit.
var suppressing := false
## The last hit chance, shown in the F3 label.
var _last_chance := 0.0
var _investigate := Vector3.ZERO
var _facing := 0.0
## Where this scav started, and how far it may stray from it. Identity by default; a boss
## overrides limit_goal to keep itself inside its compound.
var _anchor := Vector3.INF
var leash_radius := 0.0
var _cover_goal := Vector3.INF
var _cover_t := 0.0
## The cover loop state, the spot it holds, and the search that is finding one.
var _cover := Cover.NONE
var _cover_search = null
var _cover_spot := Vector3.INF
var _cover_peek := Vector3.INF
var _cover_kind := CoverFinder.Kind.NONE
var _cover_phase_t := 0.0
var _cover_peeks := 0
var _cover_peeks_limit := COVER_PEEKS_MAX
## Spots this scav has already used, so a relocation does not pick the same one.
var _cover_avoid: Array = []
## Set when hit, so the loop relocates; and how long a peek has gone without a sighting.
var _cover_hit_flag := false
var _peek_unseen_t := 0.0
var _path: PackedVector3Array = PackedVector3Array()
var _path_i := 0
var _path_goal := Vector3.INF
var _repath_t := 0.0
var _stuck_t := 0.0
var _door_t := 0.0
var _door_pause := 0.0
var _hitboxes: Array[Hitbox] = []
## Standing local positions of the hitboxes, so they can be lowered into a crouch.
var _hitbox_stand: Array[Vector3] = []
var _capsule: CapsuleShape3D
var _collider: CollisionShape3D
var _model: ScavModel
var _look := ""
var _held_weapon: Node3D
var _debug_label: Label3D
var _reason := "idle"
## Whether this scav is crouching, and how far the 0.25 s blend has got (0 standing, 1 crouched).
var crouched := false
var _crouch_blend := 0.0
## Set on death.
var corpse: LootContainer
## The brain that picks this scav's tactic, and the temperament it was dealt from its seed.
var brain := ScavBrain.new()
var _temperament := ScavBrain.Temperament.DEFENSIVE
## The tactic being executed now, its name for the F3 label, and the reaction delay before
## the first decision after a target is acquired.
var _tactic := ScavBrain.Tactic.HOLD
var _tactic_name := "HOLD"
var _tactic_reason := "idle"
var _think_t := 0.0
var _rush_windup_t := 0.0
## Raid time this scav last gave up a search; older squad calls are ignored.
var _gave_up_at := -1.0
## Flank goal, hide search and spot, and the search state.
var _flank_goal := Vector3.INF
var _hide_search = null
var _hide_spot := Vector3.INF
var _search_t := 0.0
var _search_spots := 0
var _search_goal := Vector3.INF
## Whether the target was crouched last decision, so a fresh duck can be noticed.
var _prev_target_crouched := false
## How long a search runs before the scav gives up and resumes its patrol.
const SEARCH_GIVE_UP_S := 5.0

func _init() -> void:
	collision_layer = 1 << 2
	collision_mask = 1 | (1 << 1) | (1 << 6)
	floor_max_angle = deg_to_rad(46)
	floor_snap_length = 0.4

func _configure_redline() -> void:
	kind = Redline.FACTION
	set_meta("faction", kind)
	max_hp = REDLINE_HEALTH
	corpse_label = "Redline Operative's Body"
	corpse_grid_size = Vector2i(10, 10)

func setup(raid: Raid, spawn: Dictionary, weapon_id: String, seed: int) -> void:
	raid_ref = raid
	squad_id = String(spawn.get("squad_id", ""))
	patrol = spawn.get("patrol", []).duplicate()
	_rng.seed = seed
	# Its own RNG, so the weapon, look and gear rolls below never shift with temperament.
	_temperament = ScavBrain.temperament_for(seed)
	# Taken from the seed itself, so choosing a look never shifts a weapon or aim roll.
	if spawn.get("faction", "") == Redline.FACTION:
		_configure_redline()
		weapon_id = Rocket.ITEM if spawn.get("rook", false) else Redline.primary(seed, weapon_id)
	if kind in ["scavenger", Redline.FACTION]:
		var inv := ScavInventory.outfit(seed, kind == Redline.FACTION)
		_look = inv.look
		helmet_stack = inv.helmet
		gear_stacks = inv.gear
	else:
		_look = ScavModel.kind_for(seed)
	weapon_stack = ItemStack.create(weapon_id)
	weapon_def = weapon_stack.def().get("weapon", {})
	var ammo_ids := ItemDB.ammo_ids_for_caliber(String(weapon_def.get("caliber", "")))
	if ammo_ids.is_empty():
		push_warning("Scavenger has no ammunition for %s" % weapon_id)
		return
	weapon_stack.ammo_type = String(ammo_ids[0])
	weapon_stack.rounds = int(weapon_def.get("mag", 1))
	reserve_rounds = weapon_stack.rounds * 2
	hp = max_hp
	position = spawn.get("pos", Vector3.ZERO) + Vector3.UP * 0.1
	# Not in the tree yet, so the local position is the one that is set.
	_anchor = position
	rotation.y = _rng.randf_range(0.0, TAU)

func _ready() -> void:
	add_to_group("scavenger")
	_facing = rotation.y
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.32 * body_scale
	_capsule.height = HEIGHT * body_scale
	_collider = CollisionShape3D.new()
	_collider.shape = _capsule
	_collider.position.y = HEIGHT * body_scale * 0.5
	add_child(_collider)
	_model = ScavModel.create(_look if _look != "" else ScavModel.KINDS[0])
	if _model:
		add_child(_model)
		var traits := {"bravery": [50,26,79][_temperament]}
		_model.expression.configure(String(get_meta("faction",kind)),_rng.seed,traits)
		_model.expression.burden = clampf(.15+.17*gear_stacks.size(),0,1)
		var weapon := WeaponModels.build_stack(weapon_stack)
		add_child(weapon)
		_model.hold(weapon,weapon_stack)
		_held_weapon = weapon
		thermal_signature = ThermalSignature.attach(self, "human", _model)
		if helmet_stack != null:
			_helmet_model = _model.outfit_piece(helmet_stack.id)
			if _helmet_model == null:
				_helmet_model = ItemModels.worn_helmet(helmet_stack.id)
				if helmet_stack.parts:
					ItemModels.configure(_helmet_model.get_child(0),helmet_stack,{})
				_model.wear(_helmet_model)
		var has_rig := gear_stacks.any(func(item: ItemStack): return ItemDB.category(item.id) == "rig")
		for stack in gear_stacks:
			var gear_node := _model.outfit_piece(stack.id)
			if gear_node == null:
				gear_node = ItemModels.worn_gear(stack.id, has_rig and ItemDB.category(stack.id) == "backpack")
				if stack.parts:
					ItemModels.configure(gear_node.get_child(-1),stack,{})
				_model.wear_gear(gear_node)
			_gear_models[stack] = gear_node
	else:
		var marker := MeshInstance3D.new()
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.32 * body_scale
		mesh.height = HEIGHT * body_scale
		marker.mesh = mesh
		marker.position.y = HEIGHT * body_scale * 0.5
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.32, 0.43, 0.27)
		marker.material_override = material
		add_child(marker)
	_add_hitbox("torso", 1.0, BoxShape3D.new(), Vector3(0, 0.92, 0) * body_scale)
	var head := SphereShape3D.new()
	head.radius = 0.14 * body_scale
	_add_hitbox("head", 2.5, head, Vector3(0, 1.58, 0) * body_scale)
	_debug_label = Label3D.new()
	_debug_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_debug_label.no_depth_test = true
	_debug_label.font_size = 28
	_debug_label.pixel_size = 0.005
	_debug_label.position.y = HEIGHT * body_scale + 0.5
	_debug_label.visible = false
	add_child(_debug_label)
	Stimuli.register(self)
	state = S.PATROL if not patrol.is_empty() else S.IDLE

func _exit_tree() -> void:
	Stimuli.unregister(self)

func _add_hitbox(zone: String, mult: float, shape: Shape3D, offset: Vector3) -> void:
	var hb := Hitbox.make(self, zone, mult, shape)
	if shape is BoxShape3D:
		(shape as BoxShape3D).size = Vector3(0.42, 0.62, 0.3) * body_scale
	add_child(hb)
	hb.position = offset
	_hitbox_stand.append(offset)
	_hitboxes.append(hb)

func eye_pos() -> Vector3:
	return global_position + Vector3.UP * lerpf(1.55, CROUCH_EYE, _crouch_blend) * body_scale

## Clamps a movement goal to this scav's leash, so a boss stays inside its compound. The
## default is identity, so an ordinary scav that patrols inside its area is unaffected.
func limit_goal(goal: Vector3) -> Vector3:
	return goal

## Stands or crouches. Returns false, staying crouched, when there is no headroom to stand.
func set_crouched(on: bool) -> bool:
	if not on and not _has_headroom():
		return false
	crouched = on
	return true

## Whether a standing capsule would fit here, against the world and doors, ignoring this body.
func _has_headroom() -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32 * body_scale
	shape.height = HEIGHT * body_scale
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (shape.height * 0.5 + 0.05))
	params.collision_mask = 1 | (1 << 6)
	params.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty()

## Moves the blend toward the wanted stance and drives the model, capsule and hitboxes.
func _update_crouch(dt: float) -> void:
	var want := 1.0 if crouched else 0.0
	if is_equal_approx(_crouch_blend, want):
		return
	_crouch_blend = move_toward(_crouch_blend, want, dt / CROUCH_BLEND_S)
	_apply_crouch()

func _apply_crouch() -> void:
	var b := _crouch_blend
	var s := body_scale
	if _capsule != null:
		_capsule.height = lerpf(HEIGHT, CROUCH_HEIGHT, b) * s
		_collider.position.y = _capsule.height * 0.5
	for i in _hitboxes.size():
		var low := _hitbox_stand[i]
		var crouch_y := (CROUCH_EYE if _hitboxes[i].zone == "head" else CROUCH_TORSO) * s
		low.y = lerpf(_hitbox_stand[i].y, crouch_y, b)
		_hitboxes[i].position = low
	if _model != null:
		_model.set_crouch(b)

func hearing_mult() -> float:
	return hearing

func line_of_sight(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | (1 << 6))
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func on_stimulus(pos: Vector3, rad: float, skind: String, source: Node, distance: float) -> void:
	if state == S.DEAD:
		return
	var reach := rad * hearing_mult()
	var intensity := 1.0 - distance / maxf(reach, 0.01)
	if intensity <= 0.0:
		return
	if intensity < 0.6 and not line_of_sight(eye_pos(), pos + Vector3.UP * 0.5):
		intensity -= 0.5
	if intensity <= 0.0:
		return
	if source != null and raid_ref.are_hostile(self, source):
		# A hostile sound never hands over the target, only an approximate place to look.
		knowledge.heard(pos, distance, _rng)
		if target == null:
			_investigate = knowledge.position
			state = S.INVESTIGATE
			_reason = "investigating a sound"
	else:
		_investigate = pos
		if target == null:
			state = S.INVESTIGATE

func _physics_process(dt: float) -> void:
	if state == S.DEAD:
		return
	_update_crouch(dt)
	knowledge.tick(dt)
	_sense_t -= dt
	_shot_t -= dt
	_recently_hit_t = maxf(0.0, _recently_hit_t - dt)
	_under_fire_t = maxf(0.0, _under_fire_t - dt)
	_spot_t += dt
	_burst_pause = maxf(0.0, _burst_pause - dt)
	_cover_t -= dt
	if _sense_t <= 0.0:
		_sense_t = sense_interval
		_perceive(sense_interval)
	if _reload_t > 0.0:
		_reload_t -= dt
		if _reload_t <= 0.0:
			_finish_reload()
	if _engage_aircraft(dt):
		velocity.x = 0.0
		velocity.z = 0.0
	elif target != null and is_instance_valid(target):
		_combat(dt)
	elif state == S.INVESTIGATE:
		if _move_to(_investigate, dt, move_speed):
			state = S.IDLE
	else:
		_patrol(dt)
	if not is_on_floor():
		velocity.y -= 9.8 * dt
	else:
		velocity.y = -0.5
	move_and_slide()
	rotation.y = _facing
	_update_model_animation(dt)
	if raid_ref and raid_ref.debug_ai != _debug_label.visible:
		_debug_label.visible = raid_ref.debug_ai
	if _debug_label.visible:
		var seen := "-" if _last_seen_t > 900.0 else "%.1fs" % _last_seen_t
		_debug_label.text = "%s %s  %s\n%s\nseen %s  hit %.0f%%" % [kind, STATE_NAMES[state], _tactic_name, _tactic_reason, seen, _last_chance * 100.0]

func _perceive(dt := 0.2) -> void:
	if target != null and (not is_instance_valid(target) or not raid_ref.is_valid_combatant(target) or not raid_ref.are_hostile(self, target)):
		target = null
		_last_seen_t = 999.0
		awareness = 0.0
		_aware_actor = null
		_tactic = ScavBrain.Tactic.HOLD
		_tactic_name = ScavBrain.TACTIC_NAMES[_tactic]
		_rush_windup_t = 0.0
	var visible: Node3D = null
	var target_seen := false
	var best := vision
	var best_score := -1.0
	var forward := Vector3(-sin(_facing), 0, -cos(_facing))
	for candidate in raid_ref.hostile_targets_for(self):
		if not raid_ref.is_valid_combatant(candidate):
			continue
		var delta := candidate.global_position - global_position
		var distance := delta.length()
		if distance >= vision:
			continue
		var flat := Vector3(delta.x, 0, delta.z).normalized()
		var ang := rad_to_deg(forward.angle_to(flat))
		if distance > 3.0 and ang > view_deg:
			continue
		if not line_of_sight(eye_pos(), raid_ref.actor_eye_pos(candidate)):
			continue
		if candidate == target:
			target_seen = true
		var centre := 1.0 - clampf(ang / maxf(view_deg, 1.0), 0.0, 1.0)
		var score := (1.0 - distance / maxf(vision, 0.01)) * (0.4 + 0.6 * centre)
		# Wildlife remains a defensive fallback regardless of enumeration order.
		if candidate.is_in_group("wildlife"):
			score -= 1.0
		if visible == null or score > best_score or (score == best_score and candidate.get_instance_id() < visible.get_instance_id()):
			best_score = score
			visible = candidate
			best = distance
			_aware_centre = centre
	if visible != null:
		if target == visible:
			# Once acquired, re-sighting is immediate.
			awareness = 1.0
			_last_seen_t = 0.0
		else:
			if _aware_actor != visible:
				awareness = 0.0
				_aware_actor = visible
			awareness = minf(1.0, awareness + dt * _awareness_rate(best))
			if awareness >= 1.0:
				_set_target(visible)
				_last_seen_t = 0.0
	# Only the current target feeds belief: a half-noticed newcomer must not overwrite it.
	if target != null and (target_seen or visible == target):
		_last_seen_t = 0.0
		knowledge.seen(target, target.global_position)
		_last_known = target.global_position
		# Only a scav that actually sees the target refreshes the squad entry.
		if squad_id != "" and not target.is_in_group("wildlife"):
			raid_ref.share_squad_target(squad_id, target, target.global_position)
		return
	if target != null:
		_last_seen_t += dt
		if visible == null:
			awareness = maxf(0.0, awareness - dt * 0.5)
		if _last_seen_t > lose_target_s:
			target = null
			state = S.INVESTIGATE
			_reason = "lost target"
			_investigate = knowledge.position
			_burst_left = 0
			awareness = 0.0
			_aware_actor = null
			_tactic = ScavBrain.Tactic.HOLD
			_tactic_name = ScavBrain.TACTIC_NAMES[_tactic]
			_rush_windup_t = 0.0
			_end_cover()
	elif visible == null:
		awareness = maxf(0.0, awareness - dt * 0.5)
	# With no target of its own, a squadmate's stored position may start the hunt.
	if target == null and squad_id != "":
		var entry := raid_ref.squad_target_entry(squad_id)
		if not entry.is_empty():
			var shared_actor: Node3D = entry.get("actor")
			if raid_ref.is_valid_combatant(shared_actor) and raid_ref.are_hostile(self, shared_actor):
				var age := raid_ref.elapsed - float(entry.get("time", raid_ref.elapsed))
				if age <= lose_target_s and float(entry.get("time", 0.0)) > _gave_up_at:
					var spos: Vector3 = entry.get("pos")
					target = shared_actor
					_aim_t = _rng.randf_range(aim_delay.x, aim_delay.y)
					_burst_left = 0
					_spot_t = 999.0
					state = S.COMBAT
					_reason = "responding to squad"
					# Count from the stored sighting, so re-reading it never resets the hunt.
					_last_seen_t = age
					knowledge.shared(shared_actor, spos, age)
					_last_known = spos

## Awareness per second for a target at `distance`, from stance, movement, flashlight and dark.
func _awareness_rate(distance: float) -> float:
	var rate := 1.6 * (12.0 / maxf(distance, 1.5))
	# Nearer the centre of view is noticed faster.
	rate *= lerpf(0.5, 1.0, _aware_centre)
	if _aware_actor == null or not is_instance_valid(_aware_actor):
		return rate
	var stance := _target_stance(_aware_actor)
	if stance == "crouched":
		rate *= 0.6
	elif stance == "prone":
		rate *= 0.45
	var speed := _target_speed(_aware_actor)
	if speed < 0.3:
		rate *= 0.7
	elif speed > 4.0:
		rate *= 1.6
	elif speed > 0.3:
		rate *= 1.2
	if _aware_actor is Player:
		# Traits and skills that make the player harder to see, as for the infected.
		rate *= (_aware_actor as Player).character.mod("visibility_mult")
	if _target_flashlight(_aware_actor):
		rate *= (_aware_actor as Player).light_detect_mult()
	if _in_darkness():
		rate *= 0.7
	return rate

func _target_stance(actor: Node3D) -> String:
	if actor is Player:
		var p := actor as Player
		if p.dpm != null and p.dpm.state.stance == DPMState.Stance.PRONE:
			return "prone"
		if p.crouching:
			return "crouched"
	elif actor is Scavenger and (actor as Scavenger).crouched:
		return "crouched"
	return "standing"

func _target_speed(actor: Node3D) -> float:
	if actor is CharacterBody3D:
		var v := (actor as CharacterBody3D).velocity
		return Vector2(v.x, v.z).length()
	return 0.0

func _target_flashlight(actor: Node3D) -> bool:
	return actor is Player and (actor as Player).flashlight_on()

func _in_darkness() -> bool:
	return raid_ref != null and String(raid_ref.conditions.get("time", "day")) == "dusk"

func _set_target(actor: Node3D) -> void:
	if actor == null or not raid_ref.are_hostile(self, actor):
		return
	if target != actor:
		target = actor
		_tactic = ScavBrain.Tactic.HOLD
		_tactic_name = ScavBrain.TACTIC_NAMES[_tactic]
		_rush_windup_t = 0.0
		_aim_t = _rng.randf_range(aim_delay.x, aim_delay.y)
		_burst_left = 0
		_spot_t = 0.0
		# A short, random reaction delay so a group does not move in unison.
		_think_t = _rng.randf_range(0.1, 0.4)
	state = S.COMBAT
	_reason = "engaging target"
	_last_known = actor.global_position
	_last_seen_t = 0.0
	knowledge.seen(actor, actor.global_position)
	if squad_id != "" and not actor.is_in_group("wildlife"):
		raid_ref.share_squad_target(squad_id, actor)

func _combat(dt: float) -> void:
	if not raid_ref.is_valid_combatant(target):
		target = null
		_tactic = ScavBrain.Tactic.HOLD
		_tactic_name = ScavBrain.TACTIC_NAMES[_tactic]
		_rush_windup_t = 0.0
		_end_cover()
		return
	suppressing = false
	# A local defensive burst cannot become a flank, hunt or radio call.
	if target.is_in_group("wildlife"):
		if not raid_ref.are_hostile(self, target) or not _sees_actor(target):
			target = null
			_burst_left = 0
			return
		var aim := raid_ref.actor_eye_pos(target)
		_face(aim)
		velocity.x = 0.0
		velocity.z = 0.0
		if weapon_stack and weapon_stack.id != Rocket.ITEM:
			if weapon_stack.rounds > 0:
				_fire_burst(dt, aim)
			else:
				_start_reload()
		return
	var sees := line_of_sight(eye_pos(), raid_ref.actor_eye_pos(target))
	_think_t -= dt
	if _think_t > 0.0:
		# Reaction delay: carry on in cover, otherwise hold still.
		if _cover != Cover.NONE:
			_cover_combat(dt, sees)
		else:
			velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
			velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
		return
	var previous := _tactic
	var decision := brain.think(_snapshot(sees), _rng, dt)
	_tactic = int(decision.get("tactic", ScavBrain.Tactic.HOLD))
	_tactic_name = ScavBrain.TACTIC_NAMES[_tactic]
	_tactic_reason = String(decision.get("reason", ""))
	if _tactic == ScavBrain.Tactic.RUSH and (hp < max_hp * 0.75 or _under_fire_t > 0.0):
		_tactic = ScavBrain.Tactic.HOLD
		_tactic_name = ScavBrain.TACTIC_NAMES[_tactic]
		_tactic_reason = "seeking cover under fire" if _under_fire_t > 0.0 else "seeking cover while wounded"
	if _tactic == ScavBrain.Tactic.RUSH and previous != ScavBrain.Tactic.RUSH:
		Sfx.play_at("scav_rush_bark", eye_pos(), -2.0, 45.0)
		_rush_windup_t = RUSH_WARNING_S
		_tactic_reason = "calling out before a push"
	elif _tactic != ScavBrain.Tactic.RUSH:
		_rush_windup_t = 0.0
	if previous == ScavBrain.Tactic.HIDE and _tactic != previous:
		set_crouched(false)
	if _tactic != ScavBrain.Tactic.SEARCH:
		_search_goal = Vector3.INF
		_search_t = 0.0
		_search_spots = 0
	# A held cover loop serves both holding and suppressing; any other tactic leaves it.
	if _cover != Cover.NONE:
		if _tactic == ScavBrain.Tactic.HOLD or _tactic == ScavBrain.Tactic.SUPPRESS:
			_cover_combat(dt, sees)
			return
		_end_cover()
	# A tactic other than Hold or Hide has no use for a running cover or hide search.
	if _tactic != ScavBrain.Tactic.HOLD:
		_cover_search = null
	if _tactic != ScavBrain.Tactic.HIDE:
		_hide_search = null
		_hide_spot = Vector3.INF
	match _tactic:
		ScavBrain.Tactic.SUPPRESS:
			_combat_suppress(dt, sees)
		ScavBrain.Tactic.FLANK:
			_combat_flank(dt, sees)
		ScavBrain.Tactic.RUSH:
			_combat_rush(dt, sees)
		ScavBrain.Tactic.HIDE:
			_combat_hide(dt, sees)
		ScavBrain.Tactic.RETREAT:
			_combat_retreat(dt, sees)
		ScavBrain.Tactic.SEARCH:
			_combat_search(dt, sees)
		_:
			_combat_hold(dt, sees)

## Hold: the cover loop, or the previous fire-from-the-open behaviour when none is held.
func _combat_hold(dt: float, sees: bool) -> void:
	_tactic = ScavBrain.Tactic.HOLD
	_tactic_name = ScavBrain.TACTIC_NAMES[_tactic]
	var wants_cover := seeks_cover or hp < max_hp * 0.75 or _under_fire_t > 0.0
	if _cover == Cover.NONE:
		if wants_cover:
			if _cover_search == null and _cover_t <= 0.0 and CoverFinder.can_start_search():
				_begin_cover_search()
			_poll_cover_search()
		else:
			_cover_search = null
	if _cover != Cover.NONE:
		_cover_combat(dt, sees)
		return
	# No cover held (search running, or none exists): the previous behaviour.
	if not sees:
		_burst_left = 0
		_move_to(knowledge.position, dt, move_speed)
		return
	var aim := raid_ref.actor_eye_pos(target)
	velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
	velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
	if wants_cover and _cover_goal != Vector3.INF and global_position.distance_to(_cover_goal) > 1.3:
		if not _move_to(_cover_goal, dt, move_speed * 1.1):
			return
	if weapon_stack.rounds <= 0:
		if reserve_rounds <= 0:
			_retreat_from_threat(dt)
			return
		_start_reload()
		return
	_fire_burst(dt, aim)

## Suppress: short bursts at the last known position, never rolling a hit.
func _combat_suppress(dt: float, _sees: bool) -> void:
	velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
	velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
	var aim := knowledge.position + Vector3.UP * 1.4
	_face(aim)
	# Never suppress with the last magazine; reload behind nothing in particular.
	if weapon_stack.rounds <= 1:
		_burst_left = 0
		if reserve_rounds > 0 and _reload_t <= 0.0:
			_start_reload()
		return
	# Do not fire into a wall right in front of the muzzle.
	if not _muzzle_clear(aim):
		_burst_left = 0
		return
	suppressing = true
	_fire_burst(dt, aim)

## Flank: path to a reachable point 60-120 degrees around the believed threat.
func _combat_flank(dt: float, sees: bool) -> void:
	if _flank_goal == Vector3.INF or _path_i >= _path.size():
		_flank_goal = _pick_flank_goal()
	if _flank_goal == Vector3.INF:
		_combat_hold(dt, sees)
		return
	if _move_to(_flank_goal, dt, move_speed):
		_flank_goal = Vector3.INF
	if sees and _reload_t <= 0.0 and weapon_stack.rounds > 0:
		var aim := raid_ref.actor_eye_pos(target)
		_face(aim)
		_fire_burst(dt, aim)
	else:
		_burst_left = 0

## Rush: close on the believed position and fire at short range when seeing.
func _combat_rush(dt: float, sees: bool) -> void:
	if _rush_windup_t > 0.0:
		_rush_windup_t = maxf(0.0, _rush_windup_t - dt)
		velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
		return
	var goal := knowledge.position
	if sees and target != null and is_instance_valid(target):
		goal = target.global_position
	_move_to(goal, dt, move_speed * 1.15)
	if sees and _reload_t <= 0.0 and weapon_stack.rounds > 0:
		var aim := raid_ref.actor_eye_pos(target)
		_face(aim)
		_fire_burst(dt, aim)
	else:
		_burst_left = 0

## Hide: crouch out of sight, face the approach, hold fire until the target is close or
## looks away, then open up.
func _combat_hide(dt: float, sees: bool) -> void:
	if _hide_spot == Vector3.INF and _hide_search == null and _cover_t <= 0.0 and CoverFinder.can_start_search():
		_begin_hide_search()
	if _hide_search != null:
		_poll_hide_search()
		velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
		return
	if _hide_spot == Vector3.INF:
		_combat_hold(dt, sees)
		return
	if global_position.distance_to(_hide_spot) > 1.0:
		_move_to(_hide_spot, dt, move_speed)
		return
	set_crouched(true)
	_face(knowledge.position + Vector3.UP)
	var dist := 99.0
	if target != null and is_instance_valid(target):
		dist = global_position.distance_to(target.global_position)
	var watched := _player_is_watching(target)
	if sees and (dist < 10.0 or not watched) and _reload_t <= 0.0 and weapon_stack.rounds > 0:
		# The target is close or looking away: stand and open up.
		set_crouched(false)
		var aim := raid_ref.actor_eye_pos(target)
		_face(aim)
		_fire_burst(dt, aim)
	else:
		_burst_left = 0

## Retreat: break line of sight and gain distance. Also the no-ammo fallback.
func _combat_retreat(dt: float, _sees: bool) -> void:
	if _cover != Cover.NONE:
		_end_cover()
	_hide_search = null
	_hide_spot = Vector3.INF
	set_crouched(false)
	_retreat_from_threat(dt)

## Search: go to the last known position, check a couple of nearby spots, then give up,
## drop the target and resume patrol. Never uses the live position of an unseen target.
func _combat_search(dt: float, _sees: bool) -> void:
	_search_t += dt
	if _search_t > SEARCH_GIVE_UP_S:
		_give_up_search()
		return
	if _search_goal == Vector3.INF:
		_search_goal = knowledge.position
		_search_spots = 0
	if _move_to(_search_goal, dt, move_speed):
		_search_spots += 1
		if _search_spots > 2:
			_give_up_search()
			return
		_search_goal = _nearby_search_point()
	# Fire only at a target that is actually visible.
	if _sees_target_now() and _reload_t <= 0.0 and weapon_stack.rounds > 0:
		var aim := raid_ref.actor_eye_pos(target)
		_face(aim)
		_fire_burst(dt, aim)
	else:
		_burst_left = 0

func _give_up_search() -> void:
	_search_goal = Vector3.INF
	_search_t = 0.0
	_search_spots = 0
	target = null
	awareness = 0.0
	_aware_actor = null
	_burst_left = 0
	_end_cover()
	knowledge.forget()
	_gave_up_at = raid_ref.elapsed
	_tactic = ScavBrain.Tactic.HOLD
	_tactic_name = ScavBrain.TACTIC_NAMES[_tactic]
	_think_t = 0.0
	state = S.PATROL if not patrol.is_empty() else S.IDLE
	_reason = "gave up the search"

## The snapshot the brain reads. `sees` is the line of sight to the target this frame.
func _snapshot(sees: bool) -> Dictionary:
	var health := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	var has_ammo := weapon_stack != null and weapon_stack.rounds > 0
	var can_reload := reserve_rounds > 0 and weapon_stack != null and weapon_stack.rounds < int(weapon_def.get("mag", 1))
	var dist := 99.0
	if target != null and is_instance_valid(target):
		# Unseen, the range is to where the scav believes the target is.
		dist = global_position.distance_to(target.global_position if sees else knowledge.position)
	# Ducking or hiding blocks sight on purpose; contact is only lost after a while.
	var contact_s := HIDE_PATIENCE_S if _tactic == ScavBrain.Tactic.HIDE else CONTACT_S
	# A busy player only counts when this scav can see them or heard them moments ago.
	var busy := false
	if target != null and is_instance_valid(target) and (sees or (knowledge.has_contact and knowledge.age < 3.0)):
		busy = _player_busy(target)
	var crouched_now := target != null and is_instance_valid(target) and _target_stance(target) == "crouched"
	var ducked := crouched_now and not _prev_target_crouched
	_prev_target_crouched = crouched_now
	var counts := _squad_counts()
	var witnessed: bool = sees and target is Player and target.helix.hands_busy() and dist<20
	if witnessed and kind!=Redline.FACTION:
		health *= .55 if _temperament==ScavBrain.Temperament.CAUTIOUS else .9
		busy = _temperament==ScavBrain.Temperament.AGGRESSIVE and has_ammo
	return {
		"temperament": _temperament,
		"health": health,
		"has_ammo": has_ammo,
		"can_reload": can_reload,
		"sees_target": sees or _last_seen_t < contact_s,
		"knowledge_age": knowledge.age,
		"distance": dist,
		"under_fire": _under_fire_t > 0.0,
		"target_busy": busy,
		"target_ducked": ducked,
		"allies_alive": int(counts.get("alive", 0)),
		"ally_moving": int(counts.get("moving", 0)) > 0,
		"ally_holding": int(counts.get("holding", 0)) > 0,
		"rushers": raid_ref._encounter_rushers(target, self) if raid_ref != null else 0,
		"squadmate_died": _squadmate_died(),
		"is_boss": kind == "collector",
		"recently_hit": _recently_hit_t > 0.0,
		"hit_exposed": _recently_hit_t > 0.0 and _cover == Cover.NONE,
		"seeks_cover": seeks_cover,
		"boss_directing": _boss_directing(),
	}

func _squad_counts() -> Dictionary:
	if raid_ref == null or squad_id == "":
		return {"alive": 0, "moving": 0, "holding": 0, "rushers": 0}
	return raid_ref.squad_counts(squad_id, self)

func _squadmate_died() -> bool:
	return raid_ref != null and raid_ref.squadmate_died_recently(squad_id, ScavBrain.MOURN_S)

## Whether a living Collector is in combat with this scav's squad, so his crew is being
## directed to flank. A small raid helper keeps the brain free of scene access.
func _boss_directing() -> bool:
	return raid_ref != null and raid_ref.boss_directing(squad_id)

## The player is reloading, using an item, has a screen open, is holding an interaction or
## carrying something bulky, like Infected.player_busy.
func _player_busy(p: Node3D) -> bool:
	if p is Player:
		var pl := p as Player
		return pl.weapons.state == "reloading" or pl.condition.using_item() or pl.ui_open or pl.hold_target != null or pl.carrying_bulky()
	return false

## Whether the player is looking roughly at this scav and can see it.
func _player_is_watching(p: Node3D) -> bool:
	if p is Player:
		var pl := p as Player
		var to_me := global_position + Vector3.UP * 1.0 - pl.eye_pos()
		if to_me.length() > 40.0:
			return false
		return pl.look_dir().dot(to_me.normalized()) > 0.86 and line_of_sight(pl.eye_pos(), global_position + Vector3.UP * 1.0)
	return false

func _sees_target_now() -> bool:
	return target != null and is_instance_valid(target) and line_of_sight(eye_pos(), raid_ref.actor_eye_pos(target))

## Whether a ray from the eye to `aim` is clear for the first metre or so.
func _muzzle_clear(aim: Vector3) -> bool:
	var from := eye_pos()
	var q := PhysicsRayQueryParameters3D.create(from, aim, 1 | (1 << 6))
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return true
	return from.distance_to(hit.position) > 1.2

## Points the facing at `aim`.
func _face(aim: Vector3) -> void:
	var delta := aim - eye_pos()
	var flat := Vector3(delta.x, 0, delta.z)
	if flat.length() > 0.01:
		_facing = atan2(-flat.x, -flat.z)

## A reachable navmesh point 60-120 degrees around the threat at a moderate range.
func _pick_flank_goal() -> Vector3:
	var threat := knowledge.position
	var to_me := global_position - threat
	to_me.y = 0.0
	if to_me.length() < 0.01:
		to_me = Vector3.FORWARD
	var base := to_me.normalized()
	var map := get_world_3d().navigation_map
	var from := raid_ref.routes.closest(map, global_position)
	var best := Vector3.INF
	var best_score := -INF
	for deg in [70.0, 90.0, 110.0]:
		for sign in [-1.0, 1.0]:
			var dir := base.rotated(Vector3.UP, deg_to_rad(deg) * sign)
			var raw := threat + dir * 12.0
			var p := raid_ref.routes.closest(map, raw)
			if p.distance_to(raw) > 2.0:
				continue
			var path := raid_ref.routes.path_on_mesh(map, from, p)
			if path.is_empty() or path[path.size() - 1].distance_to(p) > 1.0:
				continue
			var score := -absf(deg - 90.0) - from.distance_to(p) * 0.05
			if score > best_score:
				best_score = score
				best = p
	return best

## A navmesh point a few metres from the last known position, for a search to check.
func _nearby_search_point() -> Vector3:
	var map := get_world_3d().navigation_map
	var base := knowledge.position
	for _i in 4:
		var ang := _rng.randf_range(0.0, TAU)
		var raw := base + Vector3(cos(ang), 0, sin(ang)) * _rng.randf_range(3.0, 6.0)
		var p := raid_ref.routes.closest(map, raw)
		if p.distance_to(raw) < 2.0:
			return p
	return base

## Fires a burst at `aim`, honouring the aim delay, reload and burst pause.
func _fire_burst(dt: float, aim: Vector3) -> void:
	_aim_t = maxf(0.0, _aim_t - dt)
	if _aim_t > 0.0 or _reload_t > 0.0:
		_burst_left = 0
		return
	if weapon_stack.rounds <= 0:
		_burst_left = 0
		return
	if _burst_left <= 0:
		if _burst_pause > 0.0:
			return
		_burst_left = 1 if weapon_def.get("mode", "semi") == "semi" else int(weapon_def.get("burst", burst_rounds))
	if _shot_t <= 0.0:
		_fire(aim)
		_burst_left -= 1
		_shot_t = 60.0 / maxf(float(weapon_def.get("rpm", 400)), 1.0)
		if _burst_left <= 0:
			_burst_pause = _rng.randf_range(burst_pause.x, burst_pause.y)

## Starts an incremental hide search, kept separate from the cover loop's own search.
func _begin_hide_search() -> void:
	var threat_eye := knowledge.position + Vector3.UP * 1.5 * body_scale
	_hide_search = CoverFinder.start(get_world_3d(), global_position, threat_eye, body_scale, [get_rid()], _cover_reserved, _rng, raid_ref.routes)

## Advances the hide search and takes its spot when it finishes.
func _poll_hide_search() -> void:
	if _hide_search == null:
		return
	_hide_search.tick()
	if not _hide_search.done:
		return
	var best: Dictionary = _hide_search.best
	_hide_search = null
	if best.is_empty():
		_cover_t = COVER_RETRY_S
		return
	_hide_spot = best.get("pos", Vector3.INF)

## Starts an incremental cover search around this scav, aimed at the threat's last known eye.
func _begin_cover_search() -> void:
	var threat_eye := knowledge.position + Vector3.UP * 1.5 * body_scale
	_cover_search = CoverFinder.start(get_world_3d(), global_position, threat_eye, body_scale, [get_rid()], _cover_reserved, _rng, raid_ref.routes)

## Advances the running search; on completion it takes the best spot or schedules a retry.
func _poll_cover_search() -> void:
	if _cover_search == null:
		return
	_cover_search.tick()
	if not _cover_search.done:
		return
	var best: Dictionary = _cover_search.best
	_cover_search = null
	if best.is_empty():
		_cover_t = COVER_RETRY_S
		_reason = "no cover found"
		return
	_cover_spot = best.get("pos", Vector3.INF)
	_cover_kind = best.get("kind", CoverFinder.Kind.NONE)
	_cover_peek = best.get("peek", Vector3.INF)
	_cover_goal = _cover_spot
	_cover_peeks = 0
	_cover_peeks_limit = _rng.randi_range(COVER_PEEKS_MIN, COVER_PEEKS_MAX)
	_peek_unseen_t = 0.0
	_cover = Cover.MOVE
	_reason = "moving to cover"

## Whether another living scav, or a spot this one has already used, has claimed `pos`.
func _cover_reserved(pos: Vector3) -> bool:
	if raid_ref != null and raid_ref.squad_cover_taken(squad_id, pos, self):
		return true
	for a in _cover_avoid:
		if (a as Vector3).distance_to(pos) < 1.5:
			return true
	return false

## The cover loop. Threat positions come from knowledge; not seeing the target while hidden is
## normal, so the loop only gives up after a peek that has stayed unseen for several seconds.
func _cover_combat(dt: float, sees: bool) -> void:
	_cover_phase_t -= dt
	if sees:
		_peek_unseen_t = 0.0
	match _cover:
		Cover.MOVE:
			_reason = "moving to cover"
			if _move_to(_cover_spot, dt, move_speed * 1.1):
				_cover = Cover.DUCK
				_cover_phase_t = _rng.randf_range(0.3, 0.6)
				if _cover_kind == CoverFinder.Kind.LOW:
					set_crouched(true)
					_reason = "ducking behind cover"
				else:
					set_crouched(false)
					_reason = "holding tall cover"
		Cover.DUCK:
			velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
			velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
			if _cover_kind == CoverFinder.Kind.TALL and global_position.distance_to(_cover_spot) > 1.0:
				_move_to(_cover_spot, dt, move_speed)
				_reason = "back behind cover"
			else:
				_reason = "crouched behind cover" if _cover_kind == CoverFinder.Kind.LOW else "behind tall cover"
				if weapon_stack.rounds <= 0 and reserve_rounds > 0 and _reload_t <= 0.0:
					_start_reload()
				if _cover_flanked():
					_relocate_cover()
					return
				if _cover_phase_t <= 0.0 and _reload_t <= 0.0:
					_cover = Cover.PEEK
					if _cover_kind == CoverFinder.Kind.LOW:
						set_crouched(false)
						_reason = "standing to fire"
					else:
						_reason = "stepping out to fire"
					_cover_phase_t = _rng.randf_range(0.35, 0.8)
		Cover.PEEK:
			if _cover_kind == CoverFinder.Kind.TALL:
				_move_to(_cover_peek, dt, move_speed)
				_reason = "stepping out to fire"
			else:
				velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
				velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
				_reason = "standing to fire"
			_peek_unseen_t = 0.0 if sees else _peek_unseen_t + dt
			if _cover_phase_t <= 0.0:
				_cover = Cover.FIRE
				_burst_left = 0
				_burst_pause = 0.0
				_shot_t = 0.0
		Cover.FIRE:
			var aim := raid_ref.actor_eye_pos(target) if sees else knowledge.position + Vector3.UP * 1.4
			var delta := aim - eye_pos()
			var flat := Vector3(delta.x, 0, delta.z)
			if flat.length() > 0.01:
				_facing = atan2(-flat.x, -flat.z)
			velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
			velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
			_peek_unseen_t = 0.0 if sees else _peek_unseen_t + dt
			_fire_cover(dt, aim)
			if _burst_left <= 0 and _shot_t <= 0.0:
				_cover_peeks += 1
				_cover = Cover.DUCK
				_cover_phase_t = _rng.randf_range(0.6, 1.3)
				if _cover_kind == CoverFinder.Kind.LOW:
					set_crouched(true)
					_reason = "ducking after firing"
				else:
					set_crouched(false)
					_reason = "back behind cover"
				if _cover_peeks >= _cover_peeks_limit:
					_relocate_cover()
					return
	if _cover != Cover.NONE and _cover_hit_flag:
		_cover_hit_flag = false
		_relocate_cover()
		return
	if _cover != Cover.NONE and _peek_unseen_t > COVER_GIVE_UP_S:
		_end_cover()
		_cover_t = COVER_RETRY_S
		_burst_left = 0
		_move_to(knowledge.position, dt, move_speed)

## Fires a burst from the peek position, aiming at what the scav believes.
func _fire_cover(dt: float, aim: Vector3) -> void:
	_aim_t = maxf(0.0, _aim_t - dt)
	if _aim_t > 0.0 or _reload_t > 0.0:
		_burst_left = 0
		return
	if weapon_stack.rounds <= 0:
		_burst_left = 0
		return
	if _burst_left <= 0:
		if _burst_pause > 0.0:
			return
		_burst_left = 1 if weapon_def.get("mode", "semi") == "semi" else int(weapon_def.get("burst", burst_rounds))
	if _shot_t <= 0.0:
		_fire(aim)
		_burst_left -= 1
		_shot_t = 60.0 / maxf(float(weapon_def.get("rpm", 400)), 1.0)
		if _burst_left <= 0:
			_burst_pause = _rng.randf_range(burst_pause.x, burst_pause.y)

## Whether the threat's last known position can now see the spot the scav is hiding at.
func _cover_flanked() -> bool:
	if _cover_spot == Vector3.INF:
		return false
	var threat_eye := knowledge.position + Vector3.UP * 1.5 * body_scale
	var low := _cover_spot + Vector3.UP * 0.6 * body_scale
	return line_of_sight(threat_eye, low)

## Gives up the current spot and searches again, avoiding it.
func _relocate_cover() -> void:
	if _cover_spot != Vector3.INF:
		_cover_avoid.append(_cover_spot)
	_cover = Cover.NONE
	_cover_search = null
	_cover_spot = Vector3.INF
	_cover_peek = Vector3.INF
	_cover_kind = CoverFinder.Kind.NONE
	_cover_peeks = 0
	_peek_unseen_t = 0.0
	_cover_goal = Vector3.INF
	_cover_t = _rng.randf_range(1.0, 2.0)
	set_crouched(false)
	_reason = "repositioning"

## Ends the cover loop and stands up, for when combat ends or the target is lost.
func _end_cover() -> void:
	_cover = Cover.NONE
	_cover_search = null
	_cover_spot = Vector3.INF
	_cover_peek = Vector3.INF
	_cover_kind = CoverFinder.Kind.NONE
	_cover_peeks = 0
	_peek_unseen_t = 0.0
	_cover_goal = Vector3.INF
	_cover_avoid.clear()
	set_crouched(false)

## No ammunition left: move to a point away from the threat, out of its sight if the
## navmesh has one, rather than standing in the open.
func _retreat_from_threat(dt: float) -> void:
	_reason = "no ammo, falling back"
	var threat := knowledge.position + Vector3.UP
	var away := global_position - threat
	away.y = 0.0
	if away.length() < 0.01:
		away = Vector3(-sin(_facing), 0, -cos(_facing))
	away = away.normalized()
	var map := get_world_3d().navigation_map
	var goal := Vector3.ZERO
	var found := false
	for dist in [6.0, 10.0, 14.0]:
		var point := raid_ref.routes.closest(map, global_position + away * dist)
		if point.distance_to(global_position) < 2.0:
			continue
		if line_of_sight(point + Vector3.UP * 1.55 * body_scale, threat):
			continue
		goal = point
		found = true
		break
	if not found:
		goal = raid_ref.routes.closest(map, global_position + away * 10.0)
	_move_to(goal, dt, move_speed * 1.1)

func _squad_rank() -> int:
	return raid_ref.squad_rank(self) if squad_id != "" else 0

## The pilot can be hidden inside the cabin. Check the aircraft itself,
## independently of the infantry brain's current target.
func _engage_aircraft(dt: float) -> bool:
	if kind != Redline.FACTION or weapon_stack == null or weapon_stack.id != Rocket.ITEM:
		_air_lock.clear()
		return false
	var origin := eye_pos()
	var craft: Aircraft
	var nearest := INF
	for member: Player in raid_ref.field_squad():
		var candidate := member.aircraft
		if member.down or not Rocket.live(candidate) or candidate.pilot() != member:
			continue
		if not raid_ref.are_hostile(self, member):
			continue
		var distance := origin.distance_to(Rocket.aim_point(candidate))
		if distance < 12.0 or not _air_lock.visible_from(self, origin, candidate):
			continue
		if candidate == _air_lock.candidate:
			craft = candidate
			break
		if distance < nearest:
			craft = candidate
			nearest = distance
	if craft == null:
		_air_lock.clear()
		return false
	_face(Rocket.aim_point(craft))
	if weapon_stack.rounds == 0 or _reload_t > 0.0:
		_air_lock.clear()
		if _reload_t <= 0.0:
			_start_reload()
		return _reload_t > 0.0
	_air_lock.track(craft, dt)
	if _air_lock.locked() != null and _shot_t <= 0.0:
		_launch_rocket(origin.direction_to(Rocket.aim_point(craft)), craft)
		_shot_t = 60.0 / float(weapon_def.rpm)
		_air_lock.clear()
	return true

func _launch_rocket(direction: Vector3, craft: Aircraft = null) -> void:
	weapon_stack.rounds -= 1
	if _model != null:
		_model.recoil()
	Rocket.spawn(raid_ref, self, eye_pos(), direction, craft)
	Sfx.play_at("shot_rifle", eye_pos(), 0.0, 80.0)
	Stimuli.emit(global_position, float(weapon_def.noise), "gunshot", self)

func _fire(_aim: Vector3) -> void:
	if weapon_stack == null or weapon_stack.rounds <= 0:
		return
	if weapon_stack.id == Rocket.ITEM:
		if eye_pos().distance_to(_aim) > 12.0:
			_launch_rocket(eye_pos().direction_to(_aim))
		return
	if _model != null:
		_model.recoil()
	weapon_stack.rounds -= 1
	var ammo := ItemDB.ammo(weapon_stack.ammo_type)
	var from := eye_pos()
	var speed := float(ammo.get("velocity", 400.0))
	var chance := ScavAim.chance(base_hit_chance, hit_chance_floor, hit_chance_ceil, _aim_ctx())
	_last_chance = chance
	var hit := not suppressing and _rng.randf() < chance
	var boxes := _target_hitboxes()
	var dir: Vector3
	if boxes.is_empty():
		var fallback := _aim
		if target != null and is_instance_valid(target):
			fallback = raid_ref.actor_eye_pos(target) - Vector3.UP * 0.2
		dir = ScavAim.aim_at(from, fallback, _target_velocity(), speed)
	else:
		dir = ScavAim.direction(from, boxes, _visible_hitboxes(from, boxes), head_share, speed, _target_velocity(), hit, _rng)
	if raid_ref.ballistics:
		raid_ref.ballistics.fire(from, dir, ammo, weapon_stack.id, self, from, true)
	var sound := String(weapon_def.get("sound", weapon_def.get("model", "rifle")))
	if sound == "ar15":
		sound = "carbine"
	var shot := Sfx.play_at("shot_" + sound, from, float(weapon_def.get("suppressed_db",0.0)), 80.0)
	if shot and weapon_def.has("suppressed_pitch"):
		shot.pitch_scale *= float(weapon_def.suppressed_pitch)
	Stimuli.emit(global_position, float(weapon_def.get("noise", 70.0)), "gunshot", self)

## The target's ballistic boxes, whichever actor kind it is.
func _target_hitboxes() -> Array:
	if target == null or not is_instance_valid(target):
		return []
	if target is Player:
		return (target as Player)._ballistic_hitboxes
	if target is Infected:
		return (target as Infected).hitboxes
	if target is Scavenger:
		return (target as Scavenger)._hitboxes
	if is_instance_valid(target) and target.is_in_group("wildlife"):
		return target.hitboxes
	return []

## The subset of the target's boxes with a clear line from the shooter's eye.
func _visible_hitboxes(from: Vector3, boxes: Array) -> Array:
	var out: Array = []
	var space := get_world_3d().direct_space_state
	for hb in boxes:
		var q := PhysicsRayQueryParameters3D.create(from, (hb as Hitbox).global_position, 1 | (1 << 6))
		q.exclude = [get_rid()]
		if space.intersect_ray(q).is_empty():
			out.append(hb)
	return out

func _target_velocity() -> Vector3:
	if target != null and is_instance_valid(target) and target is CharacterBody3D:
		return (target as CharacterBody3D).velocity
	return Vector3.ZERO

## The context the hit-chance table reads.
func _aim_ctx() -> Dictionary:
	var d := 15.0
	var walking := false
	var sprinting := false
	var crouched := false
	var prone := false
	if target != null and is_instance_valid(target):
		d = global_position.distance_to(target.global_position)
		var tv := _target_velocity()
		var hv := Vector2(tv.x, tv.z).length()
		sprinting = hv > 4.0
		walking = hv > 0.3 and not sprinting
		if target is Player:
			var p := target as Player
			# The player says so itself: injuries and load can slow a sprint below the speed test.
			sprinting = p.sprinting and hv > 0.3
			walking = hv > 0.3 and not sprinting
			crouched = p.crouching
			prone = p.dpm != null and p.dpm.state.stance == DPMState.Stance.PRONE
		elif target is Scavenger:
			crouched = (target as Scavenger).crouched
	var shooter_v := Vector2(velocity.x, velocity.z).length()
	return {
		"distance": d,
		"target_walking": walking,
		"target_sprinting": sprinting,
		"target_crouched": crouched,
		"target_prone": prone,
		"shooter_moving": shooter_v > 0.3,
		"shooter_recently_hit": _recently_hit_t > 0.0,
		"suppressed": suppressing,
		"just_spotted": _spot_t < 1.0,
	}

func _start_reload() -> void:
	if _reload_t > 0.0 or reserve_rounds <= 0 or weapon_stack.rounds >= int(weapon_def.get("mag", 1)):
		return
	state = S.RELOAD
	_reason = "reloading"
	_burst_left = 0
	_reload_t = float(weapon_def.get("reload_empty", weapon_def.get("reload", 2.0)))
	_reload_duration = maxf(_reload_t, 0.01)

func _update_model_animation(dt: float) -> void:
	if _model == null:
		return
	var aim_direction := Vector3.ZERO
	if is_instance_valid(_air_lock.candidate):
		aim_direction = to_local(Rocket.aim_point(_air_lock.candidate))
	elif suppressing:
		aim_direction = to_local(knowledge.position + Vector3.UP * 1.4)
	elif target != null and is_instance_valid(target) and _sees_actor(target):
		aim_direction = to_local(raid_ref.actor_eye_pos(target))
	var reload_progress := 1.0 - _reload_t / _reload_duration if _reload_t > 0.0 else -1.0
	_model.focus = to_local(_last_known+Vector3.UP*1.4)-Vector3.UP*1.4 if _last_seen_t<2 and aim_direction.is_zero_approx() else Vector3.ZERO
	_model.animate(dt, Vector2(velocity.x, velocity.z).length(), aim_direction, reload_progress)

func _finish_reload() -> void:
	var needed := int(weapon_def.get("mag", 1)) - weapon_stack.rounds
	var moved := mini(needed, reserve_rounds)
	weapon_stack.rounds += moved
	reserve_rounds -= moved
	state = S.COMBAT if target != null else S.IDLE

func _patrol(dt: float) -> void:
	if patrol.is_empty():
		state = S.IDLE
		return
	if _move_to(patrol[patrol_i], dt, move_speed * 0.65):
		patrol_i = (patrol_i + 1) % patrol.size()
		state = S.PATROL

func _move_to(goal: Vector3, dt: float, speed: float, tolerance := 0.9) -> bool:
	goal = limit_goal(goal)
	speed *= lerpf(1.0, CROUCH_SPEED, _crouch_blend)
	if Vector2(goal.x - global_position.x, goal.z - global_position.z).length() <= tolerance:
		velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
		return true
	if _door_pause > 0.0:
		_door_pause -= dt
		velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
		return false
	_repath_t -= dt
	if _path_goal.distance_to(goal) > 1.0 or _repath_t <= 0.0 or _path_i >= _path.size():
		var map := get_world_3d().navigation_map
		_path = raid_ref.routes.path(map, global_position, goal)
		_path_i = 1 if _path.size() > 1 else 0
		_path_goal = goal
		_repath_t = 0.6
	while _path_i < _path.size() and global_position.distance_to(_path[_path_i]) < minf(0.65, tolerance):
		_path_i += 1
	if _path_i >= _path.size():
		# Path ran out short of the goal: stop instead of sliding on the old velocity.
		velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
		return false
	var direction := _path[_path_i] - global_position
	direction.y = 0.0
	if direction.length() > 0.01:
		direction = direction.normalized()
		velocity.x = lerpf(velocity.x, direction.x * speed, clampf(dt * 8.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, direction.z * speed, clampf(dt * 8.0, 0.0, 1.0))
		_facing = atan2(-direction.x, -direction.z)
	_handle_doors(dt)
	# Stuck detection: if barely moving while trying to, repath and nudge.
	if Vector2(velocity.x, velocity.z).length() < speed * 0.25 and speed > 0.5:
		_stuck_t += dt
		if _stuck_t > 1.2:
			_stuck_t = 0.0
			_repath_t = 0.0
			velocity += Vector3(_rng.randf_range(-1.0, 1.0), 0, _rng.randf_range(-1.0, 1.0)) * 2.0
	else:
		_stuck_t = 0.0
	return false

## Opens an unlocked closed door in front of the scav, like the infected do.
func _handle_doors(dt: float) -> void:
	_door_t -= dt
	if _door_t > 0.0:
		return
	_door_t = 0.25
	var from := global_position + Vector3.UP * 1.0
	var forward := Vector3(-sin(_facing), 0, -cos(_facing))
	var q := PhysicsRayQueryParameters3D.create(from, from + forward * (0.32 * body_scale + 0.9), 1 << 6)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var door = hit.collider.get_meta("interactable") if hit.collider.has_meta("interactable") else null
	if door is Door and not door.is_open and not door.locked:
		_door_pause = 0.7
		if _model and door.panel:
			var side := signf(door.panel.to_local(global_position).z)
			var handle := Transform3D(Basis.IDENTITY,Vector3(door.width-.1,1,side*.045))
			_model.interaction.reserve(_model,door.panel,handle,"open",.53)
		door.force_open(global_position)

func _pose_hit(info: DamageInfo, damage: float) -> void:
	if _model and damage>0:
		_model.expression.hit(global_basis.inverse()*info.direction,damage)
		_model.expression.wound = clampf(1-hp/max_hp,0,1)

func apply_hit(info: DamageInfo, hb: Hitbox) -> Dictionary:
	if state != S.DEAD and info.amount > 0:
		raid_ref.provoke_redline(info.source, self)
	if state == S.DEAD or not raid_ref.are_hostile(self, info.source):
		return {"killed": false}
	var damage: float = info.amount * hb.multiplier
	damage = Helmet.absorb(helmet_stack, info, damage)
	hp -= damage
	_pose_hit(info,damage)
	_recently_hit_t = 1.5
	_under_fire_t = UNDER_FIRE_S
	_cover_hit_flag = true
	_react_to_attacker(info)
	if hp <= 0.0:
		die(info)
		return {"killed": true}
	return {"killed": false}

func apply_damage(info: DamageInfo) -> void:
	if state == S.DEAD:
		return
	if info.amount > 0:
		raid_ref.provoke_redline(info.source, self)
	hp -= info.amount
	_pose_hit(info,info.amount)
	if raid_ref.are_hostile(self, info.source):
		_under_fire_t = UNDER_FIRE_S
		_cover_hit_flag = true
		_react_to_attacker(info)
	if hp <= 0.0:
		die(info)

## A hit from a visible attacker is a target; otherwise it is only a rough direction to
## search, and the scav looks for cover.
func _react_to_attacker(info: DamageInfo) -> void:
	var attacker := info.source as Node3D
	if is_instance_valid(attacker) and attacker.is_in_group("wildlife") and is_instance_valid(target):
		return
	if attacker != null and is_instance_valid(attacker) and _sees_actor(attacker):
		_set_target(attacker)
		return
	var dir := -info.direction
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3(-sin(_facing), 0, -cos(_facing))
	knowledge.shot_from(global_position, dir.normalized(), _rng)
	_investigate = knowledge.position
	_reason = "under fire"
	if target == null:
		state = S.INVESTIGATE

func _sees_actor(actor: Node3D) -> bool:
	var delta := actor.global_position - global_position
	var distance := delta.length()
	if distance > vision:
		return false
	var forward := Vector3(-sin(_facing), 0, -cos(_facing))
	var flat := Vector3(delta.x, 0, delta.z).normalized()
	if distance > 3.0 and rad_to_deg(forward.angle_to(flat)) > view_deg:
		return false
	return line_of_sight(eye_pos(), raid_ref.actor_eye_pos(actor))

const Fall := preload("res://scripts/human/fall.gd")

func die(info: DamageInfo) -> void:
	if state == S.DEAD:
		return
	if thermal_signature != null:
		thermal_signature.mark_dead(ThermalSignature.now(), _thermal_air_c())
	var fall_motion := _model!=null and kind!="overseer" and Fall.permitted(_model)
	var momentum := velocity
	state = S.DEAD
	hp = 0.0
	velocity = Vector3.ZERO
	if _debug_label:
		_debug_label.visible = false
	set_physics_process(false)
	collision_layer = 0
	for hb in _hitboxes:
		hb.queue_free()
	_hitboxes.clear()
	# Stand the pose back up before the body is laid down.
	crouched = false
	_crouch_blend = 0.0
	_cover = Cover.NONE
	_cover_search = null
	if _model and not fall_motion:
		_model.set_crouch(0.0)
		_model.relax()
	raid_ref.on_scavenger_killed(self, info)
	_become_corpse(fall_motion,momentum,info.direction)

## Lays the body down and makes it a container: the gear is only had by searching it.
func _become_corpse(physical := false, momentum := Vector3.ZERO, impulse := Vector3.ZERO) -> void:
	# On its back, unless something is in the way behind; then face down.
	var behind := global_basis.z
	var low := global_position + Vector3.UP * 0.4
	var fall := 1.0 if line_of_sight(low, low + behind * BODY_LENGTH) else -1.0
	for child in get_children():
		if child == _held_weapon:
			child.queue_free()
		elif child is Node3D and not child is CollisionShape3D:
			var lain := child as Node3D
			var rest := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * fall), Vector3(0, BODY_LIFT, 0)) * lain.transform
			if physical and child==_model:
				Fall.new().begin(_model,rest,momentum,behind*fall*1.4+impulse.limit_length(.5))
			else:
				lain.transform = rest

	corpse = LootContainer.new()
	corpse.name = "Corpse"
	corpse.label = corpse_label
	corpse.search_time = corpse_search_s
	corpse.grid = InvGrid.new(corpse_grid_size.x, corpse_grid_size.y)
	corpse.grid.allow_bulky = true
	add_child(corpse)
	corpse.position = Vector3(0, 0, BODY_LENGTH * 0.5 * fall)
	Interactables.add_trigger_box(corpse, Vector3(0.9, 0.6, BODY_LENGTH), Vector3(0, 0.3, 0))
	_stow_gear()
	_stow_helmet()
	if weapon_stack == null:
		return
	weapon_stack.found_in_raid = true
	_stow(weapon_stack)
	if reserve_rounds > 0 and ItemDB.has(weapon_stack.ammo_type):
		var stack_max := int(ItemDB.get_def(weapon_stack.ammo_type).get("stack", 60))
		var left := reserve_rounds if kind == Redline.FACTION else mini(reserve_rounds, stack_max)
		while left > 0:
			var ammo_stack := ItemStack.create(weapon_stack.ammo_type, mini(left, stack_max))
			left -= ammo_stack.count
			ammo_stack.found_in_raid = true
			_stow(ammo_stack)
	_extra_loot()

## What a body holds besides its weapon and ammunition. Bosses add their own.
func _extra_loot() -> void:
	pass

## Puts the worn gear on the body, backpack first, and hides each worn model once it
## leaves the corpse grid.
func _stow_gear() -> void:
	if gear_stacks.is_empty():
		return
	for stack in gear_stacks:
		if ItemDB.category(stack.id) == "backpack":
			stack.found_in_raid = true
			_stow(stack)
	for stack in gear_stacks:
		if ItemDB.category(stack.id) != "backpack":
			stack.found_in_raid = true
			_stow(stack)
	corpse.grid.changed.connect(_show_gear)
	_show_gear()

func _show_gear() -> void:
	var held := corpse.grid.stacks()
	for stack in gear_stacks:
		var node: Node3D = _gear_models.get(stack)
		if node != null:
			node.visible = held.has(stack)

## Puts the helmet on the body, and hides the worn model once it leaves the corpse grid.
func _stow_helmet() -> void:
	if helmet_stack == null:
		return
	helmet_stack.found_in_raid = true
	_stow(helmet_stack)
	corpse.grid.changed.connect(_show_helmet)
	_show_helmet()

func _show_helmet() -> void:
	if _helmet_model != null:
		_helmet_model.visible = corpse.grid.stacks().has(helmet_stack)

## Puts a stack on the body, or on the ground beside it if it somehow won't fit.
func _stow(stack: ItemStack) -> void:
	if not corpse.grid.add_auto(stack):
		raid_ref.spawn_loose_item(stack, corpse.global_position + Vector3.UP * 0.3)


## Air around this scavenger, for its corpse to cool toward.
func _thermal_air_c() -> float:
	if Game.raid != null and Game.raid.get("thermal") != null:
		var s := ThermalSample.new()
		(Game.raid.thermal as ThermalWorld).sample(global_position + Vector3.UP, s)
		return s.effective_c()
	return 20.0

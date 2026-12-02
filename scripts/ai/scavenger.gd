class_name Scavenger
extends CharacterBody3D
## Armed human hostile. Wears one of the eight ScavModel looks, in a static weapon-holding pose.
## A scav may also be wearing rolled, lootable gear - a rig, body armour or a backpack -
## which comes off onto its body when it dies.

enum S { IDLE, PATROL, INVESTIGATE, COMBAT, RELOAD, DEAD }

const VISION := 42.0
const HEIGHT := 1.75
const SPEED := 3.1
const COVER_RANGE := 10.0
## The body once it is down, and what searching it takes and holds.
const BODY_LENGTH := 1.8
const BODY_LIFT := 0.14
const CORPSE_SEARCH_S := 3.0
const CORPSE_GRID := Vector2i(8, 7)

var kind := "scavenger"
## Tunables a boss overrides in its own _init (see CollectorBoss). The defaults are the ordinary scav.
var max_hp := 100.0
var vision := VISION
var view_deg := 65.0
var move_speed := SPEED
## Everything standing on the ground scales with this: the capsule, the hitboxes, the eye.
var body_scale := 1.0
var sense_interval := 0.2
## Shots spread by spread_hip times this, in degrees. Lower is a better shot.
var aim_spread_mult := 1.5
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
var weapon_stack: ItemStack
var weapon_def: Dictionary = {}
var reserve_rounds := 0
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
var _last_seen_t := 999.0
var _last_known := Vector3.ZERO
var _investigate := Vector3.ZERO
var _facing := 0.0
var _cover_goal := Vector3.INF
var _cover_t := 0.0
var _path: PackedVector3Array = PackedVector3Array()
var _path_i := 0
var _path_goal := Vector3.INF
var _repath_t := 0.0
var _hitboxes: Array[Hitbox] = []
var _model: ScavModel
var _look := ""
var _held_weapon: Node3D
## Set on death.
var corpse: LootContainer

func _init() -> void:
	collision_layer = 1 << 2
	collision_mask = 1 | (1 << 1) | (1 << 6)
	floor_max_angle = deg_to_rad(46)
	floor_snap_length = 0.4

func setup(raid: Raid, spawn: Dictionary, weapon_id: String, seed: int) -> void:
	raid_ref = raid
	squad_id = String(spawn.get("squad_id", ""))
	patrol = spawn.get("patrol", []).duplicate()
	_rng.seed = seed
	# Taken from the seed itself, so choosing a look never shifts a weapon or aim roll.
	_look = ScavModel.kind_for(seed)
	if kind == "scavenger":
		var helmet_id := Helmet.roll(seed, _look)
		if not helmet_id.is_empty():
			helmet_stack = ItemStack.create(helmet_id)
		for id in ScavGear.roll(seed, _look):
			gear_stacks.append(ScavGear.make(seed, id))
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
	rotation.y = _rng.randf_range(0.0, TAU)

func _ready() -> void:
	add_to_group("scavenger")
	_facing = rotation.y
	var body := CapsuleShape3D.new()
	body.radius = 0.32 * body_scale
	body.height = HEIGHT * body_scale
	var collider := CollisionShape3D.new()
	collider.shape = body
	collider.position.y = HEIGHT * body_scale * 0.5
	add_child(collider)
	_model = ScavModel.create(_look if _look != "" else ScavModel.KINDS[0])
	if _model:
		add_child(_model)
		var weapon := WeaponModels.build_stack(weapon_stack)
		add_child(weapon)
		_model.hold(weapon)
		_held_weapon = weapon
		if helmet_stack != null:
			_helmet_model = ItemModels.worn_helmet(helmet_stack.id)
			_model.wear(_helmet_model)
		for stack in gear_stacks:
			var gear_node := ItemModels.worn_gear(stack.id)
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
	_hitboxes.append(hb)

func eye_pos() -> Vector3:
	return global_position + Vector3.UP * 1.55 * body_scale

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
	_investigate = pos
	if source != null and raid_ref.are_hostile(self, source) and distance < 45.0:
		_set_target(source as Node3D)
	elif target == null:
		state = S.INVESTIGATE

func _physics_process(dt: float) -> void:
	if state == S.DEAD:
		return
	_sense_t -= dt
	_shot_t -= dt
	_burst_pause = maxf(0.0, _burst_pause - dt)
	_cover_t -= dt
	if _sense_t <= 0.0:
		_sense_t = sense_interval
		_perceive()
	if _reload_t > 0.0:
		_reload_t -= dt
		if _reload_t <= 0.0:
			_finish_reload()
	if target != null and is_instance_valid(target):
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

func _perceive() -> void:
	if target != null and (not is_instance_valid(target) or not raid_ref.is_valid_combatant(target) or not raid_ref.are_hostile(self, target)):
		target = null
		_last_seen_t = 999.0
	if target == null and squad_id != "":
		var shared := raid_ref.squad_target(squad_id)
		if raid_ref.is_valid_combatant(shared) and raid_ref.are_hostile(self, shared):
			_set_target(shared)
	var closest: Node3D
	var best := vision
	for candidate in raid_ref.hostile_targets_for(self):
		if not raid_ref.is_valid_combatant(candidate):
			continue
		var delta := candidate.global_position - global_position
		var distance := delta.length()
		if distance >= best:
			continue
		var forward := Vector3(-sin(_facing), 0, -cos(_facing))
		var flat := Vector3(delta.x, 0, delta.z).normalized()
		if distance > 3.0 and rad_to_deg(forward.angle_to(flat)) > view_deg:
			continue
		if line_of_sight(eye_pos(), raid_ref.actor_eye_pos(candidate)):
			closest = candidate
			best = distance
	if closest != null:
		_last_seen_t = 0.0
		_last_known = closest.global_position
		_set_target(closest)
	elif target != null:
		_last_seen_t += sense_interval
		if _last_seen_t > lose_target_s:
			target = null
			state = S.INVESTIGATE
			_investigate = _last_known
			_burst_left = 0

func _set_target(actor: Node3D) -> void:
	if actor == null or not raid_ref.are_hostile(self, actor):
		return
	if target != actor:
		target = actor
		_aim_t = _rng.randf_range(aim_delay.x, aim_delay.y)
		_burst_left = 0
	state = S.COMBAT
	_last_known = actor.global_position
	_last_seen_t = 0.0
	if squad_id != "":
		raid_ref.share_squad_target(squad_id, actor)

func _combat(dt: float) -> void:
	if not raid_ref.is_valid_combatant(target):
		target = null
		return
	var aim := raid_ref.actor_eye_pos(target)
	var delta := aim - eye_pos()
	var flat := Vector3(delta.x, 0, delta.z)
	if flat.length() > 0.01:
		_facing = atan2(-flat.x, -flat.z)
	var sees := line_of_sight(eye_pos(), aim)
	if not sees:
		_burst_left = 0
		_move_to(_last_known if _last_seen_t > 0.2 else target.global_position, dt, move_speed)
		return
	velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
	velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
	_aim_t = maxf(0.0, _aim_t - dt)
	if _cover_t <= 0.0 and (seeks_cover or hp < max_hp * 0.75 or _squad_rank() > 0):
		_choose_cover()
		_cover_t = 2.5
	if (seeks_cover or _squad_rank() > 0) and _cover_goal != Vector3.INF and global_position.distance_to(_cover_goal) > 1.3:
		if not _move_to(_cover_goal, dt, move_speed * 1.1):
			return
	if _aim_t > 0.0 or _reload_t > 0.0:
		_burst_left = 0
		return
	if weapon_stack.rounds <= 0:
		_start_reload()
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

func _choose_cover() -> void:
	var rank := _squad_rank()
	var around := target.global_position
	var preferred := Vector2(global_position.x - around.x, global_position.z - around.z).angle()
	var candidates: Array[Vector3] = []
	for i in 12:
		var angle := preferred + TAU * (float(i + rank * 3) / 12.0)
		var raw := around + Vector3(cos(angle) * COVER_RANGE, 0, sin(angle) * COVER_RANGE)
		var point := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, raw)
		if point.distance_to(global_position) < 3.0 or raid_ref.squad_cover_taken(squad_id, point, self):
			continue
		var low_blocked := not line_of_sight(raid_ref.actor_eye_pos(target) - Vector3.UP * 0.65, point + Vector3.UP * 0.75)
		var eye_clear := line_of_sight(point + Vector3.UP * 1.55 * body_scale, raid_ref.actor_eye_pos(target))
		if low_blocked and eye_clear:
			candidates.append(point)
	if candidates.is_empty():
		for i in 8:
			var angle := preferred + TAU * float(i + rank) / 8.0
			var point := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map,
				around + Vector3(cos(angle) * COVER_RANGE, 0, sin(angle) * COVER_RANGE))
			if point.distance_to(global_position) > 3.0 and not raid_ref.squad_cover_taken(squad_id, point, self):
				candidates.append(point)
	if not candidates.is_empty():
		_cover_goal = candidates[0]

func _squad_rank() -> int:
	return raid_ref.squad_rank(self) if squad_id != "" else 0

func _fire(aim: Vector3) -> void:
	if weapon_stack == null or weapon_stack.rounds <= 0:
		return
	weapon_stack.rounds -= 1
	var ammo := ItemDB.ammo(weapon_stack.ammo_type)
	var direction := (aim - eye_pos()).normalized()
	var spread := deg_to_rad(float(weapon_def.get("spread_hip", 2.5)) * aim_spread_mult)
	var right := direction.cross(Vector3.UP).normalized()
	var up := right.cross(direction).normalized()
	var shot_dir := (direction + right * _rng.randf_range(-spread, spread) + up * _rng.randf_range(-spread, spread)).normalized()
	if raid_ref.ballistics:
		raid_ref.ballistics.fire(eye_pos(), shot_dir, ammo, weapon_stack.id, self, eye_pos(), true)
	var sound := String(weapon_def.get("sound", weapon_def.get("model", "rifle")))
	if sound == "ar15":
		sound = "carbine"
	Sfx.play_at("shot_" + sound, eye_pos(), 0.0, 80.0)
	Stimuli.emit(global_position, float(weapon_def.get("noise", 70.0)), "gunshot", self)

func _start_reload() -> void:
	if _reload_t > 0.0 or reserve_rounds <= 0 or weapon_stack.rounds >= int(weapon_def.get("mag", 1)):
		return
	state = S.RELOAD
	_burst_left = 0
	_reload_t = float(weapon_def.get("reload_empty", weapon_def.get("reload", 2.0)))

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

func _move_to(goal: Vector3, dt: float, speed: float) -> bool:
	if Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < 0.9:
		velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
		return true
	_repath_t -= dt
	if _path_goal.distance_to(goal) > 1.0 or _repath_t <= 0.0 or _path_i >= _path.size():
		var map := get_world_3d().navigation_map
		_path = NavigationServer3D.map_get_path(map, NavigationServer3D.map_get_closest_point(map, global_position), NavigationServer3D.map_get_closest_point(map, goal), true)
		_path_i = 1 if _path.size() > 1 else 0
		_path_goal = goal
		_repath_t = 0.6
	while _path_i < _path.size() and global_position.distance_to(_path[_path_i]) < 0.65:
		_path_i += 1
	if _path_i >= _path.size():
		return false
	var direction := _path[_path_i] - global_position
	direction.y = 0.0
	if direction.length() > 0.01:
		direction = direction.normalized()
		velocity.x = lerpf(velocity.x, direction.x * speed, clampf(dt * 8.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, direction.z * speed, clampf(dt * 8.0, 0.0, 1.0))
		_facing = atan2(-direction.x, -direction.z)
	return false

func apply_hit(info: DamageInfo, hb: Hitbox) -> Dictionary:
	if state == S.DEAD or not raid_ref.are_hostile(self, info.source):
		return {"killed": false}
	var damage: float = info.amount * hb.multiplier
	damage = Helmet.absorb(helmet_stack, info, damage)
	hp -= damage
	_set_target(info.source as Node3D)
	if hp <= 0.0:
		die(info)
		return {"killed": true}
	return {"killed": false}

func apply_damage(info: DamageInfo) -> void:
	if state == S.DEAD:
		return
	hp -= info.amount
	if raid_ref.are_hostile(self, info.source):
		_set_target(info.source as Node3D)
	if hp <= 0.0:
		die(info)

func die(info: DamageInfo) -> void:
	if state == S.DEAD:
		return
	state = S.DEAD
	hp = 0.0
	velocity = Vector3.ZERO
	set_physics_process(false)
	collision_layer = 0
	for hb in _hitboxes:
		hb.queue_free()
	_hitboxes.clear()
	if _model:
		_model.relax()
	raid_ref.on_scavenger_killed(self, info)
	_become_corpse()

## Lays the body down and makes it a container: the gear is only had by searching it.
func _become_corpse() -> void:
	# On its back, unless something is in the way behind; then face down.
	var behind := global_basis.z
	var low := global_position + Vector3.UP * 0.4
	var fall := 1.0 if line_of_sight(low, low + behind * BODY_LENGTH) else -1.0
	for child in get_children():
		if child == _held_weapon:
			child.queue_free()
		elif child is Node3D and not child is CollisionShape3D:
			var lain := child as Node3D
			lain.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * fall), Vector3(0, BODY_LIFT, 0)) * lain.transform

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
		var ammo_stack := ItemStack.create(weapon_stack.ammo_type, mini(reserve_rounds, stack_max))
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


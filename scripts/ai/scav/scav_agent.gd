class_name ScavAgent
extends Scavenger
## The physical representation of a scav record. It owns no decisions: the native simulation
## (ScavDirector -> ScavSim) chooses what to do and sends motor commands; this body walks,
## takes cover, aims and fires through the ordinary ballistics, reloads, searches and uses
## items, then reports what happened. Model, hitboxes, gear, helmets, damage, corpse and
## every outside system that treats scavs as Scavenger nodes are inherited unchanged.
##
## The legacy Scavenger brain (perception, tactics, cover loop) never runs here: the motor in
## _physics_process replaces it, and stimuli go to the director, not to this node.

## Native command and body event codes (core/sim.h Cmd, core/record.h BodyEvent).
enum Cmd { MOVE, STOP, FACE, ATTACK, SUPPRESS, CEASE_FIRE, RELOAD, SWITCH_WEAPON, FIND_COVER, HOLD_COVER, INTERACT, USE_ITEM, STANCE, LOOK_AROUND, FREEZE, BARK, CANCEL }
enum Ev { ARRIVED, PATH_FAILED, STUCK, COVER_FOUND, COVER_NONE, RELOAD_DONE, RELOAD_INTERRUPTED, ITEM_USED, ITEM_FAILED, INTERACT_DONE, INTERACT_FAILED, SHOT_FIRED, WEAPON_SWITCHED, DOOR_BLOCKED }

## Leg hits slow and bleed rather than kill.
const LEG_MULT := 0.75
## How often the body re-checks that its target is in sight.
const SIGHT_CHECK_S := 0.15
## A target unseen this long needs a fresh reaction before the next shot.
const REACQUIRE_S := 1.0

var director: Node
var record_id := 0
var gen := 0
var inv: ScavInventory
var faction := "scavenger"
var coat := ""
## Shown by the debug overlay.
var debug_text := ""

# Movement.
var _goal := Vector3.INF
var _goal_speed := 1.0
var _goal_tol := 1.0
var _move_seq := 0
var _progress_t := 0.0
var _progress_d := INF
var _stuck_count := 0
var _face_point := Vector3.INF
var _alert_turn_t := 0.0
var _strafe_face := Vector3.INF
# Firing.
var _attack_id := 0
var _attack_node: Node3D = null
var _attack_point := Vector3.INF
var _suppress := false
var _sigma := 1.5
var _reaction := 0.6
var _burst := 3
var _pause := 1.0
var _head := 0.08
var _recoil_ctl := 0.5
var _react_t := 0.0
var _reaction_target := 0
var _seen_t := 999.0
var _sight_t := 0.0
var _sees := false
var _recoil_deg := 0.0
var _shots_left := 0
# Reload, switch.
var _reload_seq := 0
var _switch_t := 0.0
var _switch_seq := 0
# Cover.
var _agent_cover_search = null
var _cover_seq := 0
var _cover_threat := Vector3.ZERO
var _agent_cover_kind := -1
var _hold_spot := Vector3.INF
var _hold_peek := Vector3.INF
var _hold_kind := 0
var _hold_t := 0.0
var _peeking := false
var _peek_scale := 1.0
# Timed work.
var _interact_key := 0
var _interact_t := 0.0
var _interact_seq := 0
var _interact_noise := 0.0
var _use_kind := -1
var _use_key := 0
var _use_t := 0.0
var _use_seq := 0
var _look_t := 0.0
var _look_base := 0.0
var _look_len := 1.0
var _freeze_t := 0.0
var _indoor := false
var _indoor_t := 0.0
var _condition_t := 0.0

## Prepares the body for a record before it enters the tree.
func setup_agent(owner: Node, raid: Raid, id: int, generation: int, inventory: ScavInventory, pos: Vector3, yaw: float, faction_name: String, squad: String, coat_name: String) -> void:
	director = owner
	raid_ref = raid
	record_id = id
	gen = generation
	inv = inventory
	faction = faction_name
	coat = coat_name
	squad_id = squad
	kind = "scavenger"
	if faction == Redline.FACTION:
		_configure_redline()
	_look = inv.look
	helmet_stack = inv.helmet
	gear_stacks.clear()
	for g in inv.gear:
		gear_stacks.append(g)
	weapon_stack = inv.weapon
	weapon_def = weapon_stack.def().get("weapon", {}) if weapon_stack != null else {}
	reserve_rounds = 0 # carried rounds live in the inventory pack
	_rng.seed = hash("%d-%d" % [id, generation])
	position = pos + Vector3.UP * 0.05
	_anchor = position
	rotation.y = yaw
	_facing = yaw
	set_meta("faction", faction_name)
	set_meta("scav_record", id)

func _ready() -> void:
	super._ready()
	if _model and director is ScavDirector and director.sim:
		var record: Dictionary = director.sim.inspect(record_id)
		_model.expression.configure(faction,int(record.get("seed",record_id)),record.get("personality",{}))
		_condition_t = float(record_id%17)*.052
	# Sounds go to the director, which forwards them to the native simulation.
	Stimuli.unregister(self)
	var legs := BoxShape3D.new()
	_add_hitbox("legs", LEG_MULT, legs, Vector3(0, 0.45, 0) * body_scale)
	legs.size = Vector3(0.36, 0.8, 0.26) * body_scale
	state = S.IDLE

func on_stimulus(_pos: Vector3, _rad: float, _skind: String, _source: Node, _distance: float) -> void:
	pass

## Executes one native command. Unknown or stale commands are dropped by the director.
func command(c: Dictionary) -> void:
	if state == S.DEAD:
		return
	var f: PackedFloat32Array = c.get("f", PackedFloat32Array())
	var seq := int(c.seq)
	match int(c.type):
		Cmd.MOVE:
			_goal = c.pos
			_goal_speed = f[0] if f[0] > 0.0 else 1.0
			_goal_tol = maxf(0.6, f[1])
			_move_seq = seq
			_progress_t = 0.0
			_progress_d = INF
			_stuck_count = 0
			_strafe_face = c.aux if c.aux != Vector3.ZERO else Vector3.INF
			_hold_spot = Vector3.INF
			_freeze_t = 0.0
			set_crouched(int(c.i0) == 1)
		Cmd.STOP:
			_goal = Vector3.INF
			_stop()
		Cmd.FACE:
			_face_point = c.pos
			_alert_turn_t = 1.0
		Cmd.ATTACK:
			_fire_params(f)
			_track(int(c.target), c.pos)
		Cmd.SUPPRESS:
			_cease()
			_reaction_target = 0
			_attack_point = c.pos
			_suppress = true
			_fire_params(f)
			_shots_left = 0
			_react_t = _reaction * 0.5
		Cmd.CEASE_FIRE:
			_cease()
		Cmd.RELOAD:
			_reload_seq = seq
			_begin_reload()
		Cmd.SWITCH_WEAPON:
			_switch_seq = seq
			_switch_t = 1.2
		Cmd.FIND_COVER:
			_cover_seq = seq
			_cover_threat = c.pos
			_agent_cover_kind = int(c.i0)
			_agent_cover_search = null
			_start_cover_search()
		Cmd.HOLD_COVER:
			_hold_spot = c.pos
			_hold_peek = c.aux if c.aux != Vector3.ZERO else Vector3.INF
			_hold_kind = int(c.i0)
			_peek_scale = f[5] if f[5] > 0.0 else 1.0
			_fire_params(f)
			_track(int(c.target), Vector3.INF)
			_peeking = false
			_hold_t = _rng.randf_range(1.0, 2.0) * _peek_scale
			_goal = Vector3.INF
		Cmd.INTERACT:
			_interact_key = int(c.key)
			_interact_t = maxf(0.5, f[0])
			_interact_seq = seq
			_interact_noise = 0.0
			if not director.can_interact(self, _interact_key):
				_interact_key = 0
				_report(Ev.INTERACT_FAILED, seq)
			else:
				if _model and director is ScavDirector:
					var container: LootContainer = director.loot_nodes.get(_interact_key)
					if is_instance_valid(container) and container.prop_mesh:
						var mesh := container.prop_mesh
						var bounds := mesh.get_aabb()
						var local := bounds.get_center()
						local.y = bounds.end.y
						_model.interaction.reserve(_model,mesh,Transform3D(Basis.IDENTITY,local),"search",_interact_t)
				Sfx.play_at("rummage", global_position + Vector3.UP * 0.6, -2.0, 18.0)
		Cmd.USE_ITEM:
			_use_kind = int(c.i0)
			_use_key = int(c.key)
			_use_t = maxf(0.5, f[0])
			_use_seq = seq
			_stop()
		Cmd.STANCE:
			set_crouched(int(c.i0) == 1)
		Cmd.LOOK_AROUND:
			_look_t = maxf(0.5, f[0])
			_look_len = _look_t
			_look_base = _facing
		Cmd.FREEZE:
			_freeze_t = maxf(0.3, f[0])
			_cease()
			_goal = Vector3.INF
		Cmd.BARK:
			if int(c.i0) == 0:
				Sfx.play_at("scav_rush_bark", eye_pos(), 0.0, 40.0)
			Stimuli.emit(global_position, 22.0, "voice", self)
		Cmd.CANCEL:
			_goal = Vector3.INF
			_cease()
			_agent_cover_search = null
			_agent_cover_kind = -1
			_cover_seq = 0
			_hold_spot = Vector3.INF
			_interact_key = 0
			if _model:
				_model.interaction.cancel()
			_use_kind = -1
			_look_t = 0.0
			_freeze_t = 0.0
			_switch_t = 0.0
			if weapon_stack != null and weapon_stack.rounds > 0:
				_reload_t = 0.0
			_face_point = Vector3.INF
			_alert_turn_t = 0.0

func _fire_params(f: PackedFloat32Array) -> void:
	if f.size() < 6:
		return
	_sigma = maxf(0.2, f[0])
	_reaction = maxf(0.05, f[1])
	_burst = maxi(1, int(round(f[2])))
	_pause = maxf(0.1, f[3])
	_head = clampf(f[4], 0.0, 0.6)
	_recoil_ctl = clampf(f[5], 0.0, 1.0)

## Local targets use a negative ID private to this motor. Native orders
## can replace it immediately. Keep movement, work and weapon choice intact.
func defend_against(animal: Node3D) -> void:
	if _attack_id or _suppress or _interact_key or _use_kind >= 0 or _freeze_t > 0:
		return
	if not weapon_stack or weapon_stack.id == Rocket.ITEM or _switch_t > 0 or _reload_t > 0:
		return
	if _sees_actor(animal):
		_track(-animal.get_instance_id(), animal.eye_pos(), animal)

## A switch between engaging, flanking and taking cover can include CANCEL
## and ATTACK on the same tick. Only a new contact needs a fresh reaction.
func _track(id: int, point: Vector3, local: Node3D = null) -> void:
	if id == 0:
		_cease()
		return
	if id != _reaction_target or _seen_t > REACQUIRE_S:
		_react_t = _reaction
		_shots_left = 0
	if id != _attack_id:
		_sees = false
		_sight_t = 0.0
	_reaction_target = id
	_attack_id = id
	_attack_node = local if local else director.node_for_actor(id)
	_attack_point = point
	_suppress = false
	_alert_turn_t = 0.0

func _cease() -> void:
	_attack_id = 0
	_attack_node = null
	_sees = false
	_sight_t = 0.0
	_attack_point = Vector3.INF
	_suppress = false
	_shots_left = 0
	suppressing = false

func _stop() -> void:
	velocity.x = 0.0
	velocity.z = 0.0

func _report(e: int, seq: int, pos := Vector3.ZERO, aux := Vector3.ZERO, i0 := 0, f0 := 0.0) -> void:
	if director != null and state != S.DEAD:
		director.agent_event(self, e, seq, pos, aux, i0, f0)

# ------------------------------------------------------------------ frame

func _physics_process(dt: float) -> void:
	if state == S.DEAD:
		return
	_seen_t += dt
	_update_crouch(dt)
	_shot_t -= dt
	_burst_pause = maxf(0.0, _burst_pause - dt)
	_recoil_deg = move_toward(_recoil_deg, 0.0, dt * 6.0)
	_recently_hit_t = maxf(0.0, _recently_hit_t - dt)
	_indoor_t -= dt
	if _indoor_t <= 0.0:
		_indoor_t = 1.0
		_indoor = not line_of_sight(eye_pos(), eye_pos() + Vector3.UP * 10.0)
	if _freeze_t > 0.0:
		_freeze_t -= dt
		_stop()
	else:
		_motor(dt)
	if not is_on_floor():
		velocity.y -= 9.8 * dt
	else:
		velocity.y = -0.5
	move_and_slide()
	rotation.y = _facing
	_animate(dt)
	if raid_ref != null and _debug_label != null:
		if raid_ref.debug_ai != _debug_label.visible:
			_debug_label.visible = raid_ref.debug_ai
		if _debug_label.visible:
			_debug_label.text = debug_text

func _motor(dt: float) -> void:
	# Timed work first: it holds the body still.
	if _reload_t > 0.0:
		_reload_t -= dt
		if _reload_t <= 0.0:
			_finish_agent_reload()
	if _switch_t > 0.0:
		_switch_t -= dt
		if _switch_t <= 0.0:
			_finish_switch()
	if _interact_key != 0:
		_interact(dt)
		return
	if _use_kind >= 0:
		_use(dt)
		return
	if _agent_cover_search != null or (_agent_cover_kind >= 0 and _cover_seq != 0):
		_poll_cover()
	var moving := false
	if _hold_spot != Vector3.INF:
		_hold_cover(dt)
	elif _goal != Vector3.INF:
		moving = _walk(dt)
	else:
		velocity.x = move_toward(velocity.x, 0.0, dt * 10.0)
		velocity.z = move_toward(velocity.z, 0.0, dt * 10.0)
	if _switch_t <= 0.0 and _engage_aircraft(dt):
		return
	_fire_control(dt, moving)
	if _alert_turn_t > 0.0:
		_alert_turn_t -= dt
		if not _sees and not _suppress:
			_face(_face_point)
	elif _look_t > 0.0:
		_look_t -= dt
		if not _sees:
			var phase := 1.0 - _look_t / maxf(_look_len, 0.01)
			_facing = _look_base + sin(phase * TAU) * deg_to_rad(65.0)

## Walks toward the goal. Returns whether it is moving.
func _walk(dt: float) -> bool:
	var flat := Vector2(_goal.x - global_position.x, _goal.z - global_position.z).length()
	if flat <= _goal_tol:
		_goal = Vector3.INF
		_stop()
		_report(Ev.ARRIVED, _move_seq, global_position)
		return false
	var speed := move_speed * _goal_speed
	var keep_face := _facing
	var arrived := _move_to(_goal, dt, speed, _goal_tol)
	if _path.is_empty() and _repath_t > 0.55:
		_goal = Vector3.INF
		_stop()
		_report(Ev.PATH_FAILED, _move_seq, global_position)
		return false
	if arrived:
		_goal = Vector3.INF
		_stop()
		_report(Ev.ARRIVED, _move_seq, global_position)
		return false
	if _path_i >= _path.size() and _path.size() > 0 and _path[_path.size() - 1].distance_to(_goal) > 2.5:
		_goal = Vector3.INF
		_stop()
		_report(Ev.PATH_FAILED, _move_seq, global_position)
		return false
	# Facing: toward the threat while strafing or fighting, else along the path.
	if _sees and _attack_node != null:
		_facing = keep_face
	elif _strafe_face != Vector3.INF:
		_face(_strafe_face)
	# Progress: no real gain for a few seconds twice running is stuck.
	_progress_t += dt
	if _progress_t >= 3.0:
		_progress_t = 0.0
		if _progress_d - flat < 0.5:
			_stuck_count += 1
			if _stuck_count >= 2:
				_goal = Vector3.INF
				_stop()
				_report(Ev.STUCK, _move_seq, global_position)
				return false
		else:
			_stuck_count = 0
		_progress_d = flat
	return true

# ------------------------------------------------------------------ firing

func _fire_control(dt: float, moving: bool) -> void:
	var has_target := _attack_node != null and is_instance_valid(_attack_node)
	if _attack_id != 0 and (not has_target or not raid_ref.is_valid_combatant(_attack_node) or not raid_ref.are_hostile(self, _attack_node)):
		_cease()
		return
	if not has_target and not _suppress:
		suppressing = false
		return
	# Sight is checked a few times a second, not every frame.
	_sight_t -= dt
	if has_target and _sight_t <= 0.0:
		_sight_t = SIGHT_CHECK_S
		var was := _sees
		_sees = line_of_sight(eye_pos(), raid_ref.actor_eye_pos(_attack_node))
		if _sees and not was and _seen_t > REACQUIRE_S:
			_react_t = maxf(_react_t, _reaction)
	if _attack_id < 0 and (not _sees or _attack_node.threat != self or not weapon_stack or weapon_stack.id == Rocket.ITEM):
		_cease()
		return
	if has_target and _sees:
		_seen_t = 0.0
	var aim := Vector3.INF
	if has_target and _sees:
		aim = raid_ref.actor_eye_pos(_attack_node) - Vector3.UP * 0.25
	elif _suppress and _attack_point != Vector3.INF:
		aim = _attack_point
	if aim == Vector3.INF:
		if has_target and _attack_point != Vector3.INF:
			_face(_attack_point)
		suppressing = false
		return
	_face(aim)
	suppressing = _suppress
	if _hold_spot != Vector3.INF and not _peeking and _hold_kind != 1:
		return # hidden behind low cover: no line
	if _reload_t > 0.0 or _switch_t > 0.0 or weapon_stack == null or weapon_stack.rounds <= 0:
		return
	_react_t = maxf(0.0, _react_t - dt)
	if _react_t > 0.0:
		return
	if _shots_left <= 0:
		if _burst_pause > 0.0:
			return
		var semi := String(weapon_def.get("mode", "semi")) == "semi"
		_shots_left = 1 if semi else _burst
	if _shot_t <= 0.0 and _muzzle_clear(aim):
		# Cached tracking can outlive a clear sightline between perception ticks.
		if has_target and _sees and not line_of_sight(eye_pos(), raid_ref.actor_eye_pos(_attack_node)):
			_sees = false
			_sight_t = 0.0
			return
		_shoot(moving)
		_shots_left -= 1
		_shot_t = 60.0 / maxf(float(weapon_def.get("rpm", 400)), 1.0)
		if String(weapon_def.get("mode", "semi")) == "semi":
			_shot_t = maxf(_shot_t, 0.22)
		if _shots_left <= 0:
			_burst_pause = _pause * _rng.randf_range(0.8, 1.25)

func _launch_rocket(direction: Vector3, craft: Aircraft = null) -> void:
	super(direction, craft)
	inv.version += 1
	_report(Ev.SHOT_FIRED, 0)

func _start_reload() -> void:
	if _reload_t <= 0.0 and inv.reserve() > 0:
		_begin_reload()

## One aimed round: lead the chosen hitbox, then the scav's own angular error, the weapon's
## spread and accumulated recoil. The round flies through the ordinary ballistics.
func _shoot(moving: bool) -> void:
	if weapon_stack.id == Rocket.ITEM:
		var aim := raid_ref.actor_eye_pos(_attack_node) if _sees and is_instance_valid(_attack_node) else _attack_point
		if aim.is_finite() and eye_pos().distance_to(aim) > 12.0:
			_launch_rocket(eye_pos().direction_to(aim))
		return
	weapon_stack.rounds -= 1
	inv.version += 1
	if _model != null:
		_model.recoil()
	var ammo := ItemDB.ammo(weapon_stack.ammo_type)
	var from := eye_pos()
	var speed := float(ammo.get("velocity", 400.0))
	var point := _attack_point
	var tvel := Vector3.ZERO
	if _attack_node != null and is_instance_valid(_attack_node) and _sees:
		var boxes := _boxes_of(_attack_node)
		var seen := _visible_hitboxes(from, boxes)
		point = _pick_point(seen if not seen.is_empty() else boxes, raid_ref.actor_eye_pos(_attack_node) - Vector3.UP * 0.3)
		if _attack_node is CharacterBody3D:
			tvel = (_attack_node as CharacterBody3D).velocity
	var dir := ScavAim.aim_at(from, point, tvel, speed)
	var sigma := _sigma * (1.35 if moving else 1.0)
	var spread := float(weapon_def.get("spread_ads", 0.6)) * (1.6 if moving else 1.0)
	var yaw_err := _rng.randfn(0.0, sigma) + _rng.randf_range(-spread, spread) * 0.5
	var pitch_err := _rng.randfn(0.0, sigma) + _rng.randf_range(-spread, spread) * 0.5 + _recoil_deg
	var right := dir.cross(Vector3.UP)
	if right.length() < 0.01:
		right = Vector3.RIGHT
	right = right.normalized()
	dir = dir.rotated(Vector3.UP, deg_to_rad(yaw_err)).rotated(right, deg_to_rad(pitch_err)).normalized()
	_recoil_deg += float(weapon_def.get("recoil_v", 0.8)) * (1.0 - _recoil_ctl) * 0.6
	if raid_ref.ballistics:
		raid_ref.ballistics.fire(from, dir, ammo, weapon_stack.id, self, from, true)
	var sound := String(weapon_def.get("sound", weapon_def.get("model", "rifle")))
	if sound == "ar15":
		sound = "carbine"
	var shot := Sfx.play_at("shot_" + sound, from, float(weapon_def.get("suppressed_db", 0.0)), 80.0)
	if shot and weapon_def.has("suppressed_pitch"):
		shot.pitch_scale *= float(weapon_def.suppressed_pitch)
	Stimuli.emit(global_position, float(weapon_def.get("noise", 70.0)), "gunshot", self)
	_report(Ev.SHOT_FIRED, 0)

func _boxes_of(actor: Node3D) -> Array:
	if actor is Player:
		return (actor as Player)._ballistic_hitboxes
	if actor is Infected:
		return (actor as Infected).hitboxes
	if actor is Scavenger:
		return (actor as Scavenger)._hitboxes
	if actor.is_in_group("wildlife"):
		return actor.hitboxes
	return []

func _pick_point(boxes: Array, fallback: Vector3) -> Vector3:
	if boxes.is_empty():
		return fallback
	var heads: Array = []
	var rest: Array = []
	for hb in boxes:
		if not is_instance_valid(hb):
			continue
		if (hb as Hitbox).zone == "head":
			heads.append(hb)
		else:
			rest.append(hb)
	if not heads.is_empty() and (_rng.randf() < _head or rest.is_empty()):
		return (heads[0] as Node3D).global_position
	if rest.is_empty():
		return fallback
	# Mostly the torso: the largest box.
	var best: Node3D = rest[0]
	for hb in rest:
		if (hb as Hitbox).zone == "torso" or (hb as Hitbox).zone == "chest":
			best = hb
	return best.global_position

# ------------------------------------------------------------------ reload and weapons

func _begin_reload() -> void:
	if weapon_stack == null or inv.reserve() <= 0 or weapon_stack.rounds >= inv.mag_cap():
		_report(Ev.RELOAD_INTERRUPTED, _reload_seq)
		return
	_shots_left = 0
	var empty := weapon_stack.rounds <= 0
	_reload_t = float(weapon_def.get("reload_empty" if empty else "reload", weapon_def.get("reload", 2.0)))
	_reload_duration = maxf(_reload_t, 0.01)
	Sfx.play_at("mag_out", eye_pos(), -6.0, 14.0)

func _finish_agent_reload() -> void:
	inv.reload()
	director.supplies_changed(record_id)
	_report(Ev.RELOAD_DONE, _reload_seq)

func _finish_switch() -> void:
	if inv.equip_best():
		_hold_new_weapon()
		director.supplies_changed(record_id)
	_report(Ev.WEAPON_SWITCHED, _switch_seq)

## Shows the weapon the inventory now holds.
func _hold_new_weapon() -> void:
	weapon_stack = inv.weapon
	weapon_def = weapon_stack.def().get("weapon", {}) if weapon_stack != null else {}
	if _held_weapon != null:
		_held_weapon.queue_free()
		_held_weapon = null
	if _model != null and weapon_stack != null:
		var w := WeaponModels.build_stack(weapon_stack)
		add_child(w)
		_model.hold(w,weapon_stack)
		_held_weapon = w

## Called after the inventory changed outside the body (looting, abstract use).
func refresh_gear() -> void:
	if inv.weapon != weapon_stack:
		_hold_new_weapon()
	if inv.helmet != helmet_stack and inv.helmet != null and _model != null and _helmet_model == null:
		helmet_stack = inv.helmet
		_helmet_model = ItemModels.worn_helmet(helmet_stack.id)
		_model.wear(_helmet_model)

# ------------------------------------------------------------------ cover

func _start_cover_search() -> void:
	var threat_eye := _cover_threat + Vector3.UP * 1.5 * body_scale
	_agent_cover_search = CoverFinder.start(get_world_3d(), global_position, threat_eye, body_scale, [get_rid()], func(p: Vector3) -> bool: return director.cover_taken(p, self), _rng, raid_ref.routes)

func _poll_cover() -> void:
	if _agent_cover_search == null:
		_start_cover_search() # the shared per-frame search budget was spent: try again
		return
	_agent_cover_search.tick()
	if not _agent_cover_search.done:
		return
	var best: Dictionary = _agent_cover_search.best
	_agent_cover_search = null
	var seq := _cover_seq
	_cover_seq = 0
	_agent_cover_kind = -1
	if best.is_empty():
		_report(Ev.COVER_NONE, seq)
		return
	var peek: Vector3 = best.get("peek", Vector3.INF)
	_report(Ev.COVER_FOUND, seq, best.get("pos", global_position), peek if peek != Vector3.INF else Vector3.ZERO, int(best.get("kind", 0)))

func _hold_cover(dt: float) -> void:
	var spot := _peek_target() if _peeking and _hold_kind == 1 else _hold_spot
	var flat := Vector2(spot.x - global_position.x, spot.z - global_position.z).length()
	if flat > 0.5:
		_move_to(spot, dt, move_speed * 0.8, 0.5)
	else:
		_stop()
	if _hold_kind == 2:
		set_crouched(true)
		return
	_hold_t -= dt
	if _recently_hit_t > 0.0 and _peeking:
		_peeking = false
		_hold_t = _rng.randf_range(1.5, 3.0) * _peek_scale
	if _hold_t <= 0.0:
		_peeking = not _peeking
		_hold_t = (_rng.randf_range(1.5, 2.6) if _peeking else _rng.randf_range(1.2, 2.6) * _peek_scale)
	if _hold_kind == 0:
		set_crouched(not _peeking)
	else:
		set_crouched(false)

func _peek_target() -> Vector3:
	return _hold_peek if _hold_peek != Vector3.INF else _hold_spot

# ------------------------------------------------------------------ timed work

func _interact(dt: float) -> void:
	_stop()
	set_crouched(true)
	_interact_noise += dt
	if _interact_noise >= 0.9:
		_interact_noise = 0.0
		Stimuli.emit(global_position, 7.0, "interaction", self)
	_interact_t -= dt
	if _interact_t <= 0.0:
		var key := _interact_key
		_interact_key = 0
		set_crouched(false)
		if director.can_interact(self, key):
			_report(Ev.INTERACT_DONE, _interact_seq, global_position, Vector3.ZERO, key)
		else:
			_report(Ev.INTERACT_FAILED, _interact_seq)

func _use(dt: float) -> void:
	_stop()
	_use_t -= dt
	if _use_t > 0.0:
		return
	var kind_used := _use_kind
	_use_kind = -1
	if director.use_item(self, kind_used, _use_key):
		_report(Ev.ITEM_USED, _use_seq, global_position, Vector3.ZERO, kind_used)
	else:
		_report(Ev.ITEM_FAILED, _use_seq, global_position, Vector3.ZERO, kind_used)

# ------------------------------------------------------------------ presentation

func _animate(dt: float) -> void:
	if _model == null:
		return
	_condition_t -= dt
	if _condition_t<=0 and _model.schedule.level<2 and director is ScavDirector and director.sim:
		_condition_t = 1.0
		var record: Dictionary = director.sim.inspect(record_id)
		if record.has("body"):
			_model.expression.cold_stress = record.body.cold
			_model.expression.fatigue = record.psych.fatigue*.01
			_model.expression.wound = clampf(1.0-record.body.hp/maxf(1,record.body.max_hp),0,1)
			_model.motion.leg_stress = record.body.legs
	var aim_direction := Vector3.ZERO
	if is_instance_valid(_air_lock.candidate):
		aim_direction = to_local(Rocket.aim_point(_air_lock.candidate))
	elif _sees and _attack_node != null and is_instance_valid(_attack_node):
		aim_direction = to_local(raid_ref.actor_eye_pos(_attack_node))
	elif _suppress and _attack_point != Vector3.INF:
		aim_direction = to_local(_attack_point)
	var reload_progress := 1.0 - _reload_t / _reload_duration if _reload_t > 0.0 else -1.0
	_model.animate(dt, Vector2(velocity.x, velocity.z).length(), aim_direction, reload_progress)

func is_indoor() -> bool:
	return _indoor

# ------------------------------------------------------------------ damage

func _zone_code(zone: String) -> int:
	match zone:
		"head": return 1
		"legs": return 2
	return 0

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
	director.agent_damaged(self, damage, _zone_code(hb.zone), info)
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
	_recently_hit_t = 1.5
	director.agent_damaged(self, info.amount, 0, info)
	if hp <= 0.0:
		die(info)

func die(info: DamageInfo) -> void:
	if state == S.DEAD:
		return
	_cease()
	_goal = Vector3.INF
	super.die(info)
	if director != null:
		director.agent_died(self, info)

## A body for a scav that died offscreen: laid down where it fell, with what it carried.
func lay_dead() -> void:
	if thermal_signature != null:
		thermal_signature.mark_dead(ThermalSignature.now() - 600.0, _thermal_air_c())
	state = S.DEAD
	hp = 0.0
	set_physics_process(false)
	collision_layer = 0
	for hb in _hitboxes:
		hb.queue_free()
	_hitboxes.clear()
	if _debug_label:
		_debug_label.visible = false
	if _model:
		_model.set_crouch(0.0)
		_model.relax()
	_become_corpse()

## Everything else the scav carried goes on the body with the weapon and gear.
func _extra_loot() -> void:
	for s in inv.spares:
		s.found_in_raid = true
		_stow(s)
	for s in inv.pack.stacks().duplicate():
		inv.pack.remove(s)
		s.found_in_raid = true
		_stow(s)

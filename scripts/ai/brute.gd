class_name Brute
extends Infected
## Brute: massive and territorial. Dermal plating on its front shrugs off
## low-penetration rounds; the exposed growth on its back does not. It denies
## space with a telegraphed charge (roar, then a straight rush) that leaves it
## stunned if it hits a wall. It will not chase beyond its territory.

var _charge_cd := 3.0
var _windup := 0.0
var _charge_dir := Vector3.ZERO
var _charge_hit := false
var _slam_cd := 0.0
var _slam_hit := false
var _step_t := 0.0

func _configure() -> void:
	kind = "brute"
	max_hp = 520.0
	walk_speed = 1.4
	run_speed = 3.1
	vision_range = 24.0
	vision_fov = 100.0
	hearing = 0.8
	awareness_rate = 1.0
	radius = 0.6
	height = 2.4
	attack_range = 2.4
	stagger_threshold = 140.0
	harvest_item = "bio_plate"
	harvest_chance = 1.0

func _build_hitboxes() -> void:
	var head := _add_hitbox("head", 2.0, "head", _sphere(0.19), Vector3(0, 0.15, 0.05))
	head.armor = 30.0
	head.armor_pass = 0.15
	head.armor_front_only = true
	var chest := _add_hitbox("torso", 1.0, "chest", _box(Vector3(0.85, 0.6, 0.4)), Vector3(0, 0.2, 0.1))
	chest.armor = 30.0
	chest.armor_pass = 0.2
	chest.armor_front_only = true
	_add_hitbox("weakpoint", 2.5, "chest", _box(Vector3(0.36, 0.34, 0.16)), Vector3(0, 0.2, -0.32))
	_add_hitbox("torso", 1.0, "spine", _box(Vector3(0.6, 0.62, 0.48)), Vector3(0, 0.08, 0))
	for s in ["l", "r"]:
		var arm := _add_hitbox("limb", 0.6, "shoulder_" + s, _box(Vector3(0.38, 1.2, 0.38)), Vector3(0, -0.6, 0))
		arm.armor = 25.0
		arm.armor_pass = 0.3
		_add_hitbox("limb", 0.7, "hip_" + s, _box(Vector3(0.32, 1.06, 0.32)), Vector3(0, -0.47, 0))

func damage_taken_mult() -> float:
	return 1.5 if state == S.STUNNED else 1.0

func _vocal_cue(k: String) -> String:
	match k:
		"roar": return "brute_roar"
		"pain": return "brute_grunt"
		"grunt": return "brute_grunt"
		"death": return "infected_death"
	return ""

func _vocal_volume(k: String) -> float:
	return 6.0 if k == "roar" else 0.0

func _outside_territory(p: Vector3) -> bool:
	return territory > 0.0 and Vector2(p.x - home.x, p.z - home.z).length() > territory + 4.0

func _think(dt: float) -> void:
	_charge_cd -= dt
	_slam_cd -= dt
	_step_t -= dt
	if _move_speed > 0.8 and _step_t <= 0.0:
		_step_t = 0.55 if _move_speed < 2.5 else 0.35
		Sfx.play_at("brute_step", global_position, -2.0, 30.0)
		Stimuli.emit(global_position, 6.0, "footstep", self)
	var p := player()
	if p == null or p.dead:
		target = null
	if target != null and state in [S.IDLE, S.PATROL, S.INVESTIGATE, S.SEARCH, S.RETURN, S.REST]:
		_vocal("roar", 4.0)
		Stimuli.emit(global_position, 25.0, "roar", self)
		set_state(S.CHASE, "intruder in territory")
	match state:
		S.IDLE, S.REST:
			stop_moving()
			if state_t > randf_range(6.0, 12.0) and not patrol.is_empty():
				set_state(S.PATROL, "resuming rounds")
		S.PATROL:
			if move_to(patrol[patrol_i], walk_speed, dt, 1.2):
				patrol_i = (patrol_i + 1) % patrol.size()
		S.INVESTIGATE:
			if _outside_territory(investigate_pos):
				set_state(S.RETURN, "disturbance outside territory")
			elif move_to(investigate_pos, walk_speed * 1.3, dt, 1.5):
				set_state(S.SEARCH, "reached disturbance")
		S.SEARCH:
			stop_moving()
			if state_t > 5.0:
				set_state(S.RETURN, "nothing found")
		S.RETURN:
			if move_to(home, walk_speed, dt, 2.0):
				set_state(S.PATROL if not patrol.is_empty() else S.IDLE, "back on territory")
		S.CHASE:
			_chase(dt, p)
		S.ATTACK:
			_slam(dt, p)
		S.CHARGE:
			_charge(dt, p)
		S.STUNNED:
			stop_moving()
			if state_t > 2.6:
				set_state(S.CHASE if target else S.RETURN, "recovered from stun")
		S.STAGGER:
			stop_moving()
			if state_t > 0.8:
				set_state(S.CHASE if target else S.RETURN, "recovered")

func _chase(dt: float, p: Player) -> void:
	if p == null:
		set_state(S.RETURN, "no target")
		return
	if _outside_territory(p.global_position) or last_seen_t > 10.0:
		target = null
		awareness = 0.4
		_vocal("grunt", 2.0)
		set_state(S.RETURN, "target left territory" if _outside_territory(p.global_position) else "lost target")
		return
	var d := global_position.distance_to(p.global_position)
	if sees_target and d > 5.0 and d < 15.0 and _charge_cd <= 0.0 and absf(p.global_position.y - global_position.y) < 1.0:
		_windup = 0.95
		_charge_hit = false
		_charge_dir = Vector3.ZERO
		_vocal("roar", 0.0)
		Stimuli.emit(global_position, 25.0, "roar", self)
		set_state(S.CHARGE, "charging (telegraphed)")
		return
	move_to(p.global_position if sees_target else last_known, run_speed, dt, attack_range * 0.8)
	if d <= attack_range + 0.3 and _slam_cd <= 0.0:
		_slam_hit = false
		_anim_attack = 1.0
		set_state(S.ATTACK, "slam")

func _slam(dt: float, p: Player) -> void:
	stop_moving()
	if p and state_t < 0.4:
		_turn_toward(p.global_position, dt, 5.0)
	if state_t > 0.75 and not _slam_hit:
		_slam_hit = true
		Sfx.play_at("brute_slam", global_position + facing_dir() * 1.5, 2.0, 40.0)
		Stimuli.emit(global_position, 20.0, "slam", self)
		melee(40.0, attack_range + 0.3, 0.4, 8.0, 5.0)
	if state_t > 1.5:
		_slam_cd = 1.0
		set_state(S.CHASE, "slam recovered")

func _charge(dt: float, p: Player) -> void:
	if state_t < _windup:
		stop_moving()
		if p:
			_turn_toward(p.global_position, dt, 6.0)
		return
	if _charge_dir == Vector3.ZERO:
		_charge_dir = facing_dir()
	velocity.x = _charge_dir.x * 8.0
	velocity.z = _charge_dir.z * 8.0
	_move_speed = 8.0
	if not _charge_hit and p and global_position.distance_to(p.global_position) < 2.0:
		_charge_hit = melee(50.0, 2.2, 0.4, 8.0, 9.0)
	# A wall ends the charge and stuns the brute.
	if get_slide_collision_count() > 0 and state_t > _windup + 0.15:
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_collider() is StaticBody3D and absf(c.get_normal().y) < 0.5:
				Sfx.play_at("brute_slam", global_position, 4.0, 40.0)
				Stimuli.emit(global_position, 20.0, "slam", self)
				_charge_cd = 7.0
				set_state(S.STUNNED, "hit a wall — stunned")
				return
	if state_t > _windup + 1.6 or _charge_hit:
		_charge_cd = 6.0
		set_state(S.CHASE, "charge finished")

func _pose_override(dt: float) -> Dictionary:
	var p := super._pose_override(dt)
	match state:
		S.CHARGE:
			if state_t < _windup:
				p.spine = -10.0
				p.arm = 70.0
				p.arm_out = 45.0
				p.neck = 20.0
			else:
				p.spine = 45.0
				p.arm = -30.0
				p.neck = -30.0
		S.ATTACK:
			var k := clampf(state_t / 0.75, 0, 1)
			p.arm = lerpf(150.0, -10.0, k * k) if state_t < 0.9 else -10.0
			p.spine = lerpf(-15.0, 35.0, k)
		S.STUNNED:
			p.spine = 50.0
			p.neck = 30.0
			p.arm = -10.0
			p.knee = 30.0
			p.hips_y = -0.15
		_:
			p.arm_out = 14.0
	return p

func _gait_params() -> Dictionary:
	return {"stride": 1.6, "lean": 18.0, "arm": 18.0, "leg": 22.0, "knee": 28.0, "bounce": 0.08}

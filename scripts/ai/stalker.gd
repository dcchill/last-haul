class_name Stalker
extends Infected
## Stalker: eyeless, hunts by sound. Follows at a distance, keeps out of the
## player's line of sight, and ambushes from behind or while the player is busy
## (reloading, treating wounds, looting). Retreats when watched. Its clicking
## gives it away to an attentive listener.

const KEEP_MIN := 9.0
const KEEP_MAX := 18.0
const AMBUSH_RANGE := 7.5

var _click_t := 3.0
var _lunge_t := 0.0
var _lunge_dir := Vector3.ZERO
var _lunge_hit := false
var _retreat_goal := Vector3.ZERO
var _reposition_t := 0.0
var _stalk_goal := Vector3.ZERO
var _watched_t := 0.0
var lunges := 0

func _configure() -> void:
	kind = "stalker"
	max_hp = 85.0
	walk_speed = 1.2
	run_speed = 4.6
	vision_range = 5.0      # proximity sense only; it is blind
	vision_fov = 300.0
	hearing = 1.9
	awareness_rate = 1.0
	radius = 0.3
	height = 1.9
	attack_range = 1.8
	stagger_threshold = 30.0
	harvest_item = "bio_gland"
	harvest_chance = 0.85

func _vocal_cue(k: String) -> String:
	match k:
		"click": return "stalker_click"
		"hiss": return "stalker_hiss"
		"lunge": return "stalker_lunge"
		"pain": return "stalker_hiss"
		"death": return "infected_death"
	return ""

func _vocal_volume(k: String) -> float:
	return -6.0 if k == "click" else 0.0

## Stalkers react to sound by stalking toward it, not by charging.
func _heard(pos: Vector3, intensity: float, skind: String, from_player: bool) -> void:
	if state in [S.ATTACK, S.STAGGER, S.RETREAT]:
		return
	if from_player:
		last_known = pos
		last_seen_t = 0.0
		awareness = minf(1.0, awareness + 0.3 + intensity * 0.5)
		if awareness >= 0.6:
			target = player()
			if state != S.STALK:
				set_state(S.STALK, "tracking %s" % skind)
			return
	super._heard(pos, intensity, skind, from_player)

func _think(dt: float) -> void:
	_click_t -= dt
	if _click_t <= 0.0 and state in [S.STALK, S.INVESTIGATE, S.SEARCH, S.PATROL]:
		_click_t = randf_range(3.5, 7.0) if state == S.STALK else randf_range(6.0, 12.0)
		_vocal("click", 1.0)
	if target != null and not valid_target():
		target = null
	if target != null and not target is Player:
		if state == S.ATTACK:
			_lunge(dt, target)
		else:
			_hunt_non_player(dt)
		return
	var p := target as Player
	if target != null and state in [S.IDLE, S.PATROL, S.INVESTIGATE, S.SEARCH, S.REST, S.RETURN]:
		set_state(S.STALK, "acquired by proximity")
	match state:
		S.REST, S.IDLE:
			stop_moving()
			if state_t > randf_range(5.0, 10.0):
				investigate_pos = random_nav_point_near(home, 8.0)
				set_state(S.INVESTIGATE, "prowling")
		S.PATROL:
			if patrol.is_empty():
				set_state(S.IDLE, "no route")
			elif move_to(patrol[patrol_i], walk_speed, dt):
				patrol_i = (patrol_i + 1) % patrol.size()
		S.INVESTIGATE:
			if move_to(investigate_pos, walk_speed * 1.6, dt, 1.0):
				set_state(S.SEARCH, "reached sound")
		S.SEARCH:
			stop_moving()
			if state_t > 6.0:
				set_state(S.PATROL if not patrol.is_empty() else S.RETURN, "nothing heard")
		S.RETURN:
			if move_to(home, walk_speed, dt, 1.5):
				set_state(S.IDLE, "home")
		S.STALK:
			_stalk(dt, p)
		S.ATTACK:
			_lunge(dt, p)
		S.RETREAT:
			_retreat(dt)
		S.STAGGER:
			stop_moving()
			if state_t > 0.5:
				_begin_retreat(p, "hurt, breaking contact")

func _hunt_non_player(dt: float) -> void:
	if last_seen_t > 20.0:
		target = null
		set_state(S.SEARCH, "lost the trail")
		return
	var prey := target
	if sees_target and global_position.distance_to(prey.global_position) <= attack_range + 0.2:
		_start_lunge(prey, "closing on hostile")
		return
	move_to(prey.global_position if sees_target else last_known, run_speed * 0.8, dt, attack_range * 0.8)

func _stalk(dt: float, p: Player) -> void:
	if p == null:
		set_state(S.SEARCH, "no target")
		return
	if last_seen_t > 20.0 and awareness < 0.5:
		target = null
		set_state(S.SEARCH, "lost the trail")
		return
	var d := global_position.distance_to(p.global_position)
	# Being watched: freeze, then slip away out of sight.
	if player_is_watching(p):
		_watched_t += dt
		stop_moving()
		if _watched_t > 0.8:
			_begin_retreat(p, "watched")
		return
	_watched_t = maxf(0.0, _watched_t - dt)
	var busy := player_busy(p)
	var exposed_back := not player_is_watching(p, 0.3)
	if d < AMBUSH_RANGE and (exposed_back or busy) and line_of_sight(eye_pos(), p.eye_pos()):
		_start_lunge(p, "ambush: %s" % ("player busy" if busy else "back turned"))
		return
	_reposition_t -= dt
	if _reposition_t <= 0.0:
		_reposition_t = 1.0 if (busy or exposed_back) else 1.5
		# Approach from behind the player when possible; otherwise hold a stalking ring.
		# Exposed or distracted prey: close in to ambush range. Otherwise shadow at a distance.
		var behind := p.global_position - p.look_dir() * (AMBUSH_RANGE * 0.5 if (busy or exposed_back) else KEEP_MAX)
		behind.y = p.global_position.y
		_stalk_goal = random_nav_point_near(behind, 2.5)
	var spd := walk_speed * 1.7 if d > KEEP_MAX else walk_speed * 1.2
	if d < AMBUSH_RANGE + 3.0 and exposed_back:
		spd = run_speed * 0.6
	move_to(_stalk_goal, spd, dt, 1.0)

func _start_lunge(p: Node3D, why: String) -> void:
	_lunge_t = 0.0
	_lunge_hit = false
	_lunge_dir = (p.global_position - global_position)
	_lunge_dir.y = 0
	_lunge_dir = _lunge_dir.normalized()
	_anim_attack = 1.0
	_vocal("lunge", 0.0)
	set_state(S.ATTACK, why)

func _lunge(dt: float, p: Node3D) -> void:
	_lunge_t += dt
	if p and _lunge_t < 0.25:
		var to := p.global_position - global_position
		to.y = 0
		_lunge_dir = _lunge_dir.lerp(to.normalized(), clampf(dt * 6.0, 0, 1)).normalized()
	_turn_toward(global_position + _lunge_dir, dt, 12.0)
	if _lunge_t < 0.75:
		var lunge_speed := 8.5 * heat.speed_mult
		velocity.x = _lunge_dir.x * lunge_speed
		velocity.z = _lunge_dir.z * lunge_speed
		_move_speed = lunge_speed
		if not _lunge_hit and p and global_position.distance_to(p.global_position) < attack_range:
			_lunge_hit = melee(30.0, attack_range, 0.65, 6.0, 3.0)
			if _lunge_hit:
				Sfx.play_at("swipe", global_position + Vector3.UP, 0.0, 15.0)
	else:
		lunges += 1
		_begin_retreat(p, "hit and run" if _lunge_hit else "missed lunge")

func _begin_retreat(p: Node3D, why: String) -> void:
	_watched_t = 0.0
	var away := global_position
	if p:
		var dir := (global_position - p.global_position)
		dir.y = 0
		dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
		# Pick the candidate point the player cannot see.
		var best := global_position + dir * 10.0
		for i in 6:
			var cand := random_nav_point_near(global_position + dir.rotated(Vector3.UP, randf_range(-1.2, 1.2)) * 10.0, 3.0)
			if not line_of_sight(raid_ref.actor_eye_pos(p), cand + Vector3.UP * 1.2):
				best = cand
				break
		away = best
	_retreat_goal = away
	_vocal("hiss", 2.0)
	set_state(S.RETREAT, why)

func _retreat(dt: float) -> void:
	var arrived := move_to(_retreat_goal, run_speed, dt, 1.2)
	if arrived or state_t > 4.0:
		if hp < max_hp * 0.35 or lunges >= 3:
			target = null
			awareness = 0.3
			home = global_position
			set_state(S.IDLE, "too hurt to hunt")
		else:
			_reposition_t = 0.0
			set_state(S.STALK, "resuming stalk")

func _pose_override(dt: float) -> Dictionary:
	var p := super._pose_override(dt)
	var tm := Time.get_ticks_msec() * 0.001 + _seed
	match state:
		S.STALK, S.SEARCH, S.INVESTIGATE:
			# Low creep, long arms dangling forward, head sweeping when it has no target.
			p.spine = 35.0
			p.neck = -30.0
			p.knee = 35.0
			p.hip = -25.0
			p.arm = 25.0
			p.arm_out = 18.0
			if target == null:
				p.neck_y = sin(tm * 1.4) * 30.0
			if state == S.STALK and _watched_t > 0.0 and _move_speed < 0.3:
				# Caught in the light: freeze dead still, head cocked.
				p.still = 1.0
				p.gait = 0.0
				p.neck_z = 24.0
				p.rate = 20.0
		S.ATTACK:
			# Coil, then leap: rear leg drives back, front leg tucks, claws reach out; rake down
			# and land in a crouch.
			var a := _lunge_t
			p.rate = 40.0
			p.gait = 0.0
			p.spine = _keys(a, [[0.0, 50.0], [0.1, 60.0], [0.22, 30.0], [0.45, 40.0], [0.75, 45.0]])
			p.arm = _keys(a, [[0.0, -30.0], [0.1, -45.0], [0.22, 70.0], [0.35, 80.0], [0.5, -5.0], [0.75, 15.0]])
			p.elbow = _keys(a, [[0.0, 60.0], [0.22, 5.0], [0.35, 10.0], [0.5, 55.0], [0.75, 30.0]])
			p.arm_out = _keys(a, [[0.0, 25.0], [0.22, 30.0], [0.5, 15.0]])
			p.hip_l = _keys(a, [[0.0, -40.0], [0.1, -50.0], [0.22, -55.0], [0.4, -45.0], [0.55, -35.0], [0.75, -25.0]])
			p.knee_l = _keys(a, [[0.0, 60.0], [0.1, 70.0], [0.22, 80.0], [0.4, 60.0], [0.55, 45.0], [0.75, 40.0]])
			p.hip_r = _keys(a, [[0.0, -40.0], [0.1, -30.0], [0.22, 35.0], [0.4, 10.0], [0.55, -25.0], [0.75, -25.0]])
			p.knee_r = _keys(a, [[0.0, 60.0], [0.1, 55.0], [0.22, 15.0], [0.4, 50.0], [0.55, 45.0], [0.75, 40.0]])
			p.hips_y = _keys(a, [[0.0, 0.0], [0.1, -0.05], [0.22, 0.12], [0.38, 0.1], [0.5, 0.0]])
			p.neck = _keys(a, [[0.0, -40.0], [0.22, -50.0], [0.75, -35.0]])
		S.RETREAT:
			# Scuttling away, low and fast.
			p.spine = 42.0
			p.neck = -25.0
			p.arm = -10.0
			p.arm_out = 22.0
			p.knee = 20.0
		S.IDLE, S.REST:
			p.spine = 28.0
			p.neck = -20.0
			p.knee = 20.0
			p.neck_y = sin(tm * 0.8) * 40.0
			p.neck_z = sin(tm * 0.5) * 12.0
	return p

func _gait_params() -> Dictionary:
	return {"step": 1.0, "run_step": 2.2, "lean": 20.0, "run_lean": 16.0, "arm": 12.0, "run_arm": 28.0,
		"elbow": 15.0, "run_elbow": 45.0, "knee": 55.0, "run_knee": 95.0, "run_bounce": 0.05,
		"sway": 0.02, "twist": 5.0, "roll": 3.0, "arm_out": 10.0, "arm_lag": 0.5, "jitter": 0.15,
		"twitch": 0.8, "limp": 0.35, "drag": 0.4, "limp_run": 0.2}

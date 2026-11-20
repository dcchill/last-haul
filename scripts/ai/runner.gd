class_name Runner
extends Infected
## Runner: recently turned, hyper-adrenal. Hears well, screams on acquiring a
## target (alerting nearby infected), and sprints in short bursts it cannot
## sustain. Gives up after losing contact. Dangerous up close, killable.

var burst := 5.0
var winded := 0.0
var _attack_cd := 0.0
var _windup := 0.0
var _hit_done := false
var _search_t := 0.0
var _screamed := false
var _breath_t := 2.0

func _configure() -> void:
	kind = "runner"
	max_hp = 110.0
	walk_speed = 1.3
	run_speed = 6.4
	vision_range = 30.0
	vision_fov = 120.0
	hearing = 1.25
	awareness_rate = 1.8
	radius = 0.32
	height = 1.72
	attack_range = 1.5
	stagger_threshold = 35.0
	harvest_item = "bio_adrenal"
	harvest_chance = 0.5

func _vocal_cue(k: String) -> String:
	match k:
		"scream": return "runner_shriek"
		"pain": return "runner_pain"
		"breath": return "runner_breath"
		"death": return "infected_death"
	return ""

func _vocal_volume(k: String) -> float:
	return 4.0 if k == "scream" else (-8.0 if k == "breath" else 0.0)

func _think(dt: float) -> void:
	_attack_cd -= dt
	_breath_t -= dt
	if _breath_t <= 0.0 and state != S.REST:
		_breath_t = randf_range(3.0, 6.0)
		_vocal("breath", 1.0)
	var p := player()
	if target != null and (p == null or p.dead):
		target = null
		set_state(S.SEARCH, "target lost")
	if target != null and state in [S.REST, S.IDLE, S.PATROL, S.INVESTIGATE, S.SEARCH, S.RETURN]:
		if not _screamed:
			_screamed = true
			_vocal("scream", 3.0)
			Stimuli.emit(global_position, 32.0, "scream", self)
		set_state(S.CHASE, "acquired target")
	match state:
		S.REST:
			stop_moving()
		S.IDLE:
			stop_moving()
			if state_t > randf_range(4.0, 8.0):
				investigate_pos = random_nav_point_near(home, 6.0)
				set_state(S.INVESTIGATE, "wandering")
		S.PATROL:
			if patrol.is_empty():
				set_state(S.IDLE, "no route")
			elif move_to(patrol[patrol_i], walk_speed, dt):
				patrol_i = (patrol_i + 1) % patrol.size()
		S.INVESTIGATE:
			if move_to(investigate_pos, run_speed * 0.55, dt, 1.2):
				_search_t = 0.0
				set_state(S.SEARCH, "reached disturbance")
		S.SEARCH:
			_search_t += dt
			if state_t > 2.0 and (_path_i >= _path.size()):
				investigate_pos = random_nav_point_near(last_known if last_known != Vector3.ZERO else global_position, 5.0)
				_repath(investigate_pos)
			move_to(investigate_pos, walk_speed * 1.4, dt)
			if _search_t > 9.0:
				_screamed = false
				set_state(S.RETURN if patrol.is_empty() else S.PATROL, "gave up searching")
		S.RETURN:
			if move_to(home, walk_speed, dt, 1.5):
				set_state(S.IDLE, "home")
		S.CHASE:
			_chase(dt)
		S.ATTACK:
			_attack(dt)
		S.STAGGER:
			stop_moving()
			if state_t > 0.55:
				set_state(S.CHASE if target else S.SEARCH, "recovered")

func _chase(dt: float) -> void:
	var p := player()
	if p == null:
		return
	if last_seen_t > 6.0:
		target = null
		awareness = 0.6
		_search_t = 0.0
		investigate_pos = last_known
		set_state(S.SEARCH, "lost sight for 6s")
		return
	var goal := p.global_position if sees_target or last_seen_t < 1.0 else last_known
	# Burst sprint that cannot be sustained.
	var spd := run_speed
	if winded > 0.0:
		winded -= dt
		spd = 3.3
	else:
		burst -= dt
		if burst <= 0.0:
			winded = 2.6
			burst = 5.0
			_vocal("breath", 0.5)
	move_to(goal, spd, dt, attack_range * 0.8)
	if sees_target and global_position.distance_to(p.global_position) <= attack_range + 0.2 and _attack_cd <= 0.0:
		_windup = 0.32
		_hit_done = false
		_anim_attack = 1.0
		set_state(S.ATTACK, "in reach")

func _attack(dt: float) -> void:
	var p := player()
	stop_moving()
	if p:
		_turn_toward(p.global_position, dt, 10.0)
	_windup -= dt
	if _windup <= 0.0 and not _hit_done:
		_hit_done = true
		Sfx.play_at("swipe", global_position + Vector3.UP, -2.0, 15.0)
		melee(14.0, attack_range, 0.18, 3.0)
	if state_t > 0.75:
		_attack_cd = 0.6
		set_state(S.CHASE, "attack recovered")

func _pose_override(dt: float) -> Dictionary:
	var p := super._pose_override(dt)
	match state:
		S.REST:
			p.spine = 55.0
			p.neck = -10.0
			p.hip = -80.0
			p.knee = 95.0
			p.hips_y = -0.55
			p.arm = -20.0
		S.CHASE:
			p.arm_out = 20.0
			p.elbow = 40.0
		S.ATTACK:
			var k := _anim_attack
			p.arm_r = 110.0 * k
			p.arm_l = 60.0 * k
			p.spine = 15.0 * k
	return p

func _gait_params() -> Dictionary:
	return {"stride": 1.7, "lean": 12.0, "arm": 45.0, "leg": 42.0, "knee": 60.0, "bounce": 0.06}

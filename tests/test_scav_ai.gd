extends RefCounted
## Scav AI phase 0 fixes: a hurt scav walks to its cover goal, a scav with no ammunition
## falls back instead of idling, and a squad target that has been freed is dropped.

var t
## Counts actual damage events while measuring hit rate.
var _hits := 0

func _on_damaged(_amount: float, _dir: Vector3, _info: DamageInfo) -> void:
	_hits += 1
	# Keep the target alive and unhurt, so every later round in the batch still lands on him.
	Profile.health = 100.0
	Profile.injuries.clear()

## Fires `shots` rounds in batches, stepping the physics until each batch has landed,
## and returns how many actually damaged the player.
func _measure(r: Raid, s: Scavenger, shots: int, batch: int) -> int:
	var total := 0
	var fired := 0
	while fired < shots:
		var n := mini(batch, shots - fired)
		_hits = 0
		for i in n:
			s._fire(Vector3.ZERO)
		fired += n
		var guard := 0
		while not r.ballistics._projectiles.is_empty() and guard < 240:
			await t.get_tree().physics_frame
			guard += 1
		for p in r.ballistics._projectiles:
			if p.tracer != null and is_instance_valid(p.tracer):
				p.tracer.queue_free()
		r.ballistics._projectiles.clear()
		total += _hits
	return total

## A point on the open ballfield, offset from the AI test origin.
func _f(r: Raid, x: float, y: float, z: float) -> Vector3:
	return (r.zone.landmarks.ai_field as Vector3) + Vector3(x, y, z)

# The body-level fixtures exercise the same brain as the Ellis watch.
func _raid(n: int, native := false) -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	var conditions := Raid.roll_conditions(n, [])
	conditions.legacy_scavs = not native
	r.setup(conditions)
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	t.eq(r.scav_director != null, native, "requested scav backend loaded")
	r.clear_infected()
	r.clear_scavengers()
	await t.get_tree().physics_frame
	return r

func _place_player(r: Raid, pos: Vector3, yaw_deg: float) -> void:
	r.player.global_position = pos
	r.player.velocity = Vector3.ZERO
	r.player._yaw = deg_to_rad(yaw_deg)
	r.player._pitch = 0.0

func _sim(r: Raid, seconds: float, each: Callable = Callable()) -> void:
	var frames := int(seconds * 60.0)
	for i in frames:
		if each.is_valid():
			if each.call(i):
				return
		await t.get_tree().physics_frame

func _done(r: Raid) -> void:
	r.queue_free()
	await t.get_tree().process_frame

func test_hurt_scav_walks_to_its_cover_goal() -> void:
	var r: Raid = await _raid(31)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	_place_player(r, _f(r, 0, 0.1, -8), 0)
	s.hp = s.max_hp * 0.5
	s._set_target(r.player)
	s._cover_t = 999.0
	var map := r.get_world_3d().navigation_map
	s._cover_goal = NavigationServer3D.map_get_closest_point(map, s.global_position + Vector3(6, 0, 0))
	var start := s.global_position.distance_to(s._cover_goal)
	await _sim(r, 1.5, func(_i):
		_place_player(r, _f(r, 0, 0.1, -8), 0)
		return false)
	var moved := start - s.global_position.distance_to(s._cover_goal)
	t.check(moved > 1.0, "a hurt scav walks to its cover goal (closed %.1f m of %.1f)" % [moved, start])
	await _done(r)

func test_scav_without_ammo_falls_back() -> void:
	var r: Raid = await _raid(32)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	_place_player(r, _f(r, 0, 0.1, -8), 0)
	s.weapon_stack.rounds = 0
	s.reserve_rounds = 0
	s._set_target(r.player)
	s._aim_t = 0.0
	var start := s.global_position.distance_to(r.player.global_position)
	await _sim(r, 1.5, func(_i):
		_place_player(r, _f(r, 0, 0.1, -8), 0)
		return false)
	var gained := s.global_position.distance_to(r.player.global_position) - start
	t.check(gained > 1.0, "a scav with no ammunition retreats from the threat (gained %.1f m)" % gained)
	await _done(r)

func test_crouch_lowers_the_body_and_keeps_the_feet() -> void:
	var r: Raid = await _raid(34)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	await t.get_tree().physics_frame
	var stand_eye := s.eye_pos().y - s.global_position.y
	var stand_head := (s._hitboxes[1] as Hitbox).position.y
	var stand_height := s._capsule.height
	var skel := s._model.skeleton
	var foot_l := skel.get_bone_global_pose(skel.find_bone("Foot.L")).origin
	var foot_r := skel.get_bone_global_pose(skel.find_bone("Foot.R")).origin
	var head_y := func() -> float:
		return (s._model._to_body * skel.get_bone_global_pose(skel.find_bone("Head"))).origin.y
	var stand_bone: float = head_y.call()
	t.check(s.set_crouched(true), "a scav can crouch in the open")
	await _sim(r, 0.5)
	t.check(s.eye_pos().y - s.global_position.y < stand_eye - 0.3, "crouching lowers the eye (%.2f -> %.2f)" % [stand_eye, s.eye_pos().y - s.global_position.y])
	t.check((s._hitboxes[1] as Hitbox).position.y < stand_head - 0.3, "and the head hitbox (%.2f -> %.2f)" % [stand_head, (s._hitboxes[1] as Hitbox).position.y])
	t.check(s._capsule.height < stand_height - 0.3, "and the capsule height (%.2f -> %.2f)" % [stand_height, s._capsule.height])
	var foot_l2 := skel.get_bone_global_pose(skel.find_bone("Foot.L")).origin
	var foot_r2 := skel.get_bone_global_pose(skel.find_bone("Foot.R")).origin
	t.check(foot_l.distance_to(foot_l2) < 0.01, "the left foot stays planted")
	t.check(foot_r.distance_to(foot_r2) < 0.01, "and the right foot")
	t.check(head_y.call() < stand_bone - 0.3, "the model's head goes down (%.2f -> %.2f)" % [stand_bone, head_y.call()])
	t.check(s.set_crouched(false), "a scav can stand again in the open")
	await _sim(r, 0.5)
	t.check(absf(s.eye_pos().y - s.global_position.y - stand_eye) < 0.05, "standing restores the eye height")
	t.check(absf((s._hitboxes[1] as Hitbox).position.y - stand_head) < 0.05, "and the head hitbox")
	t.check(absf(s._capsule.height - stand_height) < 0.05, "and the capsule height")
	await _done(r)

func test_squad_target_drops_a_freed_actor() -> void:
	var r: Raid = await _raid(33)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0), "squad_id": "stale"})
	r.share_squad_target("stale", s)
	s.queue_free()
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	var got = r.squad_target("stale")
	t.check(got == null, "squad_target returns null for a freed actor")
	t.check(not r._squad_targets.has("stale"), "the stale squad entry is erased")
	await _done(r)

func test_hit_rate_at_15m() -> void:
	var r: Raid = await _raid(41)
	var scav := r.spawn_scavenger({"pos": _f(r, -2, 0.1, 0)})
	var boss := r.spawn_collector({"pos": _f(r, 2, 0.1, 0)})
	r.player.set_physics_process(false)
	_place_player(r, _f(r, 0, 0.1, -15), 0)
	scav.set_physics_process(false)
	boss.set_physics_process(false)
	scav.target = r.player
	boss.target = r.player
	scav._spot_t = 999.0
	boss._spot_t = 999.0
	scav._recently_hit_t = 0.0
	boss._recently_hit_t = 0.0
	scav.weapon_stack.rounds = 100000
	boss.weapon_stack.rounds = 100000
	r.player.condition.set_process(false)
	r.player.condition.set_physics_process(false)
	r.player.condition.damaged.connect(_on_damaged)
	# Real hits through the real damage path, but too weak for any one of them to kill.
	var ammo_defs: Array[Dictionary] = [ItemDB.ammo(scav.weapon_stack.ammo_type), ItemDB.ammo(boss.weapon_stack.ammo_type)]
	var full: Array = ammo_defs.map(func(a: Dictionary) -> Variant: return a.damage)
	for a in ammo_defs:
		a["damage"] = 0.01
	var scav_hits := await _measure(r, scav, 2000, 400)
	var boss_hits := await _measure(r, boss, 2000, 400)
	for i in range(ammo_defs.size() - 1, -1, -1):
		ammo_defs[i]["damage"] = full[i]
	r.player.condition.damaged.disconnect(_on_damaged)
	t.check(scav_hits >= 440 and scav_hits <= 560, "a scav hits 22-28%% at 15 m (%d of 2000)" % scav_hits)
	t.check(boss_hits >= 920 and boss_hits <= 1080, "the boss hits 46-54%% at 15 m (%d of 2000)" % boss_hits)
	await _done(r)

func test_chance_drops_with_sprint_crouch_and_range() -> void:
	var base := 0.25
	var floor := 0.05
	var ceil := 0.40
	var still := ScavAim.chance(base, floor, ceil, {"distance": 15.0})
	var sprint := ScavAim.chance(base, floor, ceil, {"distance": 15.0, "target_sprinting": true})
	var crouch := ScavAim.chance(base, floor, ceil, {"distance": 15.0, "target_crouched": true})
	var far := ScavAim.chance(base, floor, ceil, {"distance": 40.0})
	t.check(sprint < still, "a sprinting target is harder to hit (%.0f%% against %.0f%%)" % [sprint * 100.0, still * 100.0])
	t.check(crouch < still, "a crouched target is harder to hit (%.0f%% against %.0f%%)" % [crouch * 100.0, still * 100.0])
	t.check(far < still, "a target at 40 m is harder to hit (%.0f%% against %.0f%%)" % [far * 100.0, still * 100.0])

func test_a_miss_does_no_damage() -> void:
	var r: Raid = await _raid(42)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	r.player.set_physics_process(false)
	_place_player(r, _f(r, 0, 0.1, -15), 0)
	s.set_physics_process(false)
	s.target = r.player
	s._spot_t = 999.0
	s.weapon_stack.rounds = 100000
	s.base_hit_chance = 0.0
	s.hit_chance_floor = 0.0
	s.hit_chance_ceil = 0.0
	_hits = 0
	r.player.condition.damaged.connect(_on_damaged)
	for i in 200:
		s._fire(Vector3.ZERO)
	var guard := 0
	while not r.ballistics._projectiles.is_empty() and guard < 240:
		await t.get_tree().physics_frame
		guard += 1
	r.player.condition.damaged.disconnect(_on_damaged)
	t.eq(_hits, 0, "a miss does no damage")
	await _done(r)

func test_a_wall_stops_every_round() -> void:
	var r: Raid = await _raid(43)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	r.player.set_physics_process(false)
	_place_player(r, _f(r, 0, 0.1, -15), 0)
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 3, 0.5)
	cs.shape = box
	wall.add_child(cs)
	r.add_child(wall)
	wall.global_position = _f(r, 0, 1.5, -7.5)
	await t.get_tree().physics_frame
	s.set_physics_process(false)
	s.target = r.player
	s._spot_t = 999.0
	s.weapon_stack.rounds = 100000
	_hits = 0
	r.player.condition.damaged.connect(_on_damaged)
	for i in 200:
		s._fire(Vector3.ZERO)
	var guard := 0
	while not r.ballistics._projectiles.is_empty() and guard < 240:
		await t.get_tree().physics_frame
		guard += 1
	r.player.condition.damaged.disconnect(_on_damaged)
	t.eq(_hits, 0, "a wall between them stops every round")
	await _done(r)

func test_breaking_line_of_sight_keeps_the_last_known_position() -> void:
	var r: Raid = await _raid(45)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	var old := _f(r, 0, 0.1, -8)
	_place_player(r, old, 0)
	r.player.set_physics_process(false)
	s._set_target(r.player)
	s.knowledge.seen(r.player, old)
	# A wall between the scav and where the player goes next.
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 3.0, 22.0)
	cs.shape = box
	wall.add_child(cs)
	r.add_child(wall)
	wall.global_position = _f(r, 7, 1.5, 2)
	await t.get_tree().physics_frame
	# Begin after the contact grace period, when the brain actually chooses search.
	s._last_seen_t = Scavenger.CONTACT_S + 0.1
	s._think_t = 0.0
	var start := s.global_position.distance_to(old)
	for moved in [_f(r, 14, 0.1, 6), _f(r, 16, 0.1, -4)]:
		r.player.global_position = moved
		await _sim(r, 0.6)
		t.check(not s._sees_actor(r.player), "wall still hides the new position")
		t.check(s.knowledge.position.distance_to(old) < 0.5, "belief stays at last sight")
		t.check(s._search_goal.distance_to(old) < 0.5, "search ignores hidden movement")
	t.check(s.global_position.distance_to(old) < start - 0.5, "search makes progress")
	await _done(r)

func test_squad_knowledge_expires() -> void:
	var r: Raid = await _raid(46)
	var a := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0), "squad_id": "exp"})
	r.spawn_scavenger({"pos": _f(r, 3, 0.1, 0), "squad_id": "exp"})
	a._set_target(r.player)
	for i in 60:
		await t.get_tree().physics_frame
	t.check(r.squad_target("exp") == r.player, "the squad target is shared after the delay")
	(r._squad_targets["exp"] as Dictionary)["time"] = r.elapsed - 13.0
	await t.get_tree().physics_frame
	t.check(r.squad_target("exp") == null, "squad knowledge expires")
	t.check(not r._squad_targets.has("exp"), "and the expired entry is erased")
	await _done(r)

func test_hearing_a_gunshot_never_gives_an_exact_target() -> void:
	var r: Raid = await _raid(47)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	var ppos := _f(r, 0, 0.1, -20)
	r.player.global_position = ppos
	s.on_stimulus(ppos, 70.0, "gunshot", r.player, 20.0)
	t.check(s.target == null, "hearing a hostile gunshot never gives the target")
	t.check(s.knowledge.has_contact and s.knowledge.source == ScavKnowledge.Source.HEARD, "it records a heard contact")
	t.check(s.knowledge.position.distance_to(ppos) > 0.5, "the believed position is not exact (%.2f m off)" % s.knowledge.position.distance_to(ppos))
	t.check(s.state == Scavenger.S.INVESTIGATE, "and it goes to investigate")
	await _done(r)

func test_detection_takes_time_but_happens() -> void:
	var r: Raid = await _raid(48)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	_place_player(r, _f(r, 0, 0.1, -20), 0)
	r.player.set_physics_process(false)
	s._facing = 0.0
	s.rotation.y = 0.0
	await _sim(r, 0.25)
	t.check(s.target == null, "a target at 20 m is not spotted instantly")
	await _sim(r, 2.0)
	t.check(s.target == r.player, "but it is spotted after a moment")
	await _done(r)

## A solid box on the ai_field. The navmesh is not rebaked for it, so tests place their
## expectations on ray results and keep the geometry simple.
func _box(r: Raid, size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	r.add_child(body)
	body.global_position = at
	return body

func test_chosen_cover_spot_blocks_the_crouch_view() -> void:
	var r: Raid = await _raid(51)
	var field := r.zone.landmarks.ai_field as Vector3
	var s := r.spawn_scavenger({"pos": field + Vector3(0, 0.1, 0)})
	await t.get_tree().physics_frame
	# A low wall between the scav and a threat to the north.
	_box(r, Vector3(6, 1.4, 0.4), field + Vector3(0, 0.7, -3))
	await t.get_tree().physics_frame
	var threat_eye := field + Vector3(0, 1.5, -10)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var search = CoverFinder.start(r.get_world_3d(), s.global_position, threat_eye, 1.0, [s.get_rid()], Callable(), rng)
	t.check(search != null, "a cover search starts")
	if search != null:
		var guard := 0
		while not search.done and guard < 600:
			search.tick()
			await t.get_tree().physics_frame
			guard += 1
		t.check(search.done, "the search finishes within a second")
		t.check(not search.best.is_empty(), "it finds a cover spot")
		if not search.best.is_empty():
			var spot: Vector3 = search.best.get("pos")
			var hidden := CoverFinder.blocked(r.get_world_3d(), threat_eye, spot + Vector3.UP * 0.6, [s.get_rid()])
			t.check(hidden, "the chosen spot blocks the threat's view at crouch height")
	await _done(r)

func test_low_and_tall_cover_are_classified() -> void:
	var r: Raid = await _raid(52)
	var field := r.zone.landmarks.ai_field as Vector3
	var s := r.spawn_scavenger({"pos": field + Vector3(0, 0.1, 0)})
	await t.get_tree().physics_frame
	var threat_eye := field + Vector3(0, 1.5, -10)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# A low wall blocks 0.6 and 1.0 but is clear at 1.5.
	var low := _box(r, Vector3(6, 1.4, 0.4), field + Vector3(0, 0.7, -3))
	await t.get_tree().physics_frame
	var low_res := CoverFinder.evaluate(r.get_world_3d(), threat_eye, field + Vector3(0, 0.1, 0), 1.0, [s.get_rid()], rng)
	t.check(low_res.get("kind", CoverFinder.Kind.NONE) == CoverFinder.Kind.LOW, "a low wall is LOW cover")
	low.queue_free()
	await t.get_tree().process_frame
	await t.get_tree().physics_frame
	# A tall narrow wall blocks every height, but a side step gives a firing line.
	_box(r, Vector3(0.4, 2.5, 0.4), field + Vector3(0, 1.25, -3))
	await t.get_tree().physics_frame
	var tall_res := CoverFinder.evaluate(r.get_world_3d(), threat_eye, field + Vector3(0, 0.1, 0), 1.0, [s.get_rid()], rng)
	t.check(tall_res.get("kind", CoverFinder.Kind.NONE) == CoverFinder.Kind.TALL, "a tall narrow wall is TALL cover")
	await _done(r)

func test_low_cover_alternates_and_reloads_only_crouched() -> void:
	var r: Raid = await _raid(53)
	var field := r.zone.landmarks.ai_field as Vector3
	var s := r.spawn_scavenger({"pos": field + Vector3(0, 0.1, 0)})
	await t.get_tree().physics_frame
	_box(r, Vector3(6, 1.4, 0.4), field + Vector3(0, 0.7, -3))
	await t.get_tree().physics_frame
	r.player.set_physics_process(false)
	r.player.global_position = field + Vector3(0, 0.1, -10)
	s.base_hit_chance = 0.0
	s.hit_chance_floor = 0.0
	s.hit_chance_ceil = 0.0
	s.seeks_cover = true
	s._set_target(r.player)
	s.knowledge.seen(r.player, r.player.global_position)
	# Drop him straight into low cover so the loop, not the search, is exercised.
	s._cover = Scavenger.Cover.MOVE
	s._cover_kind = CoverFinder.Kind.LOW
	s._cover_spot = s.global_position
	s._cover_peek = s.global_position
	s._cover_goal = s.global_position
	s._cover_peeks_limit = 4
	s.weapon_stack.rounds = 0
	s.reserve_rounds = 30
	# A lambda captures locals by value, so what it saw goes in a dictionary.
	var saw := {"crouch": false, "stand": false, "bad_reload": false, "reload": false}
	await _sim(r, 6.0, func(_i):
		if s.crouched:
			saw.crouch = true
		else:
			saw.stand = true
		if s._reload_t > 0.0:
			saw.reload = true
			if not s.crouched:
				saw.bad_reload = true
		return false)
	t.check(saw.crouch, "the scav crouches in low cover")
	t.check(saw.stand, "and stands to fire")
	t.check(saw.reload, "the empty magazine is reloaded")
	t.check(not saw.bad_reload, "it reloads only while crouched")
	await _done(r)

func test_two_scavs_do_not_share_a_cover_spot() -> void:
	var r: Raid = await _raid(54)
	var field := r.zone.landmarks.ai_field as Vector3
	var a := r.spawn_scavenger({"pos": field + Vector3(0, 0.1, 0)})
	var b := r.spawn_scavenger({"pos": field + Vector3(0.3, 0.1, 0)})
	await t.get_tree().physics_frame
	_box(r, Vector3(10, 1.4, 0.4), field + Vector3(0, 0.7, -3))
	await t.get_tree().physics_frame
	r.player.set_physics_process(false)
	r.player.global_position = field + Vector3(0, 0.1, -10)
	for scav in [a, b]:
		scav.base_hit_chance = 0.0
		scav.hit_chance_floor = 0.0
		scav.hit_chance_ceil = 0.0
		scav.seeks_cover = true
		scav._set_target(r.player)
		scav.knowledge.seen(r.player, r.player.global_position)
	# Hold the second back so the first reserves its spot first.
	b._cover_t = 999.0
	await _sim(r, 4.0, func(_i): return a._cover != Scavenger.Cover.NONE)
	t.check(a._cover != Scavenger.Cover.NONE, "the first scav finds cover")
	b._cover_t = 0.0
	await _sim(r, 4.0, func(_i): return b._cover != Scavenger.Cover.NONE)
	t.check(b._cover != Scavenger.Cover.NONE, "the second scav finds cover")
	t.check(a._cover_spot.distance_to(b._cover_spot) > 2.0, "and not the first's spot (%.1f m apart)" % a._cover_spot.distance_to(b._cover_spot))
	await _done(r)

# ------------------------------------------------------------------ the brain

## A snapshot with sensible defaults, overridden by `over`.
func _snap(over: Dictionary) -> Dictionary:
	var s := {
		"temperament": ScavBrain.Temperament.DEFENSIVE,
		"health": 1.0,
		"has_ammo": true,
		"can_reload": false,
		"sees_target": true,
		"knowledge_age": 0.0,
		"distance": 15.0,
		"under_fire": false,
		"target_busy": false,
		"target_ducked": false,
		"allies_alive": 0,
		"ally_moving": false,
		"ally_holding": false,
		"rushers": 0,
		"squadmate_died": false,
		"is_boss": false,
		"recently_hit": false,
		"hit_exposed": false,
		"seeks_cover": false,
	}
	for k in over:
		s[k] = over[k]
	return s

func test_brain_low_health_favours_retreat_or_hide() -> void:
	var retreat := 0
	var hide := 0
	var other := 0
	for seed in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var brain := ScavBrain.new()
		var snap := _snap({"health": 0.15, "distance": 20.0, "temperament": seed % 3})
		var d: Dictionary = brain.think(snap, rng, 0.1)
		var tactic: int = d.get("tactic")
		if tactic == ScavBrain.Tactic.RETREAT:
			retreat += 1
		elif tactic == ScavBrain.Tactic.HIDE:
			hide += 1
		else:
			other += 1
	t.check(retreat + hide > other * 3, "low health favours retreat or hide (%d retreat, %d hide, %d other)" % [retreat, hide, other])

func test_brain_busy_player_favours_rush() -> void:
	var rush := 0
	var other := 0
	for seed in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var brain := ScavBrain.new()
		var snap := _snap({"target_busy": true, "distance": 7.0, "temperament": seed % 3})
		var d: Dictionary = brain.think(snap, rng, 0.1)
		if int(d.get("tactic")) == ScavBrain.Tactic.RUSH:
			rush += 1
		else:
			other += 1
	t.check(rush > other, "a busy player favours rush (%d rush, %d other)" % [rush, other])

func test_brain_limits_rushers_per_encounter() -> void:
	var blocked := 0
	for seed in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var brain := ScavBrain.new()
		var snap := _snap({"target_busy": true, "distance": 7.0, "rushers": 1, "temperament": seed % 3})
		var d: Dictionary = brain.think(snap, rng, 0.1)
		if int(d.get("tactic")) != ScavBrain.Tactic.RUSH:
			blocked += 1
	t.check(blocked == 300, "no second rusher for any squad in the encounter (%d/300 blocked)" % blocked)

func test_committed_rush_yields_when_another_scav_claims_the_slot() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var brain := ScavBrain.new()
	brain._committed = ScavBrain.Tactic.RUSH
	brain._commit_t = 5.0
	var snap := _snap({"rushers": 1, "distance": 15.0})
	var d: Dictionary = brain.think(snap, rng, 0.1)
	t.check(int(d.get("tactic")) != ScavBrain.Tactic.RUSH, "an existing commitment yields to the encounter rusher")

func test_encounter_rushers_span_squads_and_include_collector() -> void:
	var r: Raid = await _raid(63)
	var a := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0), "squad_id": "first"})
	var b := r.spawn_scavenger({"pos": _f(r, 3, 0.1, 0), "squad_id": "second"})
	var boss := r.spawn_collector({"pos": _f(r, 6, 0.1, 0), "squad_id": "boss"})
	for scav in [a, b, boss]:
		scav.target = r.player
		scav.state = Scavenger.S.COMBAT
	a._tactic = ScavBrain.Tactic.RUSH
	b._tactic = ScavBrain.Tactic.RUSH
	var snap := boss._snapshot(false)
	t.eq(int(snap.get("rushers", 0)), 2, "counts rushers across squads, including the Collector")
	var rng := RandomNumberGenerator.new()
	rng.seed = 64
	var brain := ScavBrain.new()
	var decision: Dictionary = brain.think(_snap({"is_boss": true, "rushers": int(snap.get("rushers", 0))}), rng, 0.1)
	t.check(int(decision.get("tactic")) != ScavBrain.Tactic.RUSH, "the Collector obeys the encounter cap")
	await _done(r)

func test_rush_barks_once_and_holds_for_warning() -> void:
	var r: Raid = await _raid(64)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	_place_player(r, _f(r, 0, 0.1, -16), 0)
	r.player.set_physics_process(false)
	s._set_target(r.player)
	s._tactic = ScavBrain.Tactic.HOLD
	s.brain._committed = ScavBrain.Tactic.RUSH
	s.brain._commit_t = 5.0
	s._think_t = 0.0
	var before := r.find_children("*", "AudioStreamPlayer3D", true, false).size()
	var start := s.global_position
	s._combat(0.016)
	var after_first := r.find_children("*", "AudioStreamPlayer3D", true, false).size()
	t.eq(after_first, before + 1, "a new rush plays one spatial warning bark")
	t.check(s._rush_windup_t > 1.4, "rush movement waits for the warning")
	s._combat(0.2)
	t.eq(r.find_children("*", "AudioStreamPlayer3D", true, false).size(), after_first, "a committed rush does not bark again")
	t.eq(s.global_position, start, "the scav stays still through the warning delay")
	await _done(r)

func test_under_fire_rush_switches_back_to_cover() -> void:
	var r: Raid = await _raid(65)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	_place_player(r, _f(r, 0, 0.1, -16), 0)
	s.set_physics_process(false)
	r.player.set_physics_process(false)
	s._set_target(r.player)
	await t.get_tree().physics_frame
	s._under_fire_t = Scavenger.UNDER_FIRE_S
	s.brain._committed = ScavBrain.Tactic.RUSH
	s.brain._commit_t = 5.0
	s._think_t = 0.0
	s._combat(0.016)
	t.eq(s._tactic, ScavBrain.Tactic.HOLD, "under fire cancels the rush")
	t.check(s._cover_search != null or s._cover != Scavenger.Cover.NONE, "and starts looking for cover")
	t.eq(s._rush_windup_t, 0.0, "a canceled rush releases its warning windup")
	await _done(r)

func test_brain_boss_holds_and_never_hides() -> void:
	var hold := 0
	var suppress := 0
	var hide := 0
	var healthy_other := 0
	for seed in 500:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var brain := ScavBrain.new()
		var snap := _snap({"is_boss": true, "health": 1.0, "distance": 18.0, "under_fire": true, "seeks_cover": true, "temperament": seed % 3})
		var d: Dictionary = brain.think(snap, rng, 0.1)
		var tactic: int = d.get("tactic")
		if tactic == ScavBrain.Tactic.HOLD:
			hold += 1
		elif tactic == ScavBrain.Tactic.SUPPRESS:
			suppress += 1
		elif tactic == ScavBrain.Tactic.HIDE:
			hide += 1
		else:
			healthy_other += 1
	t.eq(hide, 0, "a healthy boss never hides (%d of 500)" % hide)
	t.check(hold + suppress > healthy_other * 3, "a boss mostly holds and suppresses (%d hold, %d suppress, %d other)" % [hold, suppress, healthy_other])

func test_brain_boss_rushes_a_busy_target() -> void:
	var rush := 0
	var other := 0
	for seed in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var brain := ScavBrain.new()
		var snap := _snap({"is_boss": true, "target_busy": true, "distance": 7.0, "temperament": seed % 3})
		var d: Dictionary = brain.think(snap, rng, 0.1)
		if int(d.get("tactic")) == ScavBrain.Tactic.RUSH:
			rush += 1
		else:
			other += 1
	t.check(rush > other, "a boss rushes a busy close target (%d rush, %d other)" % [rush, other])

func test_boss_does_not_leave_its_leash() -> void:
	var r: Raid = await _raid(62)
	var field := r.zone.landmarks.ai_field as Vector3
	var boss := r.spawn_collector({"pos": field + Vector3(0, 0.1, 0)})
	await t.get_tree().physics_frame
	# A frozen player far to the east, so the boss is never idle and always has a goal.
	r.player.set_physics_process(false)
	_place_player(r, field + Vector3(60, 0.1, 0), 90)
	var anchor := boss._anchor
	t.check(anchor.distance_to(field) < 1.0, "the boss remembers its spawn as the anchor")
	var far := anchor + Vector3(80, 0, 0)
	var clamped: Vector3 = boss.limit_goal(far)
	t.check(Vector2(clamped.x - anchor.x, clamped.z - anchor.z).length() <= boss.leash_radius + 0.01, "a far goal is clamped to the leash radius")
	t.check(boss.limit_goal(anchor + Vector3(3, 0, 4)) == anchor + Vector3(3, 0, 4), "a goal inside the leash is left alone")
	boss._set_target(r.player)
	boss._think_t = 0.0
	await _sim(r, 3.0, func(_i):
		_place_player(r, field + Vector3(60, 0.1, 0), 90)
		return false)
	var strayed := Vector2(boss.global_position.x - anchor.x, boss.global_position.z - anchor.z).length()
	t.check(strayed <= boss.leash_radius + 1.5, "the boss never strays beyond its leash (%.1f m from anchor)" % strayed)
	await _done(r)

func test_brain_temperament_shares() -> void:
	var counts := [0, 0, 0]
	for seed in 10000:
		counts[ScavBrain.temperament_for(seed)] += 1
	var total := 10000.0
	var defensive := float(counts[0]) / total
	var cautious := float(counts[1]) / total
	var aggressive := float(counts[2]) / total
	t.check(absf(defensive - 0.45) < 0.03, "defensive share is about 45%% (%.1f%%)" % (defensive * 100.0))
	t.check(absf(cautious - 0.30) < 0.03, "cautious share is about 30%% (%.1f%%)" % (cautious * 100.0))
	t.check(absf(aggressive - 0.25) < 0.03, "aggressive share is about 25%% (%.1f%%)" % (aggressive * 100.0))

func test_brain_commits_to_a_tactic() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var brain := ScavBrain.new()
	var snap := _snap({})
	var first: Dictionary = brain.think(snap, rng, 0.1)
	var tactic: int = first.get("tactic")
	var held := true
	for i in 30:
		var d: Dictionary = brain.think(snap, rng, 0.1)
		if int(d.get("tactic")) != tactic:
			held = false
	t.check(held, "a committed tactic holds for at least 3 s without urgency")

func test_scav_gives_up_a_lost_search() -> void:
	var r: Raid = await _raid(61)
	var s := r.spawn_scavenger({"pos": _f(r, 0, 0.1, 0)})
	var seen := _f(r, 0, 0.1, -8)
	_place_player(r, seen, 0)
	r.player.set_physics_process(false)
	s._facing = 0.0
	s.rotation.y = 0.0
	await _sim(r, 2.0)
	t.check(s.target == r.player, "the scav spots the player")
	# The player breaks contact and stays hidden behind a long wall.
	r.player.global_position = _f(r, 20, 0.1, 20)
	_box(r, Vector3(0.5, 3.0, 30.0), _f(r, 10, 1.5, 6))
	await t.get_tree().physics_frame
	await _sim(r, 8.0)
	t.check(s.target == null, "the scav gives up the search and drops the target")
	await _done(r)

func test_native_stimulus_and_supplies() -> void:
	if OS.get_environment("LH_LEGACY_SCAVS") == "1":
		return
	var raid := await _raid(47, true)
	var agent := raid.spawn_scavenger({"pos": _f(raid, 0, 0.1, 0)}) as ScavAgent
	t.check(agent != null, "native body created")
	if not agent:
		await _done(raid)
		return
	var director := raid.scav_director
	var point := _f(raid, 0, 0.1, -20)
	raid.player.global_position = point
	director.on_stimulus(point, 100.0, "gunshot", raid.player, 20.0)
	var record: Dictionary = director.sim.inspect(agent.record_id)
	t.check(record.memory.any(func(m): return m.evidence == "gunshot" and not m.identified and m.pos.distance_to(point) > 0.5), "native sound remains approximate")
	t.eq(record.visual_target, 0, "hearing alone cannot provide sight")
	agent.weapon_stack.rounds = 0
	for stack in agent.inv.pack.stacks():
		if ItemDB.category(stack.id) == "ammo":
			agent.inv.pack.remove(stack)
	director.supplies_changed(agent.record_id)
	record = director.sim.inspect(agent.record_id)
	t.eq(record.supplies.mag, 0, "native magazine is empty")
	t.eq(record.supplies.reserve, 0, "native pack is empty of ammunition")
	await _done(raid)

class TrialRaid extends Raid:
	var contacts: Array[Node3D] = []
	var members := []
	func _ready() -> void:
		pass
	func hostile_targets_for(_who: Object) -> Array[Node3D]:
		return contacts
	func squad() -> Array:
		return members

class TrialSentry extends "res://scripts/world/badlands/watch.gd":
	var blocked := Vector3.INF
	func _ready() -> void:
		pass
	func line_of_sight(_from: Vector3, to: Vector3) -> bool:
		return to != blocked

class TrialMember extends Player:
	func _ready() -> void:
		condition = PlayerCondition.new()
		helix = HelixController.new()
	func eye_pos() -> Vector3:
		return global_position + Vector3.UP
	func _exit_tree() -> void:
		condition.free()
		helix.free()

func test_sentry_scoring_and_squad_observation() -> void:
	Profile.new_profile()
	var raid := TrialRaid.new()
	raid.process_mode = Node.PROCESS_MODE_DISABLED
	raid.headless_test = true
	t.add_child(raid)
	var guard := TrialSentry.new()
	guard.raid_ref = raid
	raid.add_child(guard)
	guard._facing = 0
	var side := TrialMember.new()
	var centre := TrialMember.new()
	raid.add_child(side)
	raid.add_child(centre)
	side.position = Vector3(8.66, 0, -5)
	centre.position = Vector3(0, 0, -11)
	raid.contacts.assign([side, centre])
	for i in 2:
		guard._perceive(0.05)
		t.eq(guard._aware_actor, centre, "central contact wins in both orders")
		raid.contacts.reverse()
	guard.blocked = centre.eye_pos()
	guard._perceive(0.05)
	t.eq(guard._aware_actor, side, "blocked target cannot win")
	# A quiet bystander must not mask another visible member's symptoms.
	raid.player = side
	raid.members = [side, centre]
	guard._configure_redline()
	raid.scavengers.append(guard)
	var events := preload("res://scripts/events/director.gd").new()
	events.raid = raid
	centre.condition.spasm_warning = 1.0
	events.observe(0.25)
	t.eq(events.suspicion, 0.0, "hidden symptoms are private")
	guard.blocked = Vector3.INF
	events.observe(0.25)
	t.eq(events.suspicion, 0.5, "second visible member contributes")
	raid.members.reverse()
	side.condition.spasm_warning = 1.0
	events.observe(0.25)
	t.eq(events.suspicion, 1.0, "squad evidence counts once per tick")
	events.free()
	raid.free()

func test_agent_cover_tolerance_and_speed() -> void:
	var agent := ScavAgent.new()
	agent._goal_speed = 1.0
	agent._goal_tol = 0.6
	agent._goal = Vector3(0, 0, -0.8)
	agent._path_goal = agent._goal
	agent._path = PackedVector3Array([agent._goal])
	agent._repath_t = 0.5
	agent._door_t = 1.0
	agent.process_mode = Node.PROCESS_MODE_DISABLED
	var raid := TrialRaid.new()
	raid.headless_test = true
	raid.process_mode = Node.PROCESS_MODE_DISABLED
	t.add_child(raid)
	agent.setup_agent(null, raid, 1, 1, ScavInventory.roll(1, "rifle_m16_service"), Vector3.ZERO, 0, "scavenger", "", "")
	raid.add_child(agent)
	t.check(agent._walk(0.15), "0.8 m is outside the 0.6 m cover tolerance")
	t.check(is_equal_approx(agent.velocity.length(), agent.move_speed), "standing speed")
	agent.set_crouched(true)
	agent._update_crouch(1.0)
	agent._walk(0.15)
	t.check(is_equal_approx(agent.velocity.length(), agent.move_speed * Scavenger.CROUCH_SPEED), "crouch applied once")
	agent.position.z = -0.25
	t.check(not agent._walk(0.1) and agent._goal == Vector3.INF, "arrived within 0.6 m")
	agent._hold_spot = agent._path_goal
	agent._hold_kind = 2
	agent._hold_cover(0.1)
	t.check(agent.velocity.length() > 0.0, "hide corrects the final 0.55 m")
	agent.position.z = -0.35
	agent._hold_cover(0.1)
	t.check(agent.velocity.is_zero_approx(), "stops inside 0.5 m")
	raid.free()

extends RefCounted
## The player's visible body: which clip plays for each movement, and how it holds the aim and weapon.

var t
const A = preload("res://scripts/player/player_animator.gd")

func _arena() -> DPMArena:
	Profile.new_profile()
	var a := DPMArena.new()
	t.add_child(a)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	a.player.intent_override = DPMIntent.new()
	a.player.global_position = a.spots.flat
	return a

func _done(a: DPMArena) -> void:
	a.queue_free()
	await t.get_tree().process_frame
	Profile.new_profile()

func _ticks(a: DPMArena, count: int, each := Callable()) -> void:
	for n in count:
		a.player.intent_override.yaw = a.player._yaw
		a.player.stamina = a.player.max_stamina
		await t.get_tree().physics_frame
		a.player.body.update_pose(1.0 / 60.0, a.player.global_position)
		if each.is_valid():
			each.call()

func test_every_clip_exists() -> void:
	var a: DPMArena = await _arena()
	var have := a.player.body.anim.clips()
	for set: Dictionary in [A.STAND, A.CROUCH]:
		for clip: String in set:
			t.check(clip in have, "has " + clip)
	for clip: String in A.IDLES + ["stand_still", "crouch_still", "prone_still", "prone_crawl", "limp_l_walk",
			"limp_r_run", "act_jump", "fall", "act_land", "act_slide", "slide", "belly", "act_dive", "act_stagger",
			"act_vault", "act_step_up", "act_climb", "ladder", "swim_idle", "swim"]:
		t.check(clip in have, "has " + clip)
	await _done(a)

func test_walk_and_run_keep_pace_with_the_ground() -> void:
	var a: DPMArena = await _arena()
	var b := a.player.body
	var steps := [0]
	b.stepped.connect(func(): steps[0] += 1)
	await _ticks(a, 30)
	t.eq(steps[0], 0, "no steps standing still")
	for sprint in [false, true]:
		a.player.intent_override.move = Vector2(0, -1)
		a.player.intent_override.sprint = sprint
		await _ticks(a, 60)
		steps[0] = 0
		var from := a.player.global_position
		await _ticks(a, 120)
		var label := "sprint" if sprint else "walk"
		var length: float = a.player.global_position.distance_to(from) / steps[0]
		t.check(steps[0] >= 4 and steps[0] <= 8, "%s cadence is human (%d steps in 2 s)" % [label, steps[0]])
		t.check(length > 0.9 and length < 1.8, "%s step length (%.2f m)" % [label, length])
	await _done(a)

func test_each_action_plays_its_clip() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	var seen := {}
	var note := func(): seen[p.body._clip] = true
	await _ticks(a, 20, note)
	t.eq(p.body._clip, "", "standing uses the idle and step blend")
	i.jump_pressed = true
	await _ticks(a, 70, note)
	t.check(seen.has("act_jump"), "a jump plays the jump")
	t.eq(p.body._clip, "", "and returns to the idle")
	i.move = Vector2(0, -1)
	i.sprint = true
	await _ticks(a, 75, note)
	i.crouch = true
	i.crouch_pressed = true
	await _ticks(a, 30, note)
	t.check(seen.has("act_slide") and seen.has("slide"), "a slide plays both parts")
	i.crouch = false
	await _ticks(a, 90, note)
	i.dive_pressed = true
	await _ticks(a, 60, note)
	t.check(seen.has("act_dive") and seen.has("belly"), "a dive ends on the belly")
	await _done(a)

func test_vaults_and_climbs_follow_the_ledge() -> void:
	for spot: Array in [["low_barrier", "act_vault"], ["high_ledge", "act_climb"]]:
		var a: DPMArena = await _arena()
		var p := a.player
		p.global_position = a.spots[spot[0]]
		await _ticks(a, 15)
		p.intent_override.move = Vector2(0, -1)
		var times: Array[float] = []
		var note := func():
			if p.body._clip == spot[1]:
				times.append(p.body.anim.action_time)
		for n in 90:
			if p.dpm.state.action == DPMState.Action.NONE and times.is_empty():
				p.intent_override.jump_pressed = p.global_position.z < a.spots[spot[0]].z - 1.2
			await _ticks(a, 1, note)
		t.check(not times.is_empty(), spot[1] + " plays")
		if not times.is_empty():
			var sorted := times.duplicate()
			sorted.sort()
			t.check(times == sorted and times[0] < 0.2 and times[-1] > 0.75, "%s runs through once (%.2f to %.2f)" % [spot[1], times[0], times[-1]])
		await _done(a)

func test_strafing_turns_the_hips_but_not_the_aim() -> void:
	var a: DPMArena = await _arena()
	a.player.intent_override.move = Vector2(1, 0)
	await _ticks(a, 60)
	var j := a.player.body.joints
	t.check(absf(a.player.body._hip_yaw) > 0.6, "hips turn toward a strafe (%.2f)" % a.player.body._hip_yaw)
	t.check((j.torso as Basis).x.angle_to(Vector3.RIGHT) < 0.35, "the chest keeps facing the aim")
	if j.has("aim_basis"):
		t.check((j.aim_basis as Basis).z.angle_to(Vector3.BACK) < 0.02, "the weapon still points where the camera does")
	await _done(a)

func test_hands_hold_the_weapon() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary", ItemStack.create("rifle_ak47", 1))
	p.weapons.request_slot("primary")
	await _ticks(a, 90)
	t.check(p.weapons.stack != null, "holding a rifle")
	for sprint in [false, true]:
		p.intent_override.move = Vector2(0, -1)
		p.intent_override.sprint = sprint
		await _ticks(a, 60)
		var far := [0.0, 0.0]
		await _ticks(a, 60, func():
			var j := p.body.joints
			var b: Basis = j.aim_basis
			far[0] = maxf(far[0], (j.grip as Vector3).distance_to(j.wrist_r))
			far[1] = maxf(far[1], ((j.grip as Vector3) + b * (j.support as Vector3)).distance_to(j.wrist_l)))
		t.check(far[0] < 0.11, "firing hand stays on the grip (%.3f m)" % far[0])
		t.check(far[1] < 0.13, "support hand stays on the handguard (%.3f m)" % far[1])
	await _done(a)

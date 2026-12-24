extends RefCounted
## The player's visible body: which clip plays for each movement, and how it holds the aim and weapon.

var t
const A = preload("res://scripts/player/player_animator.gd")

func test_shallow_contact_settles_on_flat_floor() -> void:
	var feet := preload("res://scripts/player/terrain_feet.gd")
	var normal := Vector3(.004,1.,.0008).normalized()
	for frame in 60:
		normal = feet._contact_normal(normal,Vector3.UP,.32)
		t.check(normal.is_normalized(),"foot contact remains unit length")
	t.check(normal.is_equal_approx(Vector3.UP),"no residual tilt after the curb")

func _arena() -> DPMArena:
	Profile.new_profile()
	var a := DPMArena.new()
	t.add_child(a)
	# _ticks advances the pose explicitly, including when the renderer is active.
	a.player.body.set_process(false)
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

func test_first_person_hands() -> void:
	var arena := await _arena()
	var player := arena.player
	player.view.set_third_person(false)
	player.weapons._set_weapon("")
	var hands := preload("res://scripts/player/view_hands.gd").new()
	player.weapons.viewmodel.add_child(hands)
	var mesh := hands.rig.get_node("Arms") as MeshInstance3D
	t.eq(mesh.layers, 2, "hands use the viewmodel layer")
	t.check(mesh.skin != null, "the imported hand mesh is skinned")
	for clip in ["Idle", "Walk", "Sprint_Type_1", "Punch_L", "Punch_R"]:
		t.check(hands.clips.has_animation(clip), "first person has " + clip)
	hands.empty(player.body)
	for mode in ["idle", "walk", "sprint"]:
		player.intent_override.move = Vector2.ZERO if mode == "idle" else Vector2.UP
		player.intent_override.sprint = mode == "sprint"
		await _ticks(arena, 45)
		hands._process(1.0 / 60.0)
		var j := player.body.joints
		for side in ["l", "r"]:
			var target: Vector3 = j["wrist_" + side]
			t.check(absf(target.x) > 0.14 and target.y < j.pelvis.y + 0.16, mode + " wrist beside hip")
			var b := hands.rig.find_bone("DEF-hand." + side.to_upper())
			var pos := hands.rig.global_transform * hands.rig.get_bone_global_pose(b).origin
			t.check(pos.distance_to(player.body.to_global(target)) < 0.01, mode + " camera and body wrists agree")
	hands.punch()
	t.eq(hands.clips.current_animation, "Punch_R", "first strike")
	var pose := Transform3D(Basis.IDENTITY, Vector3(0.15, -0.18, -0.44))
	hands.hold(pose, Vector3(0, 0, -0.25), Vector3.ZERO, true)
	t.check(not hands.clips.is_playing(), "held pose owns the rig")
	var wrist := hands.rig.find_bone("DEF-hand.R")
	var at := hands.transform * hands.rig.get_bone_global_pose(wrist).origin
	t.check(at.distance_to(pose.origin) < 0.1, "wrist follows the viewmodel")
	hands.empty(player.body)
	hands._process(1.0 / 60.0)
	t.check(not hands.clips.is_playing(), "holstering leaves hands lowered")
	hands.punch()
	t.eq(hands.clips.current_animation, "Punch_L", "second strike")
	hands.free()
	await _done(arena)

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
	# Orbit travel turns the whole body into the stride. This checks the
	# strafe layer with the weapon kept on the first-person aim line.
	a.player.view.set_third_person(false)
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

func test_camera_gait_switch_blends_current_pose() -> void:
	var anim := A.new()
	t.add_child(anim)
	anim.velocity = Vector2(0.7, 2.6)
	anim.moving = 1.0
	for i in 33:
		anim.sample(1.0 / 60.0)
	for use_travel in [true, false, true]:
		var previous := anim.turn.duplicate()
		var hip := anim.hip
		var phase := anim.phase
		anim.use_travel_gaits(use_travel)
		anim.sample(0.0)
		t.eq(anim.phase, phase, "perspective change retains step phase")
		t.check(anim.hip.distance_to(hip) < 0.0001, "perspective change retains evaluated hip")
		for b in previous.size():
			t.check(previous[b].angle_to(anim.turn[b]) < 0.002, "perspective blend starts at current bone %d" % b)
		for i in 4:
			anim.sample(1.0 / 60.0)
	anim.free()

func test_hidden_human_shot_response_expires() -> void:
	var actor := ScavModel.create("hunter")
	t.check(actor != null, "human rig available")
	if actor == null:
		return
	t.add_child(actor)
	var cam := Camera3D.new()
	t.add_child(cam)
	cam.make_current()
	actor.hide()
	actor.schedule.level = 4
	actor.recoil()
	for i in 30:
		actor.animate(1.0 / 60.0, 0.0, Vector3.ZERO)
	t.eq(actor._recoil, 0.0, "offscreen shot accent expires without advancing the skeleton")
	t.eq(actor.schedule.updates, 0, "hidden actor does not spend pose updates")
	actor.free()
	cam.free()

extends RefCounted
## DPM acceptance tests: a real Player on real Jolt collision in the DPM arena.

var t

const Action := DPMState.Action
const Stance := DPMState.Stance

func test_explicit_ladder_route() -> void:
	var a := await _arena()
	await _put(a,"flat")
	var p := a.player
	var empty: Array[Vector3] = []
	t.check(not p.dpm.begin_ladder(empty),"empty ladder route refused")
	var invalid: Array[Vector3] = [Vector3.INF]
	t.check(not p.dpm.begin_ladder(invalid),"nonfinite ladder route refused")
	var far: Array[Vector3] = [p.global_position+Vector3.UP*100]
	t.check(not p.dpm.begin_ladder(far),"oversized ladder segment refused")
	var start := p.global_position
	var route: Array[Vector3] = [start+Vector3.UP*0.8,start+Vector3.UP*0.8+Vector3.RIGHT]
	p.stamina=0
	t.check(not p.dpm.begin_ladder(route),"ladder entry respects stamina")
	p.stamina=p.max_stamina
	t.check(p.dpm.begin_ladder(route),"validated route starts climbing action")
	t.check(not p.dpm.begin_ladder(route),"active climb cannot be replaced")
	for i in 180:
		if p.dpm.state.action!=Action.MANTLE: break
		await t.get_tree().physics_frame
	t.check(p.dpm.state.action==Action.NONE,"completed ladder route returns to free movement")
	t.check(absf(p.global_position.x-start.x-1)<0.05,"climb follows supplied route with real movement")
	await _done(a)

func _arena() -> DPMArena:
	Profile.new_profile()
	var a := DPMArena.new()
	t.add_child(a)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	a.player.intent_override = DPMIntent.new()
	return a

func _done(a: DPMArena) -> void:
	a.queue_free()
	await t.get_tree().process_frame

func _put(a: DPMArena, spot: String, settle := 12) -> void:
	var p := a.player
	p.global_position = a.spots[spot]
	p.velocity = Vector3.ZERO
	p._yaw = 0.0
	p.stamina = p.max_stamina
	p.exhausted = false
	var i: DPMIntent = p.intent_override
	i.move = Vector2.ZERO
	i.sprint = false
	i.crouch = false
	i.yaw = 0.0
	await _run(a, settle)

func _run(a: DPMArena, ticks: int) -> void:
	for n in ticks:
		a.player.intent_override.yaw = a.player._yaw
		await t.get_tree().physics_frame

func _run_up(a: DPMArena, ticks := 75) -> void:
	var i: DPMIntent = a.player.intent_override
	i.move = Vector2(0, -1)
	i.sprint = true
	await _run(a, ticks)

func _approach(a: DPMArena, face_z: float, gap := 0.72) -> void:
	var i: DPMIntent = a.player.intent_override
	i.move = Vector2(0, -1)
	var n := 0
	while a.player.global_position.z > face_z + gap and n < 180:
		await _run(a, 1)
		n += 1

func _flat(p: Player) -> float:
	return Vector2(p.velocity.x, p.velocity.z).length()

func test_omnidirectional_speeds() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	var results := {}
	for key in ["fwd", "side", "back", "diag"]:
		await _put(a, "flat")
		i.move = {"fwd": Vector2(0, -1), "side": Vector2(1, 0), "back": Vector2(0, 1), "diag": Vector2(0.707, -0.707)}[key]
		i.sprint = true
		var start := p.global_position
		await _run(a, 60)
		results[key] = _flat(p)
		var moved := p.global_position - start
		var want := Vector3(i.move.x, 0, i.move.y).normalized()
		t.check(moved.normalized().dot(want) > 0.98, "%s travels in the requested direction" % key)
	t.check(results.fwd > results.side and results.side > results.back, "sprint efficiency falls from forward to lateral to backward: %s" % results)
	t.check(results.back > 2.5, "backward sprinting still works")
	await _done(a)

func test_acceleration_is_progressive_and_responsive() -> void:
	var a: DPMArena = await _arena()
	await _put(a, "flat")
	var i: DPMIntent = a.player.intent_override
	i.move = Vector2(0, -1)
	i.sprint = true
	await _run(a, 6)
	var early := _flat(a.player)
	t.check(early > 1.0, "input produces motion within 0.1 s (got %.2f)" % early)
	t.check(early < 4.5, "speed builds rather than snapping (got %.2f)" % early)
	await _run(a, 60)
	t.check(absf(_flat(a.player) - a.player.dpm.cfg.sprint_speed * a.player.dpm.mods.speed) < 0.2, "reaches sprint speed")
	await _done(a)

func test_stopping_distance_grows_with_speed() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	var dist := {}
	for sprint in [false, true]:
		await _put(a, "flat")
		i.move = Vector2(0, -1)
		i.sprint = sprint
		await _run(a, 50)
		i.move = Vector2.ZERO
		i.sprint = false
		var start := p.global_position
		await _run(a, 50)
		t.check(_flat(p) < 0.05, "comes to rest")
		dist[sprint] = start.distance_to(p.global_position)
	t.check(dist[true] > dist[false] * 1.5, "sprint stops take longer: %s" % dist)
	await _done(a)

func test_turning_bends_momentum() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _run_up_from_flat(a)
	p.intent_override.move = Vector2(1, 0)
	await _run(a, 3)
	t.check(p.velocity.z < -2.0, "forward momentum survives the first ticks of a hard turn")
	await _run(a, 45)
	t.check(p.velocity.x > 3.0 and absf(p.velocity.z) < 0.3, "the body completes the turn")
	await _done(a)

func _run_up_from_flat(a: DPMArena) -> void:
	await _put(a, "flat")
	await _run_up(a, 60)

func test_ramps_and_stairs() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	for spot in ["ramp", "stairs"]:
		await _put(a, spot)
		p.intent_override.move = Vector2(0, -1)
		var peak := 0.0
		for n in 240:
			await _run(a, 1)
			peak = maxf(peak, p.global_position.y)
		t.check(peak > 1.5, "%s can be climbed (peak y %.2f)" % [spot, peak])
	await _done(a)

func test_capsule_respects_ceilings() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _put(a, "low_ceiling")
	await _run(a, 20)
	t.check(p.dpm.state.height <= 1.31, "the capsule cannot stand into a 1.3 m ceiling (%.2f)" % p.dpm.state.height)
	t.eq(p.dpm.state.stance, Stance.CROUCH, "forced into a crouch")
	await _put(a, "crawl")
	await _run(a, 40)
	t.eq(p.dpm.state.stance, Stance.PRONE, "a 0.85 m ceiling forces prone")
	t.check(p.dpm.state.height <= 0.86, "prone capsule fits")
	p.global_position = a.spots.flat
	await _run(a, 60)
	t.eq(p.dpm.state.stance, Stance.STAND, "stands back up in the open")
	t.check(absf(p.dpm.state.height - p.dpm.cfg.stand_height) < 0.01, "full height restored")
	i.prone_pressed = true
	await _run(a, 40)
	t.eq(p.dpm.state.stance, Stance.PRONE, "prone toggles on")
	i.prone_pressed = true
	await _run(a, 50)
	t.eq(p.dpm.state.stance, Stance.STAND, "prone toggles off")
	await _done(a)

func test_stance_change_is_gradual() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "flat", 30)
	p.intent_override.crouch = true
	await _run(a, 2)
	var mid := p.dpm.state.height
	t.check(mid < p.dpm.cfg.stand_height and mid > p.dpm.cfg.crouch_height, "height moves through intermediate values (%.2f)" % mid)
	await _done(a)

func test_jump_keeps_momentum() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _run_up_from_flat(a)
	var before := _flat(p)
	p.intent_override.jump_pressed = true
	await _run(a, 12)
	t.check(not p.is_on_floor(), "airborne")
	t.check(_flat(p) >= before * 0.95, "jump preserves run speed (%.2f -> %.2f)" % [before, _flat(p)])
	await _done(a)

func test_slide_inherits_and_bleeds_speed() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _run_up_from_flat(a)
	var before := _flat(p)
	i.crouch = true
	i.crouch_pressed = true
	await _run(a, 3)
	t.eq(p.dpm.state.action, Action.SLIDE, "crouch at speed starts a slide")
	t.check(_flat(p) >= before, "slide keeps entry momentum")
	await _run(a, 150)
	t.check(p.dpm.state.action != Action.SLIDE, "slide ends")
	t.eq(p.dpm.state.stance, Stance.CROUCH, "slide settles into a crouch")
	await _done(a)

func _slide_length(a: DPMArena, surface: String) -> float:
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _put(a, "surface_" + surface)
	await _run_up(a, 40)
	p.velocity = Vector3(0, 0, -5.5)
	i.move = Vector2.ZERO
	i.sprint = false
	i.crouch = true
	i.crouch_pressed = true
	await _run(a, 2)
	var start := p.global_position
	var ticks := 0
	while p.dpm.state.action == Action.SLIDE and ticks < 240:
		await _run(a, 1)
		ticks += 1
	i.crouch = false
	return start.distance_to(p.global_position)

func test_surfaces_change_slide_distance() -> void:
	var a: DPMArena = await _arena()
	var wet: float = await _slide_length(a, "wet_metal")
	var conc: float = await _slide_length(a, "concrete")
	var mud: float = await _slide_length(a, "mud")
	t.check(wet > conc and conc > mud, "wet metal > concrete > mud (%.2f, %.2f, %.2f)" % [wet, conc, mud])
	await _done(a)

func test_dive_flows_into_prone() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _run_up_from_flat(a)
	var before := _flat(p)
	var stam := p.stamina
	i.dive_pressed = true
	await _run(a, 3)
	t.eq(p.dpm.state.action, Action.DIVE, "dive starts")
	t.check(_flat(p) > before, "dive adds to run momentum")
	t.check(p.stamina < stam, "dive costs stamina")
	i.move = Vector2.ZERO
	i.sprint = false
	await _run(a, 200)
	t.eq(p.dpm.state.stance, Stance.PRONE, "dive ends prone")
	t.check(_flat(p) < 0.1, "belly slide comes to rest")
	await _done(a)

func test_backward_dive_is_a_short_fall() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _put(a, "flat")
	i.move = Vector2(0, 1)
	await _run(a, 20)
	i.dive_pressed = true
	await _run(a, 2)
	t.check(p.velocity.y <= p.dpm.cfg.fall_back_up, "defensive fall stays low")
	t.check(p.velocity.z > 0.0, "falls away from the view")
	await _done(a)

func test_vault_clears_a_barrier_with_momentum() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _put(a, "low_barrier")
	var far: float = a.spots.low_barrier.z - 2.45
	await _approach(a, a.spots.low_barrier.z - 2.2)
	i.jump_pressed = true
	await _run(a, 2)
	t.eq(p.dpm.state.action, Action.VAULT, "a thin barrier is vaulted")
	await _run(a, 80)
	t.check(p.global_position.z < far, "ends beyond the barrier (z %.2f, far face %.2f)" % [p.global_position.z, far])
	t.check(p.global_position.y < 0.2, "lands back on the ground")
	await _done(a)

func test_mantle_onto_platform() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _put(a, "high_ledge")
	await _approach(a, a.spots.high_ledge.z - 2.2)
	i.jump_pressed = true
	await _run(a, 2)
	t.eq(p.dpm.state.action, Action.MANTLE, "a deep ledge is mantled")
	i.move = Vector2.ZERO
	await _run(a, 70)
	t.check(absf(p.global_position.y - 1.7) < 0.08, "stands on the platform (y %.2f)" % p.global_position.y)
	t.check(p.is_on_floor(), "grounded on top")
	await _done(a)

func test_climb_limits() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	var heard: Array = []
	p.condition.notice.connect(func(text: String, _k: String): heard.append(text))
	await _put(a, "tall_wall")
	await _approach(a, a.spots.tall_wall.z - 2.2)
	i.jump_pressed = true
	await _run(a, 60)
	t.check(p.global_position.y < 1.2, "a 3.2 m wall cannot be climbed")
	await _put(a, "no_room")
	await _approach(a, a.spots.no_room.z - 1.35)
	i.jump_pressed = true
	await _run(a, 3)
	t.check(p.dpm.state.action != Action.MANTLE, "no mantle into a space the body cannot fit")
	t.check("No room to climb" in heard, "the failure is explained: %s" % [heard])
	await _done(a)

func test_load_reduces_handling() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	p.dpm.mods.evaluate(p, p.dpm.cfg)
	var light := p.dpm.mods.handling
	for n in 40:
		var s := ItemStack.create("ammo_45")
		if not p.loadout.add_auto(s):
			break
	p.dpm.mods.evaluate(p, p.dpm.cfg)
	t.check(p.dpm.mods.mass > p.dpm.cfg.body_mass, "mass includes carried weight")
	t.check(p.dpm.mods.handling <= light, "more carried mass never improves handling")
	await _done(a)

func test_noise_uses_existing_stimuli() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var radius := {}
	for key in ["surface_grass", "surface_gravel"]:
		await _put(a, key)
		Stimuli.recent.clear()
		await _run_up(a, 70)
		var best := 0.0
		for e in Stimuli.recent:
			if e.source == p and e.kind == "footstep":
				best = maxf(best, e.radius)
		radius[key] = best
	t.check(radius.surface_grass > 0.0, "movement emits a footstep stimulus")
	t.check(radius.surface_gravel > radius.surface_grass, "gravel carries further than grass: %s" % radius)
	await _done(a)

func test_debug_overlay_reports_state() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "low_barrier")
	p._toggle_dpm_debug()
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check(p._dpm_debug._label.text.contains("DPM  Grounded"), "overlay shows the movement mode")
	t.check(p._dpm_debug._label.text.contains("surface concrete"), "overlay shows the surface")
	p._toggle_dpm_debug()
	t.check(p._dpm_debug == null, "overlay toggles off")
	await _done(a)

func test_slide_chains_into_jump() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _run_up_from_flat(a)
	i.crouch = true
	i.crouch_pressed = true
	await _run(a, 8)
	t.eq(p.dpm.state.action, Action.SLIDE, "sliding before the chain")
	var before := _flat(p)
	i.crouch = false
	i.jump_pressed = true
	await _run(a, 4)
	t.check(not p.is_on_floor() and p.velocity.y > 0.0, "slide chains into a jump")
	t.check(_flat(p) >= before * 0.9, "the jump inherits slide speed (%.2f -> %.2f)" % [before, _flat(p)])
	await _done(a)

func test_lateral_and_diagonal_dives() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	for m in [Vector2(1, 0), Vector2(-0.707, -0.707)]:
		await _put(a, "flat", 30)
		i.move = m
		await _run(a, 25)
		i.dive_pressed = true
		await _run(a, 3)
		t.eq(p.dpm.state.action, Action.DIVE, "dive starts for %s" % m)
		var want := Vector3(m.x, 0, m.y).normalized()
		t.check(Vector3(p.velocity.x, 0, p.velocity.z).normalized().dot(want) > 0.95, "dive follows input %s" % m)
		i.move = Vector2.ZERO
		await _run(a, 150)
		i.prone_pressed = true
		await _run(a, 50)
	await _done(a)

# ------------------------------------------------------------------ milestones 4-7

func test_ik_keeps_bone_lengths() -> void:
	for target in [Vector3(0.2, -0.6, 0.1), Vector3(0, -3, 0), Vector3(0.01, -0.01, 0)]:
		var root := Vector3(0, 1, 0)
		var goal: Vector3 = root + target
		var end := DPMIK.reach_point(root, goal, 0.45, 0.4)
		var mid := DPMIK.solve(root, end, 0.45, 0.4, Vector3.FORWARD)
		t.check(absf(root.distance_to(mid) - 0.45) < 0.002, "upper bone length holds for %s" % target)
		t.check(absf(mid.distance_to(end) - 0.4) < 0.002, "lower bone length holds for %s" % target)
	var knee := DPMIK.solve(Vector3(0, 1, 0), Vector3(0, 0.3, 0), 0.45, 0.45, Vector3.FORWARD)
	t.check(knee.z < -0.05, "the joint bends toward its pole")

func _pose_ticks(a: DPMArena, ticks: int) -> void:
	for n in ticks:
		a.player.intent_override.yaw = a.player._yaw
		await t.get_tree().physics_frame
		a.player.body.update_pose(1.0 / 60.0, a.player.global_position)

func test_feet_stay_planted_and_track_stairs() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "flat", 20)
	await _pose_ticks(a, 20)
	var i: DPMIntent = p.intent_override
	i.move = Vector2(0, -1)
	await _pose_ticks(a, 30)
	var slip := 0.0
	var steps := 0
	var f: DPMBody.Foot = p.body.feet[0]
	for n in 90:
		var before := f.plant
		var locked := not f.swinging
		await _pose_ticks(a, 1)
		if locked and f.swinging:
			steps += 1
		if locked and not f.swinging:
			slip = maxf(slip, before.distance_to(f.plant))
	t.check(steps >= 2, "the foot keeps stepping while walking (%d)" % steps)
	t.check(slip < 0.001, "a planted foot does not slide (max %.4f m)" % slip)
	await _put(a, "stairs", 20)
	i.move = Vector2(0, -1)
	var highest := 0.0
	for n in 130:
		await _pose_ticks(a, 1)
		for foot in p.body.feet:
			if not foot.swinging:
				highest = maxf(highest, foot.plant.y)
	t.check(highest > 0.5, "planted feet climb the treads (highest %.2f)" % highest)
	await _done(a)

func test_gait_keeps_feet_grounded_and_in_reach() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	for sprint in [false, true]:
		await _put(a, "flat", 20)
		await _pose_ticks(a, 20)
		i.move = Vector2(0, -1)
		i.sprint = sprint
		await _pose_ticks(a, 40)
		var b: DPMBody = p.body
		var planted := 0
		var samples := 0
		var far := 0.0
		for n in 80:
			p.stamina = p.max_stamina
			await _pose_ticks(a, 1)
			var inv := b.global_transform.affine_inverse()
			for foot in b.feet:
				samples += 1
				if not foot.swinging:
					planted += 1
					far = maxf(far, absf((inv * foot.plant).z))
		var label := "sprint" if sprint else "walk"
		var share := float(planted) / samples
		t.check(absf(share - b._duty) < 0.1, "%s ground contact follows the gait (%.2f, wanted %.2f)" % [label, share, b._duty])
		t.check(far < b._stance_len * 0.5 + 0.15, "%s planted foot stays in reach (%.2f m)" % [label, far])
		t.check(b._rate * 2.0 < 3.8, "%s cadence stays human (%.2f steps/s)" % [label, b._rate * 2.0])
		i.move = Vector2.ZERO
		i.sprint = false
	await _done(a)

## Runs the pose for some ticks and returns the farthest any foot got from its hip, level.
func _leg_spread(a: DPMArena, ticks: int) -> float:
	var b: DPMBody = a.player.body
	var far := 0.0
	for n in ticks:
		a.player.stamina = a.player.max_stamina
		await _pose_ticks(a, 1)
		var inv := b.global_transform.affine_inverse()
		for i in 2:
			var hip: Vector3 = b.joints["hip_l" if i == 0 else "hip_r"]
			var foot: Vector3 = inv * b.feet[i].plant
			far = maxf(far, Vector2(foot.x - hip.x, foot.z - hip.z).length())
	return far

func test_legs_stay_under_the_body_in_every_direction() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	for mode in ["walk", "sprint", "crouch"]:
		for n in 8:
			var dir := Vector2(0, -1).rotated(n * PI / 4.0)
			await _put(a, "flat", 20)
			i.crouch = mode == "crouch"
			i.sprint = mode == "sprint"
			await _pose_ticks(a, 20)
			i.move = dir
			var far := await _leg_spread(a, 90)
			t.check(far < 0.56, "%s %d deg: feet stay near the hips (%.2f m)" % [mode, n * 45, far])
			t.check(p.body._rate * 2.0 < 3.8, "%s %d deg: cadence stays human (%.2f)" % [mode, n * 45, p.body._rate * 2.0])
	await _done(a)

func test_legs_keep_up_with_starts_stops_and_reversals() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _put(a, "flat", 20)
	await _pose_ticks(a, 20)
	i.move = Vector2(1, 0)
	var first := -1
	for n in 12:
		await _pose_ticks(a, 1)
		if first < 0 and (p.body.feet[0].swinging or p.body.feet[1].swinging):
			first = n
	t.check(first >= 0 and first <= 3, "the first step begins at once (tick %d)" % first)
	var far := 0.0
	for n in 6:
		i.move.x = -i.move.x
		far = maxf(far, await _leg_spread(a, 22))
	t.check(far < 0.6, "legs follow left-right reversals (%.2f m)" % far)
	i.move = Vector2.ZERO
	far = await _leg_spread(a, 40)
	t.check(far < 0.6, "legs follow a stop (%.2f m)" % far)
	far = await _leg_spread(a, 5)
	t.check(far < 0.3, "the feet settle under the body (%.2f m)" % far)
	await _done(a)

func test_strafing_turns_the_hips_but_not_the_aim() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "flat", 20)
	await _pose_ticks(a, 20)
	p.intent_override.move = Vector2(1, 0)
	await _pose_ticks(a, 50)
	var j := p.body.joints
	t.check(absf(p.body._hip_yaw) > 0.6, "hips turn toward a strafe (%.2f)" % p.body._hip_yaw)
	t.check((j.aim_basis as Basis).z.angle_to(Vector3.BACK) < 0.02, "the weapon still points where the camera does")
	t.check((j.torso as Basis).x.angle_to(Vector3.RIGHT) < 0.35, "the chest keeps facing the aim")
	await _done(a)

func test_planted_boots_do_not_spin_in_place() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "flat", 20)
	await _pose_ticks(a, 30)
	var f: DPMBody.Foot = p.body.feet[0]
	var held := f.yaw
	p._yaw = 0.25
	await _pose_ticks(a, 30)
	t.check(absf(f.yaw - held) < 0.01, "a small turn leaves the boots planted")
	p._yaw = 1.4
	var stepped := false
	for n in 60:
		await _pose_ticks(a, 1)
		stepped = stepped or f.swinging
	t.check(stepped, "a large turn steps around")
	t.check(absf(wrapf(f.yaw - p.dpm.state.body_yaw, -PI, PI)) < p.dpm.cfg.foot_yaw_limit, "toes come back in line")
	await _done(a)

func test_stairs_keep_the_pelvis_steady_and_walls_stop_feet() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var b: DPMBody = p.body
	await _put(a, "stairs", 20)
	await _pose_ticks(a, 20)
	p.intent_override.move = Vector2(0, -1)
	var jump := 0.0
	var low := INF
	var last := b.global_position.y + float(b.joints.pelvis.y)
	for n in 85:
		await _pose_ticks(a, 1)
		var y := b.global_position.y + float(b.joints.pelvis.y)
		jump = maxf(jump, absf(y - last))
		low = minf(low, b.joints.pelvis.y)
		last = y
	t.check(jump < 0.12, "the pelvis does not hop with each tread (%.3f m)" % jump)
	t.check(low > 0.3, "climbing does not fold the body down (%.2f m)" % low)
	await _put(a, "corridor", 20)
	await _pose_ticks(a, 20)
	p.global_position.z = 24.0
	p.intent_override.move = Vector2(1, 0)
	await _pose_ticks(a, 30)
	var out := 0.0
	for n in 40:
		await _pose_ticks(a, 1)
		for foot in b.feet:
			out = maxf(out, foot.plant.x)
	t.check(out < 30.45, "feet stay on this side of a wall (%.2f)" % out)
	await _done(a)

func test_body_leans_with_real_acceleration() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "flat", 40)
	t.check(p.dpm.state.balance > 0.95, "standing still is steady (%.2f)" % p.dpm.state.balance)
	p.intent_override.move = Vector2(0, -1)
	p.intent_override.sprint = true
	await _run(a, 7)
	t.check(p.dpm.state.lean.y > 0.05, "leans forward into acceleration")
	t.check(p.dpm.state.balance < 0.95, "acceleration costs balance")
	await _run(a, 80)
	t.check(p.dpm.state.balance > 0.9, "balance returns at constant speed (%.2f)" % p.dpm.state.balance)
	await _done(a)

func test_pack_moves_center_of_mass() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	p.dpm.mods._evaluate_equipment(p, p.dpm.cfg)
	var worn := p.dpm.mods.com_raise
	p.loadout.unequip("backpack")
	p.loadout.unequip("rig")
	p.dpm.mods._evaluate_equipment(p, p.dpm.cfg)
	t.check(worn > p.dpm.mods.com_raise, "worn gear raises the center of mass")
	await _done(a)

func test_perspective_switch_changes_nothing_physical() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _run_up_from_flat(a)
	i.crouch = true
	i.crouch_pressed = true
	await _run(a, 6)
	t.eq(p.dpm.state.action, Action.SLIDE, "mid-slide")
	var v := p.velocity
	var pos := p.global_position
	var stamina := p.stamina
	p.view.toggle()
	t.check(p.view.third_person, "switches to third person")
	t.eq(p.velocity, v, "velocity unchanged")
	t.eq(p.global_position, pos, "position unchanged")
	t.eq(p.stamina, stamina, "stamina unchanged")
	await _run(a, 2)
	t.eq(p.dpm.state.action, Action.SLIDE, "the slide continues")
	t.check(p.view.chase.current, "chase camera is live")
	t.check(not p.weapons.viewmodel.visible, "first-person viewmodel hidden")
	p.view.toggle()
	await _run(a, 2)
	t.check(p.camera.current and p.weapons.viewmodel.visible, "first person restored")
	t.eq(p.camera.rotation, Vector3.ZERO, "aim camera returns to the head axis")
	await _done(a)

func test_third_person_aim_converges_on_crosshair() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "tall_wall", 20)
	p.view.set_third_person(true)
	await _run(a, 4)
	var c := p.dpm.cfg
	var b := Basis(Vector3.UP, p._yaw) * Basis(Vector3.RIGHT, p._pitch)
	var from: Vector3 = p.global_position + Vector3.UP * (p.dpm.state.eye + c.chase_height) + b * (Vector3(c.chase_shoulder, 0, c.chase_distance) * (p.view._boom / c.chase_distance))
	var space := p.get_world_3d().direct_space_state
	var q1 := PhysicsRayQueryParameters3D.create(from, from + b * Vector3.FORWARD * 50.0, 1)
	q1.exclude = [p.get_rid()]
	var q2 := PhysicsRayQueryParameters3D.create(p.eye_pos(), p.eye_pos() + p.look_dir() * 50.0, 1)
	q2.exclude = [p.get_rid()]
	var crosshair := space.intersect_ray(q1)
	var shot := space.intersect_ray(q2)
	t.check(not crosshair.is_empty() and not shot.is_empty(), "both rays reach the wall")
	if not crosshair.is_empty() and not shot.is_empty():
		t.check(crosshair.position.distance_to(shot.position) < 0.03, "the shot lands under the crosshair (off by %.3f)" % crosshair.position.distance_to(shot.position))
	await _done(a)

func test_chase_camera_stays_out_of_walls() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "corridor", 10)
	p.global_position = Vector3(30, 0.02, 24)
	p._yaw = PI * 0.5
	p.view.set_third_person(true)
	await _run(a, 10)
	t.check(p.view._boom < p.dpm.cfg.chase_distance * 0.5, "boom shortens against a wall (%.2f)" % p.view._boom)
	await _done(a)

func test_weapon_trails_acceleration() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "flat", 30)
	p.intent_override.move = Vector2(1, 0)
	var moved := 0.0
	var w := DPMWeapon.new()
	for n in 12:
		await _run(a, 1)
		w.update(1.0 / 60.0, p.dpm.state, p.dpm.cfg, 3.0, 0.0, 0.0)
		moved = minf(moved, w.pos.x)
	t.check(moved < -0.002, "weapon lags opposite a rightward push (%.4f)" % moved)
	await _done(a)

func test_limb_hit_regions() -> void:
	var r := Vector3.RIGHT
	t.eq(LimbInjuries.hit_region(r, Vector3.FORWARD, 0.2), "leg_r", "low frontal hit lands on a leg")
	t.eq(LimbInjuries.hit_region(r, Vector3.FORWARD, 0.6), "torso", "frontal mid hit lands on the torso")
	t.eq(LimbInjuries.hit_region(r, Vector3.RIGHT, 0.6), "arm_l", "blow travelling right hits the left arm")
	t.eq(LimbInjuries.hit_region(r, Vector3.LEFT, 0.85), "shoulder_r", "high blow from the right hits the right shoulder")

func test_leg_injury_slows_and_limits() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var clean := p.speed_mult()
	p.dpm.mods.evaluate(p, p.dpm.cfg)
	var jump := p.dpm.mods.jump
	var bal := p.dpm.mods.balance
	Profile.injuries.leg_l = 0.8
	p.dpm.mods.evaluate(p, p.dpm.cfg)
	t.check(p.speed_mult() < clean * 0.8, "a crippled leg slows movement")
	t.check(p.dpm.mods.jump < jump, "a crippled leg weakens the jump")
	t.check(p.dpm.mods.balance < bal, "a crippled leg costs balance")
	t.check(not p.dpm.mods.can_sprint, "a crippled leg prevents sprinting")
	await _put(a, "flat", 4)
	await _run_up(a, 30)
	t.check(not p.sprinting, "the solver refuses the sprint")
	await _done(a)

func test_arm_shoulder_torso_injuries() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var sway := p.condition.sway_mult()
	p.dpm.mods.evaluate(p, p.dpm.cfg)
	var handling := p.dpm.mods.handling
	Profile.injuries.arm_r = 0.8
	Profile.injuries.shoulder_r = 0.5
	Profile.injuries.torso = 0.6
	p.dpm.mods.evaluate(p, p.dpm.cfg)
	t.check(p.condition.sway_mult() > sway * 1.4, "arm and shoulder injuries add sway")
	t.check(p.dpm.mods.handling < handling, "torso injury reduces handling")
	t.check(LimbInjuries.drain_mult(Profile.injuries) > 1.2, "torso injury raises exertion")
	t.eq(p.dpm.mods.max_ledge, p.dpm.cfg.mantle_max_bulky, "a crippled arm limits climbing")
	Profile.injuries.arm_l = 0.9
	p.dpm.mods.evaluate(p, p.dpm.cfg)
	t.eq(p.dpm.mods.max_ledge, p.dpm.cfg.ledge_both_arms, "two crippled arms limit it further")
	await _done(a)

func test_damage_creates_injuries_and_kit_treats_them() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var heard: Array = []
	p.condition.notice.connect(func(text: String, _k: String): heard.append(text))
	var info := DamageInfo.melee(20.0, p.global_position + Vector3.UP * 0.3, Vector3.FORWARD, null)
	info.limb = "leg_r"
	p.apply_damage(info)
	t.check(LimbInjuries.sev(Profile.injuries, "leg_r") >= LimbInjuries.HURT, "a solid hit injures the region")
	t.check("Right leg injured" in heard, "the player is told: %s" % [heard])
	Profile.health = Profile.max_health()
	var kit := ItemStack.create("med_kit")
	t.eq(p.condition.can_use(kit), "", "a kit can treat an injury at full health")
	var before := LimbInjuries.sev(Profile.injuries, "leg_r")
	p.loadout.add_auto(kit)
	p.condition.start_use(kit)
	p.condition.use_t = 99.0
	p.condition._update_item_use(0.016)
	t.check(LimbInjuries.sev(Profile.injuries, "leg_r") < before, "the kit reduces the injury")
	await _done(a)

func test_hard_fall_hurts_legs() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "flat", 5)
	p.global_position += Vector3.UP * 7.5
	await _run(a, 90)
	t.check(LimbInjuries.sev(Profile.injuries, "leg_l") > 0.0, "a long fall injures the legs")
	t.eq(LimbInjuries.sev(Profile.injuries, "arm_l"), 0.0, "and leaves the arms alone")
	await _done(a)

func test_injuries_persist_and_settle() -> void:
	Profile.new_profile()
	Profile.injuries.leg_l = 0.6
	var d := Profile.to_dict()
	Profile.new_profile()
	t.eq(Profile.injuries.leg_l, 0.0, "new profile is unhurt")
	Profile.from_dict(d)
	t.check(absf(Profile.injuries.leg_l - 0.6) < 0.001, "injuries survive save and load")
	var old := Profile.to_dict()
	old.erase("injuries")
	Profile.from_dict(old)
	t.eq(Profile.injuries.leg_l, 0.0, "older saves load with no injuries")
	Profile.injuries.leg_l = 0.6
	Profile.apply_raid_result({"outcome": "extracted", "duration": 1.0, "kills": {}})
	t.check(Profile.injuries.leg_l < 0.6 and Profile.injuries.leg_l > 0.0, "time between raids helps")
	Profile.injuries.leg_l = 0.6
	Profile.apply_raid_result({"outcome": "died", "duration": 1.0, "kills": {}})
	t.eq(Profile.injuries.leg_l, 0.0, "death resets injuries")
	Profile.new_profile()

func test_shove_staggers_but_light_shove_does_not() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "flat", 30)
	p.dpm.apply_knockback(Vector3(1.0, 0, 0))
	await _run(a, 1)
	t.check(p.dpm.state.action != Action.STAGGER, "a light shove does not stagger")
	await _run(a, 30)
	p.dpm.apply_knockback(Vector3(6.5, 2.0, 0))
	t.eq(p.dpm.state.action, Action.STAGGER, "a heavy blow staggers")
	await _run(a, 80)
	t.eq(p.dpm.state.action, Action.NONE, "the body recovers on its own")
	await _done(a)

func test_helix_movement_keys_are_neutral_by_default() -> void:
	for key in ["handling_mult", "balance_mult", "recovery_mult", "stagger_resist_mult"]:
		t.check(HelixEffects.is_known(key), "%s is a HELIX effect" % key)
		t.eq(HelixEffects.default_value(key), 1.0, "%s is neutral by default" % key)

func test_swimming_floats_and_blocks_weapons() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "pool", 120)
	t.check(p.swimming(), "deep water starts swimming")
	t.check(p.traversing(), "weapons are unusable while swimming")
	t.check(not p.condition.underwater, "floating keeps the head above water (depth %.2f)" % p.dpm.state.water_depth)
	t.eq(p.condition.oxygen, 100.0, "so no oxygen is spent")
	await _done(a)

func test_diving_drains_oxygen_and_surfacing_restores_it() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _put(a, "pool", 60)
	i.crouch = true
	await _run(a, 180)
	t.check(p.condition.underwater, "crouch sinks below the surface")
	var low := p.condition.oxygen
	t.check(low < 95.0, "oxygen drains under water (%.0f)" % low)
	i.crouch = false
	i.jump_held = true
	await _run(a, 150)
	i.jump_held = false
	await _run(a, 90)
	t.check(not p.condition.underwater, "jump swims back up")
	t.check(p.condition.oxygen > low, "and air comes back")
	t.check(p.global_position.y < 1.6, "without leaving the water upward (%.2f)" % p.global_position.y)
	await _done(a)

func test_out_of_air_drowns() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "pool", 30)
	p.intent_override.crouch = true
	await _run(a, 90)
	p.condition.oxygen = 0.0
	var hp := Profile.health
	await _run(a, 60)
	t.check(Profile.health < hp - 3.0, "no air costs health (%.0f from %.0f)" % [Profile.health, hp])
	Profile.health = 0.5
	await _run(a, 30)
	t.check(p.dead, "and eventually kills")
	t.eq(String(p.get_meta("death_cause", "")), "drowning", "recorded as drowning")
	await _done(a)

func test_climbing_out_of_water() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	var i: DPMIntent = p.intent_override
	await _put(a, "pool", 60)
	i.move = Vector2(0, -1)
	await _run(a, 150)
	p.stamina = 0.5
	p.exhausted = true
	i.move = Vector2.ZERO
	i.jump_pressed = true
	await _run(a, 150)
	t.check(p.global_position.y > 2.9, "even exhausted, jump at the rim climbs out (%s)" % p.global_position)
	t.check(not p.swimming(), "and swimming ends")
	await _done(a)

func test_overload_sinks_the_swimmer() -> void:
	var a: DPMArena = await _arena()
	var p := a.player
	await _put(a, "pool", 60)
	p.loadout.hands = ItemStack.create("val_centrifuge")
	p.intent_override.jump_held = true
	await _run(a, 180)
	t.check(p.condition.underwater, "bulky salvage drags the swimmer under even when kicking")
	p.loadout.hands = null
	await _done(a)

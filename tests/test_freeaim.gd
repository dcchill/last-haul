extends RefCounted
## Free-aim maths and handling profiles (no scene needed), plus weapon/shot agreement on a real Player.

var t

func _fa(h := 12.0, v := 8.0) -> DPMFreeAim:
	var f := DPMFreeAim.new()
	f.limit = Vector2(h, v)
	f.target_limit = f.limit
	return f

func test_micro_adjust_moves_only_weapon() -> void:
	var f := _fa()
	var cam := f.feed(Vector2(2.0, 1.0))
	t.eq(cam, Vector2.ZERO, "inside the soft region the camera does not move")
	t.eq(f.intended, Vector2(2.0, 1.0), "weapon takes all the input")

func test_looking_around_is_never_deadzoned() -> void:
	var f := _fa()
	f.base_share = 0.45
	var cam := f.feed(Vector2(1.0, 0.0))
	t.check(cam.x > 0.4, "camera responds from the first movement (%.2f of 1.0)" % cam.x)
	t.check(f.intended.x > 0.4, "weapon still moves independently")
	var total := cam
	for i in 100:
		total += f.feed(Vector2(0.5, 0.0))
	t.check(absf(total.x + f.intended.x - 51.0) < 0.01, "no input is lost")

func test_camera_share_is_continuous() -> void:
	var f := _fa()
	var prev := 0.0
	for i in 101:
		var r := i / 100.0 * 1.2
		var s := f.camera_share(r)
		t.check(s >= prev - 1e-6 and absf(s - prev) < 0.12, "share monotonic and smooth at r=%.2f" % r)
		prev = s
	t.check(f.camera_share(0.65) == 0.0 and f.camera_share(1.0) == 1.0, "share runs 0..1 across the soft band")

func test_unlimited_turning_beyond_boundary() -> void:
	var f := _fa()
	var total := Vector2.ZERO
	for i in 400:
		total += f.feed(Vector2(0.5, 0.0))
	t.check(f.radius(f.intended) <= 1.0001, "weapon never leaves the ellipse")
	t.check(absf(total.x + f.intended.x - 200.0) < 0.01, "every degree of input is either weapon or camera (200 total)")
	t.check(total.x > 180.0, "camera follows continuously past the boundary")

func test_ellipse_is_elliptical() -> void:
	var f := _fa(12.0, 8.0)
	for i in 100:
		f.feed(Vector2(0.0, 0.5))
	t.check(f.intended.y > 6.8 and f.intended.y <= 8.0 and absf(f.intended.x) < 0.01, "vertical limit is 8 (reached %.2f)" % f.intended.y)
	f.reset()
	for i in 100:
		f.feed(Vector2(0.5, 0.0))
	t.check(f.intended.x > 10.2 and f.intended.x <= 12.0, "horizontal limit is 12 (reached %.2f)" % f.intended.x)

func test_inward_motion_never_moves_camera() -> void:
	var f := _fa()
	f.intended = Vector2(11.0, 0.0)
	t.eq(f.feed(Vector2(-3.0, 0.0)), Vector2.ZERO, "moving back toward centre is all weapon")

func test_spring_frame_rate_independent() -> void:
	var out := []
	for fps: int in [30, 60, 120, 240]:
		var f := _fa()
		f.freq = 9.0
		f.damping = 0.9
		f.intended = Vector2(8.0, 4.0)
		var dt: float = 1.0 / fps
		for i in int(fps * 0.25):
			f.step(dt)
		out.append(f.actual)
	for i in out.size():
		t.check(out[i].distance_to(out[3]) < 0.15, "same position after 0.25s at fps index %d" % i)

func test_spring_settles_without_ringing() -> void:
	var f := _fa()
	f.freq = 9.0
	f.damping = 0.8
	f.intended = Vector2(10.0, 0.0)
	var peak := 0.0
	for i in 120:
		f.step(1.0 / 60.0)
		peak = maxf(peak, f.actual.x)
	t.check(peak < 10.0 * 1.2, "pistol-like spring overshoots under 20%% (peak %.2f)" % peak)
	t.check(f.actual.distance_to(f.intended) < 0.01 and f.velocity.length() < 0.05, "settles within 2s")

func test_ads_boundary_shrink_is_handed_to_camera() -> void:
	var f := _fa()
	f.intended = Vector2(10.0, 0.0)
	f.target_limit = Vector2(2.0, 1.5)
	var cam := 0.0
	for i in 120:
		cam += f.step(1.0 / 60.0).x
	t.check(f.radius(f.intended) < 1.02, "weapon pulled inside the ADS region")
	t.check(cam > 7.0, "camera absorbed the offset instead of snapping (%.2f)" % cam)

func _heavy(cls: String, kg: float) -> DPMFreeAim:
	var p := DPMHandling.profile({"model": cls}, kg, 0.0, DPMHandling.prefs({}))
	var f := _fa()
	f.freq = p.freq
	f.damping = p.damping
	f.drag = p.drag
	f.max_dev = p.max_dev
	return f

func test_heavy_guns_overshoot_more_than_light() -> void:
	var peaks := {}
	for row in [["pistol", 0.9], ["ak47", 3.4], ["parallax", 5.8]]:
		var f := _heavy(row[0], row[1])
		f.intended = Vector2(10.0, 0.0)
		var peak := 0.0
		for i in 240:
			f.step(1.0 / 120.0)
			peak = maxf(peak, f.actual.x)
		peaks[row[0]] = peak
	t.check(peaks.parallax > 10.8, "LMG visibly overshoots (%.2f)" % peaks.parallax)
	t.check(peaks.parallax > peaks.ak47 and peaks.ak47 > peaks.pistol, "more overshoot with weight")

func test_turning_drags_heavy_weapon_behind() -> void:
	var lag := {}
	for row in [["pistol", 0.9], ["parallax", 5.8]]:
		var f := _heavy(row[0], row[1])
		f.limit = Vector2(0.01, 0.01)
		f.target_limit = f.limit
		var worst := 0.0
		for i in 120:
			var cam := f.feed(Vector2(0.6, 0.0))
			f.step(1.0 / 120.0)
			worst = maxf(worst, absf(f.actual.x - f.intended.x))
		lag[row[0]] = worst
	t.check(lag.parallax > 1.0, "LMG trails a sustained turn (%.2f deg)" % lag.parallax)
	t.check(lag.parallax > lag.pistol * 1.5, "heavier trails further")
	t.check(lag.parallax <= 12.001, "lag stays capped")

func test_input_is_never_delayed() -> void:
	var f := _heavy("parallax", 5.8)
	f.feed(Vector2(3.0, 1.0))
	t.eq(f.intended, Vector2(3.0, 1.0), "intended aim equals input immediately, only the physical weapon lags")

func test_shot_recoil_keeps_sights_stable() -> void:
	for ads in [0.0, 1.0]:
		var pw := PlayerWeapons.new()
		pw.player = Player.new()
		pw.stack = ItemStack.create("smg_hornet")
		pw.wdef = {"recoil_v": 2.0, "recoil_h": 1.0, "recoil_recover": 6.0, "mode": "semi"}
		pw.ads_t = ads
		pw._apply_shot_recoil()
		var rise := rad_to_deg(pw.player._pitch)
		var peak_pitch := 0.0
		var peak_back := 0.0
		for frame in 60:
			pw._step_springs(Vector3.ZERO, Vector3.ZERO, 1.0 / 60.0)
			pw._recover_recoil(1.0 / 60.0)
			peak_pitch = maxf(peak_pitch, rad_to_deg(absf(pw._spr_rot.x)))
			peak_back = maxf(peak_back, pw._spr_pos.z)
		t.check(rise > 0.0 and rise < (1.05 if ads else 1.55), "limited camera kick")
		t.check(peak_pitch < (0.25 if ads else 0.9), "limited extra tilt")
		t.check(peak_back < (0.004 if ads else 0.015), "limited travel towards camera")
		t.check(is_equal_approx(rad_to_deg(pw.player._pitch), rise * 0.1), "most vertical kick recovers")
		pw.player.free()
		pw.free()

func test_kick_never_moves_intended_and_is_bounded() -> void:
	var f := _fa()
	for i in 60:
		f.kick(Vector2(0.0, 400.0))
		f.step(1.0 / 60.0)
	t.eq(f.intended, Vector2.ZERO, "recoil leaves the intended aim alone")
	t.check(f.actual.length() <= f.max_dev + 0.001, "muzzle flip is bounded")

func test_classes_are_distinct_and_in_range() -> void:
	var rows := {}
	for m in ["pistol", "smg", "ak47", "shotgun", "rem700", "parallax"]:
		var w := {"model": m, "handling": 1.0}
		var kg: float = {"pistol": 0.9, "smg": 2.7, "ak47": 3.4, "shotgun": 3.6, "rem700": 3.0, "parallax": 5.8}[m]
		var p := DPMHandling.profile(w, kg, 0.0, DPMHandling.prefs({}))
		rows[m] = p
		t.check(p.freq >= 2.2 and p.freq <= 12.0, "%s frequency in range (%.2f)" % [m, p.freq])
		t.check(p.damping >= 0.5 and p.damping <= 1.0, "%s damping in range" % m)
	t.check(rows.pistol.freq > rows.smg.freq and rows.smg.freq > rows.ak47.freq, "lighter weapons respond faster")
	t.check(rows.ak47.freq > rows.parallax.freq, "LMG is slowest")
	t.check(rows.pistol.limit.x > rows.ak47.limit.x and rows.ak47.limit.x > rows.parallax.limit.x, "free-aim range narrows with weight")
	t.eq(rows.pistol.limit, Vector2(15.0, 10.0), "pistol is wide")

func test_default_numbers_match_spec() -> void:
	var p := DPMHandling.profile({"model": "ak47"}, 3.0, 0.0, DPMHandling.prefs({}))
	t.check(absf(p.limit.x - 12.0) < 0.01 and absf(p.limit.y - 8.0) < 0.01, "hybrid assault rifle is ±12/±8")
	var a := DPMHandling.profile({"model": "ak47"}, 3.0, 1.0, DPMHandling.prefs({}))
	t.check(a.limit.x <= 2.01 and a.limit.y <= 1.51, "ADS region is ±2/±1.5 or tighter")
	t.check(DPMHandling.data().free_aim.soft_threshold == 0.65 and DPMHandling.data().free_aim.hip_autocenter == 0.0, "soft 65%, no autocenter")

func test_presets_and_centered_option() -> void:
	var w := {"model": "ak47"}
	var trad := DPMHandling.profile(w, 3.0, 0.0, DPMHandling.prefs({"aim_preset": "traditional"}))
	var hyb := DPMHandling.profile(w, 3.0, 0.0, DPMHandling.prefs({"aim_preset": "hybrid"}))
	var imm := DPMHandling.profile(w, 3.0, 0.0, DPMHandling.prefs({"aim_preset": "immersive"}))
	t.check(trad.limit.x < hyb.limit.x and hyb.limit.x < imm.limit.x, "traditional < hybrid < immersive")
	var cen := DPMHandling.profile(w, 3.0, 0.0, DPMHandling.prefs({"aim_centered": true}))
	t.check(cen.limit.x < 0.1, "centered option removes free aim")

func test_modifier_stacking_is_capped() -> void:
	var w := {"model": "ak47"}
	var pf := DPMHandling.prefs({})
	var bad := DPMHandling.profile(w, 3.0, 0.0, pf, {"freq_mult": 0.01, "free_mult": 0.01})
	var base := DPMHandling.profile(w, 3.0, 0.0, pf)
	t.check(bad.freq >= 2.2, "frequency never drops under the floor")
	t.check(bad.limit.x >= base.limit.x * 0.55 - 0.01, "free range keeps at least 55%")
	var good := DPMHandling.profile(w, 3.0, 0.0, pf, {"freq_mult": 9.0, "free_mult": 9.0})
	t.check(good.freq <= 12.0 and good.limit.x <= base.limit.x * 1.25 + 0.01, "bonuses are capped too")

func test_weapon_class_resolution() -> void:
	t.eq(DPMHandling.weapon_class({"model": "unknown"}, 0.8), "pistol", "weight fallback")
	t.eq(DPMHandling.weapon_class({"model": "ak47", "handling_class": "lmg"}, 3.0), "lmg", "explicit class wins")

# ------------------------------------------------------------------ on a real player

func _raid(id := "rifle_ak47") -> Raid:
	Profile.new_profile()
	var gun := ItemStack.create(id)
	gun.rounds = int(gun.def().weapon.mag)
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary", gun)
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(1, []))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	# Free aim is available in first person. Start there regardless of
	# the saved camera preference, before the weapon settles.
	r.player.view.set_third_person(false)
	for e in r.infected + r.scavengers:
		e.queue_free()
	for i in 90:
		await t.get_tree().process_frame
	return r

func _free_held(on: bool) -> void:
	if on:
		Input.action_press("free_aim")
	else:
		Input.action_release("free_aim")

func _mouse(p: Player, deg: Vector2, n: int) -> void:
	for i in n:
		var cam := p.weapons.free_input(deg)
		p.turn_camera(cam)
		await t.get_tree().process_frame

func test_visible_weapon_matches_shot_direction() -> void:
	var r := await _raid()
	var p: Player = r.player
	var w := p.weapons
	t.check(w._free_active, "free aim active with a weapon drawn")
	_free_held(true)
	await _mouse(p, Vector2(0.4, 0.2), 20)
	for i in 40:
		await t.get_tree().process_frame
	t.check(absf(w.aim.actual.x) > 3.0, "weapon moved independently (%.1f deg)" % w.aim.actual.x)
	var yaw_before := p._yaw
	var visible_fwd: Vector3 = -w.model.global_basis.z
	var shot := (-w.aim_basis().z).normalized()
	t.check(rad_to_deg(visible_fwd.angle_to(shot)) < 4.0, "viewmodel bore agrees with shot direction (%.2f deg apart)" % rad_to_deg(visible_fwd.angle_to(shot)))
	t.check(rad_to_deg((-p.camera.global_basis.z).angle_to(shot)) > 3.0, "shot direction is not silently the screen centre")
	var origin := w.muzzle_origin()
	t.check(origin.distance_to(p.eye_pos()) > 0.1, "hip shots start at the muzzle (%.2f m from eye)" % origin.distance_to(p.eye_pos()))
	# Push on: the camera must keep turning.
	await _mouse(p, Vector2(0.5, 0.0), 120)
	t.check(absf(p._yaw - yaw_before) > deg_to_rad(30.0), "camera keeps turning past the boundary")
	# Released: normal aim, the camera takes the weapon's offset and the region closes.
	_free_held(false)
	for i in 120:
		await t.get_tree().process_frame
	t.check(w.aim.limit.x < 0.5, "without the free-aim key the region closes (%.2f)" % w.aim.limit.x)
	t.check(absf(w.aim.intended.x) < 0.3, "camera took over the weapon's offset")
	r.queue_free()
	await t.get_tree().process_frame

func test_projectiles_launch_at_the_held_muzzle() -> void:
	var r := await _raid()
	var p := r.player
	var w := p.weapons
	var ballistics := r.ballistics
	w.set_process(false)
	ballistics.set_physics_process(false)
	for ads in [0.0, 1.0]:
		w.ads_t = ads
		w._free_active = false
		w._animate(1.0 / 60.0)
		var muzzle := w.flash.global_position
		w._fire()
		var shot: Dictionary = ballistics._projectiles.back()
		t.eq(shot.pos, muzzle, "first-person projectile starts at the muzzle (ADS %.1f)" % ads)
		t.eq(shot.vis_start, muzzle, "the tracer and projectile share the same origin")
	p.view.set_third_person(true)
	p.view.physics_update(1.0 / 60.0)
	p.body.update_pose(0.0, p.global_position)
	var world_muzzle := p.body.global_transform * (p.body._weapon_pose(p.body.joints) * w.flash.position)
	var chase_aim := p.view.muzzle_aim(world_muzzle, p.look_dir())
	t.check(p.view._has_aim_target and chase_aim.is_equal_approx(world_muzzle.direction_to(p.view._aim_target)), "the body muzzle aims at the chase crosshair's target")
	w._fire()
	t.check((ballistics._projectiles.back().pos as Vector3).is_equal_approx(world_muzzle), "chase view uses the body weapon's muzzle")

	p.view.set_third_person(false)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.12, 0.12, 0.12)
	collider.shape = box
	wall.add_child(collider)
	r.add_child(wall)
	wall.global_position = p.eye_pos().lerp(w.flash.global_position, 0.5)
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	var impact := []
	ballistics.surface_impact.connect(func(body: Node, _point: Vector3): impact.append(body))
	w._fire()
	var blocked: Dictionary = ballistics._projectiles.back()
	t.eq(blocked.pos, w.flash.global_position, "a clipped barrel still supplies the projectile origin")
	t.check(not ballistics._step(blocked, 1.0 / 60.0, r.get_world_3d().direct_space_state), "cover stops the clipped shot")
	t.eq(impact, [wall], "the shot strikes the cover between the player and the muzzle")
	r.queue_free()
	await t.get_tree().process_frame

func test_ads_and_low_ready_transitions_are_continuous() -> void:
	var r := await _raid()
	var p: Player = r.player
	var w := p.weapons
	_free_held(true)
	await _mouse(p, Vector2(0.4, 0.0), 40)
	var yaw0 := p._yaw
	Input.action_press("aim")
	var worst := 0.0
	var prev: Vector3 = -w.aim_basis().z
	for i in 60:
		await t.get_tree().process_frame
		var cur: Vector3 = -w.aim_basis().z
		worst = maxf(worst, rad_to_deg(prev.angle_to(cur)))
		prev = cur
	var guard := 0
	while (w.ads_t < 1.0 or absf(w.aim.limit.x - w.aim.target_limit.x) > 0.05) and guard < 2000:
		await t.get_tree().process_frame
		guard += 1
	Input.action_release("aim")
	t.check(worst < 4.0, "ADS entry never snaps the aim (worst frame step %.2f deg)" % worst)
	t.check(w.aim.limit.x < 2.6, "ADS region is tight (%.2f)" % w.aim.limit.x)
	t.check(absf(p._yaw - yaw0) > 0.01, "camera absorbed the offset when sights came up")
	for i in 30:
		await t.get_tree().process_frame
	w.low_ready = true
	for i in 60:
		await t.get_tree().process_frame
	t.check(w._ready_w > 0.95 and w.aim.limit.x < 0.5, "low ready: lowered weapon, camera free")
	var cam := w.free_input(Vector2(3.0, 0.0))
	t.check(absf(cam.x) > 2.5, "low ready turns the camera with the mouse")
	w.low_ready = false
	_free_held(false)
	r.queue_free()
	await t.get_tree().process_frame

func test_third_person_and_no_weapon_use_plain_look() -> void:
	var r := await _raid()
	var p: Player = r.player
	p.view.third_person = true
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check(not p.weapons._free_active, "third person converges on the crosshair, so free aim is off")
	t.eq(p.weapons.free_input(Vector2(1.0, 2.0)), Vector2(1.0, 2.0), "camera takes all input when off")
	p.view.third_person = false
	r.queue_free()
	await t.get_tree().process_frame

## Presentation springs consume the same impulses and targets at every rate.
## A render stall must advance the envelope through the whole elapsed time.
func test_viewmodel_response_rate_and_hitches() -> void:
	var samples: Array[PackedVector3Array] = []
	for rate in [30, 60, 120]:
		var w := PlayerWeapons.new()
		w.stack = ItemStack.create("smg_hornet")
		var result := PackedVector3Array()
		for segment in 6:
			if segment < 3:
				w._impulse(Vector3(0.02, 0.04, 0.32), Vector3(0.36, 0.08, -0.04))
			var target := Vector3(0.04, -0.02, 0.015) if segment < 2 else Vector3.ZERO
			for step in rate / 5:
				w._step_springs(target, target * 2.0, 1.0 / rate)
			result.append(w._pose_pos)
			result.append(w._pose_rot)
			result.append(w._spr_pos)
			result.append(w._spr_rot)
			result.append(w._spr_pos_v)
			result.append(w._spr_rot_v)
		samples.append(result)
		w._impulse(Vector3(0.0, 0.0, 0.4), Vector3(0.4, 0.0, 0.0))
		w._step_springs(Vector3.ZERO, Vector3.ZERO, 2.0)
		t.check(w._spr_pos.length() < 0.0001 and w._spr_rot.length() < 0.0001, "viewmodel recovers after a two second stall")
		w.free()
	for i in samples[0].size():
		t.check(samples[0][i].distance_to(samples[1][i]) < 0.0001, "30/60 Hz spring sample %d" % i)
		t.check(samples[0][i].distance_to(samples[2][i]) < 0.0001, "30/120 Hz spring sample %d" % i)

func test_physical_weapon_inertia_rate_and_reset() -> void:
	var cfg := DPMConfig.new()
	var state := DPMState.new()
	state.acceleration = Vector3(8.0, 0.0, -4.0)
	state.angular_velocity = 1.0
	var positions := PackedVector3Array()
	var rotations := PackedVector3Array()
	for fps in [30, 60, 120]:
		var w := DPMWeapon.new()
		for i in fps / 5:
			w.update(1.0 / fps, state, cfg, 4.0, 0.2, 0.15)
		positions.append(w.offset_pos())
		rotations.append(w.offset_rot())
		w.reset()
		t.eq(w.offset_pos(), Vector3.ZERO, "equipment change clears translation and posture")
		t.eq(w.offset_rot(), Vector3.ZERO, "equipment change clears orientation and posture")
	for i in [1, 2]:
		t.check(positions[0].distance_to(positions[i]) < 0.0001, "inertia translation rate invariance")
		t.check(rotations[0].distance_to(rotations[i]) < 0.0001, "inertia orientation rate invariance")

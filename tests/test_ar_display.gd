extends RefCounted
## Real PlayerWeapons, camera handoff, mapped controls and magnifier.

const IDS := [AROptic.SENTINEL, AROptic.SPECTRE]
const DT := 1.0 / 60.0
var t

func _player(id: String, paired := false) -> Player:
	Profile.new_profile()
	var gun := Profile.loadout.get_slot("primary")
	var parts := [id]
	if paired:
		parts.append("part_magnifier_3x")
	for name in parts:
		var part := ItemStack.create(name)
		t.check(Profile.stash.add_auto(part), "stash " + name)
		t.eq(WeaponParts.fit(gun, part, [Profile.stash]), "", "fit " + name)
	var player := Player.new()
	player.setup(Profile.loadout, Profile.character)
	t.add_child(player)
	# Drive the weapon and camera explicitly at a fixed step.
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.view.set_third_person(false)
	player.camera.make_current()
	player.weapons.state = "idle"
	t.check(player.weapons.ar_display != null, "live " + id)
	return player

func _tap(w: PlayerWeapons, key: String) -> void:
	t.check(InputMap.has_action(key) and not InputMap.action_get_events(key).is_empty(), "mapped " + key)
	Input.action_press(key)
	w._process(DT)
	Input.action_release(key)
	await t.get_tree().process_frame

func test_sight_controls() -> void:
	for key in PlayerWeapons.ARDisplay.ACTIONS:
		for binding in Game._default_events(key):
			t.eq(Game.binding_conflict(key, binding), "", "no conflicting control for " + key)
	for id in IDS:
		var p := _player(id)
		var w := p.weapons
		var part := AROptic.fitted(w.stack)
		p.ui_open = true
		await _tap(w, "optic_mode")
		t.eq(AROptic.mode(part), AROptic.RECOGNITION, "ignore key under menu")
		p.ui_open = false
		await _tap(w, "optic_mode")
		t.eq(AROptic.mode(part), AROptic.SCAN if id == IDS[1] else AROptic.BASIC, "physical mode control")
		var left := w.grip_hands.channels[0]
		t.eq(left.owner, &"ar_button", "support hand reaches button")
		t.eq(w.grip_hands.channels[1].owner, &"", "firing hand retains grip")
		for i in 32:
			w._process(DT)
		t.check(left.owner == &"" and is_equal_approx(left.weight, 1.0), "support hand returns")
		await _tap(w, "ar_reticle")
		await _tap(w, "ar_color")
		await _tap(w, "ar_labels")
		t.check(part.ar.reticle == 1 and part.ar.color == 1 and not part.ar.labels, "reticle, color and labels")
		await _tap(w, "magnify_in")
		t.check(not part.ar.auto and part.ar.brightness == 6, "manual increase")
		await _tap(w, "magnify_out")
		t.eq(part.ar.brightness, 5, "manual decrease")
		await _tap(w, "ar_auto")
		t.check(part.ar.auto, "automatic lighting")
		await _tap(w, "optic_power")
		t.check(not w.optic_powered, "switch off")
		p.sprinting = true
		await _tap(w, "optic_power")
		t.check(not w.optic_powered, "no press while sprinting")
		t.eq(left.owner, &"", "sprint interrupts the reach")
		p.sprinting = false
		await _tap(w, "optic_power")
		t.check(w.optic_powered and part.ar_boot > 0.0, "startup once")
		for i in 45:
			w._process(DT)
		t.eq(part.ar_boot, 0.0, "startup finished")
		if id == IDS[1]:
			await _tap(w, "optic_mode")
			t.eq(AROptic.mode(part), AROptic.SCAN, "re-arm scan")
		var old_charge := part.battery
		w._set_weapon("secondary")
		w._process(DT)
		t.check(w.ar_display == null and AROptic.mode(part) != AROptic.SCAN, "holster releases display")
		t.eq(part.battery, old_charge, "holstered unit sleeps")
		w._set_weapon("primary")
		t.eq(w.ar_display.part, part, "draw same unit")
		var swap := ItemStack.create(id)
		swap.battery = 0.29
		t.check(Profile.stash.add_auto(swap), "store second unit")
		t.eq(WeaponParts.fit(w.stack, swap, [Profile.stash]), "", "swap identical model")
		w._process(DT)
		t.eq(w.ar_display.part, swap, "bound to replacement")
		t.check(Profile.stash.contains(part) and part.battery == old_charge, "previous unit retains charge")
		p.free()
	await t.get_tree().create_timer(0.65).timeout
	Profile.new_profile()

func _aim(w: PlayerWeapons) -> void:
	w.aim_held = true
	w.ads_t = 1.0
	for i in 20:
		w._animate(DT)
	w._update_scope_camera(DT)

func _lit(mat: ShaderMaterial) -> bool:
	return mat.get_shader_parameter("dot_active") == true

func test_collimation_and_handoff() -> void:
	for id in IDS:
		var p := _player(id)
		var w := p.weapons
		var glass := w._reflex
		var mounted := false
		for mesh: MeshInstance3D in w.model.get_node("Optic").find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():
				if mesh.get_active_material(i) == glass:
					mounted = true
		_aim(w)
		t.check(mounted and _lit(glass), "live glass in physical aperture")
		t.eq(w._scope_viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "no direct-view render pass")
		p.camera.rotation_degrees = Vector3(10, 22, -3)
		w.model.position.x += 0.01
		w._update_scope_camera(DT)
		var ray: Vector3 = glass.get_shader_parameter("aim_view")
		t.check((p.camera.global_basis * ray).is_equal_approx(w._aim_direction()), "collimated after slew")
		p.ui_open = true
		w._update_scope_camera(DT)
		t.check(not _lit(glass), "menu suppresses display")
		p.ui_open = false
		p.view.set_third_person(true)
		w._update_scope_camera(DT)
		t.check(p.view.chase.current and not _lit(glass), "no chase-camera display")
		t.check(w.wants_sights(), "AR requests first-person sights")
		for i in 40:
			p.view.physics_update(DT)
			w._update_scope_camera(DT)
			if p.view.chase.current:
				t.check(not _lit(glass), "no display during camera handoff")
		t.check(p.camera.current and _lit(glass), "full ADS handoff")
		t.eq(w.ar_display.part.ar_boot, 0.0, "aim does not reboot")
		w.aim_held = false
		w._update_scope_camera(DT)
		t.check(not _lit(glass) and glass.get_shader_parameter("count") == 0, "release immediately clears marks")
		p.free()
	Profile.new_profile()

func test_magnifier_projection() -> void:
	for id in IDS:
		var p := _player(id, true)
		var w := p.weapons
		var direct := w._reflex
		var zoom := w._scope_display.material_override as ShaderMaterial
		var viewport := w._scope_viewport
		_aim(w)
		t.check(_lit(zoom) and not _lit(direct), "only exit pupil lit")
		t.eq(w.scope_magnification(), 3, "fixed 3×")
		t.eq(zoom.get_shader_parameter("scope_tex"), w._scope_texture, "shared texture")
		t.eq(viewport.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "paired scope rendering")
		var lens := w._scope_display.mesh as QuadMesh
		t.check(viewport.size.x == viewport.size.y and lens.size.x == lens.size.y, "square projection and pupil")
		p.camera.rotation_degrees = Vector3(-4, 35, 2)
		w.model.position.x += 0.005
		w._update_scope_camera(DT)
		t.check((-w._scope_camera.global_basis.z).is_equal_approx(w._aim_direction()), "paired axis matches shot")
		var projection := w._scope_camera.get_camera_projection()
		t.check(is_equal_approx(projection.x.x, projection.y.y), "uniform angular scale")
		w._magnifier_out = true
		w._update_magnifier(0.1)
		w._update_scope_camera(DT)
		t.check(not _lit(zoom) and not _lit(direct), "dark during flip")
		w._update_magnifier(0.1)
		w._update_scope_camera(DT)
		t.check(_lit(direct) and not _lit(zoom), "only front glass lit")
		t.eq(viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "inactive scope sleeps")
		w._magnifier_out = false
		w._update_magnifier(0.2)
		w._update_scope_camera(DT)
		t.check(_lit(zoom) and not _lit(direct), "paired display restored")
		w.ar_display.part.battery = 0.0
		w.update_optic()
		w._update_scope_camera(DT)
		t.check(not _lit(zoom) and not _lit(direct), "no powered marks after depletion")
		t.check(w._scope_display.visible and w.model.has_node("Optic"), "physical glass remains")
		p.free()
	Profile.new_profile()

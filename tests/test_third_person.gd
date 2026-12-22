extends RefCounted
var t
const Fixture := preload("res://tests/test_field_os.gd")
const Presentation := preload("res://scripts/coop/survivor_pose.gd")

func _ticks(n: int) -> void:
	for i in n:
		await t.get_tree().physics_frame

func test_spawn_perspective_preference() -> void:
	var previous = Game.settings.get("start_third_person", true)
	Game.settings["start_third_person"] = true
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	t.check(arena.player.view.third_person and arena.player.view.chase.current, "player starts in third person")
	arena.queue_free()
	await t.get_tree().process_frame
	Game.settings["start_third_person"] = false
	arena = DPMArena.new()
	t.add_child(arena)
	t.check(not arena.player.view.third_person and arena.player.camera.current, "first-person preference is respected")
	arena.queue_free()
	await t.get_tree().process_frame
	Game.settings["start_third_person"] = previous

func test_orbit_between_physics_ticks() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var p := arena.player
	p.view.set_third_person(true)
	await _ticks(12)
	var camera := p.view.chase
	var pivot := p.view._pivot(p.get_global_transform_interpolated().origin)
	var before := camera.to_local(pivot)
	# Mouse motion can arrive on a render frame with no physics step.
	p._yaw += .08
	p.view._present()
	t.check(camera.to_local(pivot).is_equal_approx(before), "orbit keeps the player framed between ticks")
	p.view.physics_update(1.0 / 60.0)
	t.check(camera.global_basis.is_equal_approx(p.view._view_basis()), "orbit follows the new heading")
	t.check(camera.to_local(pivot).is_equal_approx(before), "orbit keeps the player framed after the tick")
	arena.queue_free()
	await t.get_tree().process_frame

func test_orbit_clearance_and_body() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var p := arena.player
	p.intent_override = DPMIntent.new()
	p.view.set_third_person(true)
	await _ticks(12)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5,4,.08)
	collider.shape = shape
	wall.add_child(collider)
	arena.add_child(wall)
	wall.global_position = p.global_position + Vector3(0,1,1)
	await _ticks(3)
	var blocked := p.view._boom
	t.check(blocked > .3 and blocked < .9, "thin wall retracts camera before crossing it")
	p.view.shoulder = -1
	for i in 18:
		await _ticks(1)
		t.check(p.view.chase.global_position.z < .9, "shoulder sweep stays in front of wall")
	wall.queue_free()
	await _ticks(3)
	t.check(p.view._boom > blocked and p.view._boom < p.dpm.cfg.chase_distance,"recovery is gradual")
	await _ticks(68)
	t.check(absf(p.view._boom - p.dpm.cfg.chase_distance) < .05,"obstruction recovery")
	var body := p.body
	for n in 18:
		body.update_pose(1.0/60,p.global_position)
		for bone in [PlayerAnimator.THIGH_L,PlayerAnimator.SHIN_L,PlayerAnimator.THIGH_R,PlayerAnimator.SHIN_R]:
			t.check(body._turns[bone].x.x > .5, "idle legs retain the rig's roll")
	p.search_posture = 2
	for n in 42:
		body.update_pose(1.0/60,p.global_position)
	t.check(body._clip == "travel/search_low", "ground search loop")
	t.check(body._points[PlayerAnimator.SHIN_R].y < .18, "rear knee supports the body")
	p.search_posture = 1
	for n in 32:
		body.update_pose(1.0/60,p.global_position)
	t.check(body._clip == "travel/search_high","standing search loop")
	p.search_posture = 0
	p.view.set_third_person(false)
	body.update_pose(1.0/60,p.global_position)
	t.check(not body.anim._travel and p.camera.current, "original clip set and eye restored")
	arena.queue_free()
	await t.get_tree().process_frame

func test_travel_and_sights() -> void:
	Profile.new_profile()
	var a := DPMArena.new()
	t.add_child(a)
	var p := a.player
	p.intent_override = DPMIntent.new()
	p.view.set_third_person(true)
	await _ticks(12)
	var top := 0.0
	for i in 8:
		var direction := Vector2.UP.rotated(i*PI*.25)
		p.intent_override.move = direction
		await _ticks(34)
		var s := p.dpm.state
		var forward := Vector3.FORWARD.rotated(Vector3.UP,s.body_yaw)
		t.check(forward.dot(Vector3(direction.x,0,direction.y)) > .98, "exploration faces travel %d" % i)
		t.check(absf(p._yaw) < .001,"travel never turns the camera")
		if i == 0:
			top = s.horizontal_speed()
		t.check(absf(top-s.horizontal_speed()) < .16, "full circle, no diagonal gain")
	p.intent_override.move = Vector2.DOWN
	await _ticks(2)
	t.check(absf(p.dpm.state.pivot) > 0, "pivot starts on reversal")
	p.intent_override.move = Vector2.UP
	await _ticks(36)
	t.check(p.velocity.z < -1.0,"reversal is interruptible")
	p.intent_override.move = Vector2.ZERO
	var w := p.weapons
	p.loadout.slots.primary = ItemStack.create("rifle_ak47")
	p.loadout.slots.secondary = ItemStack.create("rifle_ak47")
	w._set_weapon("primary")
	w.state = "idle"
	w.set_process(false)
	Input.action_press("aim")
	w._stage_input(true)
	await _ticks(21)
	t.check(p.view.shoulder_aiming() and p.view.chase.current, "initial shoulder aim")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	w._unhandled_input(wheel)
	await _ticks(6)
	t.check(p.view.sights > 0 and p.view.sights < 1, "continuous entry")
	for i in 5:
		await _ticks(1)
		t.check(w.viewmodel.visible or p.view.chase.cull_mask & PlayerBody.UPPER_LAYER, "continuous body to optic handoff")
	w._stage_input(false)
	await _ticks(14)
	t.check(p.view.sights == 0, "rapid release")
	w._stage_input(true)
	await _ticks(21)
	t.check(p.camera.current and w.viewmodel.visible, "sight uses view hands")
	w._set_weapon("secondary")
	t.check(not w.wants_sights(), "same model, different stack")
	Input.action_release("aim")
	w._unhandled_input(wheel)
	t.check(not w.wants_sights(), "wheel outside aim ignored")
	w._set_weapon("primary")
	t.check(w.wants_sights(), "first weapon preference retained")
	a.queue_free()
	await t.get_tree().process_frame

func test_riser_magnification_toggle() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var p := arena.player
	p.view.set_third_person(false)
	p._yaw = -PI * 0.5
	var w := p.weapons
	var grid := InvGrid.new(12, 12)
	var gun := ItemStack.create("rifle_mcx")
	p.loadout.slots.primary = gun
	for optic in ["part_red_dot_micro", "part_scope_nv"]:
		var part := ItemStack.create(optic)
		grid.add_auto(part)
		t.eq(WeaponParts.fit(gun, part, [grid]), "", "fit " + optic)
		if not gun.parts.has("riser"):
			var riser := ItemStack.create("part_m249_riser")
			grid.add_auto(riser)
			t.eq(WeaponParts.fit(gun, riser, [grid]), "", "fit riser")
		w._set_weapon("primary")
		w.state = "idle"
		var base := 2.0 if optic == "part_scope_nv" else 1.0
		w._scope_zoom_target = base
		w._scope_zoom = base
		Input.action_press("aim")
		await t.get_tree().create_timer(0.5).timeout
		t.eq(w.scope_magnification(), int(base), "native zoom before toggle")
		await _riser_photo(optic + "_native")
		await _press_riser()
		t.eq(w.scope_magnification(), int(base * 3.0), "toggle magnifies the current optic")
		t.check(w.scope_overlay() > 0.0 and w._scope_display.visible, "live magnified lens")
		await _riser_photo(optic + "_magnified")
		await _press_riser()
		t.eq(w.scope_magnification(), int(base), "second toggle restores native zoom")
		t.eq(w._scope_display.visible, optic != "part_red_dot_micro", "dot returns to the unscoped view")
		Input.action_release("aim")
	arena.queue_free()
	await t.get_tree().process_frame

func test_flip_magnifier() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var p := arena.player
	p.view.set_third_person(false)
	p._yaw = -PI * 0.5
	var w := p.weapons
	var micro := ItemStack.create("rifle_mcx")
	var bag := InvGrid.new(12, 12)
	for id in ["part_red_dot_micro", "part_magnifier_3x"]:
		var part := ItemStack.create(id)
		bag.add_auto(part)
		t.eq(WeaponParts.fit(micro, part, [bag]), "", id)
	for gun in [micro, ItemStack.create("lmg_m249_field"), ItemStack.create("lmg_m249_para")]:
		p.loadout.slots.primary = gun
		w._set_weapon("primary")
		w.state = "idle"
		var start := w._magnifier.transform
		var mount := w.model.get_node("MagnifierMount") as MeshInstance3D
		var seat := mount.transform
		var pin: Vector3 = w._magnifier.get_meta("hinge")
		Input.action_press("aim")
		await t.get_tree().create_timer(0.55).timeout
		await _riser_photo(gun.id + "_inline")
		w._magnifier_out = true
		w._update_magnifier(0.10)
		t.check(not w._magnifier.transform.is_equal_approx(start), "tube moving halfway")
		t.check(mount.transform == seat and (start * pin).is_equal_approx(w._magnifier.transform * pin), "fixed mid-flip hinge")
		w._magnifier_out = false
		w._update_magnifier(0.10)
		await _press_riser()
		await t.get_tree().create_timer(0.35).timeout
		t.eq(w.scope_magnification(), 1, "direct view")
		var lens := w._magnifier.get_node("ScopeLens") as Marker3D
		t.check(w._magnifier.visible and absf((w._magnifier.transform * lens.position).x) > 0.025, "clears sight")
		t.check(mount.mesh.get_surface_count() > 0 and mount.transform == seat, "fixed shoe")
		t.check((start * pin).is_equal_approx(w._magnifier.transform * pin), "stationary hinge")
		t.check(not w._scope_display.visible and w._reflex.get_shader_parameter("dot_active"), "front reticle")
		if DisplayServer.get_name() != "headless":
			t.check(p.body._weapon.get_node("Part_magnifier").transform.is_equal_approx(w._magnifier.transform), "body follows hinge")
		await _riser_photo(gun.id + "_aside")
		await _press_riser()
		await t.get_tree().create_timer(0.35).timeout
		t.eq(w.scope_magnification(), 3, "magnified view")
		t.check(w._magnifier.transform.is_equal_approx(start) and w._scope_display.visible, "reseated")
		Input.action_release("aim")
	arena.queue_free()
	await t.get_tree().process_frame

func _press_riser() -> void:
	var event := InputEventAction.new()
	event.action = "toggle_riser"
	event.pressed = true
	Input.parse_input_event(event)
	await t.get_tree().create_timer(0.15).timeout
	var release := InputEventAction.new()
	release.action = event.action
	Input.parse_input_event(release)
	await t.get_tree().process_frame

func _riser_photo(name: String) -> void:
	var dir := OS.get_environment("LH_COMP_CAPTURE")
	if dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	for i in 8:
		await RenderingServer.frame_post_draw
	var image := t.get_viewport().get_texture().get_image() as Image
	t.eq(image.save_jpg(dir.path_join(name + ".jpg"), 0.95), OK, "riser capture")

func _source(parent: Node, pos: Vector3, w: int) -> LootContainer:
	var c := LootContainer.new()
	c.grid = InvGrid.new(w,3)
	c.searched = true
	c.grid.add_auto(ItemStack.create("food_canned"))
	parent.add_child(c)
	c.global_position = pos
	Interactables.add_trigger_box(c, Vector3(.4,.5,.4),Vector3.UP*.25)
	return c

func test_composition_and_cancellation() -> void:
	Profile.new_profile()
	var raid := Fixture.FieldRaid.new()
	raid.setup(Raid.roll_conditions(Profile.begin_raid(),[],"everglades"))
	t.add_child(raid)
	var p: Player = raid.player
	var ui = raid.inventory_ui
	p.view.set_third_person(true)
	var origin := p.global_position
	var a := _source(raid,origin + Vector3.FORWARD,7)
	var b := _source(raid,origin + Vector3(.55,0,-1),3)
	var reduced: bool = Game.settings.ui_reduce_motion
	Game.settings.ui_reduce_motion = true
	await _ticks(2)
	ui.open_with_container(a)
	t.check(p.spatial_inventory and p.ui_open and ui.panel.other_grid == a.grid, "shared grid open")
	t.check(p.search_posture == 2 and not ui.device.visible, "low search with tablet asleep")
	await t.get_tree().process_frame
	var spatial = ui.spatial
	var locked: Transform3D = spatial._surface.global_transform
	var centre: Vector2 = p.view.chase.unproject_position(locked.origin)
	t.check(spatial.point(centre).distance_to(Vector2(ui.device.screen.size)*.5)<.5, "pointer inversion")
	t.check(centre.x > t.get_viewport().get_visible_rect().size.x*.55, "panel framed on right")
	var entry: Dictionary = a.grid.entries[0]
	var item: ItemStack = entry.stack
	for view in ui.panel._views:
		if view is GridView and view.grid == a.grid:
			ui.panel.begin_drag_grid(entry,view,Vector2.ZERO,false)
			break
	t.check(ui.panel.dragging() and a.grid.is_empty(), "drag detaches once")
	p.condition._hurt_raw(1.0,"test")
	t.check(not p.ui_open and not p.spatial_inventory and not p.tablet_active, "damage closes immediately")
	t.check(a.grid.contains(item) and not p.loadout.holds(item), "drag restored exactly once")
	t.eq(ui.device.screen.render_target_update_mode,SubViewport.UPDATE_DISABLED,"no sleeping render target updates")
	ui.open_with_container(a)
	ui.panel._take_all()
	t.check(a.grid.is_empty() and p.loadout.holds(item), "ordinary transfer")
	ui._next_source()
	t.eq(ui.container,b,"switch only to an already searched source")
	ui.inspect_spatial(b.grid.entries[0].stack)
	t.check(spatial.inspecting(),"inspection opens")
	ui.inspect_spatial(null)
	t.check(ui.is_open and not spatial.inspecting(),"inspection returns")
	b.queue_free()
	ui._process(.02)
	t.check(not ui.is_open and not p.ui_open and p.loadout.holds(item), "source loss preserves completed transfer")
	ui.open_with_container(a)
	a.locked = true
	ui._process(.02)
	t.check(not p.ui_open, "relock invalidates target")
	a.locked = false
	ui.open_with_container(a)
	a.global_position += Vector3.RIGHT * 5
	ui._process(.02)
	t.check(not p.ui_open, "reach revalidated")
	a.global_position = origin + Vector3.FORWARD
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3,3,.1)
	collider.shape = shape
	wall.add_child(collider)
	raid.add_child(wall)
	wall.global_position = origin + Vector3(0,1,-.5)
	await _ticks(2)
	ui.open_with_container(a)
	t.check(not p.ui_open, "visible camera cannot grant storage through wall")
	wall.queue_free()
	await _ticks(2)
	Game.settings.ui_reduce_motion = false
	t.check(ui.open_inventory(), "on-foot inventory shortcut")
	t.check(p.spatial_inventory and ui.panel.other_grid == null, "personal inventory")
	ui.abort()
	ui.abort()
	t.check(not p.ui_open and not p.weapons._lowered_for_item and p.view.third_person, "entry cancellation is idempotent")
	p.loadout.add_auto(ItemStack.create("treat_catalyst"))
	var catalyst: ItemStack = p.loadout.find_stack(func(s): return s.id == "treat_catalyst")
	t.check(catalyst != null and ui.open_inventory(), "open inventory with Catalyst")
	if catalyst and p.spatial_inventory:
		ui.panel.set_hover(catalyst)
		ui.use_item(catalyst)
		t.check(not p.ui_open and p.condition.using_stack == catalyst, "hovered Catalyst starts use after inventory closes")
	t.eq(p.global_position,origin,"composition never moves actor")
	t.check(not JSON.stringify(Presentation.visible_gear(p)).contains("contents"), "remote outfit excludes private grids")
	Game.settings.ui_reduce_motion = reduced
	raid.queue_free()
	await t.get_tree().process_frame

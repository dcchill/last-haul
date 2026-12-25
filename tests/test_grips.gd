extends RefCounted
## Exercise the catalog as loaded by ItemDB, including borrowed rail parts.
const Hands := preload("res://scripts/player/weapon_hands.gd")
const Resolver := Hands.Resolver
var t

func _fit(item: ItemStack, id: String) -> bool:
	var bag := InvGrid.new(12, 12)
	var part := ItemStack.create(id)
	bag.add_auto(part)
	return WeaponParts.fit(item, part, [bag]).is_empty()

func _build(id: String, part_id: String) -> ItemStack:
	var item := ItemStack.create(id)
	var p: Dictionary = ItemDB.items[part_id].part
	# Remove the dependent factory handguard before fitting a different barrel.
	if p.slot == "handguard" and p.get("needs", {}).has("barrel") and item.parts.has("handguard"):
		if item.parts.has("barrel") and item.parts.barrel.id not in p.needs.barrel:
			if WeaponParts.remove(item, "barrel", [InvGrid.new(12, 12)]) != "":
				return null
	for slot in p.get("needs", {}):
		if not _fit(item, p.needs[slot][0]):
			return null
	if p.slot == "under" and id=="rifle_rem700":
		_fit(item,"part_bolt_chassis_precision")
	if p.slot == "under" and not "under" in WeaponParts.slots(item):
		for hg in ItemDB.items:
			var data: Dictionary = ItemDB.items[hg].get("part", {})
			if data.get("slot") == "handguard" and "under" in data.get("opens", []) and _fit(item, hg):
				break
	return item if _fit(item, part_id) else null

func test_catalog() -> void:
	var weapons := []
	var parts := []
	var audit := OS.get_cmdline_user_args().has("grip_geometry")
	var arms := PlayerWeapons.ViewHands.new() if audit else null
	var renderer := preload("res://tools/animation_review/grip_debug_renderer.gd").new() if audit else null
	if audit:
		t.add_child(arms)
		t.add_child(renderer)
	for id in ItemDB.items:
		var def: Dictionary = ItemDB.items[id]
		if def.has("weapon"):
			weapons.append(id)
		var part: Dictionary = def.get("part", {})
		if part.get("slot", "") in ["grip", "under", "handguard"] or (part.get("slot") == "stock" and part.platform == "bolt"):
			parts.append(id)
			t.check(Resolver.has_part(id) or part.has("grip_profile"), "missing grip profile " + id)
	var fitted := {}
	var count := 0
	for id in weapons:
		var custom: Dictionary = ItemDB.items[id].weapon.get("grip_profile", {})
		t.check(Resolver.has_weapon(id) or (custom.has("left") and custom.has("right")), "missing weapon profile " + id)
		var item := ItemStack.create(id)
		var model := WeaponModels.build_stack(item, false)
		var profile := Resolver.new(item, model)
		t.check(profile.diagnostics.is_empty(), "%s %s" % [id, profile.diagnostics])
		for side in 2:
			var base := profile.poses[side] if custom.has(Resolver.SIDES[side]) else Resolver.library_pose(id, side)
			t.check(base and base.valid() and profile.poses[side].valid(), "valid default pose " + id)
			t.check(model.has_node(Resolver.MARKERS[side]) and profile.wrist(side).is_finite(), "marker " + id)
		model.free()
		for part_id in parts:
			var p: Dictionary = ItemDB.items[part_id].part
			var host: String = item.def().weapon.get("platform", "")
			if host != p.platform and not host in p.get("also", []):
				continue
			var build := _build(id, part_id)
			if not build:
				continue
			var side := 1 if p.slot == "grip" else 0
			model = WeaponModels.build_stack(build, false)
			profile = Resolver.new(build, model)
			var label := "%s / %s" % [id,part_id]
			t.eq(profile.sources[side], part_id, "priority " + label)
			t.check(profile.poses[side].valid() and profile.wrist(side).is_finite(), "pose " + label)
			t.check(profile.diagnostics.is_empty(), "%s %s" % [label,profile.diagnostics])
			t.check(profile.wrist(side).origin.distance_to(profile.anchors[side].origin) < 0.24, "offset " + label)
			if audit:
				WeaponModels.align_held_meshes(model, {})
				t.add_child(model)
				model.position = PlayerWeapons.HIP_POS
				var hands := Hands.new(build,model)
				hands.pose(arms,model.transform)
				renderer.bind(model)
				var report := renderer.draw_contacts(hands,arms)
				t.check(report.is_empty(), "CONTACT %s %s" % [label, report.replace("\n"," ")])
			model.free()
			count += 1
			fitted[part_id] = true
	for id in parts:
		t.check(fitted.has(id), "no valid test assembly for " + id)
	print("Grip catalog ", weapons.size(), " weapons, ", fitted.size(), " parts, ", count, " assembled pairs")
	if audit:
		renderer.free()
		arms.free()

func test_split_contacts_match_the_original_hand() -> void:
	for id in ["smg_hornet", "smg_vektor_m45", "rifle_ak47", "rifle_slr", "rifle_m16_service", "rifle_galil"]:
		var gun := ItemStack.create(id)
		var model := WeaponModels.build_stack(gun, false)
		var side := 0 if id.begins_with("smg_") else 1
		for clip in [false, true]:
			var profile := Resolver.new(gun, model, clip)
			t.check(profile.poses[side] == Resolver.library_pose(id, side, clip), id + " keeps the original fingers")
			t.check(profile.wrist(side).is_equal_approx(profile.default_wrists[side]), id + " keeps the original wrist")
		model.free()

func test_held_part_origins() -> void:
	var items := []
	for id in ItemDB.items:
		if ItemDB.items[id].has("weapon"):
			items.append(ItemStack.create(id))
	var galil := ItemStack.create("rifle_galil")
	for part in ["part_galil_handguard_modern","part_galil_stock_modern","part_galil_grip_vertical","part_scope_6x"]:
		t.check(_fit(galil, part), "Galil " + part)
	items.append(galil)
	var ak := ItemStack.create("rifle_ak47")
	for part in ["part_ak_zenit_b13","part_red_dot_micro","part_magnifier_3x"]:
		t.check(_fit(ak, part), "AK " + part)
	items.append(ak)
	for item: ItemStack in items:
		var gun := WeaponModels.build_stack(item, false)
		var before := {}
		for mi: MeshInstance3D in gun.find_children("*","MeshInstance3D",true,false):
			if mi.mesh is ArrayMesh:
				var materials := []
				for i in mi.mesh.get_surface_count():
					materials.append(mi.get_active_material(i))
				before[mi] = [WeaponModels._relative_xf(mi,gun),mi.mesh,materials]
		var cache := {}
		WeaponModels.align_held_meshes(gun,cache)
		for mi: MeshInstance3D in before:
			var frame := WeaponModels._relative_xf(mi,gun)
			var original: Transform3D = before[mi][0]
			var src: ArrayMesh = before[mi][1]
			var label := "%s / %s" % [item.id,gun.get_path_to(mi)]
			t.check(frame.origin.length() < 0.00001, "shared receiver origin " + label)
			t.eq(mi.mesh.get_surface_count(),src.get_surface_count(),"surface count " + label)
			for i in mi.mesh.get_surface_count():
				t.check(mi.get_active_material(i) == before[mi][2][i], "material " + label)
				var old: PackedVector3Array = src.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				var now: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				t.check(old.size() == now.size() and (original * old[0]).distance_to(frame * now[0]) < 0.00001
					and (original * old[-1]).distance_to(frame * now[-1]) < 0.00001, "same geometry " + label)
		var body := WeaponModels.build_stack(item, false)
		var size := cache.size()
		WeaponModels.align_held_meshes(body,cache)
		t.eq(cache.size(),size,"body reuses held meshes " + item.id)
		body.free()
		gun.free()

func test_fallback_and_priority() -> void:
	var item := ItemStack.create("rifle_slr")
	var blank := Node3D.new()
	var missing := Resolver.new(item, blank)
	t.check(missing.wrist(0).is_finite() and missing.wrist(1).is_finite() and missing.diagnostics.size() == 2, "marker fallback")
	blank.free()
	t.check(_fit(item, "part_grip_vertical") and _fit(item, "part_slr_skeleton"), "mount both grips")
	var model := WeaponModels.build_stack(item)
	var h := Hands.new(item, model)
	t.eq(h.profile.sources, ["part_grip_vertical", "part_slr_skeleton"], "independent winners")
	var copy := ItemStack.from_dict(JSON.parse_string(JSON.stringify(item.to_dict())))
	var keys := copy.parts.keys()
	keys.reverse()
	var reordered := {}
	for key in keys:
		reordered[key] = copy.parts[key]
	copy.parts = reordered
	var other := WeaponModels.build_stack(copy)
	var restored := Resolver.new(copy, other)
	t.check(restored.wrist(0).is_equal_approx(h.left) and restored.wrist(1).is_equal_approx(h.right), "save order independent")
	var original := h.left
	var moved := h.profile.anchors[0]
	moved.basis = Basis(Vector3.RIGHT, 0.23)
	h.profile.anchors[0] = moved
	h.refresh()
	t.check(h.support.is_equal_approx(moved * restored.poses[0].wrist) and not h.support.is_equal_approx(original), "rotated anchor")
	var profile := h.profile
	var pose := profile.poses[0]
	profile._apply(0,"test",moved,null,{"position":[0,0.04,0],"degrees":[0,90,0]},moved,41)
	t.check(profile.anchors[0].is_equal_approx(moved * Transform3D(Basis(Vector3.UP,PI/2),Vector3.UP*0.04)), "local configuration frame")
	for bad in [{"position":[0,0]}, {"degrees":[0,"x",0]}, {"pose":"res://missing.tres"}]:
		profile._apply(0,"bad",moved,null,bad,moved,42)
	t.check(profile.sources[0] == "test" and profile.diagnostics.size() == 3, "invalid overrides retain the preceding fit")
	var broken := pose.duplicate(true) as Resolver.Pose
	broken.fingers.pop_back()
	t.check(not broken.valid() and pose.valid(), "local edits and malformed poses cannot damage the shared library")
	model.free()
	other.free()

func test_ownership() -> void:
	var item := _build("rifle_mcx", "part_grip_angled")
	var model := WeaponModels.build_stack(item)
	var h := Hands.new(item, model)
	var channel := h.channels[0]
	var away := h.support.translated(Vector3(-0.06,-0.12,0.09))
	var raised := away.translated(Vector3.UP * 0.12)
	var curve := Curve.new()
	curve.add_point(Vector2.ZERO)
	curve.add_point(Vector2.ONE)
	channel.track(&"reload", away, h.profile.poses[0], 1, curve, 0.5)
	h.advance(0.25)
	t.check(is_equal_approx(channel.weight, 0.5) and h.left.is_equal_approx(h.support.interpolate_with(away,0.5)), "sample weight curve")
	channel.track(&"inspect", raised, h.profile.poses[0], 2)
	h.reset()
	h.advance(0.25)
	t.check(h.left.is_equal_approx(raised) and channel.weight == 0 and h.right == h.firing, "higher priority left only")
	channel.release(&"reload")
	h.reset()
	h.advance(0.01)
	t.check(h.left.is_equal_approx(raised), "late release cannot clear newer owner")
	channel.release(&"inspect")
	h.reset()
	h.advance(0.01)
	t.check(h.left.origin.distance_to(raised.origin) < 0.01, "gradual recovery")
	t.check(_fit(item,"part_grip_vertical"), "replace during recovery")
	var next_model := WeaponModels.build_stack(item)
	var next := Hands.new(item, next_model)
	next.inherit_pose(h)
	var prev := h.left
	for i in 30:
		next.reset()
		next.advance(1.0/60)
		t.check(next.left.origin.distance_to(prev.origin) < 0.045 and next.right.is_equal_approx(next.firing), "continuous return")
		prev = next.left
	t.check(next.left.is_equal_approx(next.support) and not next.left.is_equal_approx(h.support), "new target after interrupt")
	model.free()
	next_model.free()

func test_m4_contact_and_recovery() -> void:
	var item := _build("rifle_slr", "part_grip_vertical")
	var model := WeaponModels.build_stack(item)
	var motion := PlayerWeapons.M4Motion.new(model)
	var h := Hands.new(item, model)
	var arms := PlayerWeapons.ViewHands.new()
	t.add_child(arms)
	model.position = PlayerWeapons.HIP_POS
	var dt := 1.0/60
	var saved := model.transform
	for i in 34:
		motion.reload_pose(i/100.0, false)
		h.sample_m4(motion)
		h.advance(dt)
		h.pose(arms,model.transform)
		if i == 20:
			t.check(h.left.origin.distance_to(motion.mag.transform * motion.STRIP_GRIP) < 0.001, "magazine owns support wrist")
	var prev := h.left
	motion.reset_reload()
	for i in 18:
		h.sample_m4(motion)
		h.advance(dt)
		h.pose(arms,model.transform)
		t.check(h.left.origin.distance_to(prev.origin) < 0.085, "M4 no single-frame reset")
		prev = h.left
	t.check(h.left.is_equal_approx(h.support) and h.channels[0].weight == 1, "M4 returns to attachment")
	t.check(saved == model.transform, "IK cannot change weapon pose")
	for side in 2:
		var chain: Array = arms._chains[side]
		var wr := arms.rig.get_bone_global_pose(chain[4])
		var elbow := arms.rig.get_bone_global_pose(chain[2])
		var shoulder := arms.rig.get_bone_global_pose(chain[0])
		t.check((arms.transform * wr.origin).distance_to(saved * h.profile.wrist(side).origin) < 0.001, "wrist planted")
		t.check(absf(shoulder.origin.distance_to(elbow.origin) - arms._rest[chain[0]].origin.distance_to(arms._rest[chain[2]].origin)) < 0.001, "fixed upper arm")
		t.check(absf(wr.origin.distance_to(elbow.origin) - arms._rest[chain[4]].origin.distance_to(arms._rest[chain[2]].origin)) < 0.001, "fixed forearm")
	arms.free()
	model.free()

func test_attachment_motion() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var p := arena.player
	var b := p.body
	var w := p.weapons
	p.dpm.state.grounded = true
	var arms := PlayerWeapons.ViewHands.new()
	t.add_child(arms)
	for pair in [["rifle_slr","part_grip_vertical"],["rifle_mcx","part_grip_angled"],
			["rifle_ak47","part_grip_stubby"],["rifle_galil","part_galil_grip_vertical"],
			["rifle_qbz191","part_vfg_ridged"],["smg_hornet","part_grip_vertical"]]:
		p.loadout.slots.primary = _build(pair[0],pair[1])
		w._set_weapon("primary")
		w._reload_empty = true
		w.state = "reloading"
		for i in 30:
			b.update_pose(1.0/60,p.global_position)
		var h := w.grip_hands
		var previous: Array[Quaternion] = []
		var peak := 0.0
		var fastest := ""
		var drift := 0.0
		var body_drift := 0.0
		var farthest := ""
		var dt := 1.0/120.0
		var duration := w.reload_total()
		var count := ceili(duration/dt)
		if w._m4:
			b._update_weapon(b.joints)
		var mag_drift := 0.0
		for i in count+30:
			w.state_t = i*dt
			var motion := Transform3D.IDENTITY
			if i >= count:
				w.state = "idle"
			if w._m4:
				if i < count:
					motion = w._m4.reload_pose(w.state_t/duration,true)
				else:
					w._m4.reset_reload()
				h.sample_m4(w._m4)
			elif i < count:
				var delta := w._handling.state_pose(w)
				motion = Transform3D(Basis.from_euler(delta[1]),delta[0])
			w.model.transform = motion.translated(w.HIP_POS)
			if w._handling:
				w._handling.parts(w,dt,false)
			h.advance(dt)
			h.pose(arms,w.model.transform)
			b.update_pose(dt,p.global_position)
			if w._m4 and h.body_mag_lift() > 0.0:
				b._update_weapon(b.joints)
				for key in ["Mag","ReloadSpare"]:
					var src: Node3D = h.profile.moving[key]
					var dest := b._weapon.get_node(key) as Node3D
					var hand := h.left.translated(Vector3.UP*h.body_mag_lift())
					var original := src.transform.affine_inverse() * h.left
					mag_drift = maxf(mag_drift,(dest.transform * original).origin.distance_to(hand.origin))
			var bones: Array[Quaternion] = []
			for side in 2:
				for n in 5:
					var tr := arms.rig.get_bone_global_pose(arms._chains[side][n])
					bones.append(tr.basis.get_rotation_quaternion())
					if n == 4:
						drift = maxf(drift, (arms.transform*tr.origin).distance_to(w.model.transform*h.channels[side].wrist.origin))
			for bone in arms._finger_keys:
				bones.append(arms.rig.get_bone_pose_rotation(bone[0]))
			for side in 2:
				var arm := PlayerAnimator.ARM_L + 4*side
				for n in 3:
					bones.append(b._turns[arm+n].get_rotation_quaternion())
				var goal := b._weapon_pose(b.joints) * h.body_target(side)
				var miss := b._points[arm+2].distance_to(goal.origin)
				if miss > body_drift:
					body_drift = miss
					farthest = "%d at %d" % [side,i]
			for j in previous.size():
				var angle := rad_to_deg(previous[j].angle_to(bones[j]))*2.0
				if angle > peak:
					peak = angle
					fastest = "%d at %d" % [j,i]
			previous = bones
		print("MOTION ",pair," peak degrees/60Hz ",peak," bone ",fastest," wrist mm ",drift*1000," body mm ",body_drift*1000," hand ",farthest)
		t.check(peak < 45.0 and drift < 0.001, "arm and finger continuity " + pair[0])
		t.check(body_drift < 0.001 and mag_drift < 0.001, "body wrist on moving target " + pair[0])
		t.check(h.left.is_equal_approx(h.support) and h.right.is_equal_approx(h.firing), "both contacts after reload " + pair[0])
	arms.free()
	arena.free()
	Profile.new_profile()

func test_rig_proportions() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var p := arena.player
	var w := p.weapons
	var b := p.body
	var skin := SurvivorModel.create(null)
	var arms := PlayerWeapons.ViewHands.new()
	t.add_child(skin)
	t.add_child(arms)
	for item: ItemStack in [_build("rifle_galil", "part_galil_grip_vertical"), ItemStack.create("rifle_mcx")]:
		p.loadout.slots.primary = item
		w._set_weapon("primary")
		var h := w.grip_hands
		for i in 30:
			b.update_pose(1.0/60,p.global_position)
		skin._apply_bones(b.joints)
		var frame := Transform3D(Basis.IDENTITY,w.HIP_POS)
		h.pose(arms,frame)
		var view := frame.affine_inverse() * arms.rig.global_transform
		var world := b._weapon_pose(b.joints).affine_inverse() * skin._to_body
		var total := 0.0
		var worst := 0.0
		for side in 2:
			var name: String = skin._sides["l" if side == 0 else "r"] + "Hand"
			var wrist: Vector3 = world * skin.skeleton.get_bone_global_pose(skin.skeleton.find_bone(name)).origin
			t.check(wrist.distance_to(h.body_target(side).origin) < 0.001,"skinned wrist on body target")
			for digit in 5:
				for segment in 3:
					var fp := "DEF-%s.0%d.%s" % [Resolver.Pose.DIGITS[digit],segment+1,"L" if side == 0 else "R"]
					var tp := name + str(SurvivorModel.FLEX.keys()[digit]) + str(segment+1)
					var a := view * arms.rig.get_bone_global_pose(arms.rig.find_bone(fp)).origin
					var z := world * skin.skeleton.get_bone_global_pose(skin.skeleton.find_bone(tp)).origin
					total += a.distance_to(z)
					worst = maxf(worst,a.distance_to(z))
		print("RIG ",item.id," joint difference mm mean ",total*1000/30," max ",worst*1000)
		t.check(total/30 < 0.012 and worst < 0.030, "finger correspondence " + item.id)
	skin.free()
	arms.free()
	arena.free()
	Profile.new_profile()

func test_clip_arms() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var w := arena.player.weapons
	w._set_weapon("secondary")
	w.state = "idle"
	var h := w.grip_hands
	t.check(h.clip != null,"native clip bound to grip")
	# Local and replica stacks can coexist and be cached in either order.
	var replica := Resolver.new(w.stack, w.model)
	for side in 2:
		t.check(h.profile.poses[side] == Resolver.library_pose(w.stack.id, side, true)
			and h.profile.poses[side].valid(), "clip calibration retained")
		t.check(replica.poses[side] != h.profile.poses[side]
			and replica.poses[side].fingers == h.profile.poses[side].fingers, "procedural wrist shares finger fit")
	var arms := PlayerWeapons.ViewHands.new()
	t.add_child(arms)
	var delta := Transform3D(Basis(Vector3.RIGHT,0.12),Vector3(-0.025,-0.015,0.012))
	h.profile.anchors[0] *= delta
	h.refresh()
	var dt := 1.0/60.0
	for i in 24:
		w._animate(dt)
	h.pose(arms,w.model.transform)
	var wrist: int = arms._chains[0][4]
	var point := arms.rig.global_transform * arms.rig.get_bone_global_pose(wrist).origin
	t.check(point.distance_to(w.model.transform*h.support.origin) < 0.001, "native clip follows corrected grip")
	w.state = "reloading"
	w._reload_empty = true
	for i in 24:
		w.state_t = i*dt
		w._animate(dt)
	t.check(h.channels[0].weight < 0.5, "clip owns the released wrist")
	w._cancel_reload()
	for i in 36:
		w._animate(dt)
	t.check(h.left.is_equal_approx(h.support) and h.right.is_equal_approx(h.firing), "native clip recovers to revised grip")
	h.pose(arms,w.model.transform)
	point = arms.rig.global_transform * arms.rig.get_bone_global_pose(wrist).origin
	t.check(point.distance_to(w.model.transform*h.support.origin) < 0.001, "rendered wrist after interrupt")
	arms.free()
	arena.free()
	Profile.new_profile()

func test_live_rebuild_and_body() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var player := arena.player
	var w := player.weapons
	var body := player.body
	var item := ItemStack.create("rifle_mcx")
	player.loadout.slots.primary = item
	w._set_weapon("primary")
	var start := w.grip_hands
	# Point-in-time IK checks cannot see the renderer interpolating the
	# gun behind the current wrist pose. Check the actual presentation tree.
	var arms := PlayerWeapons.ViewHands.new()
	w.viewmodel.add_child(arms)
	t.check(w.viewmodel.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF
		and not arms.rig.is_physics_interpolated(), "view arms use the current render frame")
	t.check(_fit(item,"part_grip_vertical"), "fit vertical")
	player.loadout.changed.emit()
	var active := w.grip_hands
	t.check(active != start and active.profile.sources[0] == "part_grip_vertical", "loadout refresh")
	t.check(not w.model.is_physics_interpolated() and not w.model.get_node("Mag").is_physics_interpolated(),
		"rebuilt gun and magazine use the same frame as the wrists")
	var pose := w.model.transform
	for i in 24:
		active.reset()
		active.advance(1.0/60)
		body.update_pose(1.0/60, player.global_position)
	body._update_weapon(body.joints)
	var target := body._weapon.transform * active.body_target(0)
	t.check(target.origin.distance_to(body.joints.wrist_l) < 0.012, "body reaches actual grip " + str(target.origin.distance_to(body.joints.wrist_l)))
	t.check(pose == w.model.transform and active == w.grip_hands, "pose cannot rebuild or displace view weapon")
	var bag := InvGrid.new(10,10)
	t.eq(WeaponParts.remove(item,"under",[bag]), "", "remove")
	player.loadout.changed.emit()
	t.check(w.grip_hands != active and w.grip_hands.support.is_equal_approx(start.support), "removal restores baseline")
	arena.free()
	Profile.new_profile()

func test_fitted_armory_contacts() -> void:
	for id in ["rifle_m200","rifle_l115a3","rifle_slr","lmg_m249_field","lmg_m249_para"]:
		var item := ItemStack.create(id)
		var model := WeaponModels.build_stack(item)
		var h := Hands.new(item,model)
		var both: bool = id in ["rifle_m200","rifle_l115a3"]
		t.eq(h.profile.poses[0].resource_name, id if both else item.parts.under.id, id + " uses the fitted contact")
		t.check(h.profile.poses[0] != Resolver.library_pose(Resolver.pose_id(id),0), id + " support differs from animation alias")
		if both:
			t.eq(h.profile.poses[1].resource_name,id,id + " has receiver-specific right hand")
		t.check(h._poses == Hands.Grips.POSES[Resolver.pose_id(id)], id + " keeps the original actions")
		model.free()

func test_magazine_grips() -> void:
	var arms := PlayerWeapons.ViewHands.new()
	t.add_child(arms)
	for id in ItemDB.items:
		var spec: Dictionary = ItemDB.items[id].get("weapon", {})
		if spec.get("reload_style") != "mag" or id in ["rifle_m4_carbine", "rifle_ar15"]:
			continue  # Dedicated tracks have their own contact tests.
		var w := PlayerWeapons.new()
		w.stack = ItemStack.create(id)
		w.wdef = spec
		w.model = WeaponModels.build_stack(w.stack, false)
		w.model.position = w.HIP_POS
		w._handling = PlayerWeapons.Handling.new(w.stack, w.model)
		var h := w._handling.hands
		if w._handling.ak:
			t.check(h.load_grip == Resolver.load_pose(ItemStack.create("rifle_ak47"), "mag"),
				id + " retains the original AK rock-in grip")
			w.model.free()
			w.free()
			continue
		var bottom: bool = id in ["pistol_p9", "smg_ghm9", "smg_fmg9", "rifle_meridian", "smg_hornet", "smg_vektor_m45"]
		t.eq(w._handling.palm_seat, bottom, id + " seating style")
		var mag := w._handling.mag
		var bounds := AABB()
		for mesh: MeshInstance3D in mag.find_children("*", "MeshInstance3D", true, false):
			var box := WeaponModels._relative_xf(mesh, mag) * mesh.get_aabb()
			bounds = bounds.merge(box) if bounds.has_volume() else box
		t.check(h.load_grip.valid() and bounds.has_volume(), id + " has a fitted magazine")
		w.state = "reloading"
		w.state_t = w.reload_total() * 0.50
		w._animate_parts(1.0 / 60)
		h.pose(arms, w.model.transform)
		var local := (w.model.transform * mag.transform).affine_inverse() * arms.rig.global_transform
		for digit in range(1, 5):
			var name := "DEF-%s.03.L" % Resolver.Pose.DIGITS[digit]
			var distal := local * arms.rig.get_bone_global_pose(arms.rig.find_bone(name))
			var pad: Vector3 = distal * (Vector3.UP * [0.0, 0.017, 0.018, 0.017, 0.014][digit])
			if bottom:
				var height := pad.y - bounds.position.y
				t.check(height > -0.015 and height < (0.045 if digit <= 2 else 0.023), id + " cups base " + name)
			else:
				t.check(pad.y > bounds.position.y and pad.y < bounds.end.y, id + " finger above base " + name)
				if digit == 1:
					t.check(pad.y > bounds.position.y + 0.4 * bounds.size.y, id + " index leads up the magazine")
		t.check(h.seating == 0.0 and h.grasp == 1.0, id + " free carry")
		t.check(h.body_digit(0, 4, 1.0).is_equal_approx(h.load_grip.body_fingers[4]), id + " survivor follows magazine")
		w.state_t = w.reload_total() * 0.62
		w._animate_parts(1.0 / 60)
		var short_box: bool = id in ["rifle_l115a3", "rifle_m200", "rifle_parallax", "rifle_vss"]
		t.eq(h.seating, 1.0 if short_box else 0.0, id + " slide only where clearance requires it")
		if short_box:
			t.check(h.seat_grip.valid() and h.carry.origin.y < h.load_grip.wrist.origin.y, id + " roll under well")
			w._handling.cancel()
			t.eq(h.seating, 0.0, id + " cancel resets seating")
		w.model.free()
		w.free()
	arms.free()

func test_grip_follows_replacement_magazine() -> void:
	for pair in [["rifle_as_val", "rifle_vss"],
			["rifle_slr", "rifle_qbz97"], ["lmg_m249_field", "lmg_m249_para"]]:
		var host := ItemStack.create(pair[0])
		var other := ItemStack.create(pair[1])
		var factory := Resolver.load_pose(host, "mag")
		host.rounds = 0
		t.check(_fit(host, other.parts.magazine.id), "fit " + other.parts.magazine.id)
		t.check(Resolver.load_pose(host, "mag") != factory and Resolver.load_pose(host, "mag") == Resolver.load_pose(other, "mag"),
			host.id + " takes the installed magazine grip")
		t.check(Resolver.load_pose(host, "seat") == Resolver.load_pose(other, "seat"), host.id + " follows seating clearance")

func _tick_rig(p: Player, frames: int) -> void:
	var w := p.weapons
	for tick in frames:
		w.state_t += 1.0/60
		if w.state in ["drawing","holstering","inspecting"]:
			w._handle_states(1.0/60)
		w._animate(1.0/60)
		w.grip_hands.pose(w.arms,w.model.transform)
		p.body.update_pose(1.0/60,p.global_position)

func _check_contacts(p: Player, left: String, right: String, phase: String) -> void:
	var w := p.weapons
	var h := w.grip_hands
	t.eq(h.profile.sources,[left,right],phase + " current grip owners")
	var view := w.model.transform.affine_inverse() * w.arms.transform
	for side in 2:
		var target := h.profile.wrist(side)
		var bone: int = w.arms._chains[side][4]
		var position := view * w.arms.rig.get_bone_global_pose(bone).origin
		t.check(h.channels[side].wrist.is_equal_approx(target) and position.distance_to(target.origin) < 0.001, phase + " view wrist")
		var body := p.body._weapon_pose(p.body.joints) * h.body_target(side)
		t.check(p.body._points[PlayerAnimator.ARM_L+4*side+2].distance_to(body.origin)<0.001,phase + " body wrist")
	for key in w.arms._finger_keys:
		var pose := h.profile.poses[0 if key[4] else 1]
		var rotation := w.arms.rig.get_bone_pose_rotation(key[0])
		t.check(rotation.angle_to(pose.fingers[3*key[3]+key[6]])<0.002,phase + " " + str(key[5]))

func test_both_hands_recover_on_live_build() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var p := arena.player
	var w := p.weapons
	p.dpm.state.grounded = true
	var item := ItemStack.create("rifle_ak47")
	p.loadout.slots.primary = item
	w._set_weapon("primary")
	w.arms = PlayerWeapons.ViewHands.new()
	w.viewmodel.add_child(w.arms)
	_tick_rig(p,60)
	var initial := w.grip_hands
	for id in ["part_ak_zenit_liderhg","part_grip_vertical","part_ak_zenit_rk3a"]:
		t.check(_fit(item,id),"live fit " + id)
		p.loadout.changed.emit()
		_tick_rig(p,2)
	_tick_rig(p,60)
	var active := w.grip_hands
	t.check(not active.support.is_equal_approx(initial.support) and not active.firing.is_equal_approx(initial.firing),"both wrists changed")
	_check_contacts(p,"part_grip_vertical","part_ak_zenit_rk3a","fitted")
	w._start_inspect()
	_tick_rig(p,180)
	t.eq(w.state,"idle","finished inspection")
	_check_contacts(p,"part_grip_vertical","part_ak_zenit_rk3a","inspection recovery")
	var restored := ItemStack.from_dict(JSON.parse_string(JSON.stringify(item.to_dict())))
	w._reload_empty = true
	w.state = "reloading"
	w.state_t = 0.0
	_tick_rig(p,roundi(w.reload_total()*0.82*60))
	t.check(w.grip_hands.channels[1].weight < 0.1,"action owns right wrist")
	for slot in ["under","grip"]:
		t.eq(WeaponParts.remove(item,slot,[InvGrid.new(12,12)]),"","interrupt and remove " + slot)
		p.loadout.changed.emit()
	_tick_rig(p,60)
	_check_contacts(p,"part_ak_zenit_liderhg",item.id,"removed during action")
	p.loadout.slots.primary = restored
	p.loadout.changed.emit()
	_tick_rig(p,60)
	w.state = "reloading"
	w.state_t = 0.0
	_tick_rig(p,roundi(w.reload_total()*0.2*60))
	t.check(w.grip_hands.channels[0].weight < 0.1,"action owns left wrist")
	w.request_slot("secondary")
	_tick_rig(p,60)
	t.eq(w.slot,"secondary","switch interrupted the reload")
	w.request_slot("primary")
	_tick_rig(p,60)
	_check_contacts(p,"part_grip_vertical","part_ak_zenit_rk3a","restored after switch")
	t.check(w.grip_hands.support.is_equal_approx(active.support) and w.grip_hands.firing.is_equal_approx(active.firing),"saved fits survive switching")
	arena.free()
	Profile.new_profile()

func test_replica() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var p := arena.player
	p.remote = true
	var w := p.weapons
	var b := p.body
	p.loadout.slots.primary = _build("rifle_mcx","part_grip_vertical")
	w._set_weapon("primary")
	var h := w.grip_hands
	var original := w.model.transform
	w.state = "reloading"
	w.state_t = 0.2*w.reload_total()
	w._reload_empty = false
	b._near = false
	b.update_pose(0.1,p.global_position)
	b._update_weapon(b.joints)
	var mag := b._weapon.get_node("Mag") as Node3D
	t.check(mag.transform.is_equal_approx(w._handling.mag.transform), "replica follows magazine clock")
	t.check(h.channels[0].weight < 0.01 and h.channels[1].weight == 1.0, "released support hand on replica")
	t.check(b.joints.grip_hands == null, "distant pose skips fine fingers")
	w.state = "idle"
	b._near = true
	for i in 5:
		b.update_pose(0.05,p.global_position)
	t.check(h == b.joints.grip_hands and h.left.is_equal_approx(h.support), "near replica recovers to same grip")
	t.check(original == w.model.transform, "replica solve leaves hidden weapon in place")
	arena.free()
	Profile.new_profile()

func test_body_reach() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var p := arena.player
	var w := p.weapons
	var b := p.body
	p.dpm.state.grounded = true
	var cases := []
	for id in ItemDB.items:
		if ItemDB.items[id].has("weapon"):
			cases.append(ItemStack.create(id))
	for id in ["rifle_galil", "rifle_slr", "rifle_mcx", "rifle_ak47", "smg_hornet", "rifle_rem700"]:
		cases.append(_build(id, "part_grip_vertical"))
	for part in ["part_grip_vertical", "part_afg_keymod"]:
		var long_rail := ItemStack.create("rifle_ak47")
		t.check(_fit(long_rail,"part_ak_zenit_liderhg") and _fit(long_rail,part), "longest forward mount")
		cases.append(long_rail)
	# Both ends of travel must remain reachable with the same finger pose.
	for item in cases.duplicate():
		var rows := WeaponParts.Rails.choices(item,"under")
		if rows.size()<2:
			continue
		for row in [rows.front(),rows.back()]:
			var moved := ItemStack.from_dict(item.to_dict())
			t.eq(WeaponParts.Rails.move(moved,"under",row.key,WeaponParts.signature(moved)),"","reachable stop")
			cases.append(moved)
	for item: ItemStack in cases:
		p.loadout.slots.primary = item
		w._set_weapon("primary")
		var h := w.grip_hands
		var drift := Vector2.ZERO
		var worst := ""
		for mode in ["ready", "chase", "ads", "sprint"]:
			p.view.set_third_person(mode == "chase")
			p.dpm.state.sprinting = mode == "sprint"
			p.dpm.state.travel_facing = mode == "chase"
			w._ready_w = 1 if mode == "chase" else 0
			w.ads_t = 1.0 if mode == "ads" else 0.0
			for i in 40:
				h.reset()
				h.advance(1.0/60)
				b.update_pose(1.0/60, p.global_position)
			for side in 2:
				var target := b._weapon_pose(b.joints) * h.body_target(side)
				var actual: Vector3 = b.joints.wrist_l if side == 0 else b.joints.wrist_r
				var miss := actual.distance_to(target.origin)
				if miss > drift[side]:
					drift[side] = miss
					if side == 0:
						worst = mode
				var arm := PlayerAnimator.ARM_L + 4*side
				t.check(absf(b._points[arm].distance_to(b._points[arm+1])-b.upper_arm) < 0.001, "body upper arm length")
				t.check(absf(b._points[arm+1].distance_to(actual)-b.forearm) < 0.001, "body forearm length")
		print("REACH mm ",item.id," ",h.profile.sources[0]," ",drift*1000," ",worst)
		t.check(drift.x < 0.015 and drift.y < 0.015, item.id+" grip contact")
	arena.free()
	Profile.new_profile()

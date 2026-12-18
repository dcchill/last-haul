extends RefCounted
## Survivor appearance: rig, fingers, textures, saving, and the New Game creator.

var t

func test_look_sanitizing() -> void:
	t.eq(SurvivorLook.sanitize(null), SurvivorLook.default_look(), "bad data gives the default look")
	t.eq(SurvivorLook.sanitize({"outfit": "nope", "head": "cap"}).outfit, "soldier", "unknown outfit falls back")
	t.eq(SurvivorLook.sanitize({"outfit": "winter", "head": "nope"}).head, "buzzcut", "unknown head falls back")
	t.eq(SurvivorLook.sanitize({"outfit": "winter", "head": "cap"}), {"outfit": "winter", "head": "cap"}, "valid look is kept")
	t.eq(SurvivorLook.OUTFITS.size(), 1, "one outfit")
	t.eq(SurvivorLook.HEADS.size(), 1, "one integrated head")

func test_look_saves_and_old_saves_load() -> void:
	Profile.new_profile()
	Profile.look = {"outfit": "civilian", "head": "helmet"}
	var d: Dictionary = Profile.to_dict()
	Profile.new_profile()
	Profile.from_dict(d)
	t.eq(Profile.look, {"outfit": "civilian", "head": "helmet"}, "look survives save and load")
	d.erase("look")
	Profile.from_dict(d)
	t.eq(Profile.look, SurvivorLook.default_look(), "a save from before the creator gets the default look")
	Profile.new_profile()

func test_every_combination_builds_and_follows_joints() -> void:
	for o in SurvivorLook.OUTFITS:
		for h in SurvivorLook.HEADS:
			var label := "%s + %s" % [o.id, h.id]
			var m := SurvivorModel.create({"outfit": o.id, "head": h.id})
			t.check(m != null, label + " builds")
			if m == null:
				continue
			t.add_child(m)
			var j := m.stand_joints()
			var fit: Dictionary = m.proportions()
			var leg: float = (j.hip_r as Vector3).distance_to(j.ankle_r)
			t.check(leg > (fit.thigh + fit.shin) * 0.97, label + " stands with straight legs")
			var shoulder := m._to_body * m.skeleton.get_bone_global_pose(m._bone.Arm_r).origin
			j.wrist_r = shoulder + Vector3(0.12, -0.34, -0.18)
			j.knee_l = (j.knee_l as Vector3) + Vector3(0, 0.02, -0.08)
			m.apply(j)
			var hand: Vector3 = m._to_body * m.skeleton.get_bone_global_pose(m._bone.Hand_r).origin
			t.check(hand.distance_to(j.wrist_r) < 0.01, label + " hand reaches the IK target")
			var ankle: Vector3 = m._to_body * m.skeleton.get_bone_global_pose(m._bone.Foot_l).origin
			t.check(ankle.distance_to(j.ankle_l) < 0.01, label + " foot lands on the IK target")
			m.free()

func test_legacy_look_uses_textured_survivor() -> void:
	var model := SurvivorModel.create({"outfit": "winter", "head": "cap"})
	t.check(model != null, "legacy profile loads")
	if model == null:
		return
	t.add_child(model)
	t.eq(model.look, SurvivorLook.default_look(), "legacy IDs resolve to current skin")
	var mat := model.body_mesh.mesh.surface_get_material(0) as StandardMaterial3D
	t.check(mat != null and mat.normal_enabled and mat.normal_texture != null
		and mat.roughness_texture != null and mat.metallic_texture != null
		and mat.albedo_texture != null, "all four source maps imported")
	model.set_view_layers(PlayerBody.UPPER_LAYER)
	t.eq(model.body_mesh.layers, PlayerBody.UPPER_LAYER, "body hidden in first person")
	if model.lower_mesh != null: # Headless rendering may discard surface arrays.
		t.eq(model.lower_mesh.layers, PlayerBody.FP_ONLY_LAYER, "first-person torso and legs")
		t.eq(model.lower_mesh.skin, model.body_mesh.skin, "view body shares the survivor skin")
		t.eq(model.lower_mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"only the world body casts shadows")
		var surface := model.lower_mesh.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		var heights := Vector2(INF, -INF)
		for index in surface[Mesh.ARRAY_INDEX]:
			heights.x = minf(heights.x, vertices[index].y)
			heights.y = maxf(heights.y, vertices[index].y)
		t.check(heights.x < 0.05 and heights.y > 1.35 and heights.y < 1.65,
			"view spans boots through shoulders and excludes the head")
	model.free()

func test_default_gloves_on_both_player_rigs() -> void:
	var model := SurvivorModel.create(SurvivorLook.default_look())
	var hands := PlayerWeapons.ViewHands.new()
	t.add_child(hands)
	for mesh: MeshInstance3D in [model.body_mesh, hands.rig.get_node("Arms")]:
		t.eq(mesh.mesh.get_surface_count(), 2, mesh.name + " has skin and gloves")
		if mesh.mesh.get_surface_count() < 2:
			continue
		var glove := mesh.mesh.surface_get_material(1) as StandardMaterial3D
		t.check(glove != null and glove.albedo_texture != null and glove.roughness_texture != null,
			mesh.name + " imports the glove fabric and roughness")
	model.free()
	hands.free()

func test_each_hand_flexes_independently() -> void:
	var model := SurvivorModel.create(SurvivorLook.default_look())
	t.add_child(model)
	var skel := model.skeleton
	var j := model.stand_joints()
	for side in ["Left", "Right"]:
		j.curl_l = 1.0 if side == "Left" else 0.0
		j.curl_r = 1.0 - j.curl_l
		model.apply(j)
		for hand in ["Left", "Right"]:
			for digit in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
				var parent := skel.find_bone(hand + "Hand")
				for segment in [1, 2, 3]:
					var label: String = hand + "Hand" + digit + str(segment)
					var b := skel.find_bone(label)
					t.check(b >= 0 and skel.get_bone_parent(b) == parent, label + " connected")
					if b < 0:
						break
					var rest := skel.get_bone_rest(b).basis.get_rotation_quaternion()
					t.eq(skel.get_bone_pose_rotation(b).angle_to(rest) > 0.1, hand == side, label + " flex")
					parent = b
	model.free()

func test_survivor_follows_walking_player() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	await t.get_tree().physics_frame
	var player := arena.player
	# Headless players normally skip visual creation.
	if not player.body.has_meshes:
		player.body._build_meshes()
	player.intent_override = DPMIntent.new()
	player.intent_override.move = Vector2(0,-1)
	for frame in 45:
		await t.get_tree().physics_frame
		player.body.update_pose(1.0 / 60.0, player.global_position)
	var model := player.body.skin
	t.check(model != null and model.look == Profile.look, "active outfit is worn in the arena")
	if model != null:
		var foot := model._to_body * model.skeleton.get_bone_global_pose(model._bone.Foot_l).origin
		t.check(foot.distance_to(player.body.joints.ankle_l) < 0.015, "tracks the walking foot")
	arena.queue_free()
	await t.get_tree().process_frame
	Profile.new_profile()

func test_creator_only_replaces_the_save_on_begin() -> void:
	Profile.new_profile()
	Profile.currency = 4321
	Profile.save()
	var c: Control = load("res://scripts/ui/character_creator.gd").new()
	t.add_child(c)
	await t.get_tree().process_frame
	t.eq(c.look, {"outfit": "soldier", "head": "buzzcut"}, "new games preview the supplied model")
	c._turn(PI / 2.0)
	await t.get_tree().process_frame
	t.check(is_equal_approx(c._stage.rotation.y, PI / 2.0), "side view rotates preview")
	Profile.load_save()
	t.eq(Profile.currency, 4321, "choosing options leaves the old save alone")
	c.begin_game()
	t.eq(Profile.look, SurvivorLook.default_look(), "Begin applies the look")
	t.check(Profile.currency != 4321, "Begin starts a fresh profile")
	Profile.new_profile()
	Profile.load_save()
	t.eq(Profile.look, SurvivorLook.default_look(), "the look is written to the new save")
	c.queue_free()
	await t.get_tree().process_frame
	Profile.delete_save()
	Profile.new_profile()

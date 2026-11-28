extends RefCounted
## Survivor appearance: every outfit and head combination, saving, and the New Game creator.

var t

func test_look_sanitizing() -> void:
	t.eq(SurvivorLook.sanitize(null), SurvivorLook.default_look(), "bad data gives the default look")
	t.eq(SurvivorLook.sanitize({"outfit": "nope", "head": "cap"}).outfit, "scavenger", "unknown outfit falls back")
	t.eq(SurvivorLook.sanitize({"outfit": "winter", "head": "nope"}).head, "beanie", "unknown head falls back")
	t.eq(SurvivorLook.sanitize({"outfit": "winter", "head": "cap"}), {"outfit": "winter", "head": "cap"}, "valid look is kept")
	t.eq(SurvivorLook.cycle(SurvivorLook.HEADS, "beanie", -1), "balaclava", "cycling wraps around")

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

func test_creator_only_replaces_the_save_on_begin() -> void:
	Profile.new_profile()
	Profile.currency = 4321
	Profile.save()
	var c: Control = load("res://scripts/ui/character_creator.gd").new()
	t.add_child(c)
	await t.get_tree().process_frame
	c.choose("outfit", "shadow")
	c.choose("head", "hood")
	Profile.load_save()
	t.eq(Profile.currency, 4321, "choosing options leaves the old save alone")
	c.begin_game()
	t.eq(Profile.look, {"outfit": "shadow", "head": "hood"}, "Begin applies the look")
	t.check(Profile.currency != 4321, "Begin starts a fresh profile")
	Profile.new_profile()
	Profile.load_save()
	t.eq(Profile.look, {"outfit": "shadow", "head": "hood"}, "the look is written to the new save")
	c.queue_free()
	await t.get_tree().process_frame
	Profile.delete_save()
	Profile.new_profile()

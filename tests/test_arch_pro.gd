extends RefCounted
## The production block system: catalog breadth and kits, deterministic variation, damage and
## profiles, assembly editing, prefabs, the editor model, drop-in authoring, the builder's
## performance options and the MedTac facility.

var t

func _wall(length := 4.0, extra := {}, seed := 0) -> ArchPart:
	var p := {"length": length}
	p.merge(extra, true)
	return ArchCatalog.make_part("wall_concrete_variable", p, seed)

func _tris(part: ArchPart) -> int:
	return part.mesh().triangle_count()

func _hash_mesh(part: ArchPart) -> int:
	var h := 0
	for slot: String in part.mesh().slots:
		h = hash([h, slot, part.mesh().slots[slot].v])
	return h

# ---------------------------------------------------------------- catalog

func test_catalog_breadth() -> void:
	t.check(ArchCatalog.check().is_empty(), "catalog check clean: %s" % str(ArchCatalog.check()))
	t.check(ArchCatalog.ids().size() >= 50, "at least 50 component families (%d)" % ArchCatalog.ids().size())
	for g in ["structural", "wall", "opening", "floor_ceiling", "stair", "detail", "infrastructure"]:
		t.check(not ArchCatalog.by_group(g).is_empty(), "group %s is populated" % g)
	for k in ["shared", "medtac", "corporate", "industrial"]:
		t.check(ArchCatalog.by_kit(k).size() >= 8, "kit %s has components (%d)" % [k, ArchCatalog.by_kit(k).size()])

func test_every_component_builds_at_range_ends() -> void:
	for id: String in ArchCatalog.ids():
		var def := ArchCatalog.get_def(id)
		var p := ArchCatalog.make_part(id)
		t.check(p.is_valid(), "%s builds with defaults: %s" % [id, "; ".join(p.errors)])
		for k: String in def.ranges:
			var r: Array = def.ranges[k]
			if r.size() == 2 and (def.params.get(k) is float or def.params.get(k) is int):
				for v in r:
					var q := ArchCatalog.make_part(id, {k: v}, 5)
					t.check(q.is_valid(), "%s %s=%s builds: %s" % [id, k, str(v), "; ".join(q.errors)])

# ---------------------------------------------------------------- variation

func test_finish_is_deterministic_and_separate_from_geometry() -> void:
	var a := _wall(6.0, {"finish": "auto"}, 17)
	var b := _wall(6.0, {"finish": "auto"}, 17)
	t.eq(_hash_mesh(a), _hash_mesh(b), "same seed gives the same mesh")
	var c := _wall(6.0, {"finish": "auto"}, 18)
	var differs := false
	for s in range(18, 30):
		if _hash_mesh(_wall(6.0, {"finish": "auto"}, s)) != _hash_mesh(a):
			differs = true
	t.check(differs, "different seeds vary the surface")
	# Collision and size never depend on the finish
	var plain := _wall(6.0, {}, 17)
	t.eq(plain.prisms.size(), a.prisms.size(), "a finish adds no collision")
	t.check(plain.size.is_equal_approx(a.size), "a finish does not change the size")
	t.check(c.is_valid(), "variants are valid")

func test_each_concrete_finish_row_builds() -> void:
	var rows := ArchCatalog.finishes_of("concrete")
	t.check(rows.size() >= 6, "concrete has clean, painted, aggregate, water damaged, cracked, repaired (%d)" % rows.size())
	for k: String in rows:
		var p := _wall(5.0, {"finish": k}, 3)
		t.check(p.is_valid() and _tris(p) > 0, "finish %s builds" % k)

func test_damage_changes_the_profile_not_the_footprint() -> void:
	var whole := _wall(6.0)
	var hurt := _wall(6.0, {"damage": 0.8, "variation_seed": 4})
	t.check(hurt.is_valid(), "damaged wall is valid: %s" % str(hurt.errors))
	t.check(_hash_mesh(whole) != _hash_mesh(hurt), "damage changes the mesh")
	t.check(is_equal_approx(whole.size.x, hurt.size.x), "damage keeps the length")
	var again := _wall(6.0, {"damage": 0.8, "variation_seed": 4})
	t.eq(_hash_mesh(hurt), _hash_mesh(again), "damage is deterministic")

func test_openings_recess_and_leaves() -> void:
	var rec := ArchCatalog.make_part("wall_recess")
	t.check(rec.is_valid() and _tris(rec) > 0, "recess builds")
	for id in ["door_interior", "door_double", "door_security", "door_containment", "door_sliding", "door_industrial"]:
		var p := ArchCatalog.make_part(id)
		t.check(p.is_valid(), "%s is valid" % id)
		t.check(p.mesh().slots.has("leaf") or p.mesh().slots.has("frame") or not p.inserts.is_empty(), "%s has a leaf or frame" % id)

func test_opening_too_wide_is_rejected() -> void:
	var p := ArchCatalog.make_part("door_interior", {"length": 0.5})
	t.check(not p.is_valid(), "a door wider than its wall is an error")

# ---------------------------------------------------------------- assembly

func test_two_socket_layers_on_one_wall() -> void:
	var w := _wall(4.0)
	var layers := {}
	for sid: String in w.sockets:
		layers[ArchRules.layer_of(w.socket(sid).kind)] = true
	t.check(layers.size() >= 2, "a wall carries sockets of more than one layer: %s" % str(layers.keys()))

func test_remove_replace_move_keep_the_rest_valid() -> void:
	var asm := ArchAssembly.new()
	var a := asm.place_at(_wall(4.0), Vector3.ZERO)
	var r := asm.snap(_wall(4.0), "start", a, "end")
	t.check(r.ok, "snap: " + str(r.msg))
	var r2 := asm.snap(_wall(3.0), "start", r.id, "end")
	t.check(r2.ok, "second snap")
	var dropped := asm.replace(r.id, _wall(4.0, {"thickness": 0.3}))
	t.check(dropped.size() >= 1, "a thicker wall drops the joints that no longer fit")
	asm.remove(a)
	t.eq(asm.placements.size(), 2, "remove")
	for i in asm.placements.size():
		t.eq(asm.placements[i].id, i, "ids stay contiguous")

func test_find_snaps_and_solve_do_not_mutate() -> void:
	var asm := ArchAssembly.new()
	asm.place_at(_wall(4.0), Vector3.ZERO)
	var n := asm.placements.size()
	var found := asm.find_snaps(_wall(4.0), Vector3(4.0, 0.0, 0.0), 1.0)
	t.check(not found.is_empty(), "a wall end offers a snap")
	t.eq(asm.placements.size(), n, "find_snaps places nothing")
	t.eq(asm.connections.size(), 0, "find_snaps connects nothing")

func test_different_floor_levels_and_ceiling_heights() -> void:
	var low := ArchCatalog.make_part("ceiling_suspended", {"height": 2.7, "size": [4.0, 4.0]})
	var high := ArchCatalog.make_part("ceiling_concrete", {"height": 4.2, "size": [4.0, 4.0]})
	t.check(low.is_valid() and high.is_valid(), "ceilings at two heights")
	t.check(high.size.y > 0.0, "ceiling has extent")

func test_stair_reaches_its_rise() -> void:
	var s := ArchCatalog.make_part("stair_concrete", {"rise": 3.54, "width": 1.2})
	t.check(s.is_valid(), "stair valid")
	var top := s.socket("top")
	var bottom := s.socket("bottom")
	t.check(absf((top.position.y - bottom.position.y) - 3.54) < 0.02, "the stair climbs the requested rise")

func test_prefab_airlock_closes_its_ring() -> void:
	var asm := ArchAssembly.new()
	var r := asm.add_prefab("containment_airlock")
	t.check(r.ok, "airlock builds: %s" % str(r.errors))
	t.eq(asm.errors_only(asm.validate()).size(), 0, "airlock validates")
	var open_structural := 0
	for pl: ArchAssembly.Placement in asm.placements:
		for sid: String in pl.part.sockets:
			if ArchRules.layer_of(pl.part.socket(sid).kind) == "structural" and not asm.socket_connected(pl.id, sid) and pl.part.socket(sid).kind == "wall_end":
				open_structural += 1
	t.eq(open_structural, 0, "no open wall ends in a closed ring")

func test_save_load_round_trip() -> void:
	var asm := ArchAssembly.new()
	asm.seed = 9
	asm.add_prefab("frame_bay")
	asm.add_prefab("stairwell")
	var again := ArchAssembly.from_json(asm.to_json())
	t.eq(again.placements.size(), asm.placements.size(), "same placements")
	t.eq(again.connections.size(), asm.connections.size(), "same connections")
	t.eq(again.to_json(), asm.to_json(), "round trip is exact")

# ---------------------------------------------------------------- layout

func test_layout_tee_and_variable_thickness() -> void:
	var asm := ArchAssembly.new()
	var L := ArchLayout.new()
	L.asm = asm
	L.thickness = 0.15
	L.add_node("a", 0, 0)
	L.add_node("b", 8, 0)
	L.add_node("c", 16, 0)
	L.add_node("d", 8, 6)
	L.add_edge("a", "b", [{"comp": "wall_concrete_variable"}])
	L.add_edge("b", "c", [{"comp": "wall_concrete_variable"}])
	L.add_edge("b", "d", [{"comp": "wall_concrete_variable"}])
	var r := L.build()
	t.eq(r.errors.size(), 0, "tee builds: %s" % str(r.errors))
	var tees := 0
	for pl: ArchAssembly.Placement in asm.placements:
		if pl.part.def.category == "tee" or pl.part.id().contains("tee"):
			tees += 1
	t.check(tees >= 1, "a three-way node becomes a tee")
	t.eq(asm.errors_only(asm.validate()).size(), 0, "tee layout validates")

# ---------------------------------------------------------------- editor model

func test_editor_model_edit_cycle() -> void:
	var m := ArchEditorModel.new()
	t.check(m.browse("medtac").size() >= 10, "browse filters by kit")
	t.check(m.browse("", "", "door").size() >= 3, "browse searches")
	var id := m.place("wall_concrete_variable", Vector3(1.2, 0, 1.3), 37.0, {"length": 5.0})
	t.eq(id, 0, "placed")
	var pl := m.asm.get_placement(0)
	t.check(is_equal_approx(pl.xform.origin.x, 1.0) and is_equal_approx(pl.xform.origin.z, 1.5), "position snaps to the grid")
	t.check(absf(pl.yaw_deg() - 30.0) < 0.1 or absf(pl.yaw_deg() - 45.0) < 0.1, "yaw snaps to the step: %f" % pl.yaw_deg())
	m.set_param("length", 99.0)
	t.check(m.asm.get_placement(0).part.params.length <= 12.0, "resize is clamped to the range")
	m.set_param("length", 6.0)
	t.check(is_equal_approx(m.asm.get_placement(0).part.params.length, 6.0), "resize")
	m.replace_selected("wall_lab_panel")
	t.eq(m.asm.get_placement(0).part.id(), "wall_lab_panel", "replace keeps shared parameters")
	t.check(is_equal_approx(m.asm.get_placement(0).part.params.length, 6.0), "replace keeps the length")
	m.set_look("light", "aged", "")
	t.eq(m.asm.get_placement(0).part.params.colour, "light", "material colour changes")
	m.rotate_selected(90.0)
	t.check(m.undo(), "undo")
	t.check(m.redo(), "redo")
	var res := m.validate()
	t.check(res.has("layers"), "validate reports layers")
	m.delete_selected()
	t.eq(m.asm.placements.size(), 0, "delete")
	t.check(m.undo() and m.asm.placements.size() == 1, "undo restores a deleted part")

func test_editor_model_snap_place_save_load() -> void:
	var m := ArchEditorModel.new()
	m.place("wall_concrete_variable", Vector3.ZERO, 0.0, {"length": 4.0})
	var id := m.place("wall_concrete_variable", Vector3(4.2, 0, 0.2), 0.0, {"length": 4.0}, 1.5)
	t.eq(id, 1, "second wall placed")
	t.eq(m.asm.connections.size(), 1, "placing near an end snaps and connects")
	var file := "user://arch_editor_test.json"
	t.check(m.save(file), "save")
	var m2 := ArchEditorModel.new()
	t.check(m2.load_file(file), "load")
	t.eq(m2.asm.to_json(), m.asm.to_json(), "load restores the assembly")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var node := m.build()
	t.check(node.get_child_count() > 0, "the editor builds the same nodes as the runtime")
	node.free()

func test_editor_pick_ray() -> void:
	var m := ArchEditorModel.new()
	m.place("wall_concrete_variable", Vector3(0, 0, 0), 0.0, {"length": 4.0})
	t.eq(m.pick(Vector3(2.0, 10.0, 0.0), Vector3.DOWN), 0, "a ray down onto a wall picks it")
	t.eq(m.pick(Vector3(50.0, 10.0, 0.0), Vector3.DOWN), -1, "a ray that misses picks nothing")

# ---------------------------------------------------------------- authoring

func test_dropin_component_is_in_the_catalog() -> void:
	t.check(ArchCatalog.has("support_pier_slim"), "data/arch/authored/ example is merged")
	var p := ArchCatalog.make_part("support_pier_slim")
	t.check(p.is_valid() and _tris(p) > 0 and p.sockets.size() >= 4, "the drop-in builds with sockets")
	t.check(p.size.y > 4.0, "its own defaults apply")

# ---------------------------------------------------------------- builder

func test_builder_options() -> void:
	var asm := ArchAssembly.new()
	asm.place_at(_wall(6.0, {"finish": "auto"}, 5), Vector3.ZERO)
	asm.place_at(ArchCatalog.make_part("floor_concrete", {"size": [6.0, 4.0]}), Vector3(3, 0, 2))
	var node := ArchBuilder.build(asm, {"chunk": 4.0, "occluders": true, "detail_range": 25.0})
	var stats: Dictionary = node.get_meta("stats")
	t.check(stats.generated_triangles > 0, "generated triangles reported")
	var found_range := false
	var found_occluder := false
	for n in node.find_children("*", "", true, false):
		if n is MeshInstance3D and n.visibility_range_end > 0.0:
			found_range = true
		if n is OccluderInstance3D:
			found_occluder = true
	t.check(found_range, "detail meshes get a visibility range")
	t.check(found_occluder, "an occluder is built on request")
	node.free()

# ---------------------------------------------------------------- facility

func test_facility() -> void:
	var f := ArchFacility.new()
	var asm := f.build(11)
	t.eq(f.errors.size(), 0, "facility builds without layout errors: %s" % str(f.errors))
	var errs := asm.errors_only(asm.validate())
	t.eq(errs.size(), 0, "facility validates: %s" % str(errs.slice(0, 3).map(func(e): return e.msg)))
	t.check(asm.placements.size() > 150, "a real building (%d placements)" % asm.placements.size())
	var used := {}
	for pl: ArchAssembly.Placement in asm.placements:
		used[pl.part.id()] = true
	t.check(used.size() >= 30, "many families used (%d)" % used.size())
	var b := asm.bounds()
	t.check(b.size.y > 7.0, "two storeys tall (%.1f m)" % b.size.y)
	var heights := {}
	for pl: ArchAssembly.Placement in asm.placements:
		if pl.part.def.category == "ceiling":
			heights[snappedf(pl.part.params.get("height", 0.0), 0.05)] = true
	t.check(heights.size() >= 3, "several ceiling heights: %s" % str(heights.keys()))
	t.check(f.info.get("trim", 0) > 0 and f.info.get("services", 0) > 0, "trim and services are mounted: %s" % str(f.info))
	var again := ArchFacility.new().build(11)
	t.eq(again.to_json(), asm.to_json(), "the facility is deterministic")
	var node := ArchBuilder.build(asm, {"chunk": 16.0, "detail_range": 40.0, "occluders": true})
	t.check(node.get_child_count() < 60, "few top-level nodes (%d)" % node.get_child_count())
	node.free()

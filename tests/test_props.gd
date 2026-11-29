extends RefCounted
## Validates the 200-prop registry: data, every variant's model, and loot wiring.

var t

func test_ids_and_metadata() -> void:
	var defs := PropRegistry.all()
	t.eq(defs.size(), 200, "registry holds 200 props")
	var ids := {}
	var keys := {}
	for d in defs:
		t.check(not ids.has(int(d.id)), "duplicate id %d" % int(d.id))
		t.check(not keys.has(d.key), "duplicate key %s" % d.key)
		ids[int(d.id)] = true
		keys[d.key] = true
		t.check(d.gameplay in PropRegistry.GAMEPLAY, "%s gameplay class %s" % [d.key, d.gameplay])
		t.check(d.placement.surface in PropRegistry.SURFACES, "%s surface" % d.key)
		t.check(d.placement.environment in PropRegistry.ENVIRONMENTS, "%s environment" % d.key)
		t.check(not d.placement.rooms.is_empty(), "%s room tags" % d.key)
		t.check(d.variants.size() >= 1 and d.variants.size() <= 4, "%s has 1-4 variants" % d.key)
		t.check(d.variants[0].ops.is_empty() or d.key == "puddle_overlay", "%s first variant is the base" % d.key)
		var seen := {}
		for v in d.variants:
			var s := ",".join(PackedStringArray(v.ops))
			t.check(not seen.has(s), "%s variants %s repeat the same geometry" % [d.key, v.name])
			seen[s] = true
	for i in range(1, 201):
		t.check(ids.has(i), "id %d present" % i)

func test_every_variant_builds() -> void:
	var problems := 0
	for d in PropRegistry.all():
		for i in d.variants.size():
			for issue in PropRegistry.check(d, i):
				problems += 1
				t.check(false, "%s [%s]: %s" % [d.key, d.variants[i].name, issue])
	t.eq(problems, 0, "all variants valid")

func test_variants_change_geometry() -> void:
	for d in PropRegistry.all():
		if d.key == "puddle_overlay":
			continue
		var base: ArrayMesh = Props.entry(d.kind).mesh
		for i in range(1, d.variants.size()):
			var m: ArrayMesh = Props.entry(PropRegistry.variant_kind(d, i)).mesh
			if d.variants[i].ops == ["dark"] or d.variants[i].ops == ["shatter"]:
				continue
			var same_box := m.get_aabb().is_equal_approx(base.get_aabb())
			var same_verts := _verts(m) == _verts(base)
			t.check(not (same_box and same_verts), "%s [%s] matches its base" % [d.key, d.variants[i].name])

func _verts(m: ArrayMesh) -> int:
	var n := 0
	for i in m.get_surface_count():
		n += m.surface_get_array_len(i)
	return n

func test_variant_selection_is_deterministic() -> void:
	var d := PropRegistry.def("hatchback")
	t.eq(int(d.id), 157, "lookup by key")
	t.eq(PropRegistry.def(157).key, "hatchback", "lookup by id")
	for s in 20:
		t.eq(PropRegistry.pick_variant(d, s), PropRegistry.pick_variant(d, s), "same seed, same variant")

func test_loot_tables_use_real_items() -> void:
	var containers := 0
	for d in PropRegistry.all():
		if int(d.id) >= 171:
			t.check(d.has("loot"), "container %s has loot" % d.key)
		if not d.has("loot"):
			continue
		containers += 1
		t.check(ItemDB.loot_tables.has(d.loot.table), "%s table %s exists" % [d.key, d.loot.table])
		t.check(int(d.loot.compartments) >= 1, "%s compartments" % d.key)
		for e in ItemDB.loot_tables.get(d.loot.table, {}).get("entries", []):
			t.check(ItemDB.has(e[0]), "%s rolls unknown item %s" % [d.loot.table, e[0]])
	t.check(containers >= 30, "at least 30 searchable props")

func test_container_behaviour() -> void:
	var host := Node3D.new()
	t.add_child(host)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var out: Array = []
	var safe := PropRegistry.spawn(host, "wall_safe", Vector3.ZERO, 0.0, 0, rng, out)
	t.check(safe != null and out.size() == 1, "safe spawns one container")
	var lc: LootContainer = out[0]
	t.check(lc.locked and lc.get_prompt(null).begins_with("Force"), "safe starts locked")
	t.check(lc.get_interact_time(null) > lc.search_time, "forcing takes longer")
	var before: Mesh = lc.prop_mesh.mesh
	lc.mark_searched()
	t.check(lc.searched and not lc.locked, "search unlocks it")
	t.check(lc.prop_mesh.mesh != before, "looted model replaces the closed one")
	t.eq(lc.get_interact_time(null), 0.0, "searched containers open instantly")

	out.clear()
	PropRegistry.spawn(host, "filing_cabinet", Vector3(4, 0, 0), 0.0, 0, rng, out)
	t.eq(out.size(), 4, "filing cabinet has four drawers")

	out.clear()
	PropRegistry.spawn(host, "buried_cache", Vector3(8, 0, 0), 0.0, 0, rng, out)
	var hidden: LootContainer = out[0]
	t.eq(hidden.get_prompt(null), "", "hidden cache shows no prompt until discovered")
	hidden.discovered = true
	t.check(hidden.get_prompt(null) != "", "discovered cache can be searched")
	host.queue_free()

func test_tree_models() -> void:
	for name in TreeModels.MODELS:
		var e := Props.entry("tree_" + name)
		var full := _verts(e.mesh) / 3
		var lod := _verts(e.lod) / 3
		t.check(full >= 200 and full <= 1200, "%s has %d tris" % [name, full])
		t.check(lod >= 150 and lod <= 350, "%s LOD has %d tris" % [name, lod])
		t.check(absf(e.mesh.get_aabb().end.y - e.lod.get_aabb().end.y) < 0.5, "%s LOD is as tall as the tree" % name)
		t.check(absf(e.mesh.get_aabb().position.y) < 0.3, "%s stands on the ground" % name)
		for mesh: ArrayMesh in [e.mesh, e.lod]:
			for i in mesh.get_surface_count():
				t.check(Mats.DEFS.has(mesh.surface_get_name(i)), "%s material %s" % [name, mesh.surface_get_name(i)])
		t.eq(e.cols.size(), 1, "%s has one trunk collider" % name)
		t.check(e.cols[0][1].x < 0.6 and e.cols[0][1].y > 3.0, "%s collider wraps the trunk" % name)

func test_tree_choice_is_deterministic() -> void:
	for family in TreeModels.FAMILIES:
		var seen := {}
		for i in 400:
			var p := Vector3(i * 7.3 - 300.0, 0, i * 3.1 - 200.0)
			var k := TreeModels.pick(family, p)
			t.eq(k, TreeModels.pick(family, p), "same place, same tree")
			seen[k] = true
		var f: Dictionary = TreeModels.FAMILIES[family]
		t.eq(seen.size(), f.models.size() + (1 if f.autumn != "" else 0), "%s uses all its models" % family)

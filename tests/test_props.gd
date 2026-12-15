extends RefCounted
## Validates the 200-prop registry: data, every variant's model, and loot wiring.

var t
const Finishes := preload("res://tests/prop_finishes.gd")

func test_prop_materials() -> void:
	for key: String in PbrRemat.prop_table().values():
		t.check(not PbrLib.parse(key).is_empty(), "registered prop finish " + key)
	for kind in ["desk#break,dent", "mod_cab_supply#worn,open", "crate#rust"]:
		var mesh: ArrayMesh = Props.entry(kind).mesh
		var bindings := PbrRemat.prop_table(PbrRemat.prop_wear(kind))
		var count := 0
		for i in mesh.get_surface_count():
			var key := mesh.surface_get_name(i)
			if bindings.has(key):
				count += 1
				t.eq(mesh.surface_get_material(i), PbrLib.get_mat(bindings[key], PbrLib.Mapping.OBJECT), kind + " " + key)
		t.check(count > 0, kind + " uses object-space finishes")
	var room := MapBuilding.new()
	room.furnish("desk#dent", Transform3D.IDENTITY, false)
	room.furnish("desk", Transform3D.IDENTITY, false)
	room.finish()
	var batch := room.get_node("Textured_desk") as MultiMeshInstance3D
	t.eq(batch.multimesh.mesh, Props.entry("desk").mesh, "baked desktop keeps its own materials")
	var interior := (room.get_node("Interior") as MeshInstance3D).mesh as ArrayMesh
	t.check(interior.surface_find_by_name("pbr_wood_oak") >= 0, "merged desktop retains wood")
	room.free()
	var m := StandardMaterial3D.new()
	var tex := GradientTexture1D.new()
	m.roughness_texture = tex
	m.metallic_texture = tex
	m.normal_texture = tex
	m.roughness = 0.32
	TexturedModels.dress_prop(m, 0.8)
	t.check(m.roughness_texture == tex and m.metallic_texture == tex and m.normal_texture == tex, "authored maps survive")
	t.check(is_equal_approx(m.roughness, 0.32), "authored roughness scale survives")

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
			var kind := PropRegistry.variant_kind(d,i)
			Finishes.check(t,kind,Props.entry(kind))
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
			if same_box and same_verts and d.variants[i].ops == ["open"]:
				# An opening can remain entirely inside its fixed frame.
				t.check(_slides_match(d.kind, base, m), "%s moves inside its frame" % d.key)
				continue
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

# ------------------------------------------------------------------ Blender models (PropModels)

func _baseline() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/props/baseline.json"))

func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

## Maps place props by their bounds and collision, so a new model may not move either.
func test_models_match_baseline() -> void:
	var base := _baseline()
	t.check(PropModels.index().size() >= 12, "the pilot models are indexed")
	for kind in PropModels.index():
		t.check(ResourceLoader.exists(PropModels.DIR % kind), "%s model exists" % kind)
		var b: Dictionary = base[kind]
		var e := Props.entry(kind)
		var box: AABB = e.mesh.get_aabb()
		var lo := _v3(b.min)
		var hi := _v3(b.max)
		for i in 3:
			var tol := maxf(0.03, 0.03 * (hi[i] - lo[i])) + 0.002
			if e.has("textured") and i != 1:
				# A real shape may be narrower than the box drawn for it, never wider.
				t.check(box.position[i] >= lo[i] - tol and box.end[i] <= hi[i] + tol, "%s stays inside its bounds on axis %d" % [kind, i])
				continue
			t.check(absf(box.position[i] - lo[i]) <= tol and absf(box.end[i] - hi[i]) <= tol, "%s keeps its bounds on axis %d" % [kind, i])
		t.eq(e.cols.size(), b.cols.size(), "%s keeps its collision boxes" % kind)
		for i in mini(e.cols.size(), b.cols.size()):
			for k in e.cols[i].size():
				t.check((e.cols[i][k] as Vector3).is_equal_approx(_v3(b.cols[i][k])), "%s collision box %d" % [kind, i])
		t.eq([e.info.surface, float(e.info.pen), e.info.shadow], [b.surface, float(b.pen), b.shadow], "%s surface info" % kind)

func test_every_hard_prop_has_one_wave() -> void:
	var src := FileAccess.get_file_as_string("res://tools/props/blender/waves.py")
	var lists := src.substr(0, src.find("CLASS = {"))
	var seen := {}
	for m in RegEx.create_from_string("[a-z_0-9]+").search_all(lists):
		seen[m.get_string()] = int(seen.get(m.get_string(), 0)) + 1
	for kind in _baseline():
		t.eq(int(seen.get(kind, 0)), 1, "%s is listed once in waves.py" % kind)

## Vertex colours are the models' shading: they must reach merged rooms and every variant.
func test_model_colors_survive() -> void:
	for kind in PropModels.index():
		var ops := ["dent", "bend", "tilt", "crush", "topple", "break", "rust", "burn", "strip", "shatter", "dark", "blood", "grow", "stack", "load", "small", "large", "alt", "open"]
		for op in [""] + ops:
			var e := Props.entry(kind if op == "" else "%s#%s" % [kind, op])
			if e.has("textured"):
				continue  # shaded by its texture; see test_textured_models
			var mesh: ArrayMesh = e.mesh
			var shaded := false
			for i in mesh.get_surface_count():
				var a := mesh.surface_get_arrays(i)
				var c = a[Mesh.ARRAY_COLOR]
				if c is PackedColorArray and not c.is_empty():
					t.eq(c.size(), a[Mesh.ARRAY_VERTEX].size(), "%s#%s has a colour per vertex" % [kind, op])
					for k in c:
						shaded = shaded or k.r < 0.95
			t.check(shaded, "%s#%s keeps its shading" % [kind, op])
		if Props.entry(kind).has("textured"):
			continue  # never merged
		var mk := MeshKit.new()
		mk.box("concrete", Vector3.ZERO, Vector3.ONE)
		mk.add_mesh(Props.entry(kind).mesh, Transform3D.IDENTITY)
		mk.box("concrete", Vector3.ZERO, Vector3.ONE)
		for key in mk._surfaces:
			var s: Dictionary = mk._surfaces[key]
			t.check(s.c.is_empty() or s.c.size() == s.v.size(), "%s merged with plain geometry" % kind)

## Textured models keep their UVs and limits, and buildings draw them instead of merging them.
func test_textured_models() -> void:
	var kinds := TexturedModels.index().duplicate()
	kinds.merge(Props.Revamp.index(), true)
	for kind in kinds:
		var spec: Dictionary = kinds[kind]
		var e := Props.entry(kind)
		t.check(e.has("textured"), "%s uses its textured model" % kind)
		var mesh: ArrayMesh = e.mesh
		if Props.Revamp.index().has(kind):
			_check_revamp(kind, mesh)
			if PropModels.opens(kind):
				_check_revamp(kind + "#open", Props.entry(kind + "#open").mesh)
		else:
			t.eq(mesh.get_surface_count(), 1, "%s is one surface" % kind)
			var a := mesh.surface_get_arrays(0)
			t.check(a[Mesh.ARRAY_TEX_UV] != null, "%s keeps its UVs" % kind)
			var tris: int = a[Mesh.ARRAY_INDEX].size() / 3
			t.check(tris <= int(spec.max_tris), "%s has %d tris, limit %d" % [kind, tris, spec.max_tris])
			var m := mesh.surface_get_material(0) as StandardMaterial3D
			t.check(m != null and m.albedo_texture != null, "%s has a texture" % kind)
			if m != null and m.albedo_texture != null:
				t.check(m.albedo_texture.get_width() <= int(spec.texture), "%s texture is at most %d px" % [kind, spec.texture])
		var building := MapBuilding.new()
		building.furnish(kind, Transform3D.IDENTITY, false)
		building.furnish(kind, Transform3D(Basis.IDENTITY, Vector3(3, 0, 0)), false)
		building.finish()
		var batch := building.get_node_or_null("Textured_" + kind) as MultiMeshInstance3D
		t.check(batch != null and batch.multimesh.instance_count == 2, "%s is instanced indoors" % kind)
		building.free()
		var large := Props.entry(kind + "#large")
		t.check(large.has("textured") and large.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] != null, "%s stays textured when resized" % kind)
		t.check(large.mesh.get_aabb().size.x > mesh.get_aabb().size.x, "%s#large is larger" % kind)
		t.check(not Props.entry(kind + "#rust").has("textured"), "%s damage variants keep the drawn geometry" % kind)

func _check_revamp(kind: String, mesh: ArrayMesh) -> void:
	var baked := false
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as ShaderMaterial
		if mat == null:
			continue # Glass and other untextured parts.
		baked = true
		var arrays := mesh.surface_get_arrays(i)
		for slot in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_TANGENT]:
			t.check(arrays[slot] != null, "%s keeps vertex channel %d" % [kind, slot])
		for param in ["albedo_map", "normal_map", "orm_map", "micro_albedo", "micro_normal"]:
			t.check(mat.get_shader_parameter(param) is Texture2D, "%s binds %s" % [kind, param])
	t.check(baked, "%s uses its baked material" % kind)

# A shutter or sash can slide without changing the overall box. Check every
# vertex against the declared translations and require each panel to move.
func _slides_match(kind: String, shut: ArrayMesh, opened: ArrayMesh) -> bool:
	if not PropModels.opens(kind) or shut.get_surface_count() != opened.get_surface_count():
		return false
	var slides: Array[Vector3] = []
	for part: Dictionary in PropModels.index()[kind].moving.values():
		if not is_zero_approx(float(part.deg)):
			return false
		slides.append(Vector3(part.slide[0], part.slide[1], part.slide[2]))
	var moved := {}
	var fixed := false
	for i in shut.get_surface_count():
		var a: PackedVector3Array = shut.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var b: PackedVector3Array = opened.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		if a.size() != b.size() or shut.surface_get_name(i) != opened.surface_get_name(i):
			return false
		for j in a.size():
			var delta := b[j] - a[j]
			if delta.is_zero_approx():
				fixed = true
				continue
			var found := false
			for slide in slides:
				if delta.distance_to(slide) < 0.0001:
					moved[slide] = true
					found = true
					break
			if not found:
				return false
	return fixed and moved.size() == slides.size()

## Doors, lids and drawers move; nothing is cut away.
func test_moving_parts_open() -> void:
	for kind in PropModels.index():
		if not PropModels.opens(kind):
			continue
		var shut: ArrayMesh = Props.entry(kind).mesh
		var open: ArrayMesh = Props.entry(kind + "#open").mesh
		t.eq(_verts(open), _verts(shut), "%s keeps every face when opened" % kind)
		var extends_out := not open.get_aabb().is_equal_approx(shut.get_aabb())
		t.check(extends_out or _slides_match(kind, shut, open), "%s opens outwards or slides within its frame" % kind)
		t.check(open.get_aabb().end.y >= shut.get_aabb().end.y - 0.15, "%s keeps its top" % kind)

## Furniture that maps place through Zone.container swings open when it is searched.
func test_zone_container_opens() -> void:
	var zone := Zone.new()
	zone.rng = RandomNumberGenerator.new()
	var host := Node3D.new()
	zone.add_child(host)
	for kind in ["fridge", "wardrobe#rust", "crate", "ambulance",
			"metal_crate", "ammo_box", "medical_case", "first_aid_cabinet", "pharma_case", "tool_box",
			"tool_chest", "tool_trolley", "duffel_bag", "backpack", "suitcase", "wall_safe",
			"cash_register", "cash_drawer", "electronics_case", "computer_tower", "food_box", "food_cooler",
			"pantry_cabinet", "buried_cache", "wall_compartment", "weapon_case", "research_case", "high_security_container"]:
		var lc := zone.container(host, kind, Vector3.ZERO, 0.0, "Test", ItemDB.loot_tables.keys()[0])
		t.check(lc.prop_mesh != null, "%s has a mesh to swap" % kind)
		var shut: ArrayMesh = lc.prop_mesh.mesh
		lc.mark_searched()
		t.check(lc.prop_mesh.mesh != shut, "%s changes when searched" % kind)
		t.eq(_verts(lc.prop_mesh.mesh), _verts(shut), "%s swings open without losing faces" % kind)
	zone.free()

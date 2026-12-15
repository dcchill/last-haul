extends RefCounted
## Every modular prop in every condition: geometry, materials, origin, collision,
## budgets, determinism and searching.

var t
const Finishes := preload("res://tests/prop_finishes.gd")

const MAX_TRIS := 4500
## Surfaces per prop, each one draw call.
const MAX_MATERIALS := 10

func _tris(m: ArrayMesh) -> int:
	var n := 0
	for i in m.get_surface_count():
		n += m.surface_get_array_len(i) / 3
	return n

func test_definitions() -> void:
	t.check(ModularProps.keys().size() >= 30, "the families produce many props")
	for key: String in ModularProps.keys():
		var d := ModularProps.def(key)
		t.check(d.family in ModularProps.FAMILIES, "%s family" % key)
		t.check(not key.contains("open") and not key.contains("break") and PropRegistry.def(key).is_empty(), "%s key is usable" % key)
		if d.has("loot"):
			t.check(ItemDB.loot_tables.has(d.loot[1]), "%s loot table %s" % [key, d.loot[1]])

func test_every_condition_builds() -> void:
	for key: String in ModularProps.keys():
		var d := ModularProps.def(key)
		var wall := float(d.get("wall", 0)) > 0.0
		for condition: String in ModularProps.CONDITIONS:
			for suffix: String in ["", ",open"]:
				var kind: String = "%s#%s%s" % [key, condition, suffix]
				var e := Props.entry(kind)
				Finishes.check(t,kind,e)
				var mesh: ArrayMesh = e.mesh
				t.check(mesh.get_surface_count() > 0 and mesh.get_surface_count() <= MAX_MATERIALS, "%s has %d materials" % [kind, mesh.get_surface_count()])
				for i in mesh.get_surface_count():
					var m := mesh.surface_get_name(i)
					t.check(Mats.DEFS.has(m) or Mats.EMISSIVE.has(m), "%s material %s" % [kind, m])
				t.check(_tris(mesh) <= MAX_TRIS, "%s has %d tris" % [kind, _tris(mesh)])
				# Flat fixtures are scenery: no collision, so they never reserve floor or block nav.
				var scenery: bool = float(d.get("flat", 0)) > 0.0 or d.family == "fixture" and not (String(d.get("type", "sign")) in ["extinguisher", "fire_station", "hose_reel", "eyewash"] or d.get("style", "") == "hood")
				if not scenery:
					t.check(not e.cols.is_empty(), "%s has collision" % kind)
				for c in e.cols:
					var s: Vector3 = c[1]
					t.check(s.x > 0.0 and s.y > 0.0 and s.z > 0.0, "%s collision box %s" % [kind, s])
				var box := mesh.get_aabb()
				# A broken tray run droops and drops cables below the edge it was hung by.
				var floor_y := -0.45 if d.get("type", "") == "tray" and wall and condition in ["damaged", "abandoned"] and float(d.get("vertical", 0)) == 0.0 else -0.03
				t.check(box.position.y > floor_y, "%s stays above its origin (%.3f)" % [kind, box.position.y])
				if wall:
					t.check(box.position.z > -0.02, "%s keeps its back at z = 0 (%.3f)" % [kind, box.position.z])
		var clean: AABB = Props.entry(key).mesh.get_aabb()
		var w := float(d.w)
		t.check(clean.size.x >= w - 0.05 and clean.size.x <= w + 0.16, "%s is %.2f m wide, declared %.2f" % [key, clean.size.x, w])
		t.check(clean.end.y >= float(d.h) - 0.06, "%s reaches its height (%.2f of %.2f)" % [key, clean.end.y, float(d.h)])
		if not wall:
			t.check(clean.position.y < 0.01, "%s stands on the floor" % key)

func test_conditions_differ() -> void:
	for key: String in ModularProps.keys():
		var seen := {}
		for condition: String in ModularProps.CONDITIONS:
			var e := Props.entry("%s#%s" % [key, condition])
			var sig := "%d %s %s" % [_tris(e.mesh), e.mesh.get_aabb(), str(_surfaces(e.mesh))]
			t.check(not seen.has(sig), "%s %s looks like %s" % [key, condition, seen.get(sig, "")])
			seen[sig] = condition

func _surfaces(m: ArrayMesh) -> Array:
	var out := []
	for i in m.get_surface_count():
		var colors = m.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
		out.append("%s:%d:%d" % [m.surface_get_name(i), m.surface_get_array_len(i), hash(colors)])
	out.sort()
	return out

func test_signs_are_lettered() -> void:
	for key: String in ModularProps.keys():
		var d := ModularProps.def(key)
		if float(d.get("wall", 0)) > 0.0 and d.family in ["fixture", "display", "campus"]:
			t.check(d.has("mount"), "%s says how high to hang it" % key)
		for line: String in d.get("lines", []) + [d.get("header", ""), d.get("title", "")]:
			for i in line.length():
				t.check(ModFixture.FONT.has(line[i].to_upper()), "%s: no glyph for '%s'" % [key, line[i]])

func test_builds_are_deterministic() -> void:
	for key in ["mod_cab_supply", "mod_rack_heavy", "mod_bench_lab", "mod_encl_server"]:
		var a: ArrayMesh = Props.entry(key + "#damaged").mesh
		Props._cache.erase(key + "#damaged")
		var b: ArrayMesh = Props.entry(key + "#damaged").mesh
		t.eq(_surfaces(b), _surfaces(a), "%s rebuilds identically" % key)

func test_variant_ops_still_apply() -> void:
	var base: ArrayMesh = Props.entry("mod_cab_supply").mesh
	var fallen: ArrayMesh = Props.entry("mod_cab_supply#abandoned,topple").mesh
	t.check(fallen.get_aabb().size.y < base.get_aabb().size.y * 0.8, "a cabinet can be toppled")

func test_searching_opens_it() -> void:
	var zone := Zone.new()
	zone.rng = RandomNumberGenerator.new()
	var host := Node3D.new()
	zone.add_child(host)
	for key: String in ModularProps.keys():
		var d := ModularProps.def(key)
		if not d.has("loot") or not ModularProps.opens(key):
			continue
		var lc := zone.container(host, key + "#worn", Vector3.ZERO, 0.0, d.loot[0], d.loot[1])
		t.check(lc.prop_mesh != null, "%s has a mesh to swap" % key)
		var shut: ArrayMesh = lc.prop_mesh.mesh
		lc.mark_searched()
		t.check(lc.prop_mesh.mesh != shut, "%s opens when searched" % key)
		var opened: Vector3 = lc.prop_mesh.mesh.get_aabb().end
		# doors and drawers come forward; lids go up
		t.check(opened.z > shut.get_aabb().end.z + 0.05 or opened.y > shut.get_aabb().end.y + 0.05, "%s swings or lifts open" % key)
	zone.free()

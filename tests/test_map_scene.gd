extends RefCounted
## Checks the hand-editable Outbreak Perimeter scene: every piece is configured, and
## what is inside a building follows it when the building is moved.

var t

func _map() -> ZonePerimeter:
	return (load(ZonePerimeter.SCENE) as PackedScene).instantiate()

func _build(z: ZonePerimeter) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	t.add_child(z)
	z.build(rng, {"drain": true})

func test_baked_faces_do_not_fight() -> void:
	const Audit := preload("res://tools/maps/mesh_audit.gd")
	var boxes := 0
	for g: Array in Audit.groups():
		var m := Audit.new()
		m.load_group(g)
		boxes += m.boxes.size()
		for p: Dictionary in m.pairs(0.05):
			t.check(false, "%s: %s and %s share a plane at %.2v" % [g[0], p.a.mat, p.b.mat, p.at])
	t.check(boxes > 10000, "mesh boxes found (%d)" % boxes)

func test_architecture_does_not_wobble() -> void:
	_check_still(_map(), 100)
	_check_still(Raid.make_zone("everglades"), 40)

func _check_still(z: Zone, at_least: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	t.add_child(z)
	z.build(rng, {"drain": true})
	var n := 0
	for mi: MeshInstance3D in z.find_children("*", "MeshInstance3D", true, false):
		if not (mi is MapMesh or mi.name == "Interior" or mi.name == "GroundMarks"):
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as ShaderMaterial
			if mat != null:
				n += 1
				# Blackwater sand reads VERTEX only to project its material.
				var still := mat.shader == PbrLib.SHADER or mat.shader == PbrLib.GLASS_SHADER
				if mat.shader == preload("res://shaders/blackwater_ground.gdshader"):
					var writes := RegEx.create_from_string(r"\b(?:VERTEX|POSITION)(?:\.\w+)?\s*[-+*/]?=")
					still = writes.search(mat.shader.code) == null
				t.check(still or mat.get_shader_parameter("snap") == false, "%s surface %d is still" % [z.get_path_to(mi), i])
	t.check(n > at_least, "architecture surfaces found (%d)" % n)
	z.free()

func test_every_piece_is_configured() -> void:
	_check_pieces(_map(), 5000)
	_check_pieces(Raid.make_zone("everglades"), 500)

func _check_pieces(z: Zone, at_least: int) -> void:
	t.add_child(z)
	var n := 0
	var scavengers := 0
	var ids := {}
	for node in z.find_children("*", "Node3D", true, false):
		if not node is MapPiece:
			continue
		n += 1
		if node is MapSpawn and "scavenger" in (node as MapSpawn).kinds:
			scavengers += 1
			t.check((node as MapSpawn).squad_id != "", "%s has a squad id" % z.get_path_to(node))
		for w in (node as MapPiece)._get_configuration_warnings():
			t.check(false, "%s: %s" % [z.get_path_to(node), w])
		if node is MapLoose:
			t.check(ItemDB.has(node.item) or ItemDB.loot_tables.has(node.item), "%s: unknown item %s" % [z.get_path_to(node), node.item])
		var id := ""
		if node is MapInsertion or node is MapExtraction or node is MapLandmark:
			id = "%s/%s" % [node.get_script().resource_path, node.id]
			t.check(not ids.has(id), "duplicate id %s" % id)
			ids[id] = true
		elif node is MapFurniture:
			t.check(node.building() != null, "%s is inside a building" % z.get_path_to(node))
	print("  map pieces: ", n)
	t.check(n > at_least, "pieces found (%d)" % n)
	t.eq(scavengers, 13 if z is ZonePerimeter else 10, "%s has authored scavenger spawns" % z.name)
	z.free()

## Relief belongs in open ground: nothing rises or dips under buildings, paving, fences,
## big props or the places the raid relies on.
func test_relief_stays_clear_of_fixed_things() -> void:
	const Relief := preload("res://tools/maps/relief.gd")
	for path: String in [ZonePerimeter.SCENE, ZoneEverglades.SCENE]:
		var map: Node = (load(path) as PackedScene).instantiate()
		var relief := Relief.new()
		relief.collect(map)
		for v: Dictionary in relief.violations(map):
			t.check(false, "%s: %s covers flat ground at %s: %s %s" % [path.get_file(), v.feature, v.at.round(), v.kind, v.area])
		var terrains: Array = Relief.terrains(map)
		t.check(not terrains.is_empty(), "%s has terrain" % path.get_file())
		for terrain: MapRiverTerrain in terrains:
			for c: RiverChannel in terrain.channels():
				t.check(c.max_slope() <= MapRiverTerrain.MAX_SLOPE + 0.01 or not (c.dry or c.raised), "%s/%s can be walked (%.0f degrees)" % [path.get_file(), c.name, c.max_slope()])
		map.free()

func test_every_insertion_is_placed() -> void:
	var z := _map()
	_build(z)
	var placed := z.insertions.map(func(i): return i.id)
	for id in ZonePerimeter.INSERTION_IDS:
		t.check(id in placed, "insertion %s is in the scene" % id)
	t.check(z.find_children("*", "Node3D", true, false).all(func(n): return not n is MapPiece or n is MapBuilding or n.get_child_count() > 0), "pieces are dropped once emitted")
	z.free()

func _near(list: Array, p: Vector3, r: float) -> int:
	return list.filter(func(q): return Vector2(q.x - p.x, q.z - p.z).length() < r).size()

func test_contents_follow_a_moved_building() -> void:
	var a := _map()
	_build(a)
	var z := _map()
	var house := z.get_node("Neighborhood/Buildings").get_child(0) as Node3D
	var title: String = (house as MapBuilding).map_title
	var by := Vector3(0, 0, 500)
	house.position += by
	_build(z)
	var of := func(zone: ZonePerimeter) -> Dictionary:
		var b: Dictionary = zone.map_data.buildings.filter(func(x): return x.name == title)[0]
		return {
			"rect": b.rect,
			"rooms": zone.interior_rooms.filter(func(r): return r.building == String(house.name)).map(func(r): return r.xform.origin),
			"thermal": zone.thermal_rooms.filter(func(r): return r.building == String(house.name)).map(func(r): return r.aabb.position),
			"loot": zone.containers.filter(func(c): return zone.get_node(a.get_path_to(a.get_node("Neighborhood/Buildings/" + String(house.name)))).is_ancestor_of(c)).map(func(c): return c.get_parent().global_position),
			"marks": zone.landmarks.values().filter(func(p): return (b.rect as Rect2).has_point(Vector2(p.x, p.z))),
		}
	var was: Dictionary = of.call(a)
	var now: Dictionary = of.call(z)
	t.check((now.rect as Rect2).position.is_equal_approx((was.rect as Rect2).position + Vector2(0, 500)), "map rectangle moved")
	for k in ["rooms", "thermal", "loot", "marks"]:
		t.check(not was[k].is_empty(), "%s found in the house" % k)
		t.eq(now[k].size(), was[k].size(), "%s kept" % k)
		for i in mini(now[k].size(), was[k].size()):
			t.check((now[k][i] as Vector3).distance_to((was[k][i] as Vector3) + by) < 0.01, "%s %d moved with the house" % [k, i])
	a.free()
	z.free()

func test_scaled_and_tilted_container() -> void:
	var z := Zone.new()
	z.rng = RandomNumberGenerator.new()
	t.add_child(z)
	var plain := z.container_at(z, "crate", Transform3D.IDENTITY, "A", "crate")
	var xf := Transform3D(Basis.from_euler(Vector3(0.3, 0.5, 0)).scaled_local(Vector3(2, 1, 1)), Vector3(5, 1, 5))
	var big := z.container_at(z, "crate", xf, "B", "crate")
	var root := big.get_parent() as Node3D
	t.check(root.transform.basis.get_scale().is_equal_approx(Vector3.ONE), "physics root is never scaled")
	t.check(root.position.is_equal_approx(xf.origin), "position kept")
	var size := func(lc: LootContainer) -> Vector3:
		return ((lc.get_parent().find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D).shape as BoxShape3D).size
	t.check(is_equal_approx((size.call(big) as Vector3).x, (size.call(plain) as Vector3).x * 2.0), "collision follows the scale")
	z.free()

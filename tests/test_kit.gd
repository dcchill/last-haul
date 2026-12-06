extends RefCounted
## The PBR material library, the architecture kit and representative props: every key
## builds, every model matches its entry in data/kit.json and its class budget, and the
## four acceptance rooms are solid, walkable and free of z-fighting at both heights.

var t

## GEOMETRY_STANDARDS.md section 1: triangles at most, material slots at most.
const BUDGETS := {"architecture": [1000, 3], "small": [600, 2], "medium": [2000, 3], "large": [5000, 5]}
## Phase 2 assets over a version 3 ceiling, held where they were built until the Phase 3
## rework (the same list as tools/kit/blender/kitlib.py).
const OVER_BUDGET := {"office_desk": 6898, "electrical_panel": 4800, "storage_container": 4500, "medical_cart": 2500,
	"industrial_wall_lamp": 1500, "microscope": 1499, "kit_inst_ceiling_grid_240": 1004}

func test_every_material_key_builds() -> void:
	t.eq(PbrLib.families().size(), 15, "ten core families, wood, three grounds and biological")
	t.eq(PbrLib.variants().size(), 7, "six variants and contaminated")
	for family: String in PbrLib.families():
		var def: Dictionary = PbrLib.data().families[family]
		t.check(def.colours.has(def.colour), "%s default colour listed" % family)
		for colour: String in def.colours:
			var c := Color(String(def.colours[colour]))
			var value := c.get_luminance() * 255.0
			t.check(value >= 30.0 and value <= 240.0, "%s %s albedo %d in range" % [family, colour, value])
			t.eq(PbrLib.parse(PbrLib.key_of(family, colour)).get("colour"), colour, "%s %s parses" % [family, colour])
		for variant: String in PbrLib.variants():
			var key := PbrLib.key_of(family, "", variant)
			var m := Mats.get_mat(key) as ShaderMaterial
			t.check(m != null, "%s builds" % key)
			if m == null:
				continue
			t.check(Mats.still(key) == m, "%s needs no second still copy" % key)
			if def.get("shader", "") != "glass":
				for map in ["albedo_tex", "normal_tex", "orm_tex"]:
					t.check(m.get_shader_parameter(map) is Texture2D, "%s has %s" % [key, map])
				t.eq(float(m.get_shader_parameter("metallic_v")), float(def.metallic), "%s metalness" % key)
		for p: String in PbrLib.wear_of(family, "rusted"):
			t.check(p in PbrLib.WEAR_PARAMS, "%s is a wear parameter" % p)
	t.check(PbrLib.parse("pbr_nothing").is_empty(), "unknown family rejected")
	t.check(PbrLib.parse("pbr_concrete@melted").is_empty(), "unknown variant rejected")
	t.check(PbrLib.parse("tile_white").is_empty(), "existing Mats keys are not library keys")
	t.check(PbrLib.get_mat("pbr_concrete", PbrLib.Mapping.UV) != PbrLib.get_mat("pbr_concrete"), "one material per projection")

func test_every_model_matches_its_entry() -> void:
	var sets := {}
	for name: String in KitLib.index():
		var e := KitLib.entry(name)
		var parts := KitLib.meshes(name)
		t.check(not parts.is_empty(), "%s loads" % name)
		var box := AABB()
		var tris := 0
		var slots := {}
		for part in parts:
			var mesh: Mesh = part[0]
			var b: AABB = (part[1] as Transform3D) * mesh.get_aabb()
			box = b if tris == 0 else box.merge(b)
			for i in mesh.get_surface_count():
				var a := mesh.surface_get_arrays(i)
				tris += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				t.check(a[Mesh.ARRAY_TEX_UV] != null and a[Mesh.ARRAY_TANGENT] != null, "%s surface %d has UVs and tangents" % [name, i])
				var key := mesh.surface_get_material(i).resource_name
				slots[key] = true
				if not e.get("own_maps", false):
					t.check(KitLib.material_for(key, KitLib.projection_of(name), {}) != null, "%s material %s resolves" % [name, key])
		var budget: Array = BUDGETS[e.cls]
		t.check(tris <= maxi(budget[0], OVER_BUDGET.get(name, 0)), "%s %d triangles within %s budget" % [name, tris, e.cls])
		if OVER_BUDGET.has(name):
			t.check(tris > budget[0], "%s now fits its budget: take it off OVER_BUDGET" % name)
		t.check(slots.size() <= budget[1], "%s %d materials within %s budget" % [name, slots.size(), e.cls])
		var low := KitLib._v3(e.min)
		var high := KitLib._v3(e.max)
		t.check(box.position.distance_to(low) < 0.02 and box.end.distance_to(high) < 0.02, "%s bounds match: %s" % [name, box])
		t.check(not e.boxes.is_empty() or name.contains("trim") or name.contains("_light") or box.get_longest_axis_size() < 2.5, "%s has collision" % name)
		sets[e.group] = int(sets.get(e.group, 0)) + 1
	t.check(sets.get("arch", 0) >= 80, "architecture modules present (%d)" % sets.get("arch", 0))
	t.eq(sets.get("prop", 0), 10, "ten representative props")

## The Phase 2 rematerial prototypes change surfaces only.
func test_rematerial_keeps_silhouette_and_rig() -> void:
	for kind: String in RealismSamples.KINDS:
		var swap := RealismSamples.adapted(kind)
		t.check(not swap.is_empty(), "%s adapts" % kind)
		for source: Mesh in swap:
			var made: Mesh = swap[source]
			t.eq(RealismAdapt.triangles(made), RealismAdapt.triangles(source), "%s triangle count" % kind)
			t.check(_corner_sum(made).distance_to(_corner_sum(source)) < 0.01, "%s corners unmoved" % kind)
			t.eq(made.get_surface_count(), 1, "%s mesh is one material" % kind)
			var skinned: bool = source.surface_get_arrays(0)[Mesh.ARRAY_BONES] != null
			for i in made.get_surface_count():
				var a := made.surface_get_arrays(i)
				t.check(a[Mesh.ARRAY_TEX_UV] != null and a[Mesh.ARRAY_TANGENT] != null, "%s surface %d has UVs and tangents" % [kind, i])
				var m := made.surface_get_material(i) as ORMMaterial3D
				t.check(m != null and m.albedo_texture != null and m.normal_texture != null and m.orm_texture != null, "%s surface %d has its authored maps" % [kind, i])
				var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				t.check(Array(uv).all(func(p): return p.x >= 0.0 and p.x <= 1.0 and p.y >= 0.0 and p.y <= 1.0), "%s surface %d stays on its atlas" % [kind, i])
				if skinned:
					var count := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					t.check(a[Mesh.ARRAY_BONES] != null and a[Mesh.ARRAY_WEIGHTS].size() / count >= 4, "%s surface %d keeps its weights" % [kind, i])
		var pair := RealismSamples.pair(kind)
		if kind != "prop":
			# Parts, bones and markers are the game builder's; only meshes are exchanged.
			t.eq(_node_names(pair[1]), _node_names(pair[0]), "%s keeps its nodes and markers" % kind)
		for node: Node in pair:
			node.free()

## Paths of every node, without the numbers Godot gives unnamed ones.
func _node_names(root: Node) -> Array:
	var unnamed := RegEx.create_from_string("@[0-9]+")
	var out: Array = root.find_children("*", "", true, false).map(func(n): return unnamed.sub(String(root.get_path_to(n)), "@", true))
	out.sort()
	return out

## Sum of every triangle corner, indexed or not: unchanged by regrouping or unindexing.
## Summed in doubles, since regrouping changes the order.
func _corner_sum(mesh: Mesh) -> Vector3:
	var x := 0.0
	var y := 0.0
	var z := 0.0
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var index = a[Mesh.ARRAY_INDEX]
		var corners: Array = range(v.size()) if index == null or index.is_empty() else Array(index)
		for k: int in corners:
			x += v[k].x
			y += v[k].y
			z += v[k].z
	return Vector3(x, y, z)

func test_runs_are_exactly_their_grid_length() -> void:
	for name: String in KitLib.index():
		if not (name.contains("_wall_") and KitLib.entry(name).group == "arch"):
			continue
		var tag: String = name.get_slice("_h", 0).get_slice("_", name.get_slice("_h", 0).count("_"))
		var length: float = {"120": 1.2, "240": 2.4, "fill": 1.0}.get(tag, 0.0)
		if length == 0.0:
			continue
		var e := KitLib.entry(name)
		t.check(absf(float(e.min[0])) < 0.001 and absf(float(e.max[0]) - length) < 0.001, "%s spans 0..%s (%s..%s)" % [name, length, e.min[0], e.max[0]])

func test_options_swap_and_vary_materials() -> void:
	var n := KitLib.instance("kit_inst_wall_plain_240_h334", {"swap": {"pbr_drywall_white": "pbr_drywall_green"}, "variant": "dirty", "solid": false})
	var keys := []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			keys.append(mi.get_surface_override_material(i).resource_name)
	t.check("pbr_drywall_green@dirty" in keys, "swap then variant applied: %s" % [keys])
	t.eq(n.find_children("*", "StaticBody3D", true, false).size(), 0, "dressing has no collision")
	n.free()
	var stretched := KitLib.merge([["kit_inst_wall_plain_fill_h334", Transform3D(Basis.from_scale(Vector3(0.7, 1, 1)), Vector3.ZERO)]])
	var shape: CollisionShape3D = stretched.find_children("*", "CollisionShape3D", true, false)[0]
	t.check(absf((shape.shape as BoxShape3D).size.x - 0.7) < 0.001, "stretched filler collision stretches")
	stretched.free()

func test_rooms_are_solid_walkable_and_do_not_fight() -> void:
	for room: String in KitRooms.ROOMS:
		for height: String in KitRooms.HEIGHTS:
			var node := KitRooms.build(room, height)
			node.rotation_degrees.y = KitRooms.LAYOUT[room][2]
			t.add_child(node)
			await t.get_tree().physics_frame
			await t.get_tree().physics_frame
			var label := "%s %s" % [room, height]
			_check_walls(node, label)
			_check_paths(node, label)
			for found: String in _fighting(node):
				t.check(false, "%s: %s" % [label, found])
			node.free()
			await t.get_tree().physics_frame

## A low ray through every 10 cm of every outer wall hits it, except in doorways.
func _check_walls(room: Node3D, label: String) -> void:
	var spec: Dictionary = room.get_meta("spec")
	var space := room.get_world_3d().direct_space_state
	var gaps := []
	for i in spec.outline.size():
		var p: Vector2 = spec.outline[i]
		var q: Vector2 = spec.outline[(i + 1) % spec.outline.size()]
		var d := (q - p).normalized()
		var inward := Vector2(-d.y, d.x)
		var s := 0.05
		while s < p.distance_to(q):
			var in_door := false
			for o in spec.openings:
				if o.edge == i and String(o.module).contains("doorway") and absf(s - float(o.at)) < 1.25:
					in_door = true
			if not in_door:
				var at := p + d * s
				var a := room.global_transform * Vector3(at.x + inward.x * 0.2, 0.5, at.y + inward.y * 0.2)
				var b := room.global_transform * Vector3(at.x - inward.x * 0.2, 0.5, at.y - inward.y * 0.2)
				var ray := PhysicsRayQueryParameters3D.create(a, b, 1)
				ray.hit_from_inside = true
				if space.intersect_ray(ray).is_empty():
					gaps.append("edge %d at %.2f" % [i, s])
			s += 0.1
	t.check(gaps.is_empty(), "%s walls are closed: %s" % [label, gaps.slice(0, 6)])

## With the raid's navmesh settings, an agent gets from both sides of every doorway to
## the middle of the room.
func _check_paths(room: Node3D, label: String) -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(30, 0.2, 30)
	shape.shape = slab
	shape.position = Vector3(4, -0.16, 4)
	ground.add_child(shape)
	room.add_child(ground)
	var nm: NavigationMesh = load("res://scripts/raid/raid.gd")._nav_template()
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, source, room)
	NavigationServer3D.bake_from_source_geometry_data(nm, source)
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_use_async_iterations(map, false)
	NavigationServer3D.map_set_cell_size(map, nm.cell_size)
	NavigationServer3D.map_set_cell_height(map, nm.cell_height)
	NavigationServer3D.map_set_active(map, true)
	var region := NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(region, false)
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.region_set_transform(region, room.global_transform)
	NavigationServer3D.region_set_navigation_mesh(region, nm)
	NavigationServer3D.map_force_update(map)
	var inside: Vector3 = room.global_transform * (room.get_meta("inside") as Vector3)
	t.check(not (room.get_meta("doors") as Array).is_empty(), "%s has a doorway" % label)
	for door: Array in room.get_meta("doors"):
		for side: Vector3 in door:
			var from := room.global_transform * side
			var path := NavigationServer3D.map_get_path(map, from, inside, true)
			var ok := not path.is_empty() and _flat(path[0], from) < 0.5 and _flat(path[path.size() - 1], inside) < 0.5
			t.check(ok, "%s walkable from %s to the middle" % [label, side])
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)
	ground.free()

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## Triangles of different materials facing the same way, within 2 mm of one plane and
## overlapping, where the overlap can be seen (not buried inside a neighbouring wall or
## slab, going by the collision). Reports a few places per room.
func _fighting(room: Node3D) -> Array:
	var buckets := {}
	var merged: MeshInstance3D = room.find_child("Merged", true, false)
	var mesh := merged.mesh
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for k in range(0, idx.size(), 3):
			var p := [v[idx[k]], v[idx[k + 1]], v[idx[k + 2]]]
			var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
			if n.length() < 0.0008:
				continue
			n = n.normalized()
			var key := Vector3i((n * 50.0).round())
			var centre: Vector3 = (p[0] + p[1] + p[2]) / 3.0
			var cell := Vector4i(key.x, key.y, key.z, floori(n.dot(centre) / 0.01))
			if not buckets.has(cell):
				buckets[cell] = []
			buckets[cell].append([p, s, n, n.dot(centre)])
	var found: Array = []
	for cell: Vector4i in buckets:
		var near: Array = buckets[cell] + buckets.get(cell + Vector4i(0, 0, 0, 1), [])
		for i in (buckets[cell] as Array).size():
			var one: Array = near[i]
			for j in range(i + 1, near.size()):
				var two: Array = near[j]
				if one[1] == two[1] or absf(one[3] - two[3]) > 0.0019 or not _seen(room, one[0], two[0], one[2]):
					continue
				if found.size() < 4:
					found.append("%s and %s share a plane at %.3v facing %.1v" % [mesh.surface_get_material(one[1]).resource_name,
						mesh.surface_get_material(two[1]).resource_name, one[0][0], one[2]])
	return found

## Do two near-coplanar triangles share more than a sliver, in open space?
static func _seen(room: Node3D, a: Array, b: Array, n: Vector3) -> bool:
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	var flat := func(p: Vector3) -> Vector2: return Vector2(p.dot(u), p.dot(v))
	var pa := PackedVector2Array(a.map(flat))
	var pb := PackedVector2Array(b.map(flat))
	for shared: PackedVector2Array in Geometry2D.intersect_polygons(pa, pb):
		var area := 0.0
		var centre := Vector2.ZERO
		var around := 0.0
		for i in shared.size():
			var p := shared[i]
			var q := shared[(i + 1) % shared.size()]
			area += p.cross(q) / 2.0
			around += p.distance_to(q)
			centre += p / shared.size()
		# narrower than about 3 mm is a seam, not a surface
		if absf(area) / maxf(around, 0.001) < 0.0015:
			continue
		var at: Vector3 = u * centre.x + v * centre.y + n * (n.dot(a[0]) + 0.003)
		var query := PhysicsPointQueryParameters3D.new()
		query.position = room.global_transform * at
		query.collision_mask = 1
		if room.get_world_3d().direct_space_state.intersect_point(query, 1).is_empty():
			return true
	return false

extends RefCounted
## The architectural block system: component loading, dimensions, socket alignment,
## connection compatibility (valid and deliberately invalid), rotation, variable-length
## geometry, openings, collision, intersections, and the demonstration building.

var t

# ---------------------------------------------------------------- helpers

func _wall(length := 4.0, extra := {}) -> ArchPart:
	var p := {"length": length}
	p.merge(extra, true)
	return ArchCatalog.make_part("wall_concrete_variable", p)

func _stub(category: String, only: Array) -> ArchPart:
	var def := ArchComponent.new()
	def.id = "stub_" + category
	def.category = category
	def.generator = "kit"
	def.only_categories = PackedStringArray(only)
	var part := ArchPart.new()
	part.def = def
	return part

func _errors(asm: ArchAssembly) -> Array:
	return asm.errors_only(asm.validate())

func _has_code(issues: Array, code: String) -> bool:
	return issues.any(func(i): return i.code == code)

## True when a point of the wall's profile (x along the wall, y up) is inside collision.
func _solid(part: ArchPart, x: float, y: float) -> bool:
	for p: ArchPrism in part.prisms:
		var b := p.bounds()
		if x > b.position.x and x < b.end.x and y > b.position.y and y < b.end.y:
			return true
	return false

func _mesh_aabb(part: ArchPart) -> AABB:
	var out := AABB()
	var first := true
	var buf := part.mesh()
	for slot: String in buf.slots:
		for v in buf.slots[slot].v:
			out = AABB(v, Vector3.ZERO) if first else out.expand(v)
			first = false
	return out

func _end_height(part: ArchPart) -> float:
	return ArchGeom.end_height(part.params, part.params.height)

# ---------------------------------------------------------------- component loading

func test_catalog_loads() -> void:
	t.check(ArchCatalog.ids().size() >= 15, "at least 15 component definitions (%d)" % ArchCatalog.ids().size())
	var problems := ArchCatalog.check()
	t.eq(problems.size(), 0, "catalog is internally consistent: %s" % str(problems))
	var creations := {}
	var categories := {}
	for id: String in ArchCatalog.ids():
		var def := ArchCatalog.get_def(id)
		creations[def.creation] = true
		categories[def.category] = true
		t.check(def.display_name != "" and def.description != "", "%s has a name and description" % id)
		var part := ArchCatalog.make_part(id)
		t.eq(part.errors.size(), 0, "%s resolves with its defaults: %s" % [id, str(part.errors)])
		t.check(part.size.x > 0.0 and part.size.y > 0.0, "%s has physical dimensions" % id)
		for sid: String in part.sockets:
			var s: ArchSocket = part.socket(sid)
			t.check(absf(s.normal.length() - 1.0) < 1e-4, "%s socket %s has a unit normal" % [id, sid])
			t.check(ArchRules.has_kind(s.kind), "%s socket %s has a known kind" % [id, sid])
	t.check(creations.has("handcrafted") and creations.has("procedural") and creations.has("hybrid"), "all three creation types are present")
	for c in ["wall", "corner", "partition", "floor", "ceiling", "column", "beam", "door", "window", "trim"]:
		t.check(categories.has(c), "category %s is present" % c)
	t.check(not ArchCatalog.has("nonsense"), "unknown ids are reported absent")

func test_catalog_json_and_resources() -> void:
	var doc := ArchCatalog.document()
	t.eq(doc.units, "metres", "catalog states its units")
	t.check(doc.socket_kinds.has("wall_end"), "catalog documents socket kinds")
	for id: String in ArchCatalog.ids():
		if ArchCatalog.authored_ids().has(id):
			continue
		var path := "res://data/arch/components/%s.tres" % id
		t.check(ResourceLoader.exists(path), "%s has an exported resource (run tools/arch/export_resources.tscn)" % id)
		if not ResourceLoader.exists(path):
			continue
		var res := load(path) as ArchComponent
		t.check(res != null, "%s resource loads as ArchComponent" % id)
		if res != null:
			t.eq(res.to_dict(), ArchCatalog.get_def(id).to_dict(), "%s resource matches the catalog" % id)
	var tmp := "user://arch_roundtrip.tres"
	ResourceSaver.save(ArchCatalog.get_def("door_single_kit"), tmp)
	var back := load(tmp) as ArchComponent
	t.eq(back.sockets.size(), 6, "sockets survive a resource round trip")
	t.eq(back.sockets[0].kind, "wall_end", "socket kinds survive a resource round trip")
	DirAccess.remove_absolute(tmp)

func test_parameter_validation() -> void:
	t.check(not ArchCatalog.make_part("wall_concrete_variable", {"length": 0.1}).is_valid(), "length below range rejected")
	t.check(not ArchCatalog.make_part("wall_concrete_variable", {"length": 30.0}).is_valid(), "length above range rejected")
	t.check(not ArchCatalog.make_part("wall_concrete_variable", {"bogus": 1}).is_valid(), "unknown parameter rejected")
	t.check(not ArchCatalog.make_part("wall_concrete_straight", {"length": 3.0}).is_valid(), "the straight wall is fixed at 2.4 m")
	t.check(ArchCatalog.make_part("wall_concrete_straight").is_valid(), "the straight wall at 2.4 m is valid")
	t.check(not ArchCatalog.make_part("nonsense").is_valid(), "making an unknown component fails softly")

# ---------------------------------------------------------------- dimensions

func test_dimensions() -> void:
	for L in [0.5, 2.4, 7.3, 12.0]:
		var p := _wall(L, {"height": 3.0})
		t.eq(p.size, Vector3(L, 3.0, 0.15), "wall %.1f m reports its size" % L)
		var bb := _mesh_aabb(p)
		t.check(absf(bb.size.x - L) < 1e-4 and absf(bb.size.y - 3.0) < 1e-4 and absf(bb.size.z - 0.15) < 1e-4, "wall %.1f m mesh matches its size (got %s)" % [L, bb.size])
		t.check(absf(p.socket("end").position.x - L) < 1e-6, "end socket sits at the length")
	for H in [2.4, 4.24, 6.0]:
		var bb := _mesh_aabb(_wall(3.0, {"height": H}))
		t.check(absf(bb.size.y - H) < 1e-4, "wall height %.2f in the mesh" % H)
	var door := ArchCatalog.make_part("door_single_kit")
	t.check(door.size.is_equal_approx(KitLib.size_of("kit_inst_doorway_single_240_h334")), "door assembly takes its size from kit.json")
	t.check(absf(door.socket("end").position.x - 1.2) < 1e-6, "door sockets sit on its 2.4 m panel")
	t.check(not door.prisms.is_empty(), "door assembly carries collision from the kit")
	var corner := ArchCatalog.make_part("wall_corner_concrete", {"angle": 90.0, "arm": 1.0})
	t.check(corner.socket("a").position.is_equal_approx(Vector3(-1, 0, 0)), "corner arm a runs along -x")
	t.check(corner.socket("b").position.is_equal_approx(Vector3(0, 0, 1)), "a 90 degree corner's arm b runs along +z")
	var c135 := ArchCatalog.make_part("wall_corner_concrete", {"angle": 135.0, "arm": 1.0})
	var dot: float = c135.socket("a").normal.dot(c135.socket("b").normal)
	t.check(absf(dot - cos(deg_to_rad(135.0))) < 1e-4, "a 135 degree corner's arms are 135 degrees apart")

# ---------------------------------------------------------------- sockets and snapping

func test_socket_alignment() -> void:
	var asm := ArchAssembly.new()
	var a := asm.place_at(_wall(3.0), Vector3(5, 0, 2), 90.0)
	var r := asm.snap(_wall(4.0), "start", a, "end")
	t.check(r.ok, "wall snaps to wall: %s" % r.msg)
	var ea := asm.world_socket(a, "end")
	var sb := asm.world_socket(r.id, "start")
	t.check(ea.position.distance_to(sb.position) < 1e-4, "joined sockets coincide")
	t.check(ea.normal.dot(sb.normal) < -0.9999, "joined normals oppose")
	t.check(absf(asm.get_placement(r.id).yaw_deg() - 90.0) < 1e-3, "an end-to-end wall keeps its neighbour's heading")
	var door := asm.snap(ArchCatalog.make_part("door_single_kit"), "start", r.id, "end")
	var w2 := asm.snap(_wall(2.0), "start", door.id, "end")
	t.check(door.ok and w2.ok, "handcrafted door then procedural wall snap on")
	var line: Vector3 = asm.world_socket(a, "start").position
	var dir := Vector3(0, 0, -1)
	var tip := asm.world_socket(w2.id, "end").position
	t.check(absf((tip - line).length() - (3.0 + 4.0 + 2.4 + 2.0)) < 1e-3, "chain length is the sum of its pieces")
	t.check(((tip - line).normalized()).dot(dir) > 0.99999, "the chain runs straight")
	t.eq(_errors(asm).size(), 0, "a chain of pieces validates")
	var asm2 := ArchAssembly.new()
	var p := asm2.place_at(_wall(2.0), Vector3.ZERO)
	var q := asm2.snap(_wall(2.0), "start", p, "start")
	t.check(q.ok and absf(absf(asm2.get_placement(q.id).yaw_deg()) - 180.0) < 1e-3, "start to start turns the wall 180 degrees")
	var asm3 := ArchAssembly.new()
	var w := asm3.place_at(_wall(3.0), Vector3.ZERO)
	var c := asm3.snap(ArchCatalog.make_part("wall_corner_concrete", {"angle": 90.0}), "a", w, "end")
	t.check(c.ok, "corner snaps to a wall")
	var out := asm3.snap(_wall(3.0), "start", c.id, "b")
	t.check(out.ok, "wall snaps to the corner's other arm")
	var d := asm3.world_socket(out.id, "end").position - asm3.world_socket(w, "start").position
	t.check(absf(absf(d.x) - 3.6) < 1e-3 and absf(absf(d.z) - 3.6) < 1e-3, "a 90 degree corner turns the wall line a right angle (got %s)" % d)

func test_vertical_sockets() -> void:
	var asm := ArchAssembly.new()
	var col := asm.place_at(ArchCatalog.make_part("column_concrete_kit"), Vector3(3, 0, 3))
	var beam := asm.snap(ArchCatalog.make_part("beam_structural", {"length": 4.0}), "seat_start", col, "top", {"yaw_deg": 90.0})
	t.check(beam.ok, "beam seats on a column: %s" % beam.msg)
	var seat := asm.world_socket(beam.id, "seat_start").position
	t.check(seat.is_equal_approx(Vector3(3, 3.34, 3)), "beam seat lands on the column top (%s)" % seat)
	t.check(asm.world_socket(beam.id, "seat_end").position.distance_to(Vector3(3, 3.34, -1)) < 1e-3, "a beam at yaw 90 runs north")
	var other := asm.place_at(ArchCatalog.make_part("column_concrete_kit"), Vector3(3, 0, -1))
	t.check(asm.connect_existing(beam.id, "seat_end", other, "top").ok, "the beam's far end meets the second column")
	var off := asm.place_at(ArchCatalog.make_part("column_concrete_kit"), Vector3(3.5, 0, -1))
	t.check(not asm.connect_existing(beam.id, "seat_end", off, "top").ok, "a column half a metre off is rejected")
	t.eq(_errors(asm).size(), 0, "columns and beam validate: %s" % str(_errors(asm)))

func test_floor_and_ceiling_connections() -> void:
	var asm := ArchAssembly.new()
	var f1 := asm.place_at(ArchCatalog.make_part("floor_concrete", {"size": [4.0, 4.0]}), Vector3.ZERO)
	var edge := ""
	for sid: String in asm.get_placement(f1).part.sockets:
		if asm.world_socket(f1, sid).normal.dot(Vector3.RIGHT) > 0.99 and asm.get_placement(f1).part.socket(sid).kind == "floor_edge":
			edge = sid
	var f2 := asm.snap(ArchCatalog.make_part("floor_concrete", {"size": [3.0, 2.0]}), _facing(ArchCatalog.make_part("floor_concrete", {"size": [3.0, 2.0]}), Vector3.LEFT), f1, edge, {"slide": 0.5})
	t.check(f2.ok, "floors snap edge to edge, slid along the edge: %s" % f2.msg)
	var p := asm.get_placement(f2.id).xform.origin
	t.check(absf(p.x - 3.5) < 1e-3 and absf(absf(p.z) - 0.5) < 1e-3, "slide moves the section along the shared edge (%s)" % p)
	var f3 := ArchCatalog.make_part("floor_concrete", {"size": [1.0, 1.0]})
	t.check(not asm.snap(f3, _facing(f3, Vector3.LEFT), f1, edge, {"slide": 5.0}).ok, "a section slid clear of the edge does not connect")
	var wl := asm.place_at(_wall(3.0), Vector3(-1.5, 0, -2))
	var north := ""
	for sid: String in asm.get_placement(f1).part.sockets:
		if asm.world_socket(f1, sid).normal.dot(Vector3.FORWARD) > 0.99 and asm.get_placement(f1).part.socket(sid).kind == "floor_edge":
			north = sid
	t.check(asm.connect_existing(wl, "base_a", f1, north).ok, "wall foot meets the floor edge it stands on")
	var ce := asm.place_at(ArchCatalog.make_part("ceiling_concrete", {"size": [4.0, 4.0], "height": 3.34}), Vector3.ZERO)
	var cn := ""
	for sid: String in asm.get_placement(ce).part.sockets:
		if asm.world_socket(ce, sid).normal.dot(Vector3.FORWARD) > 0.99:
			cn = sid
	t.check(asm.connect_existing(wl, "top_a", ce, cn).ok, "wall head meets the ceiling edge")
	# A ceiling edge at the wrong height is a different line: it does not coincide with a 3.34 m wall head.
	var low := asm.place_at(ArchCatalog.make_part("ceiling_concrete", {"size": [4.0, 4.0], "height": 2.5}), Vector3.ZERO)
	var ln := ""
	for sid: String in asm.get_placement(low).part.sockets:
		if asm.world_socket(low, sid).normal.dot(Vector3.FORWARD) > 0.99:
			ln = sid
	t.check(not asm.connect_existing(wl, "top_a", low, ln).ok, "a ceiling 0.84 m too low does not meet the wall head")

## The socket of `part` whose normal points along `dir` (part at identity).
func _facing(part: ArchPart, dir: Vector3) -> String:
	for sid: String in part.sockets:
		if part.socket(sid).normal.dot(dir) > 0.99 and ArchRules.layer_of(part.socket(sid).kind) != "decorative":
			return sid
	return ""

# ---------------------------------------------------------------- compatibility

func test_incompatible_connections() -> void:
	var asm := ArchAssembly.new()
	var w := asm.place_at(_wall(3.0), Vector3.ZERO)
	var r := asm.snap(ArchCatalog.make_part("floor_concrete"), "edge_0", w, "end")
	t.check(not r.ok and r.code == "kind", "a floor edge does not connect to a wall end (%s)" % r.code)
	r = asm.snap(_wall(3.0, {"thickness": 0.3}), "start", w, "end")
	t.check(not r.ok and r.code == "thickness", "0.3 m wall does not meet a 0.15 m wall (%s)" % r.code)
	t.check(asm.placements.size() == 1, "a refused snap places nothing")
	t.check(asm.snap(_wall(3.0, {"thickness": 0.2}), "start", w, "end").ok, "within the thickness tolerance walls meet")
	r = asm.snap(_wall(3.0, {"height": 4.24}), "start", w, "end")
	t.check(not r.ok and r.code == "height", "4.24 m wall does not meet a 3.34 m wall (%s)" % r.code)
	var tall := asm.place_at(ArchCatalog.make_part("junction_post", {"height": 4.24}), Vector3(10, 0, 0))
	t.check(asm.snap(_wall(3.0), "start", tall, "px").ok, "a 3.34 m wall meets a 4.24 m post")
	var short := asm.place_at(ArchCatalog.make_part("junction_post", {"height": 3.0}), Vector3(20, 0, 0))
	r = asm.snap(_wall(3.0), "start", short, "px")
	t.check(not r.ok and r.code == "height", "a 3.34 m wall does not meet a 3 m post (%s)" % r.code)
	r = asm.snap(_wall(3.0), "nope", w, "end")
	t.check(not r.ok and r.code == "no_socket", "unknown socket reported")
	r = asm.snap(ArchCatalog.make_part("trim_skirting", {"length": 5.0}), "mount", w, "face_base_a")
	t.check(not r.ok and r.code == "span", "a 5 m skirting does not fit a 3 m wall face (%s)" % r.code)
	t.check(asm.snap(ArchCatalog.make_part("trim_skirting", {"length": 2.9}), "mount", w, "face_base_a").ok, "a 2.9 m skirting fits")
	t.check(not asm.snap(ArchCatalog.make_part("trim_cornice", {"length": 2.0}), "mount", w, "face_base_a").ok, "a cornice does not mount at floor level")
	t.check(not ArchCatalog.make_part("wall_door_opening").has_socket("face_base_a"), "a wall with a door has no floor-level trim socket")
	t.check(ArchCatalog.make_part("wall_window_opening").has_socket("face_base_a"), "a wall with a window does")
	var a := ArchSocket.make("x", "wall_end", Vector3.ZERO, Vector3.RIGHT, 0.15, 3.34)
	var b := ArchSocket.make("y", "wall_end", Vector3.ZERO, Vector3.LEFT, 0.15, 3.34)
	t.check(ArchRules.compatible(a, _stub("wall", []), b, _stub("door", [])).ok, "unrestricted categories connect")
	var res := ArchRules.compatible(a, _stub("wall", ["door"]), b, _stub("column", []))
	t.check(not res.ok and res.code == "category", "a component limited to doors refuses a column")
	var c := ArchSocket.make("z", "wall_end", Vector3.ZERO, Vector3.RIGHT, 0.15, 3.34)
	t.check(not ArchRules.coincident(a, c).ok, "sockets facing the same way do not connect")

func test_rotation_rules() -> void:
	var asm := ArchAssembly.new()
	var w := asm.place_at(_wall(3.0), Vector3.ZERO, 40.0)
	var r := asm.snap(ArchCatalog.make_part("door_single_kit"), "start", w, "end")
	t.check(not r.ok and r.code == "rotation", "a door assembly refuses an off-grid joint (%s)" % r.code)
	t.check(asm.snap(_wall(2.0), "start", w, "end").ok, "walls follow any heading")
	var asm2 := ArchAssembly.new()
	var w2 := asm2.place_at(_wall(3.0), Vector3.ZERO, 90.0)
	t.check(asm2.snap(ArchCatalog.make_part("door_single_kit"), "start", w2, "end").ok, "a door follows a 90 degree wall")
	var asm3 := ArchAssembly.new()
	asm3.place_at(ArchCatalog.make_part("window_kit"), Vector3.ZERO, 33.0)
	t.check(_has_code(asm3.validate(), "rotation"), "validation flags a window at 33 degrees")
	var asm4 := ArchAssembly.new()
	asm4.place_at(ArchCatalog.make_part("window_kit"), Vector3.ZERO, 180.0)
	t.check(not _has_code(asm4.validate(), "rotation"), "180 degrees is on the grid")
	var asm5 := ArchAssembly.new()
	var rot := asm5.place_at(_wall(4.0), Vector3(1, 0, 1), 90.0)
	t.check(asm5.world_socket(rot, "end").position.distance_to(Vector3(1, 0, -3)) < 1e-4, "a wall at yaw 90 runs north")
	var bb := asm5.get_placement(rot).world_bounds()
	t.check(absf(bb.size.z - 4.0) < 1e-3 and absf(bb.size.x - 0.15) < 1e-3, "collision rotates with the wall (%s)" % bb.size)
	var lay := ArchLayout.new()
	for n in [["A", 0, 0], ["B", 6, 0], ["C", 6, 4], ["D", 0, 4]]:
		lay.add_node(n[0], n[1], n[2])
	for e in [["A", "B"], ["B", "C"], ["C", "D"], ["D", "A"]]:
		lay.add_edge(e[0], e[1])
	var res := lay.build()
	t.check(res.ok, "a rectangular room closes: %s" % str(res.errors))
	t.eq(_errors(lay.asm).size(), 0, "and validates: %s" % str(_errors(lay.asm)))

# ---------------------------------------------------------------- generated geometry

func test_mesh_validity() -> void:
	var parts := [_wall(3.0, {"joint_spacing": 1.1}), ArchCatalog.make_part("wall_door_opening"), ArchCatalog.make_part("wall_window_opening"), ArchCatalog.make_part("wall_concrete_taper"),
			ArchCatalog.make_part("wall_corner_concrete", {"angle": 120.0}), ArchCatalog.make_part("junction_post"), ArchCatalog.make_part("floor_concrete", {"outline": [[0, 0], [5, 0], [5, 2], [2, 2], [2, 5], [0, 5]]}),
			ArchCatalog.make_part("ceiling_concrete", {"height_end": 4.24}), ArchCatalog.make_part("beam_structural"), ArchCatalog.make_part("trim_skirting"), ArchCatalog.make_part("trim_cornice")]
	for part: ArchPart in parts:
		var buf := part.mesh()
		t.check(not buf.slots.is_empty(), "%s generates geometry" % part.id())
		for slot: String in buf.slots:
			var d: Dictionary = buf.slots[slot]
			var n: int = d.v.size()
			t.check(n > 0 and n == d.n.size() and n == d.uv.size() and d.t.size() == n * 4, "%s/%s arrays agree in length" % [part.id(), slot])
			var bad_normal := 0
			var bad_wind := 0
			var bad_index := 0
			var degenerate := 0
			for i in range(0, d.i.size(), 3):
				var a: int = d.i[i]
				var b: int = d.i[i + 1]
				var c: int = d.i[i + 2]
				if maxi(a, maxi(b, c)) >= n:
					bad_index += 1
					continue
				var cr: Vector3 = (d.v[b] - d.v[a]).cross(d.v[c] - d.v[a])
				if cr.length() < 1e-9:
					degenerate += 1
				elif cr.dot(d.n[a]) > 0.0:
					bad_wind += 1
			for k in n:
				if absf((d.n[k] as Vector3).length() - 1.0) > 1e-3:
					bad_normal += 1
			t.eq(bad_normal, 0, "%s/%s normals are unit length" % [part.id(), slot])
			t.eq(bad_wind, 0, "%s/%s triangles wind to face their normals" % [part.id(), slot])
			t.eq(bad_index, 0, "%s/%s indices are in range" % [part.id(), slot])
			t.eq(degenerate, 0, "%s/%s has no degenerate triangles" % [part.id(), slot])
			t.eq(d.i.size() % 3, 0, "%s/%s is whole triangles" % [part.id(), slot])
	var wall := _wall(3.0)
	var us: Array = []
	var surf: Dictionary = wall.mesh().slots.surface
	for i in surf.v.size():
		if absf(surf.n[i].z) > 0.9:
			us.append(surf.uv[i].x)
	t.check(absf(us.max() - us.min() - 3.0) < 1e-4, "wall UVs are metric")

func test_variable_length_geometry() -> void:
	var prev := 0
	for H in [2.4, 4.0, 6.0]:
		var p := _wall(4.0, {"joint_spacing": 1.0, "height": H})
		var tris := p.mesh().triangle_count()
		t.check(tris > prev, "a %.1f m wall with control joints has more faces than a lower one (%d)" % [H, tris])
		prev = tris
	t.check(is_same(_wall(4.0).mesh(), _wall(4.0).mesh()), "identical parts share one mesh buffer")
	t.check(not is_same(_wall(4.0).mesh(), _wall(4.5).mesh()), "different lengths do not")
	var taper := ArchCatalog.make_part("wall_concrete_taper", {"length": 4.0, "height": 3.0, "height_end": 5.0})
	var bb := _mesh_aabb(taper)
	t.check(absf(bb.size.y - 5.0) < 1e-4, "a tapered wall reaches its end height")
	t.check(absf(taper.socket("start").height - 3.0) < 1e-6 and absf(taper.socket("end").height - 5.0) < 1e-6, "taper sockets carry the two heights")
	t.check(not taper.has_socket("face_top_a"), "a tapered wall takes no level cornice")
	var ramp := ArchCatalog.make_part("ceiling_concrete", {"size": [4.0, 2.0], "height": 3.0, "height_end": 4.0})
	var ys := []
	for sid: String in ramp.sockets:
		ys.append(ramp.socket(sid).position.y)
	t.check(ys.max() > ys.min() + 0.4, "a ramped ceiling's edges sit at different heights (%s)" % str(ys))

func test_openings() -> void:
	var door := ArchCatalog.make_part("wall_door_opening", {"length": 4.0})
	t.eq(door.errors.size(), 0, "door wall is valid")
	t.check(_solid(door, 0.5, 1.0) and _solid(door, 3.5, 1.0), "the wall stands either side of the door")
	t.check(not _solid(door, 2.0, 1.0), "the door opening is clear")
	t.check(_solid(door, 2.0, 2.8), "the wall closes over the door")
	var window := ArchCatalog.make_part("wall_window_opening", {"length": 4.0})
	t.check(not _solid(window, 2.0, 1.5), "the window opening is clear")
	t.check(_solid(window, 2.0, 0.5) and _solid(window, 2.0, 2.8), "the wall stands under and over the window")
	t.check(window.mesh().slots.has("glass"), "a window has a glass surface")
	t.check(not door.mesh().slots.has("glass"), "a door opening has none")
	var xs := {}
	var surf: Dictionary = door.mesh().slots.surface
	for i in surf.v.size():
		if absf(surf.n[i].x) > 0.9:
			xs[snappedf(surf.v[i].x, 0.001)] = true
	var near := func(v: float) -> bool: return xs.keys().any(func(k): return absf(k - v) < 1e-3)
	t.check(near.call(1.4) and near.call(2.6), "jamb faces stand at both sides of the opening (%s)" % str(xs.keys()))
	var two := ArchCatalog.make_part("wall_concrete_variable", {"length": 8.0, "openings": [{"kind": "door", "x": 1.5, "width": 1.0, "height": 2.1}, {"kind": "window", "x": 5.0, "width": 1.5, "height": 1.0, "sill": 1.1}]})
	t.eq(two.errors.size(), 0, "two openings are valid: %s" % str(two.errors))
	t.check(not _solid(two, 1.5, 1.0) and _solid(two, 3.0, 1.0) and not _solid(two, 5.0, 1.5), "each opening is cut where it was asked")
	t.check(two.mesh().triangle_count() > _wall(8.0).mesh().triangle_count(), "openings add geometry")
	for bad in [
		[{"kind": "door", "x": 0.2, "width": 1.0}],
		[{"kind": "door", "x": 3.8, "width": 1.0}],
		[{"kind": "door", "x": 1.5, "width": 1.0}, {"kind": "door", "x": 2.0, "width": 1.0}],
		[{"kind": "door", "x": 2.0, "width": 1.0, "height": 3.3}],
		[{"kind": "window", "x": 2.0, "width": 0.1}],
	]:
		var p := ArchCatalog.make_part("wall_concrete_variable", {"length": 4.0, "openings": bad})
		t.check(not p.is_valid(), "invalid opening set rejected: %s" % str(bad))
	var tp := ArchCatalog.make_part("wall_concrete_taper", {"openings": [{"kind": "door", "x": 2.0}]})
	t.check(not tp.is_valid(), "a tapered wall cannot carry openings")
	var hyb := ArchCatalog.make_part("wall_door_leaf_hybrid")
	t.eq(hyb.inserts.size(), 1, "the hybrid wall instances one handcrafted leaf")
	t.check(KitLib.has(hyb.inserts[0][0]), "and it is a real kit module")

func test_collision_generation() -> void:
	var asm := ArchAssembly.new()
	asm.place_at(ArchCatalog.make_part("wall_door_opening", {"length": 4.0}), Vector3.ZERO)
	var l_outline := [[0, 3], [5, 3], [5, 5], [2, 5], [2, 8], [0, 8]]
	asm.place_at(ArchCatalog.make_part("floor_concrete", {"outline": l_outline}))
	asm.place_at(ArchCatalog.make_part("wall_corner_concrete", {"angle": 135.0}), Vector3(10, 0, 0))
	var root := ArchBuilder.build(asm)
	var body := root.get_node("Collision") as StaticBody3D
	var expected := 0
	for pl: ArchAssembly.Placement in asm.placements:
		expected += pl.part.prisms.size()
	t.eq(body.get_child_count(), expected, "one collision shape per collision volume")
	t.check(body.collision_layer == 1, "collision sits on the world layer")
	var boxes := 0
	for c in body.get_children():
		if (c as CollisionShape3D).shape is BoxShape3D:
			boxes += 1
	t.check(boxes > 0, "boxes where a box will do (%d of %d)" % [boxes, expected])
	var floor_part := ArchCatalog.make_part("floor_concrete", {"outline": l_outline})
	var area := 0.0
	for p: ArchPrism in floor_part.prisms:
		var n := p.poly.size()
		var a := 0.0
		for i in n:
			a += p.poly[i].x * p.poly[(i + 1) % n].y - p.poly[(i + 1) % n].x * p.poly[i].y
		area += absf(a) * 0.5
	t.check(absf(area - (5.0 * 2.0 + 2.0 * 3.0)) < 1e-4, "floor collision covers the L exactly (%.3f m2)" % area)
	root.free()

func test_wall_collision_matches_openings() -> void:
	var asm := ArchAssembly.new()
	asm.place_at(ArchCatalog.make_part("wall_door_opening", {"length": 4.0}), Vector3.ZERO)
	var root := ArchBuilder.build(asm)
	var body := root.get_node("Collision") as StaticBody3D
	var door_free := true
	var wall_solid := false
	for c in body.get_children():
		var cs := c as CollisionShape3D
		var bs := cs.shape as BoxShape3D
		for probe in [[Vector3(2.0, 1.0, 0.0), true], [Vector3(0.5, 1.0, 0.0), false]]:
			var q: Vector3 = cs.transform.affine_inverse() * (probe[0] as Vector3)
			var inside := absf(q.x) < bs.size.x * 0.5 and absf(q.y) < bs.size.y * 0.5 and absf(q.z) < bs.size.z * 0.5
			if inside and probe[1]:
				door_free = false
			if inside and not probe[1]:
				wall_solid = true
	t.check(door_free, "no collision shape fills the doorway")
	t.check(wall_solid, "a collision shape fills the wall beside it")
	root.free()

# ---------------------------------------------------------------- intersections

func test_intersection_detection() -> void:
	var asm := ArchAssembly.new()
	var a := asm.place_at(_wall(4.0), Vector3.ZERO)
	asm.snap(_wall(4.0), "start", a, "end")
	asm.place_at(_wall(3.0), Vector3(2.0, 0, 0.075), -90.0)
	t.eq(_errors(asm).size(), 0, "walls that touch do not intersect: %s" % str(_errors(asm)))
	var asm2 := ArchAssembly.new()
	asm2.place_at(_wall(4.0), Vector3.ZERO)
	asm2.place_at(_wall(4.0), Vector3(2.0, 0, -2.0), -90.0)
	t.check(_has_code(asm2.validate(), "intersection"), "crossing walls are reported")
	var asm3 := ArchAssembly.new()
	asm3.place_at(_wall(4.0), Vector3.ZERO)
	asm3.place_at(ArchCatalog.make_part("column_concrete_kit"), Vector3(2.0, 0, 0))
	t.check(_has_code(asm3.validate(), "intersection"), "a column inside a wall is reported")
	var asm4 := ArchAssembly.new()
	asm4.place_at(_wall(4.0), Vector3.ZERO)
	asm4.place_at(_wall(4.0), Vector3(0, 0, 0.15 - 0.01))
	t.check(not _has_code(asm4.validate(), "intersection"), "a 1 cm overlap is within tolerance")
	var asm5 := ArchAssembly.new()
	asm5.place_at(_wall(4.0), Vector3.ZERO)
	asm5.place_at(_wall(4.0), Vector3(0, 0, 0.15 - 0.05))
	t.check(_has_code(asm5.validate(), "intersection"), "a 5 cm overlap is not")
	var asm6 := ArchAssembly.new()
	var w := asm6.place_at(_wall(4.0), Vector3.ZERO)
	asm6.snap(ArchCatalog.make_part("trim_skirting", {"length": 3.0}), "mount", w, "face_base_a")
	asm6.snap(ArchCatalog.make_part("trim_skirting", {"length": 3.0}), "mount", w, "face_base_b")
	t.eq(_errors(asm6).size(), 0, "trim on both faces collides with nothing")
	var asm7 := ArchAssembly.new()
	asm7.place_at(_wall(3.0), Vector3.ZERO, 45.0)
	asm7.place_at(_wall(3.0), Vector3(0, 0, 1.5), 45.0)
	t.check(not _has_code(asm7.validate(), "intersection"), "parallel walls at 45 degrees do not intersect")
	asm7.place_at(_wall(3.0), Vector3(0.5, 0, 0.5), -45.0)
	t.check(_has_code(asm7.validate(), "intersection"), "and a wall crossing them does")

func test_connection_gap_detected() -> void:
	var asm := ArchAssembly.new()
	var a := asm.place_at(_wall(3.0), Vector3.ZERO)
	var b := asm.place_at(_wall(3.0), Vector3(3.2, 0, 0))
	var r := asm.connect_existing(a, "end", b, "start")
	t.check(not r.ok and r.code == "gap", "a 20 cm gap is not a connection (%s)" % r.code)
	var c := asm.place_at(_wall(3.0), Vector3(3.005, 0, 0))
	t.check(asm.connect_existing(a, "end", c, "start").ok, "a 5 mm gap is")
	asm.connections.append([a, "end", b, "start"])
	t.check(_has_code(asm.validate(), "connection_gap"), "validation re-checks recorded connections")

# ---------------------------------------------------------------- layouts and the demonstration

func test_layout_reports_bad_plans() -> void:
	var lay := ArchLayout.new()
	lay.add_node("A", 0, 0)
	lay.add_node("B", 2.0, 0)
	lay.add_edge("A", "B", [{"part": "door_double_kit"}])
	t.check(not lay.build().ok, "a 3.6 m door does not fit a 2 m edge")
	var lay2 := ArchLayout.new()
	for n in [["A", 0, 0], ["B", 6, 0], ["C", 6, 4], ["D", 0, 4]]:
		lay2.add_node(n[0], n[1], n[2])
	lay2.add_edge("A", "B", [{"wall": 5.0}])
	lay2.add_edge("B", "C")
	lay2.add_edge("C", "D")
	lay2.add_edge("D", "A")
	t.check(not lay2.build().ok, "fixed pieces that do not span an edge are reported")
	var lay3 := ArchLayout.new()
	lay3.add_node("A", 0, 0)
	lay3.add_edge("A", "Z")
	t.check(not lay3.build().ok, "an edge to an unknown node is reported")
	var lay4 := ArchLayout.new()
	for n in [["A", 0, 0], ["B", 4, 0], ["C", 10, 10], ["D", 14, 10]]:
		lay4.add_node(n[0], n[1], n[2])
	lay4.add_edge("A", "B")
	lay4.add_edge("C", "D")
	t.check(not lay4.build().ok, "disconnected plans are reported")

func test_t_junctions_and_crossings() -> void:
	var lay := ArchLayout.new()
	for n in [["W", 0, 0], ["J", 5, 0], ["E", 10, 0], ["N", 5, -5], ["S", 5, 5]]:
		lay.add_node(n[0], n[1], n[2])
	for e in [["W", "J"], ["J", "E"], ["J", "N"], ["J", "S"]]:
		lay.add_edge(e[0], e[1])
	var res := lay.build()
	t.check(res.ok, "a four-way junction builds: %s" % str(res.errors))
	t.eq(lay.nodes.J.kind, "post", "four walls meet at a post")
	t.eq(_errors(lay.asm).size(), 0, "and it validates: %s" % str(_errors(lay.asm)))
	var posts := 0
	for pl: ArchAssembly.Placement in lay.asm.placements:
		if pl.part.id() == "junction_post":
			posts += 1
	t.eq(posts, 1, "with one post")

func test_demo_building() -> void:
	var demo := ArchDemo.new()
	var asm := demo.build(7)
	t.eq(demo.errors.size(), 0, "the demonstration builds without errors: %s" % str(demo.errors))
	var errs := asm.errors_only(asm.validate())
	t.eq(errs.size(), 0, "it validates with no errors: %s" % str(errs.slice(0, 5)))
	t.check(asm.placements.size() > 100, "it is made of %d components" % asm.placements.size())
	var kinds := asm.count_by_creation()
	t.check(kinds.handcrafted > 10 and kinds.procedural > 50, "handcrafted and procedural parts are mixed (%s)" % str(kinds))
	var floors: Array = []
	var shapes := {}
	var areas := {}
	for pl: ArchAssembly.Placement in asm.placements:
		if pl.part.def.category == "floor":
			floors.append(pl)
			shapes[ArchGeom.outline_of(pl.part).size()] = true
			areas[snappedf(pl.part.size.x * pl.part.size.z, 0.1)] = true
	t.check(floors.size() >= 4, "at least four floor sections (%d)" % floors.size())
	t.check(shapes.size() >= 3, "at least three distinct room outlines: %s" % str(shapes.keys()))
	t.check(areas.size() >= 4, "rooms of different dimensions")
	var heights := {}
	var ramp := false
	for pl: ArchAssembly.Placement in asm.placements:
		if pl.part.def.category == "ceiling":
			heights[snappedf(pl.part.params.height, 0.01)] = true
			heights[snappedf(_end_height(pl.part), 0.01)] = true
			ramp = ramp or _end_height(pl.part) != pl.part.params.height
	t.check(heights.size() >= 2 and ramp, "different ceiling heights with a ramped transition: %s" % str(heights.keys()))
	var ids := {}
	var angled := 0
	for pl: ArchAssembly.Placement in asm.placements:
		ids[pl.part.id()] = ids.get(pl.part.id(), 0) + 1
		var m := fposmod(pl.yaw_deg(), 90.0)
		if pl.part.def.category == "corner" and pl.part.def.generator == "corner":
			m = fposmod(float(pl.part.params.angle), 90.0)
		if minf(m, 90.0 - m) > 1.0 and pl.part.def.category in ["wall", "corner"]:
			angled += 1
	t.check(ids.get("window_kit", 0) >= 1, "a room contains a window assembly")
	t.check(ids.get("door_double_kit", 0) >= 1, "a room contains a double-door assembly")
	t.check(ids.get("wall_window_opening", 0) >= 1 and ids.get("wall_door_opening", 0) >= 1, "procedural walls carry window and door openings")
	t.check(ids.get("junction_post", 0) + ids.get("wall_tee_concrete", 0) >= 2, "corridor tees use wall tees or junction posts (%d, %d)" % [ids.get("wall_tee_concrete", 0), ids.get("junction_post", 0)])
	t.check(ids.get("wall_corner_concrete", 0) >= 8, "corners include the crossing's four (%d)" % ids.get("wall_corner_concrete", 0))
	t.check(angled >= 3, "walls and corners at non-right angles (%d)" % angled)
	t.check(ids.get("wall_concrete_taper", 0) >= 2, "tapered walls make the height transition")
	t.check(ids.get("beam_structural", 0) >= 2 and ids.get("column_concrete_kit", 0) >= 4, "the hall has columns and beams")
	var lengths := {}
	for pl: ArchAssembly.Placement in asm.placements:
		if pl.part.def.generator == "wall":
			lengths[snappedf(pl.part.params.length, 0.1)] = true
	t.check(lengths.size() >= 8, "many different wall lengths (%d)" % lengths.size())
	var joined := {}
	for c in asm.connections:
		joined[c[0]] = true
		joined[c[2]] = true
	for pl: ArchAssembly.Placement in floors:
		t.check(joined.has(pl.id), "%s is connected" % pl.label)

func test_demo_node_budget_and_materials() -> void:
	var asm := ArchDemo.new().build(7)
	var root := ArchBuilder.build(asm, {"lights": false})
	var stats: Dictionary = root.get_meta("stats")
	var nodes := 0
	var meshes := 0
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CollisionShape3D:
			continue
		nodes += 1
		if n is MeshInstance3D:
			meshes += 1
		stack.append_array(n.get_children())
	t.check(nodes < 20, "a %d-component building is %d nodes, not one per piece" % [asm.placements.size(), nodes])
	t.check(meshes <= 4, "and %d mesh instances" % meshes)
	t.check(stats.generated_triangles > 1000 and stats.generated_triangles < 60000, "with %d generated triangles" % stats.generated_triangles)
	var structure := root.get_node("Structure") as MeshInstance3D
	var seen := {}
	for i in structure.mesh.get_surface_count():
		var m := structure.mesh.surface_get_material(i)
		t.check(m == PbrLib.get_mat(m.resource_name), "%s is the shared library material" % m.resource_name)
		t.check(not seen.has(m.resource_name), "one surface per material")
		seen[m.resource_name] = true
	t.check(structure.mesh.get_surface_count() <= 24, "%d surfaces cover the structure" % structure.mesh.get_surface_count())
	t.check(root.has_node("Ceilings") and root.has_node("Handcrafted") and root.has_node("Collision"), "ceilings, handcrafted modules and collision are separate nodes")
	var no_ceil := ArchBuilder.build(asm, {"ceilings": false, "lights": false})
	t.check(not no_ceil.has_node("Ceilings"), "ceilings can be left out for cutaway views")
	root.free()
	no_ceil.free()

func test_material_variation_and_seeds() -> void:
	var keys := {}
	var meshes := {}
	for s in range(1, 30):
		var p := ArchCatalog.make_part("wall_concrete_variable", {"length": 3.0, "colour": "auto", "variant": "auto"}, s * 31)
		keys[p.material_key("surface")] = true
		meshes[p.mesh()] = true
	t.check(keys.size() >= 6, "29 seeds draw %d distinct concrete materials" % keys.size())
	t.eq(meshes.size(), 1, "from a single mesh buffer")
	for k: String in keys:
		t.eq(PbrLib.parse(k).family, "concrete", "%s is concrete" % k)
		t.check(Mats.get_mat(k) != null, "%s builds" % k)
	var a := ArchCatalog.make_part("wall_concrete_variable", {"colour": "auto", "variant": "auto"}, 77)
	var b := ArchCatalog.make_part("wall_concrete_variable", {"colour": "auto", "variant": "auto"}, 77)
	t.eq(a.material_key("surface"), b.material_key("surface"), "the same seed gives the same material")
	var c := ArchCatalog.make_part("wall_concrete_variable", {"colour": "dark", "variant": "rusted"})
	t.eq(c.material_key("surface"), "pbr_concrete_dark@rusted", "explicit colour and variant")
	var d := ArchCatalog.make_part("wall_concrete_variable", {"colour": "chartreuse"})
	t.eq(d.material_key("surface"), "pbr_concrete_grey", "an unknown colour falls back to the default")
	var e := ArchCatalog.make_part("wall_concrete_variable", {"materials": {"surface": "pbr_drywall_cream"}})
	t.eq(e.material_key("surface"), "pbr_drywall_cream", "a per-part material override")
	var k1 := _material_signature(ArchDemo.new().build(7))
	var k2 := _material_signature(ArchDemo.new().build(7))
	var k3 := _material_signature(ArchDemo.new().build(8))
	t.eq(k1, k2, "the demonstration is deterministic for a seed")
	t.check(k1 != k3, "and changes with another seed")

func _material_signature(asm: ArchAssembly) -> String:
	var out := PackedStringArray()
	for pl: ArchAssembly.Placement in asm.placements:
		if pl.part.def.generator != "kit":
			out.append(pl.part.material_key("surface"))
	return ",".join(out)
